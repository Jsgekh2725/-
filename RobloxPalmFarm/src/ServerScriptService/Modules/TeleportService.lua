--[[
	TeleportService  (ModuleScript)
	المكان: ServerScriptService > Modules > TeleportService

	نظام أزرار الانتقال الثلاثة:
		MzrTle  -> سبون مزرعة اللاعب (SpaPart بنفس رقم مزرعته)
		BayTle  -> فوق ShopPart
		SellTle -> فوق SellPart

	كل طلب يتم التحقق منه في السيرفر:
		• الوجهة من قائمة مسموح بها فقط (لا يستطيع العميل إرسال بارت كيفما شاء).
		• اللاعب لا يستطيع الانتقال إلا إلى مزرعته هو.
		• كولداون 0.5 ثانية بين كل انتقال ومنع تنفيذ طلبين في نفس الوقت.
		• الانتقال فوق سطح البارت وليس داخله، باستخدام HumanoidRootPart.

	السبون عند الدخول:
		• بعد تحديد مزرعة اللاعب واكتمال تحميل شخصيته يُنقل تلقائياً إلى سبون مزرعته.
		• لا يتم النقل قبل تحديد المزرعة، والمزرعة لا تتغير (يتولاها FarmService).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local RateLimiter = require(script.Parent.RateLimiter)
local FarmService = require(script.Parent.FarmService)
local RemoteNames = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("RemoteNames"))

local TeleportService = {}

-- الكولداون 0.5 ثانية، مع هامش بسيط لتأخر الشبكة: العميل يمنع الضغط قبل 0.5 ث،
-- وقد تصل طلبتان صحيحتان للسيرفر بفارق أقل قليلاً بسبب اختلاف زمن الوصول.
local serverCooldown = math.max(0, Config.Teleport.Cooldown - Config.Teleport.NetworkTolerance)
local limiter = RateLimiter.new(serverCooldown)

local joinTeleported = {} -- [userId] = true بعد النقل الأول عند الدخول

------------------------------------------------------------------
-- تحديد البارت الهدف حسب الوجهة
------------------------------------------------------------------
local function resolveTargetPart(player, target)
	local targets = RemoteNames.TeleportTargets

	if target == targets.Farm then
		local farmIndex = FarmService.getFarmIndex(player)
		if not farmIndex then
			return nil, "لا تملك مزرعة حالياً"
		end
		-- التحقق مرة أخرى من الملكية قبل الانتقال
		if not FarmService.isOwner(player, farmIndex) then
			return nil, "هذه ليست مزرعتك"
		end
		local part = FarmService.getSpawnPart(farmIndex)
		if not part then
			return nil, "لم يتم العثور على سبون المزرعة"
		end
		return part
	elseif target == targets.Shop then
		local part = Util.findWorkspacePart(Config.ShopPartName)
		if not part then
			return nil, "لم يتم العثور على " .. Config.ShopPartName
		end
		return part
	elseif target == targets.Sell then
		local part = Util.findWorkspacePart(Config.SellPartName)
		if not part then
			return nil, "لم يتم العثور على " .. Config.SellPartName
		end
		return part
	end

	return nil, "وجهة غير صالحة"
end

------------------------------------------------------------------
-- نقل الشخصية فوق بارت معيّن (مشتركة بين الأزرار والسبون التلقائي)
------------------------------------------------------------------
local function moveCharacterAbove(player, part)
	local character, humanoid, root = Util.getCharacterParts(player)
	if not character then
		return false, "شخصيتك غير جاهزة"
	end

	local destination = Util.getStandCFrame(part, character, humanoid, root, Config.Teleport.ExtraHeight)

	-- تصفير السرعة لمنع الطيران أو الارتداد بعد الانتقال
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.CFrame = destination
	return true
end

------------------------------------------------------------------
-- تنفيذ الانتقال (طلب من الأزرار)
------------------------------------------------------------------
function TeleportService.teleport(player, target)
	if type(target) ~= "string" or #target > 20 then
		return false, "طلب غير صالح"
	end

	local allowed, reason = limiter:tryUse(player)
	if not allowed then
		return false, reason
	end

	limiter:setBusy(player, true)

	local success, message = false, nil
	local ok, err = pcall(function()
		local part, failReason = resolveTargetPart(player, target)
		if not part then
			message = failReason
			return
		end
		success, message = moveCharacterAbove(player, part)
	end)

	limiter:setBusy(player, false)

	if not ok then
		warn("[TeleportService] خطأ: " .. tostring(err))
		return false, "حدث خطأ في الانتقال"
	end

	return success, message
end

------------------------------------------------------------------
-- انتظار تحديد المزرعة (بدون تغييرها)
------------------------------------------------------------------
local function waitForFarm(player, timeout)
	local started = os.clock()
	local farmIndex = FarmService.getFarmIndex(player)
	while not farmIndex and player.Parent and (os.clock() - started) < timeout do
		task.wait(0.1)
		farmIndex = FarmService.getFarmIndex(player)
	end
	return farmIndex
end

------------------------------------------------------------------
-- انتظار اكتمال تحميل الشخصية
------------------------------------------------------------------
local function waitForCharacterReady(player, character, timeout)
	local started = os.clock()
	local function timeLeft()
		return math.max(0, timeout - (os.clock() - started))
	end

	local root = character:WaitForChild("HumanoidRootPart", timeLeft())
	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", timeLeft())
	if not root or not humanoid then
		return false
	end

	-- الشخصية داخل Workspace
	while not character:IsDescendantOf(Workspace) and character.Parent ~= nil and timeLeft() > 0 do
		task.wait(0.05)
	end

	-- اكتمال تحميل مظهر الشخصية (الملابس والإكسسوارات)
	while not player:HasAppearanceLoaded() and player.Parent and timeLeft() > 0 do
		task.wait(0.1)
	end

	-- إطار إضافي حتى ينتهي المحرك من وضع الشخصية على SpawnLocation
	task.wait(0.1)

	return player.Parent ~= nil
		and player.Character == character
		and character:IsDescendantOf(Workspace)
		and humanoid.Health > 0
end

------------------------------------------------------------------
-- نقل اللاعب تلقائياً إلى سبون مزرعته
------------------------------------------------------------------
function TeleportService.spawnAtFarm(player, character)
	local farmIndex = waitForFarm(player, Config.Teleport.FarmWaitTimeout)
	if not farmIndex or not player.Parent then
		return false
	end
	if not FarmService.isOwner(player, farmIndex) then
		return false
	end

	if not waitForCharacterReady(player, character, Config.Teleport.CharacterLoadTimeout) then
		return false
	end

	local spawnPart = FarmService.getSpawnPart(farmIndex)
	if not spawnPart then
		warn("[TeleportService] لم يتم العثور على سبون المزرعة " .. tostring(farmIndex))
		return false
	end

	return moveCharacterAbove(player, spawnPart)
end

local function onCharacterAdded(player, character)
	local userId = player.UserId
	local isFirstSpawn = not joinTeleported[userId]

	if isFirstSpawn and not Config.Teleport.SpawnAtFarmOnJoin then
		joinTeleported[userId] = true
		return
	end
	if not isFirstSpawn and not Config.Teleport.SpawnAtFarmOnRespawn then
		return
	end

	local success = TeleportService.spawnAtFarm(player, character)
	if success and isFirstSpawn then
		joinTeleported[userId] = true
	end
end

local function setupPlayer(player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function TeleportService.init()
	Remotes.get(RemoteNames.RequestTeleport).OnServerEvent:Connect(function(player, target)
		local success, message = TeleportService.teleport(player, target)
		if not success and message then
			Remotes.notify(player, message)
		end
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		setupPlayer(player)
	end
	Players.PlayerAdded:Connect(setupPlayer)

	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
		joinTeleported[player.UserId] = nil
	end)
end

return TeleportService

--[[
	PromptTeleportService  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > PromptTeleportService

	الانتقال عبر ProximityPrompt (الإعدادات في PromptTeleportConfig):
		• TlePro1 (داخل TleProPart1) : ميزة مدفوعة 15,000 فلوس مرة واحدة.
			- لم يشترِ بعد → يطلب السيرفر فتح واجهة JzrGui (OpenGui: "TeleportBuy").
			- JzrButt1 → RemoteEvent "BuyTeleport" (يرسل المعرّف فقط) → السيرفر يتحقق من
			  القرب والرصيد ويخصم مرة واحدة، يحفظ الشراء، ثم يغلق الواجهة (OpenGui: "TeleportBought").
			- اشترى → ينتقل مباشرة فوق JzrPartTle1 بدون واجهة.
		• TlePro2 (داخل TleProPart2) : انتقال مجاني مباشرة فوق JzrPartTle2.

	الحماية:
		• الحدث يأتي من ProximityPrompt.Triggered (حدث سيرفر)، مع فحص المسافة من بارت الزر.
		• تهدئة لكل لاعب لمنع الضغط المتكرر أو النقل السريع.
		• الشراء: معرّف صالح ومدفوع، غير مملوك مسبقاً، الفحص والخصم في خطوة واحدة.
		• النقل المدفوع لا يتم إلا إذا كانت الميزة محفوظة كمملوكة في بيانات اللاعب.
		• موضع الوصول يُحسب من حجم الشخصية الفعلي (R6 و R15) فوق سطح البارت.
	الحفظ: قسم "promptTeleports" = { owned = { tp1 = true } }
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local RateLimiter = require(script.Parent.RateLimiter)
local PromptTeleportConfig = require(script.Parent.PromptTeleportConfig)
local DataService = require(script.Parent.DataService)
local MoneyService = require(script.Parent.MoneyService)
local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local NumberFormat = require(SharedModules:WaitForChild("NumberFormat"))

local PromptTeleportService = {}

local teleportLimiter = RateLimiter.new(PromptTeleportConfig.Cooldown)
local buyLimiter = RateLimiter.new(PromptTeleportConfig.BuyCooldown)

local entriesById = {}
for _, entry in ipairs(PromptTeleportConfig.List) do
	entriesById[entry.id] = entry
end

local owned = {}     -- [userId] = { [id] = true }
local partCache = {} -- [name] = BasePart

------------------------------------------------------------------
-- أدوات مساعدة
------------------------------------------------------------------
local function findPart(name)
	local cached = partCache[name]
	if cached and cached.Parent and cached:IsDescendantOf(Workspace) then
		return cached
	end
	local found = Util.findWorkspaceDescendant(name, "BasePart")
	partCache[name] = found
	return found
end

local function isNear(player, entry)
	local _, _, root = Util.getCharacterParts(player)
	local part = findPart(entry.partName)
	if not root or not part then
		return false
	end
	return (part.Position - root.Position).Magnitude <= PromptTeleportConfig.MaxDistance
end

local function ownsEntry(player, entry)
	if entry.cost <= 0 then
		return true
	end
	local list = owned[player.UserId]
	return list ~= nil and list[entry.id] == true
end

------------------------------------------------------------------
-- النقل فوق سطح البارت (R6 و R15)
------------------------------------------------------------------
local function teleportAbove(player, target)
	local character, humanoid, root = Util.getCharacterParts(player)
	if not character or humanoid.Health <= 0 then
		return false, "شخصيتك غير جاهزة"
	end

	-- النزول من أي مقعد قبل النقل
	if humanoid.Sit then
		humanoid.Sit = false
	end
	if humanoid.SeatPart then
		local weld = humanoid.SeatPart:FindFirstChild("SeatWeld")
		if weld then weld:Destroy() end
	end

	-- getStandCFrame: أعلى سطح البارت + المسافة الحقيقية بين مركز الشخصية وقدميها
	local destination = Util.getStandCFrame(target, character, humanoid, root, PromptTeleportConfig.ExtraHeight)
	local _, yaw = root.CFrame:ToOrientation()

	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	character:PivotTo(CFrame.new(destination.Position) * CFrame.Angles(0, yaw, 0))
	return true
end

local function doTeleport(player, entry)
	local target = findPart(entry.targetName)
	if not target then
		warn(("[PromptTeleportService] البارت %s غير موجود في Workspace"):format(entry.targetName))
		return false, "نقطة الانتقال غير متاحة حالياً"
	end
	return teleportAbove(player, target)
end

------------------------------------------------------------------
-- الضغط على ProximityPrompt
------------------------------------------------------------------
local function onPromptTriggered(player, entry)
	if not DataService.isReady(player) then
		Remotes.notify(player, "جاري تحميل بياناتك، انتظر لحظة")
		return
	end
	if not isNear(player, entry) then
		return
	end

	-- لم يشترِ الميزة بعد: واجهة الدفع
	if not ownsEntry(player, entry) then
		if entry.gui then
			Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds[entry.gui], entry.id)
		end
		return
	end

	local allowed = teleportLimiter:tryUse(player)
	if not allowed then
		return
	end
	local ok, message = doTeleport(player, entry)
	if not ok and message then
		Remotes.notify(player, message)
	end
end

------------------------------------------------------------------
-- شراء الميزة (JzrButt1)
------------------------------------------------------------------
function PromptTeleportService.buy(player, id)
	if type(id) ~= "string" or #id > 32 then
		return false, "طلب غير صالح"
	end
	local entry = entriesById[id]
	if not entry or entry.cost <= 0 then
		return false, "طلب غير صالح"
	end

	local allowed = buyLimiter:tryUse(player)
	if not allowed then
		return false, nil
	end
	if not DataService.isReady(player) or not MoneyService.isTracking(player) or not owned[player.UserId] then
		return false, "جاري تحميل بياناتك، انتظر لحظة"
	end
	if ownsEntry(player, entry) then
		-- مشتراة مسبقاً: لا دفع مرة ثانية
		Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.TeleportBought, entry.id)
		return false, "تملك هذه الميزة بالفعل"
	end
	if not isNear(player, entry) then
		return false, "يجب أن تكون عند زر الانتقال"
	end

	-- الفحص والخصم في خطوة واحدة (بدون أي انتظار قبلها)
	local spent = MoneyService.trySpend(player, entry.cost)
	if not spent then
		return false, ("فلوسك غير كافية! تحتاج %s فلوس"):format(NumberFormat.abbreviate(entry.cost))
	end

	owned[player.UserId][entry.id] = true
	DataService.requestSave(player)
	Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.TeleportBought, entry.id)
	return true, "تم فتح ميزة الانتقال! اضغط الزر مرة أخرى للانتقال"
end

------------------------------------------------------------------
-- ربط الأزرار (ولو أُضيفت للماب لاحقاً)
------------------------------------------------------------------
local function tryBind(entry)
	local part = findPart(entry.partName)
	local prompt = part and part:FindFirstChild(entry.promptName, true)
	if not prompt or not prompt:IsA("ProximityPrompt") then
		return false
	end
	if prompt:GetAttribute("PF_TeleportBound") then
		return true
	end
	prompt:SetAttribute("PF_TeleportBound", true)
	prompt.Triggered:Connect(function(player)
		local ok, err = pcall(onPromptTriggered, player, entry)
		if not ok then
			warn("[PromptTeleportService] خطأ: " .. tostring(err))
		end
	end)
	return true
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function PromptTeleportService.init()
	DataService.registerSection(PromptTeleportConfig.SaveSection, {
		setup = function(player, saved)
			local list = {}
			if type(saved) == "table" and type(saved.owned) == "table" then
				for id, value in pairs(saved.owned) do
					if value == true and entriesById[id] then
						list[id] = true
					end
				end
			end
			owned[player.UserId] = list
		end,
		getForSave = function(player)
			local list = owned[player.UserId]
			if not list then return nil end
			local copy = {}
			for id in pairs(list) do
				copy[id] = true
			end
			return { owned = copy }
		end,
		cleanup = function(player)
			owned[player.UserId] = nil
		end,
	})

	local pending = {}
	for _, entry in ipairs(PromptTeleportConfig.List) do
		if not tryBind(entry) then
			pending[entry] = true
			warn(("[PromptTeleportService] لم يتم العثور على %s > %s، سيتم الربط عند إضافته"):format(entry.partName, entry.promptName))
		end
		if not findPart(entry.targetName) then
			warn(("[PromptTeleportService] البارت %s غير موجود في Workspace"):format(entry.targetName))
		end
	end
	if next(pending) then
		Workspace.DescendantAdded:Connect(function(descendant)
			if not next(pending) then return end
			for entry in pairs(pending) do
				if descendant.Name == entry.promptName or descendant.Name == entry.partName then
					task.defer(function()
						if pending[entry] and tryBind(entry) then
							pending[entry] = nil
						end
					end)
				end
			end
		end)
	end

	-- buy لا تحتوي أي انتظار، فلا يمكن لطلبين متزامنين الخصم مرتين
	Remotes.get(RemoteNames.BuyTeleport).OnServerEvent:Connect(function(player, id)
		local ok, result, message = pcall(PromptTeleportService.buy, player, id)
		if not ok then
			warn("[PromptTeleportService] خطأ: " .. tostring(result))
			Remotes.notify(player, "حدث خطأ أثناء الشراء")
			return
		end
		if message then
			Remotes.notify(player, message)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		teleportLimiter:clear(player)
		buyLimiter:clear(player)
	end)
end

-- للوحة الأونر مستقبلاً: هل يملك اللاعب الميزة؟
function PromptTeleportService.owns(player, id)
	local entry = entriesById[id]
	return entry ~= nil and ownsEntry(player, entry)
end

return PromptTeleportService

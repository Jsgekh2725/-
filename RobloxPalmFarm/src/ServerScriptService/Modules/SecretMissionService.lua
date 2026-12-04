--[[
	SecretMissionService  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > SecretMissionService

	المهمة السرية (كل القرارات في السيرفر):
		1) اللاعب يضغط ProximityPrompt "MhmtZr11" داخل MhmtPart:
			• لم يبدأ المهمة   → يطلب السيرفر فتح واجهة SecrQw (OpenGui: "Mission").
			• المهمة نشطة      → إذا كان يملك "العود الضايع": يُحذف العود من كل أماكن أدواته،
			                       تُعطى بذرة "نخلة العود" مرة واحدة، وتنتهي المهمة.
			                       وإلا تظهر رسالة: يحتاج إحضار العود (ويُعاد إظهار عوده إذا اختفى).
			• المهمة مكتملة    → رسالة أنه أكملها مسبقاً (المكافأة مرة واحدة فقط).
		2) زر SecrZr1 يرسل RemoteEvent "StartMission" بدون أي بيانات:
			• التحقق: تحميل البيانات، القرب من MhmtPart، المهمة غير نشطة وغير مكتملة،
			  وجود الأدوات في ServerStorage، ثم خصم 150,000 فلوس في خطوة واحدة.
			• نجاح → تبدأ المهمة، يظهر عود خاص باللاعب فوق MhmtAly، ويُرسل
			  OpenGui: "MissionStarted" لإغلاق الواجهة وإظهار إشعار البدء.
			• رصيد غير كافٍ → رسالة واضحة، لا خصم ولا بدء.
		3) العود في العالم نسخة خاصة بكل لاعب (Model وليس Tool، فلا يُلتقط باللمس):
			• زر "التقاط" يملكه صاحب العود فقط (OwnerUserId)، والسيرفر يرفض أي لاعب آخر.
			• عند الالتقاط يحصل على Tool "العود الضايع" في Backpack.
			• العود محفوظ ضمن أدوات اللاعب (InventoryService)، فلا يفقده عند الموت أو الخروج.

	البيانات المحفوظة (قسم "mission" داخل ملف بيانات اللاعب):
		{ status = "none" | "active" | "completed", paid, startedAt,
		  oudPickedUp, completedAt, rewardGiven }
	إذا خرج قبل التقاط العود، يظهر عوده من جديد عند عودته والمهمة ما زالت نشطة.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local RateLimiter = require(script.Parent.RateLimiter)
local PalmTypes = require(script.Parent.PalmTypes)
local MissionConfig = require(script.Parent.MissionConfig)
local DataService = require(script.Parent.DataService)
local MoneyService = require(script.Parent.MoneyService)
local InventoryService = require(script.Parent.InventoryService)
local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local NumberFormat = require(SharedModules:WaitForChild("NumberFormat"))

local SecretMissionService = {}

local STATUS = { None = "none", Active = "active", Completed = "completed" }

local limiter = RateLimiter.new(MissionConfig.Cooldown)
local pickupLimiter = RateLimiter.new(0.5)

local states = {}   -- [userId] = حالة المهمة
local pickups = {}  -- [userId] = Model العود في العالم
local runtimeFolder

------------------------------------------------------------------
-- الحالة والحفظ
------------------------------------------------------------------
local function defaultState()
	return {
		status      = STATUS.None,
		paid        = false,
		startedAt   = nil,
		oudPickedUp = false,
		completedAt = nil,
		rewardGiven = false,
	}
end

local function sanitize(saved)
	local state = defaultState()
	if type(saved) ~= "table" then
		return state
	end
	if saved.status == STATUS.Active or saved.status == STATUS.Completed then
		state.status = saved.status
	end
	state.paid        = saved.paid == true
	state.startedAt   = tonumber(saved.startedAt)
	state.oudPickedUp = saved.oudPickedUp == true
	state.completedAt = tonumber(saved.completedAt)
	state.rewardGiven = saved.rewardGiven == true
	-- مكافأة مستلمة = مهمة مكتملة دائماً (منع تكرار المكافأة)
	if state.rewardGiven then
		state.status = STATUS.Completed
	end
	return state
end

local function publish(player)
	local state = states[player.UserId]
	if state and player.Parent then
		player:SetAttribute("SecretMission", state.status)
	end
end

------------------------------------------------------------------
-- أدوات مساعدة
------------------------------------------------------------------
local partCache = {} -- [name] = Instance (بحث عميق مرة واحدة ثم من الذاكرة)

local function findPart(name, className)
	local cached = partCache[name]
	if cached and cached.Parent and cached:IsDescendantOf(Workspace) then
		return cached
	end
	local found = Util.findWorkspaceDescendant(name, className)
	partCache[name] = found
	return found
end

local function isNearMission(player)
	local _, _, root = Util.getCharacterParts(player)
	if not root then
		return false
	end
	local position = Util.getInstancePosition(findPart(MissionConfig.PromptPartName))
	if not position then
		return false
	end
	return (position - root.Position).Magnitude <= MissionConfig.MaxDistance
end

local function getRewardDef()
	return PalmTypes.get(MissionConfig.RewardPalmType)
end

local function templatesReady()
	local oud = ServerStorage:FindFirstChild(MissionConfig.OudToolName)
	local rewardDef = getRewardDef()
	return oud ~= nil and oud:IsA("Tool")
		and rewardDef ~= nil
		and InventoryService.hasTemplate(rewardDef.seedTool)
end

local function getRuntimeFolder()
	if runtimeFolder and runtimeFolder.Parent then
		return runtimeFolder
	end
	runtimeFolder = Workspace:FindFirstChild(MissionConfig.RuntimeFolderName)
	if not runtimeFolder then
		runtimeFolder = Instance.new("Folder")
		runtimeFolder.Name = MissionConfig.RuntimeFolderName
		runtimeFolder.Parent = Workspace
	end
	return runtimeFolder
end

------------------------------------------------------------------
-- العود في العالم (نسخة خاصة بكل لاعب)
------------------------------------------------------------------
local function removePickup(userId)
	local model = pickups[userId]
	pickups[userId] = nil
	if model and model.Parent then
		model:Destroy()
	end
end

-- مكان مختلف لكل نسخة حتى لا تتداخل عوود اللاعبين: 0، +1، -1، +2، -2 ...
local function getFreeSlot()
	local used = {}
	for _, model in pairs(pickups) do
		local slot = model:GetAttribute("Slot")
		if slot then used[slot] = true end
	end
	local slot = 0
	while used[slot] do
		slot += 1
	end
	return slot
end

local function slotOffset(slot)
	if slot == 0 then return 0 end
	local step = math.ceil(slot / 2)
	return (slot % 2 == 1) and step or -step
end

local onPickupTriggered

local function spawnPickup(player)
	local userId = player.UserId
	if pickups[userId] and pickups[userId].Parent then
		return pickups[userId]
	end

	local template = ServerStorage:FindFirstChild(MissionConfig.OudToolName)
	local spawnPart = findPart(MissionConfig.SpawnPartName, "BasePart")
	if not template or not template:IsA("Tool") then
		warn(("[SecretMissionService] الأداة %s غير موجودة في ServerStorage"):format(MissionConfig.OudToolName))
		return nil
	end
	if not spawnPart or not spawnPart:IsA("BasePart") then
		warn(("[SecretMissionService] البارت %s غير موجود في Workspace"):format(MissionConfig.SpawnPartName))
		return nil
	end

	-- نحوّل نسخة الأداة إلى Model ثابت (لا يُلتقط باللمس ولا تعمل سكربتاته)
	local toolCopy = template:Clone()
	local model = Instance.new("Model")
	model.Name = "LostOud_" .. userId
	for _, child in ipairs(toolCopy:GetChildren()) do
		child.Parent = model
	end
	toolCopy:Destroy()

	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BaseScript") or descendant:IsA("ModuleScript") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = true
			descendant.AssemblyLinearVelocity = Vector3.zero
		elseif descendant:IsA("JointInstance") or descendant:IsA("WeldConstraint") then
			-- الأجزاء مثبتة كلها، فلا حاجة للحام (ويمنع تحرك الأجزاء عند التثبيت)
			descendant:Destroy()
		end
	end

	local parts = Util.getVisibleParts(model, false)
	if #parts == 0 then
		warn("[SecretMissionService] أداة العود لا تحتوي أي بارت")
		model:Destroy()
		return nil
	end
	model.PrimaryPart = model:FindFirstChild("Handle") or parts[1]

	-- فوق سطح MhmtAly، داخل حدوده، وكل لاعب في مكان مختلف قليلاً
	local slot = getFreeSlot()
	local half = spawnPart.Size * 0.5
	local maxOffset = math.max(0, half.X - 1)
	local offsetX = math.clamp(slotOffset(slot) * MissionConfig.PickupSpread, -maxOffset, maxOffset)
	local approx = spawnPart.CFrame:PointToWorldSpace(Vector3.new(offsetX, 0, 0))
	local surfacePoint = Util.getTopSurfacePoint(spawnPart, approx)
	Util.placeModelOnSurface(model, surfacePoint + Vector3.new(0, MissionConfig.PickupHeightOffset, 0), parts, "center")

	model:SetAttribute("OwnerUserId", userId)
	model:SetAttribute("Slot", slot)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PickupOudPrompt"
	prompt.ActionText = "التقاط"
	prompt.ObjectText = MissionConfig.OudToolName
	prompt.HoldDuration = 0
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = MissionConfig.PickupDistance
	-- PalmInteractionClient يخفي هذا الزر عن كل اللاعبين ما عدا صاحبه
	prompt:SetAttribute("OwnerUserId", userId)
	prompt.Parent = model.PrimaryPart

	prompt.Triggered:Connect(function(triggeringPlayer)
		onPickupTriggered(triggeringPlayer, userId, model)
	end)

	model.Parent = getRuntimeFolder()
	pickups[userId] = model
	return model
end

onPickupTriggered = function(player, ownerUserId, model)
	-- لا يمكن لأي لاعب أخذ عود لاعب آخر
	if player.UserId ~= ownerUserId then
		return
	end
	if pickups[ownerUserId] ~= model or not model.Parent then
		return
	end
	if not pickupLimiter:tryUse(player) then
		return
	end
	if not DataService.isReady(player) then
		return
	end

	local state = states[player.UserId]
	if not state or state.status ~= STATUS.Active then
		removePickup(player.UserId)
		return
	end

	-- يملك عوداً بالفعل: لا نعطيه نسخة ثانية
	if InventoryService.countOwned(player, MissionConfig.OudToolName) > 0 then
		removePickup(player.UserId)
		state.oudPickedUp = true
		return
	end

	-- المسافة (حماية إضافية فوق مسافة الزر)
	local _, _, root = Util.getCharacterParts(player)
	if not root or not model.PrimaryPart
		or (model.PrimaryPart.Position - root.Position).Magnitude > MissionConfig.PickupDistance + 6 then
		return
	end

	removePickup(player.UserId)
	if not InventoryService.giveTool(player, MissionConfig.OudToolName, 1) then
		-- فشل الإعطاء: نعيد العود للعالم حتى لا تتوقف المهمة
		spawnPickup(player)
		Remotes.notify(player, "تعذّر التقاط العود، حاول مرة أخرى")
		return
	end

	state.oudPickedUp = true
	DataService.requestSave(player)
	Remotes.notify(player, "التقطت " .. MissionConfig.OudToolName .. "! ارجع إلى المهمة لتسليمه")
end

------------------------------------------------------------------
-- إنهاء المهمة
------------------------------------------------------------------
local function completeMission(player, state)
	local rewardDef = getRewardDef()
	if not rewardDef or not InventoryService.hasTemplate(rewardDef.seedTool) then
		warn("[SecretMissionService] بذرة المكافأة غير موجودة في ServerStorage")
		return false, "المكافأة غير متاحة حالياً، حاول لاحقاً"
	end

	-- حذف العود من كل أماكن أدوات اللاعب
	local removed = InventoryService.removeAll(player, MissionConfig.OudToolName)
	if removed <= 0 then
		return false, "تحتاج إلى إحضار " .. MissionConfig.OudToolName
	end

	-- المكافأة مرة واحدة فقط
	if not state.rewardGiven then
		state.rewardGiven = true
		InventoryService.giveTool(player, rewardDef.seedTool, MissionConfig.RewardAmount)
	end

	state.status = STATUS.Completed
	state.completedAt = os.time()
	removePickup(player.UserId)
	publish(player)
	DataService.requestSave(player)

	return true, ("أكملت المهمة السرية! حصلت على بذرة %s"):format(rewardDef.seedTool)
end

------------------------------------------------------------------
-- زر المهمة MhmtZr11
------------------------------------------------------------------
local function onMissionPrompt(player)
	if not limiter:tryUse(player) then
		return
	end
	if not DataService.isReady(player) then
		Remotes.notify(player, "جاري تحميل بياناتك، انتظر لحظة")
		return
	end
	if not isNearMission(player) then
		return
	end

	local state = states[player.UserId]
	if not state then return end

	if state.status == STATUS.Completed then
		Remotes.notify(player, "أكملت المهمة السرية من قبل")
		return
	end

	if state.status == STATUS.Active then
		if InventoryService.countOwned(player, MissionConfig.OudToolName) > 0 then
			local _, message = completeMission(player, state)
			if message then
				Remotes.notify(player, message)
			end
		else
			-- إذا اختفى عوده (مثلاً خرج قبل التقاطه) يظهر من جديد
			state.oudPickedUp = false
			spawnPickup(player)
			Remotes.notify(player, "تحتاج إلى إحضار " .. MissionConfig.OudToolName)
		end
		return
	end

	-- لم يبدأ المهمة بعد: فتح واجهة المهمة
	Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.Mission)
end

------------------------------------------------------------------
-- بدء المهمة (SecrZr1)
------------------------------------------------------------------
function SecretMissionService.start(player)
	local allowed = limiter:tryUse(player)
	if not allowed then
		return false, nil
	end
	if not DataService.isReady(player) or not MoneyService.isTracking(player) then
		return false, "جاري تحميل بياناتك، انتظر لحظة"
	end

	local state = states[player.UserId]
	if not state then
		return false, "جاري تحميل بياناتك، انتظر لحظة"
	end
	if state.status == STATUS.Active then
		return false, "المهمة السرية نشطة بالفعل"
	end
	if state.status == STATUS.Completed then
		return false, "أكملت المهمة السرية من قبل"
	end

	if not isNearMission(player) then
		return false, "يجب أن تكون عند مكان المهمة"
	end
	if not templatesReady() then
		warn("[SecretMissionService] أداة العود أو بذرة نخلة العود غير موجودة في ServerStorage")
		return false, "المهمة غير متاحة حالياً"
	end

	-- الفحص والخصم في خطوة واحدة (لا يمكن الخصم مرتين)
	local spent = MoneyService.trySpend(player, MissionConfig.Cost)
	if not spent then
		return false, ("فلوسك غير كافية! تحتاج %s فلوس لبدء المهمة"):format(NumberFormat.abbreviate(MissionConfig.Cost))
	end

	state.status = STATUS.Active
	state.paid = true
	state.startedAt = os.time()
	state.oudPickedUp = false
	publish(player)

	spawnPickup(player)
	DataService.requestSave(player)

	Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.MissionStarted)
	return true, nil
end

------------------------------------------------------------------
-- أوامر الإدارة (تُستدعى من OwnerPanelService فقط بعد التحقق من الأونر)
------------------------------------------------------------------
-- نسخة من حالة المهمة للعرض
function SecretMissionService.getStatus(player)
	local state = states[player.UserId]
	if not state then
		return nil
	end
	return {
		status      = state.status,
		paid        = state.paid,
		startedAt   = state.startedAt,
		oudPickedUp = state.oudPickedUp,
		ownsOud     = InventoryService.countOwned(player, MissionConfig.OudToolName) > 0,
		completedAt = state.completedAt,
		rewardGiven = state.rewardGiven,
	}
end

-- إعادة ضبط المهمة بالكامل: يحذف العود من اللاعب ومن العالم، ويستطيع البدء من جديد
function SecretMissionService.adminReset(player)
	if not states[player.UserId] then
		return false
	end
	InventoryService.removeAll(player, MissionConfig.OudToolName)
	removePickup(player.UserId)
	states[player.UserId] = defaultState()
	publish(player)
	DataService.requestSave(player)
	return true
end

-- إكمال المهمة إدارياً. giveReward = true يعطي بذرة المكافأة إذا لم تُستلم من قبل.
function SecretMissionService.adminComplete(player, giveReward)
	local state = states[player.UserId]
	if not state then
		return false, "بيانات اللاعب غير محمّلة"
	end
	InventoryService.removeAll(player, MissionConfig.OudToolName)
	removePickup(player.UserId)
	local rewarded = false
	if giveReward and not state.rewardGiven then
		local rewardDef = getRewardDef()
		if rewardDef and InventoryService.giveTool(player, rewardDef.seedTool, MissionConfig.RewardAmount) then
			state.rewardGiven = true
			rewarded = true
		end
	end
	state.status = STATUS.Completed
	state.completedAt = os.time()
	publish(player)
	DataService.requestSave(player)
	return true, rewarded
end

-- إعطاء مكافأة المهمة (بذور نخلة العود) يدوياً بدون تغيير حالة المهمة
function SecretMissionService.adminGiveReward(player, amount)
	local rewardDef = getRewardDef()
	if not rewardDef or not InventoryService.hasTemplate(rewardDef.seedTool) then
		return false
	end
	local ok = InventoryService.giveTool(player, rewardDef.seedTool, amount)
	if ok then
		DataService.requestSave(player)
	end
	return ok
end

------------------------------------------------------------------
-- ربط زر المهمة
------------------------------------------------------------------
local function bindPrompt(prompt)
	if not prompt:IsA("ProximityPrompt") or prompt:GetAttribute("PF_MissionBound") then
		return
	end
	prompt:SetAttribute("PF_MissionBound", true)
	prompt.Triggered:Connect(function(player)
		local ok, err = pcall(onMissionPrompt, player)
		if not ok then
			warn("[SecretMissionService] خطأ: " .. tostring(err))
		end
	end)
end

local function findPrompt()
	local part = findPart(MissionConfig.PromptPartName)
	local prompt = part and part:FindFirstChild(MissionConfig.PromptName, true)
	if prompt then
		bindPrompt(prompt)
		return true
	end
	return false
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function SecretMissionService.init()
	-- قسم "mission" داخل ملف بيانات اللاعب
	DataService.registerSection("mission", {
		setup = function(player, saved)
			states[player.UserId] = sanitize(saved)
			publish(player)
		end,
		getForSave = function(player)
			local state = states[player.UserId]
			if not state then return nil end
			return {
				status      = state.status,
				paid        = state.paid,
				startedAt   = state.startedAt,
				oudPickedUp = state.oudPickedUp,
				completedAt = state.completedAt,
				rewardGiven = state.rewardGiven,
			}
		end,
		cleanup = function(player)
			removePickup(player.UserId)
			states[player.UserId] = nil
		end,
	})

	-- عند العودة: إذا كانت المهمة نشطة ولا يملك العود يظهر عوده من جديد
	DataService.onPlayerReady(function(player)
		local state = states[player.UserId]
		if not state or state.status ~= STATUS.Active then
			return
		end
		-- ننتظر إعطاء الأدوات المحفوظة للشخصية قبل الفحص
		task.wait(2)
		if not player.Parent or states[player.UserId] ~= state or state.status ~= STATUS.Active then
			return
		end
		if InventoryService.countOwned(player, MissionConfig.OudToolName) == 0 then
			state.oudPickedUp = false
			spawnPickup(player)
		end
	end)

	if not findPrompt() then
		warn(("[SecretMissionService] لم يتم العثور على %s > %s، سيتم الربط عند إضافته"):format(MissionConfig.PromptPartName, MissionConfig.PromptName))
		local connection
		connection = Workspace.DescendantAdded:Connect(function(descendant)
			if descendant.Name == MissionConfig.PromptName or descendant.Name == MissionConfig.PromptPartName then
				task.defer(function()
					if connection and findPrompt() then
						connection:Disconnect()
						connection = nil
					end
				end)
			end
		end)
	end

	-- start لا تحتوي أي انتظار، فلا يمكن لطلبين متزامنين الخصم مرتين
	Remotes.get(RemoteNames.StartMission).OnServerEvent:Connect(function(player)
		local ok, result, message = pcall(SecretMissionService.start, player)
		if not ok then
			warn("[SecretMissionService] خطأ: " .. tostring(result))
			Remotes.notify(player, "حدث خطأ أثناء بدء المهمة")
			return
		end
		if message then
			Remotes.notify(player, message)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
		pickupLimiter:clear(player)
		removePickup(player.UserId)
	end)
end

return SecretMissionService

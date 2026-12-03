# التحديث الخامس – كل السكربتات الجديدة والمعدّلة (كود كامل)

انسخ كل سكربت كاملاً واستبدل القديم بنفس الاسم والمكان. السكربتات غير المذكورة هنا لم تتغير.

---

## 1. MissionConfig (جديد)
📍 `ServerScriptService > Modules > MissionConfig` **(ModuleScript)**

```lua
--[[
	MissionConfig  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > MissionConfig

	إعدادات المهمة السرية في مكان واحد (السيرفر فقط).
	لا يعتمد على أي ModuleScript آخر (يستخدمه Config لحفظ أداة العود).
]]

local MissionConfig = {}

-- مكان المهمة في Workspace
MissionConfig.PromptPartName = "MhmtPart"   -- البارت الذي يحتوي زر المهمة
MissionConfig.PromptName     = "MhmtZr11"   -- ProximityPrompt بدء/إنهاء المهمة
MissionConfig.SpawnPartName  = "MhmtAly"    -- يظهر العود فوق سطح هذا البارت

-- السعر والمكافأة
MissionConfig.Cost           = 150000        -- فلوس
MissionConfig.RewardPalmType = "Oud"         -- نوع البذرة في PalmTypes (بذرة "نخلة العود")
MissionConfig.RewardAmount   = 1

-- أداة العود (Tool داخل ServerStorage)
MissionConfig.OudToolName = "العود الضايع"
MissionConfig.OudSaveKey  = "lostOud"        -- مفتاح الحفظ داخل inventory (لا تغيّره بعد النشر)

-- العود في العالم
MissionConfig.PickupHeightOffset = 0.05      -- رفع بسيط جداً فوق سطح MhmtAly
MissionConfig.PickupSpread       = 2.5       -- تباعد نسخ اللاعبين المختلفين حتى لا تتداخل
MissionConfig.PickupDistance     = 10        -- مسافة زر "التقاط"
MissionConfig.RuntimeFolderName  = "SecretMissionRuntime"

-- الحماية
MissionConfig.MaxDistance = 25               -- أقصى مسافة من MhmtPart لبدء/إنهاء المهمة
MissionConfig.Cooldown    = 1                -- تهدئة طلبات المهمة

return MissionConfig
```

---

## 2. SecretMissionService (جديد)
📍 `ServerScriptService > Modules > SecretMissionService` **(ModuleScript)**

```lua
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
```

---

## 3. PalmTypes (معدّل)
📍 `ServerScriptService > Modules > PalmTypes` **(ModuleScript)**

```lua
--[[
	PalmTypes  (ModuleScript)
	المكان: ServerScriptService > Modules > PalmTypes

	المصدر الوحيد لأنواع النخيل. كل نوع يحدد:
		id               معرّف ثابت يُحفظ في DataStore (لا تغيّره بعد النشر)
		displayName      الاسم الظاهر
		seedTool         اسم أداة البذرة في ServerStorage
		dateTool         اسم أداة التمر في ServerStorage
		palmModel        موديل النخلة في ServerStorage
		dateStages       موديلات مراحل التمر الثلاث بالترتيب
		growthTime       مدة نمو النخلة بالكامل (min / max بالثواني)
		dateStageTime    مدة الانتقال بين كل مرحلة تمر وأخرى (min / max)
		newDateTime      الانتظار بعد نضج حبة (أو جمعها) قبل ظهور حبة جديدة بالمرحلة الأولى
		firstDateDelay   الانتظار بعد اكتمال النخلة قبل أول حبة
		maxDates         الحد الأقصى لحبات التمر في نفس الوقت
		dateAttachParts  أسماء البارتات التي يظهر عليها التمر (nil = القائمة الافتراضية)
		sellPrice        سعر بيع حبة التمر (min / max، عدد صحيح عشوائي لكل حبة)
		seedKey/dateKey  مفاتيح الحفظ داخل inventory (لا تغيّرها بعد النشر)

	نوع "غير مكتمل": إذا لم تُحدَّد palmModel أو dateStages أو dateTool يبقى النوع
	موجوداً (بذرته تُعطى وتُحفظ)، لكن لا يمكن زراعته حتى تُكتب أسماء عناصره.

	لإضافة نوع جديد مستقبلاً: أضف جدولاً جديداً في PalmTypes.List فقط
	(ثم أضفه للمتجر من ShopConfig إن أردت بيعه). لا حاجة لتعديل أي نظام آخر.

	أوقات التحديث الخامس:
		• الأصيلة: النخلة 60-70 ث، التمر بالكامل 30 ث = 10 ث حتى تظهر الحبة (newDateTime)
		  + 10 ث من المرحلة 1 إلى 2 + 10 ث من المرحلة 2 إلى 3.
		• باقي الأنواع: أوقات النخلة ومراحل التمر = الأوقات السابقة × 0.8 (أقل بـ 20%).
	أسعار البيع = الأسعار السابقة × 1.05 مقرّبة لأقرب عدد صحيح.
]]

local PalmTypes = {}

-- النوع المستخدم للبيانات القديمة التي لا تحتوي نوعاً (قبل التحديث الرابع)
PalmTypes.DefaultTypeId = "Asil"

-- أماكن ظهور التمر الافتراضية (تُستخدم لأي نوع لا يحدد قائمته الخاصة)
PalmTypes.DefaultDateAttachParts = {
	"221", "168", "196", "170", "153", "181", "182", "210",
	"129", "158", "211", "160", "186", "189", "161", "166",
}

PalmTypes.List = {
	{
		id             = "Asil",
		displayName    = "النخلة الأصيلة",
		seedTool       = "النخلة الاصيلة",
		dateTool       = "تمر نخلة الاصيل",
		palmModel      = "Palm1",
		dateStages     = { "Palm11", "Palm12", "Palm13" },
		growthTime     = { min = 60,  max = 70 },   -- كان 90-120
		dateStageTime  = { min = 10,  max = 10 },   -- كان 20-30
		newDateTime    = { min = 10,  max = 10 },   -- كان 30-40 (حتى يكون التمر بالكامل 30 ث)
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 11,  max = 16 },   -- كان 10-15 (+5%)
		seedKey        = "saplings", -- نفس مفتاح النسخ السابقة (توافق مع البيانات القديمة)
		dateKey        = "dates",    -- نفس مفتاح النسخ السابقة
	},
	{
		id             = "Nafud",
		displayName    = "نخلة النفود",
		seedTool       = "نخلة النفود",
		dateTool       = "تمر نخلة النفود",
		palmModel      = "Palm2",
		dateStages     = { "Palm21", "Palm22", "Palm23" },
		growthTime     = { min = 128, max = 144 },  -- كان 160-180 (-20%)
		dateStageTime  = { min = 36,  max = 40 },   -- كان 45-50 (-20%)
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 32,  max = 53 },   -- كان 30-50 (+5%)
		seedKey        = "seed_Nafud",
		dateKey        = "dates_Nafud",
	},
	{
		id             = "Shamikha",
		displayName    = "النخلة الشامخة",
		seedTool       = "النخلة الشامخة",
		dateTool       = "تمر النخلة الشامخة",
		palmModel      = "Palm3",
		dateStages     = { "Palm31", "Palm32", "Palm33" },
		growthTime     = { min = 200, max = 240 },  -- كان 250-300 (-20%)
		dateStageTime  = { min = 48,  max = 56 },   -- كان 60-70 (-20%)
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 158, max = 210 },  -- كان 150-200 (+5%)
		seedKey        = "seed_Shamikha",
		dateKey        = "dates_Shamikha",
	},
	{
		id             = "Wadiah",
		displayName    = "نخلة الوديعة",
		seedTool       = "نخلة الوديعة",
		dateTool       = "تمر نخلة الوديعة",
		palmModel      = "Palm4",
		dateStages     = { "Palm41", "Palm42", "Palm43" },
		growthTime     = { min = 520, max = 640 },  -- كان 650-800 (-20%)
		dateStageTime  = { min = 64,  max = 80 },   -- كان 80-100 (-20%)
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 735, max = 1313 }, -- كان 700-1250 (+5%)
		seedKey        = "seed_Wadiah",
		dateKey        = "dates_Wadiah",
	},
	{
		id             = "Tibr",
		displayName    = "نخلة التبر",
		seedTool       = "نخلة التبر",
		dateTool       = "تمر نخلة التبر",
		palmModel      = "Palm5",
		dateStages     = { "Palm51", "Palm52", "Palm53" },
		growthTime     = { min = 1200, max = 1600 }, -- كان 1500-2000 (-20%)
		dateStageTime  = { min = 96,  max = 104 },   -- كان 120-130 (-20%)
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 3675, max = 7875 }, -- كان 3500-7500 (+5%)
		seedKey        = "seed_Tibr",
		dateKey        = "dates_Tibr",
	},
	{
		-- النوع السادس: مكافأة المهمة السرية.
		-- أسماء الموديل ومراحل التمر وأداة التمر غير محددة في المشروع بعد، لذلك
		-- تُركت فارغة (nil): البذرة تُعطى وتُحفظ، والزراعة تُرفض برسالة واضحة.
		-- عند تجهيز العناصر في ServerStorage اكتب أسماءها هنا (وأوقاتها وسعرها):
		--   palmModel = "...", dateStages = { "...", "...", "..." }, dateTool = "...",
		--   growthTime = { min = ..., max = ... }, dateStageTime = { min = ..., max = ... },
		--   sellPrice = { min = ..., max = ... }
		id             = "Oud",
		displayName    = "نخلة العود",
		seedTool       = "نخلة العود",
		dateTool       = nil,
		palmModel      = nil,
		dateStages     = nil,
		growthTime     = nil,
		dateStageTime  = nil,
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = nil,
		seedKey        = "seed_Oud",
		dateKey        = "dates_Oud",
	},
}

------------------------------------------------------------------
-- الفهارس (تُبنى مرة واحدة)
------------------------------------------------------------------
local byId, bySeedTool, byDateTool = {}, {}, {}

local function isRange(range)
	return type(range) == "table" and type(range.min) == "number" and type(range.max) == "number"
end

-- هل النوع مكتمل ويمكن زراعته؟
function PalmTypes.isPlantable(def)
	return def ~= nil
		and type(def.palmModel) == "string"
		and type(def.dateStages) == "table" and #def.dateStages >= 1
		and type(def.dateTool) == "string"
		and isRange(def.growthTime)
		and isRange(def.dateStageTime)
		and isRange(def.newDateTime)
		and isRange(def.sellPrice)
end

for order, def in ipairs(PalmTypes.List) do
	def.order = order
	assert(not byId[def.id], "[PalmTypes] معرّف مكرر: " .. tostring(def.id))
	assert(type(def.seedTool) == "string", "[PalmTypes] لا توجد بذرة للنوع " .. tostring(def.id))
	byId[def.id] = def
	bySeedTool[def.seedTool] = def
	if PalmTypes.isPlantable(def) then
		byDateTool[def.dateTool] = def
	end
end

------------------------------------------------------------------
-- واجهة الاستخدام
------------------------------------------------------------------
function PalmTypes.get(typeId)
	return byId[typeId]
end

function PalmTypes.getDefault()
	return byId[PalmTypes.DefaultTypeId] or PalmTypes.List[1]
end

-- النوع من معرّف محفوظ (أي قيمة غير معروفة أو نوع غير مكتمل تعود للنوع الافتراضي)
function PalmTypes.resolve(typeId)
	local def = type(typeId) == "string" and byId[typeId] or nil
	if def and PalmTypes.isPlantable(def) then
		return def
	end
	return PalmTypes.getDefault()
end

function PalmTypes.getBySeedTool(toolName)
	return bySeedTool[toolName]
end

function PalmTypes.getByDateTool(toolName)
	return byDateTool[toolName]
end

-- الأنواع المكتملة فقط (للأنظمة التي تحتاج الموديلات والأوقات)
function PalmTypes.getPlantable()
	local list = {}
	for _, def in ipairs(PalmTypes.List) do
		if PalmTypes.isPlantable(def) then
			table.insert(list, def)
		end
	end
	return list
end

function PalmTypes.getAttachParts(def)
	return def.dateAttachParts or PalmTypes.DefaultDateAttachParts
end

function PalmTypes.getFinalStage(def)
	return #def.dateStages
end

function PalmTypes.randomIn(range)
	return range.min + math.random() * (range.max - range.min)
end

return PalmTypes
```

---

## 4. Config (معدّل)
📍 `ServerScriptService > Modules > Config` **(ModuleScript)**

```lua
--[[
	Config  (ModuleScript)
	المكان: ServerScriptService > Modules > Config

	كل أرقام وأسماء النظام في مكان واحد.
	أي نظام جديد مستقبلاً يضيف قسمه الخاص هنا بدل تكرار الأرقام داخل السكربتات.

	أنواع النخيل (الموديلات، البذور، أدوات التمر، أوقات النمو، أسعار البيع)
	موجودة في ModuleScript مستقل: PalmTypes
	إعدادات المتجر (الأسعار، المخزون، نسب الظهور) موجودة في: ShopConfig
	إعدادات المهمة السرية (السعر، الأماكن، الأداة، المكافأة) موجودة في: MissionConfig
]]

local PalmTypes = require(script.Parent.PalmTypes)
local MissionConfig = require(script.Parent.MissionConfig)

local Config = {}

------------------------------------------------------------------
-- المزارع
------------------------------------------------------------------
Config.FarmCount       = 6          -- عدد المزارع في الماب
Config.SpawnPartPrefix = "SpaPart"  -- SpaPart1 .. SpaPart6
Config.BasePartPrefix  = "GatPart"  -- GatPart1 .. GatPart6

Config.ShopPartName = "ShopPart"
Config.SellPartName = "SellPart"

------------------------------------------------------------------
-- أسماء النوع الأول (للتوافق مع الأنظمة القديمة؛ القيم الحقيقية في PalmTypes)
------------------------------------------------------------------
local defaultType = PalmTypes.getDefault()

Config.PalmModelName       = defaultType.palmModel
Config.DateStageModels     = defaultType.dateStages
Config.SaplingToolName     = defaultType.seedTool   -- "النخلة الاصيلة" (بذرة الهدية المجانية)
Config.DateToolName        = defaultType.dateTool   -- "تمر نخلة الاصيل"
Config.DateAttachPartNames = PalmTypes.DefaultDateAttachParts

Config.ShovelToolName = "المجرفة"

-- أسماء بديلة لقوالب الأدوات داخل ServerStorage:
-- إذا لم توجد أداة بالاسم الجديد يُستخدم الاسم القديم كقالب، وتُعطى للاعب بالاسم الجديد.
Config.ToolTemplateAliases = {
	["تمر نخلة الاصيل"] = { "التمر" },
}

------------------------------------------------------------------
-- أداة الزراعة
------------------------------------------------------------------
-- البذرة المجانية تُعطى مرة واحدة فقط في حياة اللاعب (انظر Config.Data.StarterGiftSaplings)
-- ولا يوجد أي إعطاء تلقائي آخر للبذور.

------------------------------------------------------------------
-- المجرفة (حذف النخيل)
------------------------------------------------------------------
Config.Shovel = {
	GiveOnSpawn = true, -- إعطاء المجرفة لكل لاعب عند الظهور إذا لم تكن معه (أداة دائمة)
	MaxDistance = 40,   -- أقصى مسافة أفقية بين اللاعب وقاعدة النخلة
	Cooldown    = 0.3,  -- منع سبام طلبات الحذف
}

------------------------------------------------------------------
-- الانتقال
------------------------------------------------------------------
Config.Teleport = {
	Cooldown              = 0.5,  -- كولداون أزرار الانتقال (ثانية)
	NetworkTolerance      = 0.1,  -- هامش لتأخر الشبكة حتى لا يُرفض ضغط صحيح بعد 0.5 ثانية
	ExtraHeight           = 3,    -- ارتفاع إضافي فوق سطح البارت
	SpawnAtFarmOnJoin     = true, -- نقل اللاعب لسبون مزرعته عند دخوله
	SpawnAtFarmOnRespawn  = false,-- نقله لمزرعته أيضاً بعد كل موت (اختياري)
	CharacterLoadTimeout  = 10,   -- أقصى انتظار لتحميل الشخصية
	FarmWaitTimeout       = 15,   -- أقصى انتظار لتحديد المزرعة
}

------------------------------------------------------------------
-- الزراعة
------------------------------------------------------------------
Config.Planting = {
	Cooldown        = 1.5,  -- منع سبام الزراعة
	MaxDistance     = 60,   -- أقصى مسافة بين اللاعب ومكان الضغط
	BoundsTolerance = 1.5,  -- تسامح بسيط على حدود GatPart
	MinSpacing      = 6,    -- أقل مسافة بين نخلتين في نفس المزرعة
	MaxPalmsPerFarm = 20,   -- حد أعلى لعدد النخلات في المزرعة الواحدة
}

------------------------------------------------------------------
-- تأثير التربة (دائرة واحدة فقط لكل زراعة)
------------------------------------------------------------------
Config.Soil = {
	Color                = Color3.fromRGB(58, 36, 18), -- بني غامق
	Diameter             = 3.2,   -- قطر الدائرة الترابية
	Irregularity         = 0.15,  -- مقدار عدم انتظام الشكل (0 = دائرة كاملة)
	Thickness            = 0.05,  -- سُمك الدائرة
	HeightOffset         = 0.03,  -- رفع بسيط جداً فوق السطح لمنع التداخل البصري
	HoldTime             = 3,     -- تبقى بلونها الكامل 3 ثوانٍ
	FadeTime             = 2,     -- ثم تختفي تدريجياً
	GrowthDelayAfterFade = 5,     -- ثم 5 ثوانٍ إضافية قبل بدء النمو
}

------------------------------------------------------------------
-- نمو النخلة (المدة لكل نوع في PalmTypes.growthTime)
------------------------------------------------------------------
Config.Growth = {
	MinTotalTime        = defaultType.growthTime.min, -- للتوافق فقط
	MaxTotalTime        = defaultType.growthTime.max, -- للتوافق فقط
	HideUnnumberedParts = true, -- إخفاء البارتات غير المرقمة حتى اكتمال النمو
}

------------------------------------------------------------------
-- التمر (أوقات المراحل لكل نوع في PalmTypes)
------------------------------------------------------------------
Config.Dates = {
	MaxPerPalm       = 5,   -- الحد الأقصى العام (كل نوع يحدد maxDates ولا يتجاوز هذا)
	HarvestDistance  = 18,  -- مسافة التفاعل مع التمر
	CollectCooldown  = 0.5, -- منع سبام الجمع

	-- طيران التمر نحو اللاعب عند الجمع (يلاحق الشخصية حتى يلمسها فعلياً)
	FlyStartSpeed    = 10,  -- السرعة عند الانطلاق (ستود/ثانية)
	FlyAcceleration  = 35,  -- التسارع (ستود/ثانية²)
	FlyMaxSpeed      = 60,  -- أقصى سرعة
	FlyArcHeight     = 3,   -- ارتفاع القوس في منتصف المسار (يتلاشى عند الوصول)
	FlyTouchDistance = 1.2, -- المسافة بين التمر وجسم الشخصية التي تُعتبر لمساً
	FlyAbsorbTime    = 0.2, -- بعد اللمس يبقى التمر ملتصقاً بالشخصية لحظة ثم يختفي
	FlyMaxTime       = 15,  -- حد أمان: إذا لم يصل خلال هذه المدة يُسلَّم بأمان
}

------------------------------------------------------------------
-- الفلوس
------------------------------------------------------------------
Config.Money = {
	StartingMoney = 0,     -- رصيد اللاعب الجديد
	MaxMoney      = 1e15,  -- أقصى رصيد (حماية من الأرقام الخاطئة)
	AttributeName = "Money", -- خاصية على اللاعب يقرأها العميل للعرض فقط
}

------------------------------------------------------------------
-- البيع
------------------------------------------------------------------
Config.Sell = {
	PromptName   = "SellGui2", -- ProximityPrompt يفتح واجهة البيع
	MaxDistance  = 30,         -- أقصى مسافة بين اللاعب ومكان البيع لتنفيذ البيع
	Cooldown     = 0.5,        -- منع سبام البيع
	MaxPerSale   = 2000,       -- حد أمان لعدد الأدوات في عملية بيع واحدة
}

------------------------------------------------------------------
-- الحفظ (DataStore)
------------------------------------------------------------------
Config.Data = {
	StoreName          = "PalmFarmData_v1", -- اسم الـ DataStore (لا تغيّره حتى لا تضيع البيانات)
	KeyPrefix          = "Player_",         -- المفتاح = Player_<UserId>
	SchemaVersion      = 2,                 -- 2 = أوقات النمو بتوقيت Unix (يستمر النمو أثناء الغياب)
	AutoSaveInterval   = 60,                -- حفظ دوري كل 60 ثانية
	MaxRetries         = 5,                 -- عدد محاولات القراءة/الحفظ عند الفشل
	RetryDelay         = 2,                 -- ثانية (تتضاعف مع كل محاولة)
	SessionLockTimeout = 180,               -- بعدها يُعتبر قفل سيرفر آخر منتهياً
	LockWaitAttempts   = 6,                 -- مرات انتظار تحرير القفل قبل أخذه
	LockWaitDelay      = 5,                 -- ثانية بين كل انتظار
	StarterGiftSaplings = 1,                -- هدية البداية: مرة واحدة فقط لكل UserId
	SaveDebounce       = 3,                 -- حفظ سريع بعد التغييرات المهمة (حذف/شراء/بيع)
	ShutdownTimeout    = 25,                -- أقصى انتظار للحفظ عند إغلاق السيرفر

	-- الأدوات التي تُحفظ: تُبنى تلقائياً من PalmTypes (بذرة + تمر لكل نوع)
	-- + أدوات المهام (العود الضايع) حتى لا يفقدها اللاعب عند الموت أو الخروج
	SavedTools = {},
}

for _, def in ipairs(PalmTypes.List) do
	table.insert(Config.Data.SavedTools, { key = def.seedKey, tool = def.seedTool, kind = "Seed", palmType = def.id })
	-- النوع غير المكتمل ليس له أداة تمر بعد
	if type(def.dateTool) == "string" then
		table.insert(Config.Data.SavedTools, { key = def.dateKey, tool = def.dateTool, kind = "Date", palmType = def.id })
	end
end

-- أداة المهمة السرية (المفتاح ثابت، لا تغيّره بعد النشر)
table.insert(Config.Data.SavedTools, { key = MissionConfig.OudSaveKey, tool = MissionConfig.OudToolName, kind = "Quest" })

------------------------------------------------------------------
-- أسماء مجلدات التشغيل داخل Workspace (ينشئها السيرفر تلقائياً)
------------------------------------------------------------------
Config.RuntimeFolderName = "PalmFarmRuntime"

return Config
```

---

## 5. Util (معدّل)
📍 `ServerScriptService > Modules > Util` **(ModuleScript)**

```lua
--[[
	Util  (ModuleScript)
	المكان: ServerScriptService > Modules > Util

	دوال مساعدة عامة يستخدمها بقية الأنظمة.
	لا تحتوي أي منطق خاص بنظام معيّن حتى تبقى قابلة لإعادة الاستخدام.
]]

local Workspace = game:GetService("Workspace")

local Util = {}

------------------------------------------------------------------
-- البحث عن بارت في الماب بالاسم (بحث عميق لضمان العمل لو كان داخل مجلد)
------------------------------------------------------------------
function Util.findWorkspacePart(name)
	local found = Workspace:FindFirstChild(name, true)
	if found and found:IsA("BasePart") then
		return found
	end
	return nil
end

------------------------------------------------------------------
-- البحث عن عنصر بالاسم والنوع في أي مكان داخل الماب
------------------------------------------------------------------
function Util.findWorkspaceDescendant(name, className)
	for _, descendant in ipairs(Workspace:GetDescendants()) do
		if descendant.Name == name and (not className or descendant:IsA(className)) then
			return descendant
		end
	end
	return nil
end

-- موقع عنصر في العالم (BasePart أو Attachment أو Model)
function Util.getInstancePosition(instance)
	if not instance then return nil end
	if instance:IsA("BasePart") then
		return instance.Position
	elseif instance:IsA("Attachment") then
		return instance.WorldPosition
	elseif instance:IsA("Model") then
		return instance:GetPivot().Position
	end
	return nil
end

------------------------------------------------------------------
-- الوقت الحقيقي بتوقيت Unix (ثوانٍ بكسور). نفس القيمة في كل السيرفرات،
-- لذلك تُستخدم لكل أوقات النمو حتى يستمر النمو أثناء غياب اللاعب.
------------------------------------------------------------------
function Util.now()
	return DateTime.now().UnixTimestampMillis / 1000
end

-- تحويل وقت Unix (من Util.now) إلى ساعة Workspace:GetServerTimeNow() التي يقرؤها العميل،
-- حتى يحسب العميل الوقت المتبقي بدقة من بيانات السيرفر وليس من ساعة جهازه.
function Util.toClientTime(unixTime)
	return unixTime + (Workspace:GetServerTimeNow() - Util.now())
end

------------------------------------------------------------------
-- شخصية اللاعب (تدعم R6 و R15)
------------------------------------------------------------------
function Util.getCharacterParts(player)
	local character = player and player.Character
	if not character or not character.Parent then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return nil
	end
	if humanoid.Health <= 0 then
		return nil
	end
	return character, humanoid, root
end

------------------------------------------------------------------
-- نقطة فوق سطح البارت مناسبة لوقوف اللاعب (ليست داخله)
-- تعمل مع R6 و R15 لأنها تحسب المسافة الحقيقية بين القدمين و HumanoidRootPart
------------------------------------------------------------------
function Util.getFeetOffset(character, humanoid, root)
	local ok, result = pcall(function()
		local boundsCFrame, boundsSize = character:GetBoundingBox()
		local bottomY = boundsCFrame.Position.Y - boundsSize.Y * 0.5
		return root.Position.Y - bottomY
	end)
	if ok and type(result) == "number" and result > 0 and result < 20 then
		return result
	end
	-- بديل آمن إذا تعذّر الحساب
	return (root.Size.Y * 0.5) + (humanoid.HipHeight or 2)
end

function Util.getStandCFrame(part, character, humanoid, root, extraHeight)
	local topPosition = (part.CFrame * CFrame.new(0, part.Size.Y * 0.5, 0)).Position
	local offset = Util.getFeetOffset(character, humanoid, root) + (extraHeight or 0)
	return CFrame.new(topPosition + Vector3.new(0, offset, 0))
end

------------------------------------------------------------------
-- هل النقطة داخل مساحة البارت أفقياً (مع تسامح بسيط)؟
------------------------------------------------------------------
function Util.isPointInsidePart(part, position, tolerance)
	tolerance = tolerance or 0
	local local_ = part.CFrame:PointToObjectSpace(position)
	local half = part.Size * 0.5
	if math.abs(local_.X) > half.X + tolerance then return false end
	if math.abs(local_.Z) > half.Z + tolerance then return false end
	-- السماح بمجال رأسي معقول (الضغط يكون على السطح)
	if math.abs(local_.Y) > half.Y + 10 then return false end
	return true
end

------------------------------------------------------------------
-- هل الكائن هو البارت نفسه أو أحد أبنائه؟
------------------------------------------------------------------
function Util.isPartOrDescendantOf(instance, ancestor)
	if not instance or not ancestor then return false end
	return instance == ancestor or instance:IsDescendantOf(ancestor)
end

------------------------------------------------------------------
-- البارتات المرقمة داخل موديل، مرتبة تصاعدياً حسب الرقم
------------------------------------------------------------------
function Util.getNumberedParts(model)
	local numbered, unnumbered = {}, {}
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			local number = tonumber(descendant.Name)
			if number then
				table.insert(numbered, { part = descendant, index = number })
			else
				table.insert(unnumbered, descendant)
			end
		end
	end
	table.sort(numbered, function(a, b)
		if a.index == b.index then
			return a.part:GetFullName() < b.part:GetFullName()
		end
		return a.index < b.index
	end)

	local sorted = {}
	for _, entry in ipairs(numbered) do
		table.insert(sorted, entry.part)
	end
	return sorted, unnumbered
end

------------------------------------------------------------------
-- إظهار / إخفاء بارت بشكل فوري (بدون تدريج) مع حفظ قيمه الأصلية
------------------------------------------------------------------
function Util.setPartVisible(part, visible)
	if visible then
		local transparency = part:GetAttribute("PF_Transparency")
		local canCollide = part:GetAttribute("PF_CanCollide")
		part.Transparency = transparency or 0
		if canCollide == nil then
			part.CanCollide = true
		else
			part.CanCollide = canCollide
		end
		part.CastShadow = true
	else
		if part:GetAttribute("PF_Transparency") == nil then
			part:SetAttribute("PF_Transparency", part.Transparency)
			part:SetAttribute("PF_CanCollide", part.CanCollide)
		end
		part.Transparency = 1
		part.CanCollide = false
		part.CastShadow = false
	end
end

------------------------------------------------------------------
-- تثبيت كل بارتات الموديل ومنع سقوطه أو تحركه
------------------------------------------------------------------
function Util.anchorModel(model)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.AssemblyLinearVelocity = Vector3.zero
			descendant.AssemblyAngularVelocity = Vector3.zero
		end
	end
	if model:IsA("Model") and not model.PrimaryPart then
		local first = model:FindFirstChildWhichIsA("BasePart", true)
		if first then
			model.PrimaryPart = first
		end
	end
end

------------------------------------------------------------------
-- وضع الموديل بحيث يكون أسفله عند النقطة المطلوبة
------------------------------------------------------------------
function Util.placeModelBottomAt(model, position)
	local boundsCFrame, boundsSize = model:GetBoundingBox()
	local targetCenter = Vector3.new(position.X, position.Y + boundsSize.Y * 0.5, position.Z)
	local delta = targetCenter - boundsCFrame.Position
	model:PivotTo(model:GetPivot() + delta)
end

------------------------------------------------------------------
-- وضع الموديل بحيث يكون مركزه عند النقطة المطلوبة (يستخدم للتمر)
-- إزاحة فقط بدون أي تدوير، حتى تبقى كل مراحل التمر بنفس المكان والاتجاه
------------------------------------------------------------------
function Util.placeModelCenterAt(model, position)
	local boundsCFrame = model:GetBoundingBox()
	local delta = position - boundsCFrame.Position
	model:PivotTo(model:GetPivot() + delta)
end

------------------------------------------------------------------
-- حسابات دقيقة للتموضع (تُستخدم للنخلة والتمر)
------------------------------------------------------------------

-- نصف امتداد البارت على محاور العالم (صحيح حتى لو كان البارت مُدوّراً)
function Util.getPartWorldHalfExtents(part)
	local cf = part.CFrame
	local half = part.Size * 0.5
	local right, up, look = cf.RightVector, cf.UpVector, cf.LookVector
	return Vector3.new(
		math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(look.X) * half.Z,
		math.abs(right.Y) * half.X + math.abs(up.Y) * half.Y + math.abs(look.Y) * half.Z,
		math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(look.Z) * half.Z
	)
end

-- أدنى وأعلى نقطة لمجموعة بارتات في العالم
function Util.getWorldBounds(parts)
	local minV, maxV
	for _, part in ipairs(parts) do
		local center = part.Position
		local extents = Util.getPartWorldHalfExtents(part)
		local pMin, pMax = center - extents, center + extents
		if not minV then
			minV, maxV = pMin, pMax
		else
			minV = Vector3.new(math.min(minV.X, pMin.X), math.min(minV.Y, pMin.Y), math.min(minV.Z, pMin.Z))
			maxV = Vector3.new(math.max(maxV.X, pMax.X), math.max(maxV.Y, pMax.Y), math.max(maxV.Z, pMax.Z))
		end
	end
	return minV, maxV
end

-- الشفافية الأصلية للبارت (حتى لو كان مخفياً حالياً بواسطة setPartVisible)
local function getOriginalTransparency(part)
	local saved = part:GetAttribute("PF_Transparency")
	if saved ~= nil then
		return saved
	end
	return part.Transparency
end

-- البارتات المرئية فعلاً في الموديل (تتجاهل بارتات التصادم الشفافة بالكامل)
-- onlyNumbered = true: البارتات المرقمة فقط (أجزاء النخلة الحقيقية)
function Util.getVisibleParts(model, onlyNumbered)
	local result = {}
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") and getOriginalTransparency(descendant) < 1 then
			if not onlyNumbered or tonumber(descendant.Name) then
				table.insert(result, descendant)
			end
		end
	end
	if #result == 0 then
		-- بديل: كل البارتات
		for _, descendant in ipairs(model:GetDescendants()) do
			if descendant:IsA("BasePart") then
				table.insert(result, descendant)
			end
		end
	end
	return result
end

-- نقطة على السطح العلوي أو السفلي للبارت فوق/تحت نقطة معيّنة مباشرة (رأسياً)
-- تعمل بدقة حتى لو كان البارت مائلاً. بدون position تُستخدم نقطة منتصف البارت.
local function getFaceSurfacePoint(part, position, upward)
	local cf = part.CFrame
	local half = part.Size * 0.5
	local axes = {
		{ vector = cf.RightVector, half = half.X },
		{ vector = cf.UpVector,    half = half.Y },
		{ vector = cf.LookVector,  half = half.Z },
	}

	-- الوجه المطلوب = الوجه الذي يتجه عموده أكثر شيء للأعلى (أو للأسفل)
	local normal, halfSize, bestY = nil, nil, 0
	for _, axis in ipairs(axes) do
		local y = axis.vector.Y
		if math.abs(y) > bestY then
			bestY = math.abs(y)
			if upward then
				normal = (y >= 0) and axis.vector or -axis.vector
			else
				normal = (y <= 0) and axis.vector or -axis.vector
			end
			halfSize = axis.half
		end
	end

	local center = cf.Position
	local point = position or center
	if not normal or bestY < 1e-4 then
		local offsetY = upward and half.Y or -half.Y
		return Vector3.new(point.X, center.Y + offsetY, point.Z)
	end

	-- معادلة مستوى الوجه: normal · (p - center) = halfSize
	local dx = point.X - center.X
	local dz = point.Z - center.Z
	local y = center.Y + (halfSize - normal.X * dx - normal.Z * dz) / normal.Y
	return Vector3.new(point.X, y, point.Z)
end

function Util.getTopSurfacePoint(part, position)
	return getFaceSurfacePoint(part, position, true)
end

-- السطح السفلي للبارت (يُستخدم لتعليق التمر أسفل بارت الظهور)
function Util.getBottomSurfacePoint(part, position)
	return getFaceSurfacePoint(part, position, false)
end

-- وضع الموديل بحيث تلامس أدنى نقطة مرئية فيه السطح تماماً (لا ارتفاع ولا اختراق)
-- parts        : البارتات التي يُحسب منها الشكل (عادة getVisibleParts)
-- anchorMode   : "lowestPart" = يُطابق منتصف أدنى بارت مع النقطة أفقياً (جذع النخلة)
--                "center"     = يُطابق منتصف الموديل مع النقطة أفقياً (التمر)
-- إزاحة فقط بدون تدوير، فيبقى اتجاه الموديل كما هو.
function Util.placeModelOnSurface(model, surfacePoint, parts, anchorMode)
	parts = parts or Util.getVisibleParts(model, false)
	if #parts == 0 then
		return
	end

	-- 1) الإزاحة الأفقية
	local anchorX, anchorZ
	if anchorMode == "lowestPart" then
		local lowestPart, lowestY = nil, math.huge
		for _, part in ipairs(parts) do
			local bottom = part.Position.Y - Util.getPartWorldHalfExtents(part).Y
			if bottom < lowestY then
				lowestY = bottom
				lowestPart = part
			end
		end
		anchorX, anchorZ = lowestPart.Position.X, lowestPart.Position.Z
	else
		local minV, maxV = Util.getWorldBounds(parts)
		anchorX, anchorZ = (minV.X + maxV.X) * 0.5, (minV.Z + maxV.Z) * 0.5
	end

	model:PivotTo(model:GetPivot() + Vector3.new(surfacePoint.X - anchorX, 0, surfacePoint.Z - anchorZ))

	-- 2) الإزاحة الرأسية بعد الإزاحة الأفقية (أدنى نقطة = السطح)
	local minV = Util.getWorldBounds(parts)
	model:PivotTo(model:GetPivot() + Vector3.new(0, surfacePoint.Y - minV.Y, 0))
end

-- وضع الموديل معلّقاً أسفل سطح: أعلى نقطة مرئية فيه تلامس النقطة تماماً
-- (لا يخترق البارت ولا يبتعد عنه). منتصف الموديل أفقياً = النقطة.
-- إزاحة فقط بدون تدوير، فيبقى اتجاه الموديل كما هو.
function Util.placeModelBelowSurface(model, surfacePoint, parts)
	parts = parts or Util.getVisibleParts(model, false)
	if #parts == 0 then
		return
	end

	local minV, maxV = Util.getWorldBounds(parts)
	local centerX, centerZ = (minV.X + maxV.X) * 0.5, (minV.Z + maxV.Z) * 0.5
	model:PivotTo(model:GetPivot() + Vector3.new(surfacePoint.X - centerX, 0, surfacePoint.Z - centerZ))

	local _, newMax = Util.getWorldBounds(parts)
	model:PivotTo(model:GetPivot() + Vector3.new(0, surfacePoint.Y - newMax.Y, 0))
end

------------------------------------------------------------------
-- مركز الموديل في العالم
------------------------------------------------------------------
function Util.getModelCenter(model)
	local boundsCFrame = model:GetBoundingBox()
	return boundsCFrame.Position
end

return Util
```

---

## 6. DataService (معدّل)
📍 `ServerScriptService > Modules > DataService` **(ModuleScript)**

```lua
--[[
	DataService  (ModuleScript)
	المكان: ServerScriptService > Modules > DataService

	نظام الحفظ باستخدام DataStoreService:
		• يحفظ: الفلوس، النخلات (النوع + المكان + حالة النمو + أوقات Unix)،
		  التمر (المكان + المرحلة + وقت المرحلة التالية)، والأدوات (بذور كل الأنواع
		  + تمر كل الأنواع في الحقيبة واليد + التمر الطائر قيد التسليم).
		• أوقات النمو مطلقة بتوقيت Unix، فالنمو يستمر أثناء غياب اللاعب
		  (انظر PlantPersistence)، ولا يعتمد على بقاء السيرفر مفتوحاً.
		• لا يحفظ الموديلات نفسها، بل بياناتها، ثم يعيد إنشاءها عند الدخول.
		• كل القراءة والكتابة عبر UpdateAsync لتجنّب تعارض عمليات الحفظ.
		• قفل جلسة (Session Lock): يمنع سيرفرين من الكتابة على نفس البيانات
		  في نفس الوقت (مثلاً عند الانتقال السريع بين السيرفرات).
		• إعادة المحاولة عند الفشل مع تأخير متزايد، والبيانات تبقى في الذاكرة
		  حتى ينجح الحفظ، فلا تضيع بسبب فشل مؤقت.
		• حفظ عند الخروج + حفظ دوري + BindToClose عند إغلاق السيرفر.
		• لا يُسمح بالزراعة أو الجمع قبل اكتمال التحميل والاسترجاع (isReady).
		• هدية البداية (بذرة واحدة) مرة واحدة فقط لكل UserId: تُسجَّل
		  starterGiftClaimed وتُضاف البذرة إلى الأدوات المحفوظة داخل نفس عملية
		  UpdateAsync الذرية، فلا تتكرر حتى مع الدخول السريع المتكرر أو تعدد
		  السيرفرات أو إعادة تشغيلها، ولا تعتمد على وجود البذرة في الحقيبة.
		• requestSave: حفظ سريع بعد التغييرات المهمة (حذف نخلة، زراعة، شراء، بيع).

	شكل البيانات المحفوظة (قابل للتوسعة: أي حقل جديد يُضاف بجانب الموجود):
	{
		version   = 2,
		money     = 0,
		plants    = { ...انظر PlantPersistence... },
		inventory = { saplings = 0, dates = 0, seed_Nafud = 0, dates_Nafud = 0, ... },
		starterGiftClaimed = true,
		createdAt = os.time(), updatedAt = os.time(),
		sessionLock = { jobId = "...", time = os.time() } أو nil
	}
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local Runtime = require(script.Parent.Runtime)
local FarmService = require(script.Parent.FarmService)
local PlantRegistry = require(script.Parent.PlantRegistry)
local PlantPersistence = require(script.Parent.PlantPersistence)
local InventoryService = require(script.Parent.InventoryService)
local MoneyService = require(script.Parent.MoneyService)

local DataService = {}

-- أقسام بيانات إضافية تسجّلها أنظمة أخرى (مثل المهمة السرية) بدون تعديل هذا الملف:
-- DataService.registerSection("mission", { setup = f(player, saved), getForSave = f(player), cleanup = f(player) })
local sections = {}      -- { { name, handlers } }
local readyCallbacks = {} -- دوال تُستدعى عند اكتمال تحميل اللاعب

local DataConfig = Config.Data

local store             -- الـ DataStore (nil إذا لم يكن متاحاً)
local sessions = {}     -- [userId] = session
local activeSaves = 0   -- عمليات حفظ جارية الآن
local pendingFinals = 0 -- عمليات حفظ نهائي (خروج) لم تنتهِ بعد
local shuttingDown = false
local initialized = false

------------------------------------------------------------------
-- أدوات مساعدة
------------------------------------------------------------------
local function getKey(userId)
	return DataConfig.KeyPrefix .. tostring(userId)
end

local function defaultData()
	local now = os.time()
	return {
		version   = DataConfig.SchemaVersion,
		money     = Config.Money.StartingMoney,
		plants    = {},
		inventory = {},
		createdAt = now,
		updatedAt = now,
	}
end

-- تنظيف البيانات القادمة من DataStore مع الاحتفاظ بأي حقول مستقبلية
local function sanitize(raw)
	if type(raw) ~= "table" then
		return nil
	end
	local data = {}
	for key, value in pairs(raw) do
		data[key] = value
	end
	data.version   = tonumber(raw.version) or DataConfig.SchemaVersion
	data.plants    = type(raw.plants) == "table" and raw.plants or {}
	data.inventory = type(raw.inventory) == "table" and raw.inventory or {}
	data.createdAt = tonumber(raw.createdAt) or os.time()
	data.updatedAt = tonumber(raw.updatedAt) or os.time()
	if type(raw.sessionLock) ~= "table" then
		data.sessionLock = nil
	end
	return data
end

-- هدية البداية: مرة واحدة فقط. تُستدعى داخل UpdateAsync قبل الكتابة.
-- isNew = لا توجد بيانات سابقة لهذا اللاعب إطلاقاً.
-- اللاعبون القدامى (بيانات بدون العلامة) استلموا بذرة البداية في النسخة السابقة،
-- لذلك تُسجَّل لهم العلامة فقط بدون بذرة إضافية.
local function applyStarterGift(data, isNew)
	if data.starterGiftClaimed == true then
		return false
	end
	data.starterGiftClaimed = true

	if not isNew then
		return false
	end

	local saplingKey
	for _, entry in ipairs(DataConfig.SavedTools) do
		if entry.tool == Config.SaplingToolName then
			saplingKey = entry.key
			break
		end
	end
	if not saplingKey then
		warn("[DataService] أداة البذور غير موجودة في Config.Data.SavedTools، لا يمكن حفظ هدية البداية")
		return false
	end

	if type(data.inventory) ~= "table" then
		data.inventory = {}
	end
	local current = tonumber(data.inventory[saplingKey]) or 0
	data.inventory[saplingKey] = math.max(0, math.floor(current)) + DataConfig.StarterGiftSaplings
	return true
end

local function isLockedByOther(lock, now)
	if type(lock) ~= "table" then
		return false
	end
	if lock.jobId == game.JobId then
		return false
	end
	return (now - (tonumber(lock.time) or 0)) < DataConfig.SessionLockTimeout
end

-- البيانات التي ستُكتب (نسخة من بيانات الجلسة بدون القفل)
local function buildPayload(session)
	local payload = {}
	for key, value in pairs(session.data) do
		if key ~= "sessionLock" then
			payload[key] = value
		end
	end
	payload.version = DataConfig.SchemaVersion
	payload.updatedAt = os.time()
	return payload
end

local function waitForFarm(player, session, timeout)
	local started = os.clock()
	local farmIndex = FarmService.getFarmIndex(player)
	while not farmIndex and player.Parent and not session.leaving and (os.clock() - started) < timeout do
		task.wait(0.1)
		farmIndex = FarmService.getFarmIndex(player)
	end
	return farmIndex
end

------------------------------------------------------------------
-- التحميل (UpdateAsync + قفل الجلسة + إعادة المحاولة)
------------------------------------------------------------------
local function loadData(userId)
	if not store then
		return nil, false, false
	end

	local key = getKey(userId)
	local attempt = 0
	local lockWaits = 0

	while attempt < DataConfig.MaxRetries do
		attempt += 1

		local loaded, isNew, lockedByOther = nil, false, false
		local force = lockWaits >= DataConfig.LockWaitAttempts

		local ok, err = pcall(function()
			store:UpdateAsync(key, function(old)
				local now = os.time()
				local data = sanitize(old)
				isNew = (data == nil)
				data = data or defaultData()

				if not force and isLockedByOther(data.sessionLock, now) then
					lockedByOther = true
					loaded = nil
					return nil -- لا نكتب شيئاً، ننتظر تحرير القفل
				end

				lockedByOther = false
				-- الهدية والعلامة تُكتبان مع قفل الجلسة في نفس العملية الذرية
				applyStarterGift(data, isNew)
				data.sessionLock = { jobId = game.JobId, time = now }
				loaded = data
				return data
			end)
		end)

		if ok and loaded then
			return loaded, isNew, true
		end

		if not Players:GetPlayerByUserId(userId) then
			return nil, false, false -- خرج اللاعب أثناء التحميل
		end

		if ok and lockedByOther then
			-- البيانات مفتوحة في سيرفر آخر: ننتظر (لا تُحسب كمحاولة فاشلة)
			lockWaits += 1
			attempt -= 1
			warn(("[DataService] بيانات %d مفتوحة في سيرفر آخر، انتظار (%d/%d)")
				:format(userId, lockWaits, DataConfig.LockWaitAttempts))
			task.wait(DataConfig.LockWaitDelay)
		else
			warn(("[DataService] فشل تحميل بيانات %d (محاولة %d): %s")
				:format(userId, attempt, tostring(err)))
			if attempt < DataConfig.MaxRetries then
				task.wait(DataConfig.RetryDelay * attempt)
			end
		end
	end

	return nil, false, false
end

------------------------------------------------------------------
-- أخذ نسخة من الحالة الحالية للاعب داخل بيانات الجلسة (بدون انتظار)
------------------------------------------------------------------
local function capture(player, session)
	if not session or not session.loaded or not session.data then
		return
	end

	-- النخلات: إذا لم يتم الاسترجاع بعد نحتفظ بالبيانات القديمة كما هي
	if session.plantsRestored then
		session.data.plants = PlantPersistence.serializePlayer(player.UserId)
	end

	-- الأدوات: إذا لم تكن متاحة الآن نحتفظ بآخر عدد معروف
	local inventory = InventoryService.getForSave(player)
	if inventory then
		session.data.inventory = inventory
	end

	-- الفلوس
	local money = MoneyService.getForSave(player)
	if money ~= nil then
		session.data.money = money
	end

	-- الأقسام المسجّلة (المهمة السرية...)
	for _, section in ipairs(sections) do
		if section.handlers.getForSave then
			local ok, value = pcall(section.handlers.getForSave, player)
			if ok and value ~= nil then
				session.data[section.name] = value
			elseif not ok then
				warn(("[DataService] خطأ في حفظ القسم %s: %s"):format(section.name, tostring(value)))
			end
		end
	end
end

------------------------------------------------------------------
-- الكتابة في DataStore (UpdateAsync + إعادة المحاولة)
-- release = true عند الخروج: يُحرَّر قفل الجلسة
------------------------------------------------------------------
local function commit(userId, session, release)
	if not session or not session.loaded or not session.saveEnabled or not store then
		return true
	end

	-- حفظ آخر جارٍ لنفس اللاعب: نؤجل هذا الحفظ حتى ينتهي
	if session.saving then
		session.pendingSave = true
		session.pendingRelease = session.pendingRelease or release
		return false
	end

	session.saving = true
	activeSaves += 1

	local key = getKey(userId)
	local success = false

	for attempt = 1, DataConfig.MaxRetries do
		local lostLock = false
		local payload = buildPayload(session)

		local ok, err = pcall(function()
			store:UpdateAsync(key, function(old)
				local now = os.time()
				local current = sanitize(old)

				-- سيرفر آخر أخذ البيانات: لا نكتب فوق بياناته الأحدث
				if current and isLockedByOther(current.sessionLock, now) then
					lostLock = true
					return nil
				end

				if release then
					payload.sessionLock = nil
				else
					payload.sessionLock = { jobId = game.JobId, time = now }
				end
				payload.updatedAt = now
				return payload
			end)
		end)

		if ok then
			if lostLock then
				warn(("[DataService] تم إيقاف الحفظ للاعب %d لأن سيرفراً آخر يملك بياناته"):format(userId))
				session.saveEnabled = false
			else
				success = true
			end
			break
		end

		warn(("[DataService] فشل حفظ بيانات %d (محاولة %d): %s"):format(userId, attempt, tostring(err)))
		if attempt < DataConfig.MaxRetries then
			task.wait(DataConfig.RetryDelay * attempt)
		end
	end

	session.saving = false
	activeSaves -= 1

	if session.pendingSave then
		local pendingRelease = session.pendingRelease
		session.pendingSave = false
		session.pendingRelease = false
		return commit(userId, session, pendingRelease)
	end

	return success
end

------------------------------------------------------------------
-- الحفظ النهائي عند الخروج (يعيد المحاولة على دفعات حتى ينجح)
------------------------------------------------------------------
local function finalSave(userId, session)
	if session.finalStarted then
		return
	end
	session.finalStarted = true
	pendingFinals += 1

	local rounds = shuttingDown and 1 or 3
	for round = 1, rounds do
		-- إذا كان هناك حفظ دوري جارٍ ننتظر انتهاءه ثم نكتب النسخة الأخيرة
		local waitStarted = os.clock()
		while session.saving and (os.clock() - waitStarted) < 30 do
			task.wait(0.1)
		end

		local success = commit(userId, session, true)
		if success or not session.saveEnabled then
			break
		end
		if shuttingDown or round == rounds then
			warn(("[DataService] تعذّر الحفظ النهائي للاعب %d بعد كل المحاولات"):format(userId))
			break
		end
		task.wait(10)
	end

	pendingFinals -= 1
	if sessions[userId] == session then
		sessions[userId] = nil
	end
end

------------------------------------------------------------------
-- دخول اللاعب
------------------------------------------------------------------
local function onPlayerAdded(player)
	local userId = player.UserId

	-- إذا خرج ودخل بسرعة لنفس السيرفر: ننتظر انتهاء حفظه السابق أولاً
	local previous = sessions[userId]
	local waitStarted = os.clock()
	while previous and sessions[userId] == previous and (os.clock() - waitStarted) < 30 do
		task.wait(0.5)
	end
	if not player.Parent then
		return
	end

	local session = {
		loaded         = false,
		ready          = false,
		leaving        = false,
		saveEnabled    = store ~= nil,
		plantsRestored = false,
		data           = nil,
	}
	sessions[userId] = session
	player:SetAttribute("DataLoaded", false)

	local data, isNew, ok = loadData(userId)

	-- خرج اللاعب أثناء التحميل: نحرر القفل بدون تغيير بياناته
	if session.leaving or not player.Parent or sessions[userId] ~= session then
		if ok and data then
			session.data = data
			session.loaded = true
			task.spawn(finalSave, userId, session)
		elseif sessions[userId] == session then
			sessions[userId] = nil
		end
		return
	end

	if not ok then
		if RunService:IsStudio() then
			-- داخل Studio بدون تفعيل API Services: نلعب بدون حفظ حتى لا نكتب فوق شيء
			warn("[DataService] DataStore غير متاح في Studio. فعّل: Game Settings > Security > Enable Studio Access to API Services. اللعب الآن بدون حفظ.")
			data = defaultData()
			isNew = true
			applyStarterGift(data, true)
			session.saveEnabled = false
		else
			-- لا نسمح باللعب ببيانات فارغة قد تُكتب فوق بياناته الحقيقية
			sessions[userId] = nil
			player:Kick("تعذّر تحميل بياناتك، يرجى إعادة الدخول بعد قليل.")
			return
		end
	end

	session.data = data
	session.loaded = true
	session.isNew = isNew

	-- الأدوات والبذور (تُعطى مرة واحدة لكل شخصية بدون تكرار)
	-- البذرة المجانية (إن كانت أول مرة) أصبحت ضمن data.inventory بالفعل
	InventoryService.setup(player, data.inventory)

	-- الفلوس (لاعب قديم بدون رصيد محفوظ يبدأ بالرصيد الافتراضي)
	MoneyService.setup(player, data.money)

	-- الأقسام المسجّلة (كل قسم يقرأ بياناته المحفوظة أو nil للاعب جديد)
	for _, section in ipairs(sections) do
		if section.handlers.setup then
			local ok, err = pcall(section.handlers.setup, player, data[section.name])
			if not ok then
				warn(("[DataService] خطأ في تحميل القسم %s: %s"):format(section.name, tostring(err)))
			end
		end
	end

	-- النخلات والتمر: بعد تحديد المزرعة فقط
	local farmIndex = waitForFarm(player, session, Config.Teleport.FarmWaitTimeout)
	if session.leaving or not player.Parent or sessions[userId] ~= session then
		return
	end

	if farmIndex then
		local restoredOk, restoreErr = pcall(PlantPersistence.restorePlayer, player, farmIndex, data.plants)
		if restoredOk and restoreErr ~= false then
			session.plantsRestored = true
		else
			warn("[DataService] فشل استرجاع النخلات: " .. tostring(restoreErr))
		end
	else
		warn(("[DataService] لا توجد مزرعة للاعب %s، ستبقى نخلاته محفوظة كما هي"):format(player.Name))
	end

	session.ready = true
	player:SetAttribute("DataLoaded", true)

	for _, callback in ipairs(readyCallbacks) do
		task.spawn(function()
			local ok, err = pcall(callback, player)
			if not ok then
				warn("[DataService] خطأ في معالج اكتمال التحميل: " .. tostring(err))
			end
		end)
	end
end

------------------------------------------------------------------
-- خروج اللاعب: نسخة الحفظ أولاً، ثم التنظيف، ثم الكتابة
------------------------------------------------------------------
local function onPlayerRemoving(player)
	local userId = player.UserId
	local session = sessions[userId]

	if session and session.loaded and not session.finalStarted then
		capture(player, session)
	end

	-- تنظيف النخلات والأشياء المؤقتة بعد أخذ نسخة الحفظ
	PlantRegistry.clearPlayer(userId)
	Runtime.clearPlayer(player)
	InventoryService.cleanup(player)
	MoneyService.cleanup(player)
	for _, section in ipairs(sections) do
		if section.handlers.cleanup then
			pcall(section.handlers.cleanup, player)
		end
	end

	if not session then
		return
	end

	session.leaving = true
	session.ready = false

	if session.loaded then
		task.spawn(finalSave, userId, session)
	end
	-- إذا لم يكتمل التحميل بعد، فإن onPlayerAdded يتولى تحرير القفل
end

------------------------------------------------------------------
-- واجهة الأنظمة الأخرى
------------------------------------------------------------------
-- هل يمكن للاعب الزراعة وجمع التمر الآن؟
-- تسجيل قسم بيانات جديد (يُستدعى من init الخاص بالنظام قبل DataService.init)
function DataService.registerSection(name, handlers)
	assert(type(name) == "string" and name ~= "", "اسم القسم غير صالح")
	assert(name ~= "plants" and name ~= "inventory" and name ~= "money" and name ~= "sessionLock", "اسم القسم محجوز: " .. name)
	table.insert(sections, { name = name, handlers = handlers })
end

-- تنفيذ دالة بعد اكتمال تحميل بيانات اللاعب واسترجاع نخلاته
function DataService.onPlayerReady(callback)
	table.insert(readyCallbacks, callback)
end

function DataService.isReady(player)
	local session = player and sessions[player.UserId]
	return session ~= nil and session.ready == true and not session.leaving
end

-- حفظ سريع بعد تغيير مهم (حذف نخلة، زراعة، شراء، بيع). تُجمع الطلبات المتتالية في حفظ واحد
-- كل Config.Data.SaveDebounce ثانية حتى لا نتجاوز حدود DataStore.
function DataService.requestSave(player)
	local session = player and sessions[player.UserId]
	if not session or not session.loaded or session.leaving or not session.saveEnabled then
		return
	end
	if session.saveQueued then
		return
	end
	session.saveQueued = true

	task.delay(DataConfig.SaveDebounce, function()
		session.saveQueued = false
		if session.leaving or sessions[player.UserId] ~= session or not player.Parent then
			return -- الحفظ النهائي عند الخروج سيتولى الأمر
		end
		capture(player, session)
		commit(player.UserId, session, false)
	end)
end

-- حفظ فوري (مفيد لأنظمة مستقبلية مثل البيع)
function DataService.saveNow(player)
	local session = sessions[player.UserId]
	if not session or not session.loaded or session.leaving then
		return false
	end
	capture(player, session)
	return commit(player.UserId, session, false)
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function DataService.init()
	if initialized then return end
	initialized = true

	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(DataConfig.StoreName)
	end)
	if ok then
		store = result
	else
		warn("[DataService] تعذّر الوصول إلى DataStore: " .. tostring(result))
		store = nil
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayerAdded, player)
	end

	-- الحفظ الدوري (حلقة واحدة لكل السيرفر)
	task.spawn(function()
		while not shuttingDown do
			task.wait(DataConfig.AutoSaveInterval)
			if shuttingDown then break end
			for userId, session in pairs(sessions) do
				if session.loaded and session.saveEnabled and not session.leaving and not session.saving then
					local player = Players:GetPlayerByUserId(userId)
					if player then
						capture(player, session)
						task.spawn(commit, userId, session, false)
					end
				end
			end
		end
	end)

	-- إغلاق السيرفر: حفظ كل اللاعبين وانتظار انتهاء الحفظ
	game:BindToClose(function()
		shuttingDown = true

		for _, player in ipairs(Players:GetPlayers()) do
			local session = sessions[player.UserId]
			if session and session.loaded and not session.finalStarted then
				capture(player, session)
				session.leaving = true
				session.ready = false
				task.spawn(finalSave, player.UserId, session)
			end
		end

		local started = os.clock()
		while (activeSaves > 0 or pendingFinals > 0) and (os.clock() - started) < DataConfig.ShutdownTimeout do
			task.wait(0.2)
		end
	end)
end

return DataService
```

---

## 7. InventoryService (معدّل)
📍 `ServerScriptService > Modules > InventoryService` **(ModuleScript)**

```lua
--[[
	InventoryService  (ModuleScript)
	المكان: ServerScriptService > Modules > InventoryService

	حفظ واسترجاع أدوات اللاعب (بذور كل أنواع النخيل وأدوات التمر لكل نوع):
		• يعدّ الأدوات الموجودة في Backpack والممسوكة في اليد (داخل الشخصية).
		• عند دخول اللاعب يعطيه نفس العدد المحفوظ بالضبط (بدون تكرار أو فقدان).
		• عند الموت: يُحفظ العدد قبل حذف الشخصية ويُعاد للشخصية الجديدة،
		  لأن Roblox يمسح الحقيبة عند كل ظهور جديد.
		• الأدوات التي تُحفظ معرّفة في Config.Data.SavedTools (تُبنى تلقائياً من
		  PalmTypes)، فإضافة نوع نخلة جديد يضيف بذرته وتمره للحفظ تلقائياً.
		• كل أداة يعطيها السيرفر تحمل خاصية PF_Kind ("Seed" / "Date") يستخدمها
		  العميل للواجهة فقط، ولا يمكن إسقاطها (CanBeDropped = false) حتى لا تنتقل
		  للاعب آخر.

	البذرة المجانية:
		• تُعطى مرة واحدة فقط في DataService (داخل نفس عملية UpdateAsync التي
		  تسجّل أنها استُلمت)، وتصل هنا كجزء من العدد المحفوظ مثل أي بذرة عادية.
		• لا يوجد هنا أي إعطاء تلقائي آخر للبذور.

	الأدوات قيد التسليم (pending):
		• حبة التمر التي تطير نحو اللاعب تُحسب "قيد التسليم" حتى تصل.
		• إذا خرج اللاعب أثناء الطيران تُحفظ ضمن أدواته فلا تضيع،
		  وعند الوصول تتحول لأداة حقيقية مرة واحدة فقط (بدون تكرار).

	منع التكرار:
		• الأدوات تُعطى مرة واحدة فقط لكل شخصية (givenCharacter).
		• لا يُعاد العدّ من الحقيبة قبل أن تُعطى الأدوات للشخصية الحالية،
		  حتى لا يُحفظ صفر بالخطأ.
]]

local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.Config)

local InventoryService = {}

local states = {} -- [userId] = { counts, pending, givenCharacter, connections }

------------------------------------------------------------------
-- أدوات مساعدة
------------------------------------------------------------------
local function emptyCounts()
	local counts = {}
	for _, entry in ipairs(Config.Data.SavedTools) do
		counts[entry.key] = 0
	end
	return counts
end

local function sanitizeCounts(saved)
	local counts = emptyCounts()
	if type(saved) == "table" then
		for _, entry in ipairs(Config.Data.SavedTools) do
			local value = tonumber(saved[entry.key])
			if value and value == value and value > 0 then
				counts[entry.key] = math.clamp(math.floor(value), 0, 1000)
			end
		end
	end
	return counts
end

local entryByTool = {}
for _, entry in ipairs(Config.Data.SavedTools) do
	entryByTool[entry.tool] = entry
end

local function getKeyForTool(toolName)
	local entry = entryByTool[toolName]
	return entry and entry.key or nil
end
InventoryService.getKeyForTool = getKeyForTool

-- قالب الأداة في ServerStorage (مع الأسماء البديلة في Config.ToolTemplateAliases)
local function getTemplate(toolName)
	local template = ServerStorage:FindFirstChild(toolName)
	if template and template:IsA("Tool") then
		return template
	end
	local aliases = Config.ToolTemplateAliases and Config.ToolTemplateAliases[toolName]
	if aliases then
		for _, alias in ipairs(aliases) do
			local fallback = ServerStorage:FindFirstChild(alias)
			if fallback and fallback:IsA("Tool") then
				return fallback
			end
		end
	end
	return nil
end

function InventoryService.hasTemplate(toolName)
	return getTemplate(toolName) ~= nil
end

local function cloneInto(toolName, backpack)
	local template = getTemplate(toolName)
	if not template or not backpack then
		return false
	end
	local tool = template:Clone()
	tool.Name = toolName
	tool.CanBeDropped = false
	local entry = entryByTool[toolName]
	if entry then
		tool:SetAttribute("PF_Kind", entry.kind)
		tool:SetAttribute("PF_PalmType", entry.palmType)
	end
	tool.Parent = backpack
	return true
end

------------------------------------------------------------------
-- عدّ الأدوات الحالية (الحقيبة + اليد). يعيد nil إذا لم تكن الحقيبة متاحة.
------------------------------------------------------------------
function InventoryService.countTools(player, character)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return nil
	end

	local counts = emptyCounts()
	local function scan(container)
		if not container then return end
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") then
				local key = getKeyForTool(child.Name)
				if key then
					counts[key] += 1
				end
			end
		end
	end

	scan(backpack)
	scan(character or player.Character)
	return counts
end

------------------------------------------------------------------
-- تحديث العدد المحفوظ من الأدوات الفعلية (إذا كان ذلك آمناً)
------------------------------------------------------------------
local function snapshot(player, character)
	local state = states[player.UserId]
	if not state then return end
	character = character or player.Character

	-- لا نعدّ من شخصية لم تستلم أدواتها بعد (حتى لا يُحفظ صفر بالخطأ)
	if not character or state.givenCharacter ~= character then
		return
	end

	local counts = InventoryService.countTools(player, character)
	if counts then
		state.counts = counts
	end
end

------------------------------------------------------------------
-- إعطاء الأدوات المحفوظة للشخصية الحالية (مرة واحدة لكل شخصية)
------------------------------------------------------------------
local function giveToCharacter(player, character)
	local state = states[player.UserId]
	if not state then return end
	if state.givenCharacter == character then return end

	-- انتظار الحقيبة الجديدة واستقرار الشخصية
	local backpack = player:WaitForChild("Backpack", 10)
	task.wait(0.5)

	state = states[player.UserId]
	if not state or not player.Parent then return end
	if player.Character ~= character or not character.Parent then return end
	if state.givenCharacter == character then return end

	backpack = player:FindFirstChildOfClass("Backpack") or backpack
	if not backpack then return end

	for _, entry in ipairs(Config.Data.SavedTools) do
		local amount = state.counts[entry.key] or 0
		if amount > 0 then
			if getTemplate(entry.tool) then
				for _ = 1, amount do
					cloneInto(entry.tool, backpack)
				end
			else
				warn(("[InventoryService] الأداة %s غير موجودة في ServerStorage"):format(entry.tool))
			end
		end
	end

	state.givenCharacter = character
end

------------------------------------------------------------------
-- تجهيز اللاعب بعد تحميل بياناته
-- savedInventory يحتوي العدد المحفوظ (والبذرة المجانية إن كانت أول مرة)
------------------------------------------------------------------
function InventoryService.setup(player, savedInventory)
	InventoryService.cleanup(player)

	local state = {
		counts         = sanitizeCounts(savedInventory),
		pending        = emptyCounts(),
		givenCharacter = nil,
		connections    = {},
	}
	states[player.UserId] = state

	table.insert(state.connections, player.CharacterAdded:Connect(function(character)
		giveToCharacter(player, character)
	end))

	-- قبل حذف الشخصية (موت أو خروج) نحفظ العدد الحالي
	table.insert(state.connections, player.CharacterRemoving:Connect(function(character)
		snapshot(player, character)
	end))

	if player.Character then
		task.spawn(giveToCharacter, player, player.Character)
	end
end

------------------------------------------------------------------
-- الأدوات قيد التسليم (مثل حبة تمر تطير نحو اللاعب)
------------------------------------------------------------------
-- يعيد true إذا تم تسجيل أداة قيد التسليم
function InventoryService.addPending(player, toolName)
	local state = states[player.UserId]
	local key = getKeyForTool(toolName)
	if not state or not key then
		return false
	end
	state.pending[key] = (state.pending[key] or 0) + 1
	return true
end

-- تسليم أداة كانت قيد التسليم. يعيد true إذا وصلت للاعب (أو حُجزت له بأمان).
-- إذا كان اللاعب يخرج (لا توجد حالة) لا يُعطى شيء، لأن الأداة حُفظت مسبقاً ضمن بياناته.
function InventoryService.deliverPending(player, toolName)
	local key = getKeyForTool(toolName)

	-- أداة غير مسجلة في الحفظ: تُعطى مباشرة
	if not key then
		return cloneInto(toolName, player:FindFirstChildOfClass("Backpack"))
	end

	local state = states[player.UserId]
	if not state or not player.Parent then
		return false
	end
	if (state.pending[key] or 0) <= 0 then
		return false -- لا يوجد شيء قيد التسليم (منع إعطاء أداة إضافية)
	end
	state.pending[key] -= 1

	local character = player.Character
	local backpack = player:FindFirstChildOfClass("Backpack")
	if character and character.Parent and backpack and state.givenCharacter == character then
		if cloneInto(toolName, backpack) then
			return true
		end
	end

	-- الشخصية غير جاهزة (موت/إعادة ظهور): نضيفها للعدد وتُعطى مع الشخصية القادمة
	state.counts[key] = (state.counts[key] or 0) + 1
	return true
end

------------------------------------------------------------------
-- إعطاء أداة مباشرة (الشراء من المتجر مثلاً). يعيد true إذا وصلت أو حُجزت للاعب.
-- إذا كانت الشخصية غير جاهزة (موت/إعادة ظهور) تُضاف للعدد وتُعطى مع الشخصية القادمة.
------------------------------------------------------------------
function InventoryService.giveTool(player, toolName, amount)
	amount = math.clamp(math.floor(tonumber(amount) or 1), 1, 100)
	if not getTemplate(toolName) then
		warn(("[InventoryService] الأداة %s غير موجودة في ServerStorage"):format(toolName))
		return false
	end

	local key = getKeyForTool(toolName)
	local backpack = player:FindFirstChildOfClass("Backpack")

	-- أداة غير مسجلة في الحفظ: تُعطى مباشرة فقط
	if not key then
		if not backpack then return false end
		for _ = 1, amount do
			cloneInto(toolName, backpack)
		end
		return true
	end

	local state = states[player.UserId]
	if not state or not player.Parent then
		return false
	end

	local character = player.Character
	local ready = character and character.Parent and backpack and state.givenCharacter == character
	for _ = 1, amount do
		if not (ready and cloneInto(toolName, backpack)) then
			state.counts[key] = (state.counts[key] or 0) + 1
		end
	end
	return true
end

------------------------------------------------------------------
-- عدد ما يملكه اللاعب فعلاً من أداة معيّنة (يُستخدم في المهام)
-- يشمل: الأدوات في الحقيبة واليد، أو العدد المحفوظ إذا لم تُعطَ للشخصية بعد،
-- والأدوات قيد التسليم.
------------------------------------------------------------------
function InventoryService.countOwned(player, toolName)
	local key = getKeyForTool(toolName)
	local state = states[player.UserId]
	if not key or not state then
		return 0
	end
	local character = player.Character
	local total = state.counts[key] or 0
	if character and state.givenCharacter == character then
		local counts = InventoryService.countTools(player, character)
		if counts then
			total = counts[key] or 0
		end
	end
	return total + (state.pending[key] or 0)
end

------------------------------------------------------------------
-- حذف كل نسخ أداة من اللاعب: الحقيبة، اليد، StarterGear، والعدد المحفوظ.
-- يعيد عدد ما تم حذفه.
------------------------------------------------------------------
function InventoryService.removeAll(player, toolName)
	local removed = 0
	local function scan(container)
		if not container then return end
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") and child.Name == toolName then
				child.Parent = nil
				child:Destroy()
				removed += 1
			end
		end
	end
	scan(player:FindFirstChildOfClass("Backpack"))
	scan(player.Character)
	scan(player:FindFirstChild("StarterGear"))

	local key = getKeyForTool(toolName)
	local state = states[player.UserId]
	if key and state then
		local character = player.Character
		if not (character and state.givenCharacter == character) then
			-- أدوات محفوظة لم تُعطَ للشخصية بعد
			removed += (state.counts[key] or 0)
		end
		state.counts[key] = 0
		removed += (state.pending[key] or 0)
		state.pending[key] = 0
	end
	return removed
end

------------------------------------------------------------------
-- البيانات التي تُحفظ في DataStore (الأدوات الفعلية + قيد التسليم)
------------------------------------------------------------------
function InventoryService.getForSave(player)
	local state = states[player.UserId]
	if not state then
		return nil
	end
	snapshot(player, player.Character)

	local copy = {}
	for key, value in pairs(state.counts) do
		copy[key] = value + (state.pending[key] or 0)
	end
	return copy
end

function InventoryService.isTracking(player)
	return states[player.UserId] ~= nil
end

function InventoryService.cleanup(player)
	local state = states[player.UserId]
	if not state then return end
	for _, connection in ipairs(state.connections) do
		connection:Disconnect()
	end
	states[player.UserId] = nil
end

function InventoryService.init()
	-- التنظيف يتم من DataService بعد أخذ نسخة الحفظ
end

return InventoryService
```

---

## 8. DateService (معدّل)
📍 `ServerScriptService > Modules > DateService` **(ModuleScript)**

```lua
--[[
	DateService  (ModuleScript)
	المكان: ServerScriptService > Modules > DateService

	نظام ظهور التمر ونموه بثلاث مراحل، لكل نوع نخلة مراحله وأوقاته الخاصة
	(من PalmTypes):
		• بعد اكتمال النخلة ينتظر firstDateDelay ثم تبدأ أول حبة.
		• المكان يُختار عشوائياً من أماكن ظهور التمر الخاصة بنوع النخلة
		  (dateAttachParts أو القائمة الافتراضية)، ومن الأماكن الفارغة فقط.
		• المراحل: المرحلة 1 ← (dateStageTime) ← المرحلة 2 ← (dateStageTime) ← المرحلة 3.
		• التغيير فوري بدون أي تدريج، وكل المراحل بنفس نقطة الظهور.
		• التمر معلّق أسفل بارت الظهور: أعلى نقطة في موديل التمر تلامس السطح
		  السفلي للبارت تماماً (حساب دقيق في كل مرحلة، بلا اختراق ولا فراغ).
		• بعد نضج الحبة ينتظر newDateTime ثم تبدأ حبة جديدة.
		• الحد الأقصى maxDates حبات في نفس الوقت لكل نخلة (5).

	الأوقات بتوقيت Unix الحقيقي (Util.now):
		• كل حبة تحفظ وقت انتقالها للمرحلة التالية (stageDueAt).
		• كل نخلة تحفظ وقت ظهور الحبة الجديدة (spawnDueAt) - مؤقت واحد فقط لكل نخلة.
		• عند عودة اللاعب يُحاكى كل ما حدث أثناء غيابه بنفس القواعد (simulate)،
		  فيرى المراحل التي وصلت لها الحبات والحبات الجديدة التي ظهرت.

	التفاعل: ينشئ ProximityPrompt على الحبة الناضجة فقط، وتنفيذ الجمع
	يتم في HarvestService عبر DateService.OnPromptTriggered.
]]

local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local PalmTypes = require(script.Parent.PalmTypes)

local DateService = {}

-- يضبطها HarvestService عند التهيئة (حقن تبعية لتجنّب التبعية الدائرية)
DateService.OnPromptTriggered = nil

-- حد أمان لعدد الأحداث التي تُحاكى عند العودة (يكفي لأي غياب طويل لأن الحد 5 حبات)
local MAX_SIMULATION_STEPS = 500

------------------------------------------------------------------
-- أدوات مساعدة خاصة بنوع النخلة
------------------------------------------------------------------
local function getDef(plant)
	return plant.typeDef or PalmTypes.getDefault()
end

local function finalStageOf(plant)
	return PalmTypes.getFinalStage(getDef(plant))
end

local function maxDatesOf(plant)
	return math.min(getDef(plant).maxDates or Config.Dates.MaxPerPalm, Config.Dates.MaxPerPalm)
end

local function randomStageDelay(plant)
	return PalmTypes.randomIn(getDef(plant).dateStageTime)
end

local function randomNewDateDelay(plant)
	return PalmTypes.randomIn(getDef(plant).newDateTime)
end

local function getStageTemplate(plant, stage)
	local modelName = getDef(plant).dateStages[stage]
	if not modelName then
		return nil
	end
	local template = ServerStorage:FindFirstChild(modelName)
	if template and template:IsA("Model") then
		return template
	end
	warn(("[DateService] الموديل %s غير موجود في ServerStorage"):format(modelName))
	return nil
end

------------------------------------------------------------------
-- أماكن التمر المتاحة داخل موديل النخلة (حسب نوعها)
------------------------------------------------------------------
local function collectAttachParts(plant)
	local parts = {}
	if not plant.model then
		return parts
	end
	for _, name in ipairs(PalmTypes.getAttachParts(getDef(plant))) do
		local part = plant.model:FindFirstChild(name, true)
		if part and part:IsA("BasePart") then
			parts[name] = part
		end
	end
	return parts
end

local function ensureAttachParts(plant)
	if not plant.dateAttachParts and plant.model then
		plant.dateAttachParts = collectAttachParts(plant)
	end
	return plant.dateAttachParts
end

local function pickSlot(plant)
	local attachParts = ensureAttachParts(plant)
	if not attachParts then
		return nil
	end

	-- نختار فقط من الأماكن الفارغة حتى لا تظهر حبتان في نفس المكان
	local free = {}
	for name, part in pairs(attachParts) do
		if not plant.dates[name] and part.Parent then
			table.insert(free, name)
		end
	end

	if #free == 0 then
		return nil
	end

	table.sort(free)
	local name = free[math.random(1, #free)]
	return name, attachParts[name]
end

-- نقطة الظهور: منتصف السطح السفلي لبارت الظهور
local function getSpawnPoint(attachPart)
	return Util.getBottomSurfacePoint(attachPart)
end

local function hasGrowingDate(plant)
	for _, date in pairs(plant.dates) do
		if not date.ripe and not date.collected then
			return true
		end
	end
	return false
end

------------------------------------------------------------------
-- إنشاء موديل مرحلة معينة في نفس نقطة الظهور
------------------------------------------------------------------
local function buildStageModel(plant, date, stage)
	local template = getStageTemplate(plant, stage)
	if not template then
		return nil
	end

	local model = template:Clone()
	model.Name = template.Name
	Util.anchorModel(model)

	-- التمر معلّق أسفل البارت: أعلاه يلامس السطح السفلي تماماً (نفس النقطة لكل المراحل)
	Util.placeModelBelowSurface(model, date.basePosition, Util.getVisibleParts(model, false))

	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = false
			descendant.CanTouch = false
		end
	end

	model:SetAttribute("OwnerUserId", plant.userId)
	model:SetAttribute("PlantId", plant.id)
	model:SetAttribute("PalmType", plant.palmType)
	model:SetAttribute("DateSlot", date.slotName)
	model:SetAttribute("DateStage", stage)
	model:SetAttribute("DateStages", finalStageOf(plant))
	model.Parent = plant.container
	return model
end

------------------------------------------------------------------
-- زر التفاعل على الحبة الناضجة
------------------------------------------------------------------
local function addPrompt(plant, date)
	local model = date.model
	if not model then return end
	if date.prompt and date.prompt.Parent then return end

	local adornee = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not adornee then return end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CollectDatePrompt"
	prompt.ActionText = "جمع التمر"
	prompt.ObjectText = getDef(plant).dateTool
	prompt.HoldDuration = 0
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = Config.Dates.HarvestDistance
	prompt:SetAttribute("OwnerUserId", plant.userId)
	prompt.Parent = adornee

	date.prompt = prompt

	prompt.Triggered:Connect(function(player)
		if DateService.OnPromptTriggered then
			DateService.OnPromptTriggered(player, plant, date)
		end
	end)
end

------------------------------------------------------------------
-- مؤقت ظهور الحبة الجديدة (واحد فقط لكل نخلة)
------------------------------------------------------------------
-- تشغيل المؤقت الفعلي للوقت المحفوظ في plant.spawnDueAt
local function armSpawnTimer(plant)
	if not plant.spawnDueAt then return end
	plant.spawnToken = (plant.spawnToken or 0) + 1
	local token = plant.spawnToken
	local dueAt = plant.spawnDueAt

	task.delay(math.max(0, dueAt - Util.now()), function()
		if not plant.alive or plant.spawnToken ~= token then
			return
		end
		plant.spawnDueAt = nil
		DateService.trySpawnDate(plant, dueAt)
	end)
end

local function scheduleSpawnAt(plant, dueAt)
	if not plant.alive or plant.state ~= "complete" then return end
	if plant.spawnDueAt then return end -- يوجد مؤقت قائم بالفعل
	if plant.dateCount >= maxDatesOf(plant) then return end

	plant.spawnDueAt = dueAt
	armSpawnTimer(plant)
end

------------------------------------------------------------------
-- مؤقت الانتقال للمرحلة التالية (خاص بكل حبة)
------------------------------------------------------------------
local advanceStage

local function scheduleStageAt(plant, date, dueAt)
	date.token = (date.token or 0) + 1
	local token = date.token
	date.stageDueAt = dueAt
	-- للعرض عند العميل فقط (عداد الوقت المتبقي للمرحلة التالية)
	if date.model then
		date.model:SetAttribute("StageDueAt", Util.toClientTime(dueAt))
	end

	task.delay(math.max(0, dueAt - Util.now()), function()
		if date.token ~= token then return end
		advanceStage(plant, date, dueAt)
	end)
end

local function onDateRipe(plant, date, at)
	date.ripe = true
	date.stageDueAt = nil
	addPrompt(plant, date)

	-- بعد النضج ننتظر newDateTime ثم تبدأ حبة جديدة إذا كان العدد أقل من الحد
	if plant.dateCount < maxDatesOf(plant) then
		scheduleSpawnAt(plant, at + randomNewDateDelay(plant))
	end
end

-- at = الوقت الذي كان يجب أن يحدث فيه الانتقال (للحفاظ على تسلسل الأوقات)
advanceStage = function(plant, date, at)
	if not plant.alive or date.collected then
		return
	end

	local finalStage = finalStageOf(plant)
	local nextStage = date.stage + 1
	if nextStage > finalStage then
		return
	end

	local newModel = buildStageModel(plant, date, nextStage)
	if not newModel then
		return
	end

	-- استبدال فوري: نحذف القديم بعد إنشاء الجديد في نفس المكان
	if date.model then
		date.model:Destroy()
	end
	date.model = newModel
	date.stage = nextStage

	if nextStage < finalStage then
		scheduleStageAt(plant, date, at + randomStageDelay(plant))
	else
		onDateRipe(plant, date, at)
	end
end

------------------------------------------------------------------
-- بيانات حبة (بدون موديل) وحجز مكانها فوراً لمنع تجاوز الحد
------------------------------------------------------------------
local function createDateData(plant, slotName, attachPart, stage)
	local date = {
		slotName     = slotName,
		stage        = stage,
		ripe         = false,
		collected    = false,
		model        = nil,
		prompt       = nil,
		stageDueAt   = nil,
		token        = 0,
		basePosition = getSpawnPoint(attachPart),
	}
	plant.dates[slotName] = date
	plant.dateCount += 1
	return date
end

local function removeDateData(plant, date)
	if plant.dates[date.slotName] == date then
		plant.dates[date.slotName] = nil
		plant.dateCount = math.max(0, plant.dateCount - 1)
	end
end

------------------------------------------------------------------
-- بدء حبة تمر جديدة
------------------------------------------------------------------
function DateService.trySpawnDate(plant, at)
	if not plant or not plant.alive then return end
	if plant.state ~= "complete" then return end
	if not plant.model or not plant.model.Parent then return end
	if plant.dateCount >= maxDatesOf(plant) then return end

	at = at or Util.now()

	local slotName, attachPart = pickSlot(plant)
	if not slotName or not attachPart then
		-- لا توجد أماكن فارغة الآن؛ عند جمع حبة يُعاد الجدول تلقائياً
		return
	end

	local date = createDateData(plant, slotName, attachPart, 1)
	local model = buildStageModel(plant, date, 1)
	if not model then
		removeDateData(plant, date)
		return
	end
	date.model = model

	scheduleStageAt(plant, date, at + randomStageDelay(plant))
end

------------------------------------------------------------------
-- تحرير مكان حبة بعد جمعها (يستدعيه HarvestService)
-- detachModel = true: لا يُحذف الموديل بل يُعاد (لطيرانه نحو اللاعب)
------------------------------------------------------------------
function DateService.releaseDate(plant, date, detachModel)
	if not plant or not date then return nil end
	if plant.dates[date.slotName] ~= date then
		return nil
	end
	removeDateData(plant, date)
	date.collected = true
	date.token = (date.token or 0) + 1

	local detached = nil
	if date.model then
		if detachModel then
			detached = date.model
		else
			date.model:Destroy()
		end
		date.model = nil
	end

	-- أصبح هناك مكان متاح: إذا لم تكن هناك حبة تنمو ولا مؤقت قائم نبدأ المؤقت
	if not hasGrowingDate(plant) and not plant.spawnDueAt then
		scheduleSpawnAt(plant, Util.now() + randomNewDateDelay(plant))
	end

	return detached
end

------------------------------------------------------------------
-- تُستدعى من PalmGrowthService عند اكتمال نمو النخلة
-- completedAt = وقت الاكتمال الحقيقي (قد يكون في الماضي إذا اكتملت أثناء الغياب)
------------------------------------------------------------------
function DateService.onPalmComplete(plant, completedAt)
	if not plant.alive or not plant.model then return end

	plant.dateAttachParts = collectAttachParts(plant)

	local count = 0
	for _ in pairs(plant.dateAttachParts) do count += 1 end
	if count == 0 then
		warn(("[DateService] لا توجد بارتات صالحة لظهور التمر في النخلة %s"):format(getDef(plant).palmModel))
		return
	end

	scheduleSpawnAt(plant, (completedAt or Util.now()) + (getDef(plant).firstDateDelay or 7))
end

------------------------------------------------------------------
-- محاكاة ما حدث أثناء الغياب (على البيانات فقط، بدون موديلات)
-- نفس قواعد اللعب المباشر بالضبط: انتقال المراحل، النضج، ظهور الحبات الجديدة.
------------------------------------------------------------------
local function simulate(plant, now)
	local finalStage = finalStageOf(plant)
	local maxDates = maxDatesOf(plant)

	for _ = 1, MAX_SIMULATION_STEPS do
		-- أقرب حدث مستحق: انتقال مرحلة حبة، أو ظهور حبة جديدة
		local nextDate, nextTime = nil, nil
		for _, date in pairs(plant.dates) do
			if not date.ripe and date.stageDueAt and date.stageDueAt <= now then
				if not nextTime or date.stageDueAt < nextTime then
					nextDate, nextTime = date, date.stageDueAt
				end
			end
		end

		local spawnDue = plant.spawnDueAt
		local spawnFirst = spawnDue and spawnDue <= now and (not nextTime or spawnDue <= nextTime)

		if spawnFirst then
			plant.spawnDueAt = nil
			if plant.dateCount < maxDates then
				local slotName, attachPart = pickSlot(plant)
				if slotName and attachPart then
					local date = createDateData(plant, slotName, attachPart, 1)
					date.stageDueAt = spawnDue + randomStageDelay(plant)
				end
			end
		elseif nextDate then
			local at = nextDate.stageDueAt
			nextDate.stage = math.min(nextDate.stage + 1, finalStage)
			if nextDate.stage >= finalStage then
				nextDate.ripe = true
				nextDate.stageDueAt = nil
				if plant.dateCount < maxDates and not plant.spawnDueAt then
					plant.spawnDueAt = at + randomNewDateDelay(plant)
				end
			else
				nextDate.stageDueAt = at + randomStageDelay(plant)
			end
		else
			break
		end
	end
end

------------------------------------------------------------------
-- الحفظ: بيانات التمر الحالية لهذه النخلة (أوقات Unix مطلقة)
------------------------------------------------------------------
function DateService.serialize(plant)
	local dates = {}
	for slotName, date in pairs(plant.dates) do
		if not date.collected then
			local entry = {
				slot  = slotName,
				stage = date.stage,
				ripe  = date.ripe == true,
			}
			if not date.ripe and date.stageDueAt then
				entry.dueAt = date.stageDueAt
			end
			table.insert(dates, entry)
		end
	end
	table.sort(dates, function(a, b) return a.slot < b.slot end)

	return dates, plant.spawnDueAt
end

------------------------------------------------------------------
-- الاسترجاع: إعادة التمر ثم استكمال ما حدث أثناء الغياب
-- savedDates : قائمة { slot, stage, ripe, dueAt } (dueAt = وقت Unix للمرحلة التالية)
-- spawnDueAt : وقت Unix لظهور الحبة الجديدة (أو nil)
------------------------------------------------------------------
function DateService.restore(plant, savedDates, spawnDueAt)
	if not plant or not plant.alive or plant.state ~= "complete" or not plant.model then
		return
	end

	local now = Util.now()
	local finalStage = finalStageOf(plant)
	local maxDates = maxDatesOf(plant)
	local def = getDef(plant)

	plant.dateAttachParts = collectAttachParts(plant)
	plant.spawnDueAt = nil

	-- 1) بيانات الحبات المحفوظة (بدون موديلات)
	if type(savedDates) == "table" then
		for _, saved in ipairs(savedDates) do
			if plant.dateCount >= maxDates then
				break
			end
			local slotName = type(saved) == "table" and tostring(saved.slot) or nil
			local attachPart = slotName and plant.dateAttachParts[slotName]

			-- تجاهل أي حبة مكانها غير موجود أو مكرر (منع التكرار)
			if attachPart and not plant.dates[slotName] then
				local stage = math.clamp(math.floor(tonumber(saved.stage) or 1), 1, finalStage)
				local date = createDateData(plant, slotName, attachPart, stage)
				if stage >= finalStage or saved.ripe == true then
					date.stage = finalStage
					date.ripe = true
				else
					local dueAt = tonumber(saved.dueAt)
					if not dueAt or dueAt ~= dueAt then
						dueAt = now + randomStageDelay(plant)
					end
					-- لا يمكن أن يكون الموعد أبعد من أقصى مدة مرحلة (حماية من بيانات خاطئة)
					date.stageDueAt = math.min(dueAt, now + def.dateStageTime.max)
				end
			end
		end
	end

	-- 2) مؤقت الحبة الجديدة المحفوظ
	local savedSpawn = tonumber(spawnDueAt)
	if savedSpawn and savedSpawn == savedSpawn and plant.dateCount < maxDates then
		local maxDelay = math.max(def.firstDateDelay or 0, def.newDateTime.max)
		plant.spawnDueAt = math.min(savedSpawn, now + maxDelay)
	end

	-- 3) محاكاة الوقت الذي مر أثناء الغياب
	simulate(plant, now)

	-- 4) إنشاء الموديلات بالحالة النهائية وتشغيل المؤقتات للوقت المتبقي
	local dates = {}
	for _, date in pairs(plant.dates) do
		table.insert(dates, date)
	end
	table.sort(dates, function(a, b) return a.slotName < b.slotName end)

	for _, date in ipairs(dates) do
		local model = buildStageModel(plant, date, date.stage)
		if model then
			date.model = model
			if date.ripe then
				addPrompt(plant, date)
			else
				scheduleStageAt(plant, date, date.stageDueAt or (now + randomStageDelay(plant)))
			end
		else
			removeDateData(plant, date)
		end
	end

	if plant.spawnDueAt then
		armSpawnTimer(plant)
	elseif not hasGrowingDate(plant) and plant.dateCount < maxDates then
		-- لا توجد حبة تنمو ولا مؤقت: نستمر بالدورة الطبيعية
		scheduleSpawnAt(plant, now + randomNewDateDelay(plant))
	end
end

------------------------------------------------------------------
-- التحقق من قوالب كل الأنواع عند بدء السيرفر (تحذيرات فقط)
------------------------------------------------------------------
function DateService.init()
	for _, def in ipairs(PalmTypes.getPlantable()) do
		for _, modelName in ipairs(def.dateStages) do
			local template = ServerStorage:FindFirstChild(modelName)
			if not template or not template:IsA("Model") then
				warn(("[DateService] الموديل %s (%s) غير موجود في ServerStorage"):format(modelName, def.displayName))
			end
		end
	end
end

return DateService
```

---

## 9. PalmGrowthService (معدّل)
📍 `ServerScriptService > Modules > PalmGrowthService` **(ModuleScript)**

```lua
--[[
	PalmGrowthService  (ModuleScript)
	المكان: ServerScriptService > Modules > PalmGrowthService

	نظام نمو النخلة (لكل نوع موديله ومدة نموه من PalmTypes):
		• ينسخ موديل النوع (Palm1..Palm5) من ServerStorage ويضعه في مكان الزراعة.
		• قاعدة النخلة تلامس سطح GatPart تماماً (حساب دقيق لأدنى نقطة مرئية).
		• كل البارتات المرقمة مخفية في البداية.
		• يظهر بارت جديد حسب الترتيب الرقمي، والظهور فوري بدون تدريج شفافية.
		• مدة الاكتمال عشوائية ضمن growthTime الخاص بالنوع، وتُقسّم على عدد البارتات.
		• النخلة مثبتة (Anchored) ولا تسقط ولا تتحرك.
		• يدعم نمو عدة نخلات لعدة لاعبين في نفس الوقت (خيط مستقل لكل نخلة).

	الأوقات بتوقيت Unix الحقيقي (Util.now)، لذلك النمو يستمر أثناء غياب اللاعب:
		plant.growthStartAt   وقت بدء النمو (لحالة soil)
		plant.growth = {
			startAt   وقت بدء النمو
			total     المدة الكلية
			interval  الفاصل بين ظهور كل بارت
			revealed  عدد البارتات الظاهرة
			count     عدد البارتات المرقمة
		}
	عند العودة يُحسب عدد البارتات الظاهرة من الوقت الذي مر فعلاً، وإذا انتهى
	النمو أثناء الغياب تظهر النخلة مكتملة مباشرة.
]]

local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local PalmTypes = require(script.Parent.PalmTypes)
local DateService = require(script.Parent.DateService)

local PalmGrowthService = {}

local partCountCache = {} -- [modelName] = عدد البارتات المرقمة

local function getDef(plant)
	return plant.typeDef or PalmTypes.getDefault()
end

local function getTemplate(def)
	local template = ServerStorage:FindFirstChild(def.palmModel)
	if template and template:IsA("Model") then
		return template
	end
	return nil
end

function PalmGrowthService.init()
	for _, def in ipairs(PalmTypes.getPlantable()) do
		if not getTemplate(def) then
			warn(("[PalmGrowthService] الموديل %s (%s) غير موجود في ServerStorage"):format(def.palmModel, def.displayName))
		end
	end
end

-- مدة نمو عشوائية حسب النوع
function PalmGrowthService.randomTotalTime(def)
	return PalmTypes.randomIn(def.growthTime)
end

-- عدد البارتات المرقمة في موديل النوع (يُستخدم لتحويل بيانات الحفظ القديمة)
function PalmGrowthService.getPartCount(def)
	local cached = partCountCache[def.palmModel]
	if cached then
		return cached
	end
	local template = getTemplate(def)
	if not template then
		return 0
	end
	local numbered = Util.getNumberedParts(template)
	partCountCache[def.palmModel] = #numbered
	return #numbered
end

------------------------------------------------------------------
-- إنشاء نسخة النخلة في مكان الزراعة (مشتركة بين الزراعة الجديدة والاسترجاع)
------------------------------------------------------------------
local function buildPalmModel(plant)
	local def = getDef(plant)
	local template = getTemplate(def)
	if not template then
		warn(("[PalmGrowthService] لا يمكن إنشاء النخلة: الموديل %s غير متوفر"):format(def.palmModel))
		return nil
	end

	local model = template:Clone()
	model.Name = def.palmModel

	local numbered, unnumbered = Util.getNumberedParts(model)
	if #numbered == 0 then
		warn(("[PalmGrowthService] الموديل %s لا يحتوي بارتات مرقمة"):format(def.palmModel))
		model:Destroy()
		return nil
	end

	Util.anchorModel(model)

	-- القاعدة تُحسب من البارتات المرقمة المرئية (أجزاء النخلة الحقيقية)،
	-- فلا تؤثر بارتات مساعدة شفافة أو PrimaryPart مخفي على الارتفاع.
	local shapeParts = Util.getVisibleParts(model, true)
	Util.placeModelOnSurface(model, plant.position, shapeParts, "lowestPart")

	model:SetAttribute("OwnerUserId", plant.userId)
	model:SetAttribute("PlantId", plant.id)
	model:SetAttribute("PalmType", def.id)

	return model, numbered, unnumbered
end

local function finishGrowth(plant, model, unnumbered)
	if Config.Growth.HideUnnumberedParts then
		for _, part in ipairs(unnumbered) do
			-- نُظهر فقط ما أخفيناه نحن (لا نغيّر بارتات شفافة أصلاً)
			if part.Parent and part:GetAttribute("PF_Transparency") ~= nil then
				Util.setPartVisible(part, true)
				part.Anchored = true
			end
		end
	end

	plant.state = "complete"
	plant.growth = nil
	model:SetAttribute("Complete", true)
	model:SetAttribute("GrowthEndAt", nil)
end

------------------------------------------------------------------
-- جدولة بدء النمو بعد مرحلة التربة
------------------------------------------------------------------
-- startAt = وقت Unix لبدء النمو
function PalmGrowthService.scheduleStartAt(plant, startAt)
	if not plant or not plant.alive then return end

	plant.state = "soil"
	plant.growthStartAt = startAt
	plant.startToken = (plant.startToken or 0) + 1
	local token = plant.startToken

	task.delay(math.max(0, startAt - Util.now()), function()
		if not plant.alive or plant.state ~= "soil" or plant.startToken ~= token then
			return
		end
		plant.growthStartAt = nil
		-- النمو يبدأ من الوقت المحدد بالضبط (وليس من لحظة تنفيذ المؤقت)
		PalmGrowthService.start(plant, startAt)
	end)
end

-- delay = ثوانٍ من الآن (تُستخدم عند الزراعة الجديدة)
function PalmGrowthService.scheduleStart(plant, delay)
	PalmGrowthService.scheduleStartAt(plant, Util.now() + math.max(0, delay or 0))
end

------------------------------------------------------------------
-- بدء نمو نخلة أو استكماله
-- startAt : وقت Unix لبدء النمو (الافتراضي: الآن)
-- total   : المدة الكلية (الافتراضي: عشوائية حسب النوع)
-- إذا انتهت المدة بالفعل (مثلاً أثناء الغياب) تكتمل النخلة مباشرة.
------------------------------------------------------------------
function PalmGrowthService.start(plant, startAt, total)
	if not plant or not plant.alive then return end
	if plant.model then return end -- منع إنشاء نخلتين لنفس الزراعة

	local def = getDef(plant)
	local now = Util.now()
	startAt = tonumber(startAt) or now
	if startAt > now then
		startAt = now
	end
	total = tonumber(total)
	if not total or total ~= total or total <= 0 then
		total = PalmGrowthService.randomTotalTime(def)
	end

	local model, numbered, unnumbered = buildPalmModel(plant)
	if not model then return end

	local count = #numbered
	local interval = total / count

	-- إخفاء البارتات قبل وضع الموديل في العالم
	for _, part in ipairs(numbered) do
		Util.setPartVisible(part, false)
	end
	if Config.Growth.HideUnnumberedParts then
		for _, part in ipairs(unnumbered) do
			Util.setPartVisible(part, false)
		end
	end

	-- عدد البارتات التي كان يجب أن تظهر حتى الآن (حسب الوقت الحقيقي)
	local revealed = math.clamp(math.floor((now - startAt) / interval), 0, count)
	for index = 1, revealed do
		Util.setPartVisible(numbered[index], true)
		numbered[index].Anchored = true
	end

	-- للعرض عند العميل فقط (عداد الوقت المتبقي لاكتمال النخلة)
	model:SetAttribute("GrowthStartAt", Util.toClientTime(startAt))
	model:SetAttribute("GrowthEndAt", Util.toClientTime(startAt + total))

	model.Parent = plant.container
	plant.model = model
	plant.state = "growing"
	plant.growthStartAt = nil
	plant.growth = {
		startAt  = startAt,
		total    = total,
		interval = interval,
		revealed = revealed,
		count    = count,
	}

	-- خيط مستقل لكل نخلة: لا حلقات عامة ولا استهلاك دائم للأداء
	task.spawn(function()
		local growth = plant.growth
		while growth.revealed < count do
			local dueAt = growth.startAt + (growth.revealed + 1) * growth.interval
			local waitTime = dueAt - Util.now()
			if waitTime > 0 then
				task.wait(waitTime)
			end

			if not plant.alive or plant.model ~= model or not model.Parent then
				return
			end

			-- إظهار كل البارتات المستحقة (قد تكون أكثر من واحد إذا تأخر السيرفر)
			local shouldBe = math.clamp(math.floor((Util.now() - growth.startAt) / growth.interval), growth.revealed + 1, count)
			while growth.revealed < shouldBe do
				growth.revealed += 1
				local part = numbered[growth.revealed]
				if part and part.Parent then
					Util.setPartVisible(part, true)
					part.Anchored = true
				end
			end
		end

		if not plant.alive or plant.model ~= model or not model.Parent then
			return
		end

		local completedAt = growth.startAt + growth.total
		finishGrowth(plant, model, unnumbered)
		DateService.onPalmComplete(plant, completedAt)
	end)
end

------------------------------------------------------------------
-- إنشاء نخلة مكتملة مباشرة (عند الاسترجاع من الحفظ)
-- لا تبدأ دورة التمر هنا؛ يتولاها DateService.restore بالحالة المحفوظة.
------------------------------------------------------------------
function PalmGrowthService.restoreComplete(plant)
	if not plant or not plant.alive then return false end
	if plant.model then return true end

	local model, _, unnumbered = buildPalmModel(plant)
	if not model then return false end

	model.Parent = plant.container
	plant.model = model
	finishGrowth(plant, model, unnumbered)
	return true
end

------------------------------------------------------------------
-- بيانات الحفظ (أوقات Unix مطلقة)
------------------------------------------------------------------
function PalmGrowthService.serialize(plant)
	if plant.state == "soil" then
		return { growthStartAt = plant.growthStartAt or Util.now() }
	elseif plant.state == "growing" and plant.growth then
		return {
			startAt = plant.growth.startAt,
			total   = plant.growth.total,
		}
	end
	return nil
end

return PalmGrowthService
```

---

## 10. PlantingService (معدّل)
📍 `ServerScriptService > Modules > PlantingService` **(ModuleScript)**

```lua
--[[
	PlantingService  (ModuleScript)
	المكان: ServerScriptService > Modules > PlantingService

	نظام زراعة البذور (كل أنواع النخيل في PalmTypes):
		• يجب أن تكون بذرة في يد اللاعب (داخل الشخصية) وقت الزراعة.
		• السيرفر يتعرف على نوع البذرة من اسم الأداة الممسوكة فعلياً، وكل بذرة
		  تنتج نخلتها فقط (العميل لا يرسل النوع ولا يستطيع تحديده).
		• الزراعة مسموحة فقط داخل GatPart الخاص بمزرعة اللاعب.
		• تتم الزراعة في نفس النقطة التي ضغط عليها اللاعب (أفقياً)، وعلى سطح
		  GatPart تماماً (رأسياً).
		• تختفي الأداة من يده ومن حقيبته بعد نجاح الزراعة.
		• تظهر دائرة ترابية واحدة فقط، ثم تبدأ النخلة بالنمو حسب التوقيت في Config.
		• لا يُسمح بالزراعة قبل اكتمال تحميل بيانات اللاعب.

	كل تحقق يتم في السيرفر: الأداة، الملكية، الحدود، المسافة، التهدئة،
	والتباعد بين النخلات، والحد الأعلى لعدد النخلات، وتحميل البيانات.

	ملاحظة: تنظيف النخلات عند خروج اللاعب أصبح في DataService حتى يتم
	الحفظ أولاً ثم الحذف (منع فقدان البيانات).
]]

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local Runtime = require(script.Parent.Runtime)
local RateLimiter = require(script.Parent.RateLimiter)
local FarmService = require(script.Parent.FarmService)
local PlantRegistry = require(script.Parent.PlantRegistry)
local SoilEffect = require(script.Parent.SoilEffect)
local PalmGrowthService = require(script.Parent.PalmGrowthService)
local DataService = require(script.Parent.DataService)
local PalmTypes = require(script.Parent.PalmTypes)
local InventoryService = require(script.Parent.InventoryService)
local RemoteNames = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("RemoteNames"))

local PlantingService = {}

local limiter = RateLimiter.new(Config.Planting.Cooldown)

------------------------------------------------------------------
-- أداة الزراعة
------------------------------------------------------------------
-- البذرة الممسوكة في اليد ونوعها (الأداة داخل الشخصية = ممسوكة)
local function findEquippedSeed(character)
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Tool") then
			local def = PalmTypes.getBySeedTool(child.Name)
			if def then
				return child, def
			end
		end
	end
	return nil, nil
end

-- حذف أداة واحدة فقط: الممسوكة في اليد (التي تمت بها الزراعة)
-- باقي البذور في الحقيبة تبقى كما هي حتى لا يخسرها اللاعب.
local function consumeSeed(character, tool)
	if tool and tool.Parent == character then
		tool.Parent = nil
		tool:Destroy()
		return true
	end
	return false
end

-- إعطاء بذور (للأنظمة الأخرى). typeId اختياري، الافتراضي النخلة الأصيلة.
function PlantingService.giveSapling(player, amount, typeId)
	local def = PalmTypes.get(typeId) or PalmTypes.getDefault()
	return InventoryService.giveTool(player, def.seedTool, amount or 1)
end

------------------------------------------------------------------
-- التحقق من طلب الزراعة
------------------------------------------------------------------
local function validateRequest(player, targetPart, position)
	-- 0) يجب أن تكون بيانات اللاعب محمّلة ومسترجعة
	if not DataService.isReady(player) then
		return nil, "جاري تحميل بياناتك، انتظر لحظة"
	end

	-- 1) نوع البيانات القادمة من العميل
	if typeof(position) ~= "Vector3" then
		return nil, "طلب غير صالح"
	end
	if targetPart ~= nil and (typeof(targetPart) ~= "Instance" or not targetPart:IsA("BasePart")) then
		return nil, "طلب غير صالح"
	end
	if position.Magnitude ~= position.Magnitude or position.Magnitude > 100000 then
		return nil, "طلب غير صالح"
	end

	-- 2) الشخصية
	local character, _, root = Util.getCharacterParts(player)
	if not character then
		return nil, "شخصيتك غير جاهزة"
	end

	-- 3) بذرة في يد اللاعب (النوع يُحدد من الأداة الحقيقية وليس من العميل)
	local seedTool, typeDef = findEquippedSeed(character)
	if not seedTool then
		return nil, "يجب أن تمسك بذرة نخلة"
	end
	-- نوع لم تُجهَّز عناصره بعد (الموديل/مراحل التمر): البذرة تبقى مع اللاعب
	if not PalmTypes.isPlantable(typeDef) then
		return nil, typeDef.displayName .. " غير جاهزة للزراعة بعد"
	end

	-- 4) ملكية المزرعة
	local farmIndex = FarmService.getFarmIndex(player)
	if not farmIndex or not FarmService.isOwner(player, farmIndex) then
		return nil, "لا تملك مزرعة"
	end

	local basePart = FarmService.getBasePart(farmIndex)
	if not basePart then
		return nil, "لم يتم العثور على مزرعتك"
	end

	-- 5) مكان الضغط داخل مزرعة اللاعب فقط
	if targetPart and not Util.isPartOrDescendantOf(targetPart, basePart) then
		return nil, "لا يمكنك الزراعة خارج مزرعتك"
	end
	if not Util.isPointInsidePart(basePart, position, Config.Planting.BoundsTolerance) then
		return nil, "لا يمكنك الزراعة خارج مزرعتك"
	end

	-- نفس نقطة الضغط أفقياً، وعلى سطح GatPart تماماً رأسياً
	local surfacePoint = Util.getTopSurfacePoint(basePart, position)

	-- 6) المسافة بين اللاعب ومكان الزراعة
	if (surfacePoint - root.Position).Magnitude > Config.Planting.MaxDistance then
		return nil, "المكان بعيد جداً"
	end

	-- 7) منع زراعة نخلتين في نفس المكان
	if PlantRegistry.isTooClose(player.UserId, surfacePoint, Config.Planting.MinSpacing) then
		return nil, "يوجد نخلة قريبة من هذا المكان"
	end

	-- 8) الحد الأعلى لعدد النخلات
	if PlantRegistry.countPlayerPlants(player.UserId) >= Config.Planting.MaxPalmsPerFarm then
		return nil, "وصلت للحد الأقصى من النخلات"
	end

	return {
		character    = character,
		seedTool     = seedTool,
		typeDef      = typeDef,
		farmIndex    = farmIndex,
		basePart     = basePart,
		surfacePoint = surfacePoint,
	}
end

------------------------------------------------------------------
-- تنفيذ الزراعة
------------------------------------------------------------------
function PlantingService.plant(player, targetPart, position)
	local allowed, reason = limiter:tryUse(player)
	if not allowed then
		return false, reason
	end

	limiter:setBusy(player, true)
	local success, message = false, nil

	local ok, err = pcall(function()
		local context, failReason = validateRequest(player, targetPart, position)
		if not context then
			message = failReason
			return
		end

		-- حذف الأداة أولاً حتى لا يستغلها اللاعب مرتين
		if not consumeSeed(context.character, context.seedTool) then
			message = "يجب أن تمسك بذرة نخلة"
			return
		end

		local surfacePoint = context.surfacePoint
		local plant = PlantRegistry.create(player, context.farmIndex, surfacePoint, context.typeDef.id)
		-- الموقع النسبي داخل المزرعة (يُستخدم في الحفظ لأن رقم المزرعة قد يتغير في سيرفر آخر)
		plant.localPosition = context.basePart.CFrame:PointToObjectSpace(surfacePoint)
		plant.container = Runtime.createPlantContainer(player, plant.id)

		-- دائرة ترابية واحدة فقط مرتبطة بهذه الزراعة
		if not plant.soil then
			plant.soil = SoilEffect.play(plant.container, surfacePoint)
		end

		local soil = plant.soil
		task.delay(Config.Soil.HoldTime, function()
			if not plant.alive or plant.soil ~= soil then return end
			SoilEffect.fade(soil, function()
				if plant.soil == soil then
					plant.soil = nil
				end
			end)
		end)

		-- بعد انتهاء التربة ننتظر 5 ثوانٍ إضافية ثم يبدأ النمو
		local growthDelay = Config.Soil.HoldTime + Config.Soil.FadeTime + Config.Soil.GrowthDelayAfterFade
		PalmGrowthService.scheduleStart(plant, growthDelay)

		success = true
		message = "تمت زراعة " .. context.typeDef.displayName

		-- حفظ سريع: البذرة استُهلكت والنخلة أصبحت ضمن البيانات
		DataService.requestSave(player)
	end)

	limiter:setBusy(player, false)

	if not ok then
		warn("[PlantingService] خطأ: " .. tostring(err))
		return false, "حدث خطأ في الزراعة"
	end

	return success, message
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function PlantingService.init()
	for _, def in ipairs(PalmTypes.List) do
		local template = ServerStorage:FindFirstChild(def.seedTool)
		if not template or not template:IsA("Tool") then
			warn(("[PlantingService] البذرة %s غير موجودة في ServerStorage"):format(def.seedTool))
		end
	end

	Remotes.get(RemoteNames.PlantSapling).OnServerEvent:Connect(function(player, targetPart, position)
		local _, message = PlantingService.plant(player, targetPart, position)
		if message then
			Remotes.notify(player, message)
		end
	end)

	-- إعطاء الشتلات عند الظهور أصبح في InventoryService (مع الحفظ ومنع التكرار)

	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
	end)
end

return PlantingService
```

---

## 11. HarvestService (معدّل)
📍 `ServerScriptService > Modules > HarvestService` **(ModuleScript)**

```lua
--[[
	HarvestService  (ModuleScript)
	المكان: ServerScriptService > Modules > HarvestService

	نظام جمع التمر:
		• الجمع يتم عبر ProximityPrompt الموجود على الحبة الناضجة فقط.
		• كل نخلة تعطي أداة التمر الخاصة بنوعها (PalmTypes.dateTool).
		• التحقق كامل في السيرفر:
			- بيانات اللاعب محمّلة ومسترجعة (DataService).
			- اللاعب هو صاحب المزرعة.
			- الحبة وصلت المرحلة الأخيرة لنوعها.
			- لم يتم جمعها مسبقاً.
			- المسافة بين اللاعب والحبة منطقية.
			- تهدئة لمنع سبام الجمع.

	حركة الجمع (تلاحق الشخصية حتى تلمسها فعلياً):
		1) عند الضغط تُعلَّم الحبة كمجموعة ويُحذف زر التفاعل فوراً (لا جمع مرتين).
		2) يُحرَّر مكان الحبة على النخلة (يمكن أن تنمو حبة جديدة مكانها).
		3) يطير موديل التمر نحو HumanoidRootPart بسرعة متزايدة، ويُعاد حساب الهدف
		   في كل إطار، فإذا تحرك اللاعب يتبعه التمر. لا توجد مدة ثابتة تنتهي قبل الوصول.
		4) الوصول = عندما يلمس التمر جسم الشخصية فعلياً (المسافة بين التمر ومركز
		   الشخصية أقل من نصف عرض الجسم + هامش اللمس).
		5) بعد اللمس يلتصق التمر بالشخصية لحظة قصيرة ثم يختفي، وبعدها مباشرة
		   تُعطى أداة التمر في Backpack. لا تُعطى الأداة قبل الوصول، ومرة واحدة فقط.

	الأمان أثناء الطيران:
		• الحبة الطائرة تُسجَّل "قيد التسليم" في InventoryService، فإذا خرج
		  اللاعب أثناء الطيران تُحفظ ضمن أدواته ولا تضيع، ولا تُعطى مرة ثانية.
		• إذا مات اللاعب أثناء الطيران يختفي التمر وتُحجز الأداة له وتُعطى مع
		  شخصيته الجديدة (بدون فقدان أو تكرار).
		• حد أمان زمني (FlyMaxTime) لو تعطل شيء، يسلّم الأداة بنفس الطريقة الآمنة.

	ملاحظة أمنية: لا يوجد أي RemoteEvent لجمع التمر، فالحدث يأتي من
	ProximityPrompt.Triggered وهو حدث سيرفر لا يستطيع اللاعب تزويره بمكان
	أو حبة من اختياره.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local Runtime = require(script.Parent.Runtime)
local RateLimiter = require(script.Parent.RateLimiter)
local PalmTypes = require(script.Parent.PalmTypes)
local FarmService = require(script.Parent.FarmService)
local DateService = require(script.Parent.DateService)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)

local HarvestService = {}

local limiter = RateLimiter.new(Config.Dates.CollectCooldown)

------------------------------------------------------------------
-- نقطة الهدف على الشخصية ونصف عرض الجسم (للمس الحقيقي)
------------------------------------------------------------------
local function getCharacterTarget(player)
	local character, _, root = Util.getCharacterParts(player)
	if not character then
		return nil
	end
	-- نصف عرض الجسم أفقياً (HumanoidRootPart عرضه 2 عادة)
	local bodyRadius = math.max(root.Size.X, root.Size.Z) * 0.5
	return root.Position, bodyRadius, character
end

-- نصف حجم موديل التمر (حتى يُحسب اللمس من سطحه وليس من مركزه)
local function getModelRadius(model)
	local ok, size = pcall(function()
		local _, boundsSize = model:GetBoundingBox()
		return boundsSize
	end)
	if ok and size then
		return math.min(size.X, size.Y, size.Z) * 0.5
	end
	return 0.5
end

------------------------------------------------------------------
-- طيران موديل التمر نحو اللاعب حتى يلمسه
-- onFinish(arrived) يُستدعى مرة واحدة فقط
------------------------------------------------------------------
local function flyToPlayer(player, model, onFinish)
	local settings = Config.Dates

	-- فصل الموديل عن النخلة: لو حُذفت النخلة أثناء الطيران لا يتأثر
	model.Parent = Runtime.getPlayerFolder(player)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		elseif descendant:IsA("ProximityPrompt") then
			descendant:Destroy()
		end
	end

	local startPivot = model:GetPivot()
	local rotation = startPivot - startPivot.Position
	local startCenter = Util.getModelCenter(model)
	local pivotOffset = startPivot.Position - startCenter
	local modelRadius = getModelRadius(model)

	local position = startCenter     -- موقع التمر على المسار (بدون القوس)
	local speed = settings.FlyStartSpeed
	local traveled = 0
	local elapsed = 0
	local finished = false
	local absorbing = false
	local absorbElapsed = 0
	local connection

	local function finish(arrived)
		if finished then return end
		finished = true
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if model.Parent then
			model:Destroy()
		end
		onFinish(arrived)
	end

	connection = RunService.Heartbeat:Connect(function(deltaTime)
		-- خرج اللاعب: الأداة محفوظة مسبقاً كـ "قيد التسليم"
		if not player.Parent then
			finish(false)
			return
		end
		-- حُذف الموديل لأي سبب: نُكمل التسليم حتى لا يخسر اللاعب الحبة
		if not model.Parent then
			finish(false)
			return
		end

		elapsed += deltaTime
		if elapsed >= settings.FlyMaxTime then
			finish(false)
			return
		end

		local target, bodyRadius = getCharacterTarget(player)
		if not target then
			-- مات اللاعب أو لا توجد شخصية: تُحجز الأداة للشخصية القادمة
			finish(false)
			return
		end

		-- بعد اللمس: يلتصق التمر بالشخصية لحظة قصيرة ثم يختفي
		if absorbing then
			absorbElapsed += deltaTime
			model:PivotTo(CFrame.new(target + pivotOffset) * rotation)
			if absorbElapsed >= settings.FlyAbsorbTime then
				finish(true)
			end
			return
		end

		-- تحرك بسرعة متزايدة نحو الموقع الحالي للشخصية (ملاحقة مستمرة)
		speed = math.min(speed + settings.FlyAcceleration * deltaTime, settings.FlyMaxSpeed)
		local toTarget = target - position
		local remaining = toTarget.Magnitude
		local step = speed * deltaTime
		if step >= remaining then
			position = target
			traveled += remaining
			remaining = 0
		else
			position += toTarget.Unit * step
			traveled += step
			remaining -= step
		end

		-- قوس ناعم: أعلى نقطة في منتصف المسار ويتلاشى تماماً عند الوصول
		local progress = traveled / math.max(traveled + remaining, 1e-3)
		local arc = Vector3.new(0, settings.FlyArcHeight * math.sin(math.pi * progress), 0)
		local visual = position + arc

		model:PivotTo(CFrame.new(visual + pivotOffset) * rotation)

		-- اللمس الفعلي: سطح التمر وصل لجسم الشخصية
		local touchDistance = bodyRadius + modelRadius + settings.FlyTouchDistance
		if (visual - target).Magnitude <= touchDistance then
			absorbing = true
			absorbElapsed = 0
		end
	end)
end

------------------------------------------------------------------
-- التحقق وتنفيذ الجمع
------------------------------------------------------------------
function HarvestService.collect(player, plant, date)
	if not player or not player.Parent then return false end
	if not plant or not plant.alive then return false end
	if not date or date.collected then return false end

	-- لا جمع قبل اكتمال تحميل البيانات
	if not DataService.isReady(player) then
		Remotes.notify(player, "جاري تحميل بياناتك، انتظر لحظة")
		return false
	end

	-- الملكية
	if plant.userId ~= player.UserId then
		Remotes.notify(player, "هذه ليست مزرعتك")
		return false
	end
	if not FarmService.isOwner(player, plant.farmIndex) then
		return false
	end

	-- المرحلة الأخيرة لنوع هذه النخلة فقط
	local def = plant.typeDef or PalmTypes.getDefault()
	if not date.ripe or date.stage ~= PalmTypes.getFinalStage(def) then
		Remotes.notify(player, "التمر لم ينضج بعد")
		return false
	end

	if not date.model or not date.model.Parent then
		return false
	end

	-- تهدئة
	local allowed, reason = limiter:tryUse(player)
	if not allowed then
		if reason then Remotes.notify(player, reason) end
		return false
	end

	-- المسافة
	local _, _, root = Util.getCharacterParts(player)
	if not root then
		return false
	end
	local center = Util.getModelCenter(date.model)
	if (center - root.Position).Magnitude > Config.Dates.HarvestDistance + 5 then
		Remotes.notify(player, "أنت بعيد عن التمر")
		return false
	end

	-- أداة التمر الخاصة بهذا النوع
	local toolName = def.dateTool
	if not InventoryService.hasTemplate(toolName) then
		warn(("[HarvestService] الأداة %s غير موجودة في ServerStorage"):format(toolName))
		Remotes.notify(player, "أداة التمر غير متوفرة حالياً")
		return false
	end

	-- 1) تعليم الحبة كمجموعة وحذف زر التفاعل قبل أي شيء (منع الجمع المزدوج)
	date.collected = true
	if date.prompt then
		date.prompt.Enabled = false
		date.prompt:Destroy()
		date.prompt = nil
	end

	-- 2) تحرير المكان على النخلة مع الاحتفاظ بالموديل للطيران
	local flyingModel = DateService.releaseDate(plant, date, true)

	-- 3) تسجيل الأداة "قيد التسليم" (تُحفظ لو خرج اللاعب أثناء الطيران)
	InventoryService.addPending(player, toolName)

	local function deliver()
		InventoryService.deliverPending(player, toolName)
	end

	-- 4) الطيران ثم التسليم بعد اللمس
	if flyingModel then
		flyToPlayer(player, flyingModel, deliver)
	else
		deliver()
	end

	return true
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function HarvestService.init()
	for _, def in ipairs(PalmTypes.getPlantable()) do
		if not InventoryService.hasTemplate(def.dateTool) then
			warn(("[HarvestService] أداة التمر %s غير موجودة في ServerStorage"):format(def.dateTool))
		end
	end

	-- حقن المعالج في نظام التمر (بدون تبعية دائرية)
	DateService.OnPromptTriggered = function(player, plant, date)
		HarvestService.collect(player, plant, date)
	end

	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
	end)
end

return HarvestService
```

---

## 12. Remotes (معدّل)
📍 `ServerScriptService > Modules > Remotes` **(ModuleScript)**

```lua
--[[
	Remotes  (ModuleScript)
	المكان: ServerScriptService > Modules > Remotes

	ينشئ مجلد RemoteEvents داخل ReplicatedStorage وكل الأحداث المطلوبة
	تلقائياً عند بدء السيرفر، فلا حاجة لإنشائها يدوياً في الاستوديو.

	الاستخدام من السيرفر:  Remotes.get(RemoteNames.PlantSapling)
	الاستخدام من العميل:   يبحث عن المجلد ثم الحدث بـ WaitForChild
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("RemoteNames"))

local Remotes = {}

local folder
local cache = {}

local function ensureEvent(name)
	local existing = folder:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		cache[name] = existing
		return existing
	end
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = folder
	cache[name] = event
	return event
end

function Remotes.init()
	if folder then
		return folder
	end

	folder = ReplicatedStorage:FindFirstChild(RemoteNames.Folder)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = RemoteNames.Folder
		folder.Parent = ReplicatedStorage
	end

	ensureEvent(RemoteNames.PlantSapling)
	ensureEvent(RemoteNames.RequestTeleport)
	ensureEvent(RemoteNames.RemovePalm)
	ensureEvent(RemoteNames.BuySeed)
	ensureEvent(RemoteNames.SellDates)
	ensureEvent(RemoteNames.StartMission)
	ensureEvent(RemoteNames.FarmAssigned)
	ensureEvent(RemoteNames.Notify)
	ensureEvent(RemoteNames.OpenGui)

	return folder
end

function Remotes.get(name)
	assert(folder, "Remotes.init() لم يتم تنفيذه بعد")
	local event = cache[name] or folder:FindFirstChild(name)
	assert(event, "RemoteEvent غير موجود: " .. tostring(name))
	cache[name] = event
	return event
end

-- إرسال رسالة قصيرة للاعب (نجاح أو سبب الرفض)
function Remotes.notify(player, message)
	if not player or not player.Parent then
		return
	end
	Remotes.get(RemoteNames.Notify):FireClient(player, message)
end

return Remotes
```

---

## 13. PalmFarmBootstrap (معدّل)
📍 `ServerScriptService > PalmFarmBootstrap` **(Script)**

```lua
--[[
	PalmFarmBootstrap  (Script - عادي وليس ModuleScript)
	المكان: ServerScriptService > PalmFarmBootstrap

	نقطة تشغيل واحدة لكل أنظمة السيرفر.
	كل نظام موجود في ModuleScript مستقل داخل ServerScriptService > Modules،
	وهذا السكربت يتولى الترتيب الصحيح للتهيئة فقط:

		1) Remotes   : إنشاء مجلد RemoteEvents والأحداث داخل ReplicatedStorage
		2) Runtime   : إنشاء مجلد الأشياء المؤقتة في Workspace
		3) FarmService : توزيع المزارع
		4) TeleportService : أزرار الانتقال
		5) DateService / PalmGrowthService : النمو
		6) PlantingService : الزراعة
		7) HarvestService : جمع التمر (طيران التمر نحو اللاعب)
		7.5) ShovelService : حذف النخيل بالمجرفة
		8) InventoryService : حفظ واسترجاع الأدوات والبذور
		8.1) MoneyService : الفلوس
		8.2) ShopService : متجر البذور والمخزون الموحّد
		8.3) SellService : بيع التمر
		8.4) SecretMissionService : المهمة السرية (العود الضايع ← بذرة نخلة العود)
		9) DataService : الحفظ في DataStore واسترجاع تقدّم اللاعب

	أنواع النخيل في PalmTypes، وإعدادات المتجر في ShopConfig، وإعدادات المهمة السرية
	في MissionConfig (ModuleScripts بدون init).

	لإضافة نظام جديد مستقبلاً: أنشئ ModuleScript داخل Modules يحتوي دالة init()
	ثم أضف سطراً واحداً في القائمة أدناه. لا حاجة لتعديل أي نظام آخر.
]]

local ServerScriptService = game:GetService("ServerScriptService")
local Modules = ServerScriptService:WaitForChild("Modules")

-- بذرة عشوائية مختلفة لكل سيرفر
math.randomseed(os.clock() * 1e6 % 2 ^ 31)

local Remotes = require(Modules:WaitForChild("Remotes"))
local Runtime = require(Modules:WaitForChild("Runtime"))

-- يجب أن تُنشأ الـ RemoteEvents ومجلدات التشغيل قبل أي نظام آخر
Remotes.init()
Runtime.init()

local systems = {
	{ name = "FarmService",       module = require(Modules:WaitForChild("FarmService")) },
	{ name = "TeleportService",   module = require(Modules:WaitForChild("TeleportService")) },
	{ name = "DateService",       module = require(Modules:WaitForChild("DateService")) },
	{ name = "PalmGrowthService", module = require(Modules:WaitForChild("PalmGrowthService")) },
	{ name = "PlantingService",   module = require(Modules:WaitForChild("PlantingService")) },
	{ name = "HarvestService",    module = require(Modules:WaitForChild("HarvestService")) },
	{ name = "ShovelService",     module = require(Modules:WaitForChild("ShovelService")) },
	{ name = "InventoryService",  module = require(Modules:WaitForChild("InventoryService")) },
	{ name = "MoneyService",      module = require(Modules:WaitForChild("MoneyService")) },
	{ name = "ShopService",       module = require(Modules:WaitForChild("ShopService")) },
	{ name = "SellService",       module = require(Modules:WaitForChild("SellService")) },
	-- قبل DataService حتى يُسجَّل قسم حفظ المهمة قبل تحميل أي لاعب
	{ name = "SecretMissionService", module = require(Modules:WaitForChild("SecretMissionService")) },
	-- DataService آخر نظام: يحمّل البيانات ثم يسترجع النخلات والأدوات
	{ name = "DataService",       module = require(Modules:WaitForChild("DataService")) },
}

for _, system in ipairs(systems) do
	if type(system.module.init) == "function" then
		local ok, err = pcall(system.module.init)
		if ok then
			print(("[PalmFarm] تم تشغيل %s"):format(system.name))
		else
			warn(("[PalmFarm] فشل تشغيل %s: %s"):format(system.name, tostring(err)))
		end
	end
end

print("[PalmFarm] النظام جاهز")
```

---

## 14. RemoteNames (معدّل)
📍 `ReplicatedStorage > SharedModules > RemoteNames` **(ModuleScript)**

```lua
--[[
	RemoteNames  (ModuleScript)
	المكان: ReplicatedStorage > SharedModules > RemoteNames

	أسماء مجلد وأحداث RemoteEvents المستخدمة بين السيرفر والعميل.
	هذا الملف هو المصدر الوحيد للأسماء، لذلك أي تعديل يتم من هنا فقط.
	يقوم السيرفر بإنشاء الأحداث تلقائياً عند بدء اللعبة (انظر Modules/Remotes).
]]

local RemoteNames = {}

-- اسم المجلد الذي يحتوي كل الـ RemoteEvents داخل ReplicatedStorage
RemoteNames.Folder = "RemoteEvents"

-- أحداث يرسلها العميل إلى السيرفر
RemoteNames.PlantSapling   = "PlantSapling"    -- طلب زراعة نخلة
RemoteNames.RequestTeleport = "RequestTeleport" -- طلب انتقال
RemoteNames.RemovePalm      = "RemovePalm"      -- طلب حذف نخلة بالمجرفة (يرسل رقم النخلة فقط)
RemoteNames.BuySeed         = "BuySeed"         -- طلب شراء بذرة (يرسل رقم الزر فقط 1..5)
RemoteNames.SellDates       = "SellDates"       -- طلب بيع التمر (يرسل "all" أو "held" فقط)
RemoteNames.StartMission    = "StartMission"    -- طلب بدء المهمة السرية (بدون أي بيانات)

-- أحداث يرسلها السيرفر إلى العميل
RemoteNames.FarmAssigned = "FarmAssigned" -- إبلاغ اللاعب برقم مزرعته
RemoteNames.Notify       = "Notify"       -- رسالة قصيرة للاعب (نجاح / رفض)
RemoteNames.OpenGui      = "OpenGui"      -- فتح واجهة (المتجر / البيع) بعد ضغط ProximityPrompt

-- الواجهات التي يمكن للسيرفر فتحها عبر OpenGui
RemoteNames.GuiKinds = {
	Shop = "Shop",
	Sell = "Sell",
	Mission        = "Mission",        -- فتح واجهة المهمة السرية (SecrQw > SecrFrame)
	MissionStarted = "MissionStarted", -- بدأت المهمة بنجاح: إغلاق الواجهة وإظهار SecrNsQw
}

-- أنواع البيع المسموح بها في SellDates
RemoteNames.SellModes = {
	All  = "all",
	Held = "held",
}

-- وجهات الانتقال المسموح بها (يتم التحقق منها في السيرفر أيضاً)
RemoteNames.TeleportTargets = {
	Farm = "farm",
	Shop = "shop",
	Sell = "sell",
}

return RemoteNames
```

---

## 15. SharedConfig (معدّل)
📍 `ReplicatedStorage > SharedModules > SharedConfig` **(ModuleScript)**

```lua
--[[
	SharedConfig  (ModuleScript)
	المكان: ReplicatedStorage > SharedModules > SharedConfig

	إعدادات يحتاجها العميل والسيرفر معاً.
	ملاحظة مهمة: القيم الحساسة (الأوقات، المسافات، الحدود، الأسعار) موجودة في
	ServerScriptService > Modules (Config / PalmTypes / ShopConfig) ويتم التحقق منها في السيرفر.
	القيم هنا للواجهة فقط ولا يُعتمد عليها في الحماية.
]]

local SharedConfig = {}

-- أسماء الواجهة الموجودة في StarterGui (لا تُغيّر)
SharedConfig.Gui = {
	ScreenGui = "TleGui",
	Frame     = "TleFrame",
	FarmButton = "MzrTle",
	ShopButton = "BayTle",
	SellButton = "SellTle",
}

-- واجهة المتجر
SharedConfig.ShopGui = {
	ScreenGui    = "ShopGui",
	Frame        = "ImageFrame",
	CloseButton  = "CloseShop",
	List         = "NojlFrame",
	Timer        = "GtReShop",
	ItemCount    = 5,          -- BayTle1..5 و Stock1..5
	ButtonPrefix = "BayTle",
	StockPrefix  = "Stock",
	PromptPart   = "BayPat",   -- للإغلاق التلقائي عند الابتعاد فقط
}

-- واجهة الفلوس
SharedConfig.MoneyGui = {
	ScreenGui = "MonyGui",
	Frame     = "MonyFrame",
	Text      = "MonyText",
}

-- واجهة البيع
SharedConfig.SellGui = {
	ScreenGui  = "SellItemTm",
	Frame      = "SellFrame",
	SellAll    = "SellZr1",
	SellHeld   = "SellZr2",
	Close      = "SellZr3",
	Text       = "SellNs",
	PromptName = "SellGui2",  -- للإغلاق التلقائي عند الابتعاد فقط
}

-- نصوص المتجر
SharedConfig.ShopText = {
	StockFormat   = "المخزون: %d",
	OutOfStock    = "نفد المخزون",
	Unavailable   = "غير متوفر",
	TimerFormat   = "%d:%02d", -- 5:00 ثم 4:59 ...
}

-- مجلد حالة المتجر الموحدة داخل ReplicatedStorage (ينشئه السيرفر، العميل يقرأ فقط)
SharedConfig.ShopStateFolder = "PalmShopState"

-- خاصية الرصيد على اللاعب (يضبطها السيرفر فقط)
SharedConfig.MoneyAttribute = "Money"

-- خاصية على الأدوات التي يعطيها السيرفر: "Seed" للبذور، "Date" للتمر
SharedConfig.ToolKindAttribute = "PF_Kind"

-- اسم أداة الزراعة الأولى (نفس الاسم الموجود في ServerStorage)
SharedConfig.SaplingToolName = "النخلة الاصيلة"

-- اسم أداة المجرفة (نفس الاسم الموجود في ServerStorage)
SharedConfig.ShovelToolName = "المجرفة"

-- مجلد النخلات المزروعة في Workspace (ينشئه السيرفر)
SharedConfig.RuntimeFolderName = "PalmFarmRuntime"

-- إعدادات واجهة المجرفة (للعرض فقط، الحماية في السيرفر)
SharedConfig.ShovelClientCooldown = 0.3
SharedConfig.ShovelRayDistance    = 500
SharedConfig.ShovelHitboxColor    = Color3.fromRGB(255, 40, 40) -- لون تحديد النخلة (Highlight)
SharedConfig.ShovelHighlightFillTransparency    = 0.45
SharedConfig.ShovelHighlightOutlineTransparency = 0
SharedConfig.ShovelHighlightAlwaysOnTop         = false -- true = يظهر التحديد حتى خلف الجدران

-- تهدئة من جهة العميل فقط لتقليل الطلبات (الحماية الحقيقية في السيرفر)
SharedConfig.ClientTeleportCooldown = 0.5 -- كولداون أزرار MzrTle و BayTle و SellTle
SharedConfig.ClientPlantCooldown    = 1.5
SharedConfig.ClientBuyCooldown      = 0.4
SharedConfig.ClientSellCooldown     = 0.6

-- إغلاق واجهة المتجر/البيع تلقائياً إذا ابتعد اللاعب (0 = بدون إغلاق تلقائي)
SharedConfig.AutoCloseDistance = 35

-- أنميشن واجهة البيع
SharedConfig.SellAnimation = {
	WordDelay      = 0.12, -- بين كل كلمة وأخرى
	TextFadeTime   = 0.25,
	ButtonDelay    = 0.12, -- بين ظهور كل زر وآخر
	ButtonTime     = 0.3,
	ButtonOffsetY  = 12,   -- الأزرار تصعد هذه المسافة (بكسل) أثناء ظهورها
}

------------------------------------------------------------------
-- التحديث الخامس
------------------------------------------------------------------

-- نافذة تأكيد حذف النخلة بالمجرفة
SharedConfig.ShovelConfirmGui = {
	ScreenGui = "MgaGui",
	Frame     = "MgaFrame",
	Confirm   = "MgaButt1", -- تأكيد الحذف
	Cancel    = "MgaButt2", -- إلغاء
}

-- واجهة المهمة السرية
SharedConfig.MissionGui = {
	ScreenGui    = "SecrQw",
	Frame        = "SecrFrame",
	StartButton  = "SecrZr1",  -- بدء المهمة (السيرفر يتحقق ويخصم 150,000)
	CloseButton  = "SecrZr2",  -- إغلاق فقط
	Text         = "SecrNs",   -- نص المهمة (يُكتب حرفاً حرفاً)
	StartedLabel = "SecrNsQw", -- إشعار بدء المهمة
	PromptPart   = "MhmtPart", -- للإغلاق التلقائي عند الابتعاد فقط
}

-- أنميشن واجهة المهمة
SharedConfig.MissionAnimation = {
	CharDelay       = 0.035, -- بين كل حرف وآخر (SecrNs)
	NotifyCharDelay = 0.04,  -- بين كل حرف وآخر (SecrNsQw)
	NotifyHold      = 7,     -- يبقى الإشعار 7 ثوانٍ بعد اكتمال الكتابة
	NotifyFadeTime  = 0.6,   -- ثم يختفي تدريجياً
	ButtonDelay     = 0.12,  -- بين ظهور كل زر وآخر
	ButtonTime      = 0.3,
	ButtonOffsetY   = 12,
}

-- مجلد عوود المهمة في Workspace (ينشئه السيرفر؛ كل لاعب يرى عوده فقط)
SharedConfig.MissionRuntimeFolderName = "SecretMissionRuntime"
SharedConfig.ClientMissionCooldown    = 1

-- زر إخفاء نخلات اللاعبين الآخرين (محلي فقط، لا يُحفظ ولا يغيّر العالم)
SharedConfig.HideOthersToggle = {
	ScreenGui   = "TleGui",
	Button      = "AfaAln11",
	TextShown   = "إخفاء نخلات الآخرين",
	TextHidden  = "إظهار نخلات الآخرين",
	ColorShown  = Color3.fromRGB(60, 140, 70),  -- النخلات ظاهرة
	ColorHidden = Color3.fromRGB(170, 55, 55),  -- النخلات مخفية
	Attribute   = "PF_HideOthers",              -- خاصية محلية على اللاعب (عند العميل فقط)
}

-- عداد وقت النمو (عند تمرير الماوس أو الضغط على النخلة/التمر)
SharedConfig.GrowthTimer = {
	MaxDistance    = 120,  -- أقصى مسافة بين الكاميرا والهدف
	TapShowTime    = 6,    -- على الجوال: يبقى العداد ظاهراً هذه المدة بعد الضغط
	UpdateInterval = 1,    -- تحديث النص كل ثانية
	PalmFormat     = "اكتمال النخلة: %s",
	DateFormat     = "التمر %d/%d — المرحلة التالية: %s",
	TextColor      = Color3.fromRGB(255, 255, 255),
	StrokeColor    = Color3.fromRGB(0, 0, 0),
	BackColor      = Color3.fromRGB(25, 25, 25),
	BackTransparency = 0.35,
}

return SharedConfig
```

---

## 16. ShovelClient (معدّل)
📍 `StarterPlayer > StarterPlayerScripts > ShovelClient` **(LocalScript)**

```lua
--[[
	ShovelClient  (LocalScript)
	المكان: StarterPlayer > StarterPlayerScripts > ShovelClient

	واجهة المجرفة من جهة العميل:
		• يعمل فقط أثناء إمساك أداة "المجرفة".
		• عند توجيه المؤشر نحو نخلة مزروعة يملكها اللاعب تظهر النخلة نفسها
		  باللون الأحمر (Highlight) بشكلها الحقيقي وأجزائها، بدون أي مربعات.
		• التحديد ينتقل للنخلة التي يشير إليها اللاعب.
		• يختفي التحديد عند عدم الإشارة إلى نخلة أو عند ترك المجرفة.
		• التحديد محلي (يراه اللاعب فقط) ولا يؤثر على التصادم أو الحركة.
		• لا يظهر على نخلات اللاعبين الآخرين ولا على الأشجار أو أي موديلات أخرى:
		  البحث يتم فقط داخل مجلد النخلات المزروعة PalmFarmRuntime.
		• عند الضغط على النخلة المحددة تظهر نافذة التأكيد (MgaGui > MgaFrame):
			- MgaButt1 : تأكيد الحذف → يرسل رقم النخلة فقط للسيرفر، والسيرفر يتحقق ويحذف ويحفظ.
			- MgaButt2 : إلغاء → إغلاق النافذة فقط.
		• نافذة واحدة فقط في نفس الوقت، والنخلة المختارة تبقى محددة أثناء فتحها.
		• إذا حُذفت النخلة أو أصبحت غير صالحة أثناء فتح النافذة، أو ترك اللاعب المجرفة،
		  تُغلق النافذة ولا يُرسل أي طلب حذف.
		• الحماية الحقيقية في ShovelService (الملكية، المسافة، المجرفة ممسوكة، التهدئة).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))

local remotesFolder = ReplicatedStorage:WaitForChild(RemoteNames.Folder)
local removePalmRemote = remotesFolder:WaitForChild(RemoteNames.RemovePalm)

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local playerGui = player:WaitForChild("PlayerGui")
local confirmNames = SharedConfig.ShovelConfirmGui

local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Include

local highlight         -- تحديد النخلة باللون الأحمر
local currentPlantId    -- النخلة المستهدفة حالياً
local currentModel
local renderConnection
local equippedCount = 0 -- عدد المجارف الممسوكة (عادة 0 أو 1)
local lastSend = 0
local toolConnections = {}

-- نافذة التأكيد
local confirmFrame       -- MgaFrame الحالي (يُعاد ربطه إذا أُعيد إنشاء الواجهة)
local confirmOpen = false
local selectedPlantId    -- النخلة المختارة للحذف
local selectedModel
local boundFrames = setmetatable({}, { __mode = "k" })

------------------------------------------------------------------
-- تحديد النخلة (Highlight أحمر يغطي شكلها الحقيقي)
------------------------------------------------------------------
local highlightDestroyed = true

local function ensureHighlight()
	-- إذا حُذف مع نخلة سابقة نُنشئ واحداً جديداً
	if highlight and not highlightDestroyed then
		return highlight
	end

	local created = Instance.new("Highlight")
	created.Name = "PalmShovelHighlight"
	created.FillColor = SharedConfig.ShovelHitboxColor
	created.OutlineColor = SharedConfig.ShovelHitboxColor
	created.FillTransparency = SharedConfig.ShovelHighlightFillTransparency
	created.OutlineTransparency = SharedConfig.ShovelHighlightOutlineTransparency
	created.DepthMode = SharedConfig.ShovelHighlightAlwaysOnTop
		and Enum.HighlightDepthMode.AlwaysOnTop
		or Enum.HighlightDepthMode.Occluded
	created.Enabled = false
	created.Destroying:Connect(function()
		if highlight == created then
			highlightDestroyed = true
		end
	end)

	highlight = created
	highlightDestroyed = false
	return created
end

local function hideHighlight()
	currentPlantId = nil
	currentModel = nil
	if highlight and not highlightDestroyed then
		highlight.Enabled = false
		highlight.Adornee = nil
		-- لا نتركه داخل نخلة قد تُحذف
		pcall(function() highlight.Parent = nil end)
	end
end

local function showHighlight(model, plantId)
	local current = ensureHighlight()
	if currentModel ~= model or current.Adornee ~= model or current.Parent ~= model then
		-- داخل موديل النخلة نفسه (نسخة محلية لا تنتقل للسيرفر)
		local ok = pcall(function()
			current.Adornee = model
			current.Parent = model
		end)
		if not ok then
			highlightDestroyed = true
			current = ensureHighlight()
			current.Adornee = model
			current.Parent = model
		end
	end
	current.Enabled = true
	currentModel = model
	currentPlantId = plantId
end

------------------------------------------------------------------
-- إيجاد النخلة من البارت الذي يشير إليه المؤشر
------------------------------------------------------------------
local function findPalmFromPart(part, runtimeFolder)
	local node = part
	while node and node ~= runtimeFolder and node ~= Workspace do
		-- مجلد النخلة (Plant_<id>) يحمل PlantId و OwnerUserId
		if node:IsA("Folder") and node:GetAttribute("PlantId") ~= nil then
			if node:GetAttribute("OwnerUserId") ~= player.UserId then
				return nil -- نخلة لاعب آخر: لا تحديد
			end
			for _, child in ipairs(node:GetChildren()) do
				-- موديل النخلة (وليس موديل تمر)
				if child:IsA("Model") and child:GetAttribute("PlantId") ~= nil and child:GetAttribute("DateSlot") == nil then
					return child, node:GetAttribute("PlantId")
				end
			end
			return nil
		end
		node = node.Parent
	end
	return nil
end

local closeConfirm -- (معرّفة أدناه)

-- هل النخلة المختارة ما زالت موجودة وملك اللاعب؟
local function isSelectionValid()
	if not selectedModel or type(selectedPlantId) ~= "number" then
		return false
	end
	local runtimeFolder = Workspace:FindFirstChild(SharedConfig.RuntimeFolderName)
	if not runtimeFolder or not selectedModel.Parent or not selectedModel:IsDescendantOf(runtimeFolder) then
		return false
	end
	local plantFolder = selectedModel.Parent
	return plantFolder:GetAttribute("PlantId") == selectedPlantId
		and plantFolder:GetAttribute("OwnerUserId") == player.UserId
end

local function updateTarget()
	-- أثناء فتح نافذة التأكيد يبقى التحديد على النخلة المختارة فقط
	if confirmOpen then
		if isSelectionValid() then
			showHighlight(selectedModel, selectedPlantId)
		else
			closeConfirm()
		end
		return
	end

	local runtimeFolder = Workspace:FindFirstChild(SharedConfig.RuntimeFolderName)
	if not runtimeFolder then
		hideHighlight()
		return
	end

	raycastParams.FilterDescendantsInstances = { runtimeFolder }
	local ray = mouse.UnitRay
	local result = Workspace:Raycast(ray.Origin, ray.Direction * SharedConfig.ShovelRayDistance, raycastParams)

	if result and result.Instance then
		local model, plantId = findPalmFromPart(result.Instance, runtimeFolder)
		if model and model.Parent and type(plantId) == "number" then
			showHighlight(model, plantId)
			return
		end
	end

	hideHighlight()
end

------------------------------------------------------------------
-- تشغيل/إيقاف التحديد (يعمل فقط أثناء إمساك المجرفة)
------------------------------------------------------------------
local function startTargeting()
	equippedCount += 1
	if renderConnection then return end
	renderConnection = RunService.RenderStepped:Connect(updateTarget)
end

local function stopTargeting()
	equippedCount = math.max(0, equippedCount - 1)
	if equippedCount > 0 then return end
	if renderConnection then
		renderConnection:Disconnect()
		renderConnection = nil
	end
	-- ترك المجرفة يلغي نافذة التأكيد
	closeConfirm()
	hideHighlight()
end

------------------------------------------------------------------
-- نافذة التأكيد (MgaGui > MgaFrame)
------------------------------------------------------------------
local function getConfirmFrame()
	if confirmFrame and confirmFrame.Parent and confirmFrame:IsDescendantOf(playerGui) then
		return confirmFrame
	end
	local screenGui = playerGui:FindFirstChild(confirmNames.ScreenGui)
	local frame = screenGui and screenGui:FindFirstChild(confirmNames.Frame, true)
	if frame and frame:IsA("GuiObject") then
		confirmFrame = frame
		return frame
	end
	return nil
end

closeConfirm = function()
	confirmOpen = false
	selectedPlantId = nil
	selectedModel = nil
	local frame = getConfirmFrame()
	if frame then
		frame.Visible = false
	end
end

local function openConfirm(model, plantId)
	-- نافذة واحدة فقط: لا تُفتح أخرى أثناء فتح الحالية
	if confirmOpen then
		return
	end
	local frame = getConfirmFrame()
	if not frame then
		warn("[ShovelClient] لم يتم العثور على MgaGui > MgaFrame")
		return
	end
	selectedModel = model
	selectedPlantId = plantId
	confirmOpen = true
	-- الواجهة يجب أن تكون مفعّلة حتى تظهر النافذة
	local screenGui = frame:FindFirstAncestorWhichIsA("ScreenGui")
	if screenGui then
		screenGui.Enabled = true
	end
	frame.Visible = true
	showHighlight(model, plantId)
end

local function onConfirm()
	if not confirmOpen then
		return
	end
	local plantId = selectedPlantId
	local valid = isSelectionValid() and equippedCount > 0
	closeConfirm()
	if not valid then
		return -- النخلة لم تعد صالحة: لا حذف
	end
	local now = os.clock()
	if now - lastSend < SharedConfig.ShovelClientCooldown then
		return
	end
	lastSend = now
	-- رقم النخلة فقط؛ السيرفر يتحقق من كل شيء ويحذف ويحفظ
	removePalmRemote:FireServer(plantId)
end

local function onCancel()
	closeConfirm()
end

local function bindConfirmFrame(frame)
	if boundFrames[frame] then
		return
	end
	local confirmButton = frame:FindFirstChild(confirmNames.Confirm, true)
	local cancelButton = frame:FindFirstChild(confirmNames.Cancel, true)
	if not (confirmButton and confirmButton:IsA("GuiButton")) or not (cancelButton and cancelButton:IsA("GuiButton")) then
		warn("[ShovelClient] لم يتم العثور على MgaButt1 أو MgaButt2 داخل MgaFrame")
		return
	end
	boundFrames[frame] = true
	frame.Visible = false
	confirmButton.Activated:Connect(onConfirm)
	cancelButton.Activated:Connect(onCancel)
end

local function tryBindConfirm()
	local frame = getConfirmFrame()
	if frame then
		bindConfirmFrame(frame)
	end
end

-- الواجهة قد تُنسخ بعد هذا السكربت أو تُعاد عند كل ظهور (ResetOnSpawn)
playerGui.ChildAdded:Connect(function(child)
	if child.Name == confirmNames.ScreenGui then
		confirmFrame = nil
		task.defer(function()
			-- واجهة جديدة: أي نافذة سابقة أُغلقت معها
			confirmOpen = false
			selectedPlantId = nil
			selectedModel = nil
			child:WaitForChild(confirmNames.Frame, 10)
			tryBindConfirm()
		end)
	end
end)
task.spawn(function()
	local screenGui = playerGui:WaitForChild(confirmNames.ScreenGui, 30)
	if screenGui then
		screenGui:WaitForChild(confirmNames.Frame, 10)
		tryBindConfirm()
	else
		warn("[ShovelClient] لم يتم العثور على StarterGui > MgaGui")
	end
end)

local function onActivated()
	-- أثناء فتح نافذة التأكيد لا يتم اختيار نخلة أخرى
	if confirmOpen then
		return
	end
	-- تحديث فوري (مهم للجوال: المكان الذي تم الضغط عليه)
	updateTarget()
	if not currentPlantId or not currentModel then
		return
	end
	tryBindConfirm()
	openConfirm(currentModel, currentPlantId)
end

------------------------------------------------------------------
-- مراقبة أداة المجرفة
------------------------------------------------------------------
local function watchTool(tool)
	if not tool:IsA("Tool") or tool.Name ~= SharedConfig.ShovelToolName then
		return
	end
	if toolConnections[tool] then
		return
	end

	local isEquipped = false
	local connections = {}

	table.insert(connections, tool.Equipped:Connect(function()
		if isEquipped then return end
		isEquipped = true
		startTargeting()
	end))
	table.insert(connections, tool.Unequipped:Connect(function()
		if not isEquipped then return end
		isEquipped = false
		stopTargeting()
	end))
	table.insert(connections, tool.Activated:Connect(onActivated))
	table.insert(connections, tool.Destroying:Connect(function()
		if isEquipped then
			isEquipped = false
			stopTargeting()
		end
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		toolConnections[tool] = nil
	end))

	toolConnections[tool] = connections
end

local function watchContainer(container)
	if not container then return end
	for _, child in ipairs(container:GetChildren()) do
		watchTool(child)
	end
	container.ChildAdded:Connect(watchTool)
end

local function onCharacter(character)
	-- شخصية جديدة: إيقاف أي تحديد سابق وإغلاق نافذة التأكيد
	closeConfirm()
	equippedCount = 0
	if renderConnection then
		renderConnection:Disconnect()
		renderConnection = nil
	end
	hideHighlight()

	watchContainer(character)
	watchContainer(player:FindFirstChildOfClass("Backpack"))
end

player.ChildAdded:Connect(function(child)
	if child:IsA("Backpack") then
		watchContainer(child)
	end
end)

if player.Character then
	onCharacter(player.Character)
end
player.CharacterAdded:Connect(onCharacter)
```

---

## 17. GrowthTimerClient (جديد)
📍 `StarterPlayer > StarterPlayerScripts > GrowthTimerClient` **(LocalScript)**

```lua
--[[
	GrowthTimerClient  (LocalScript)  ← جديد
	المكان: StarterPlayer > StarterPlayerScripts > GrowthTimerClient

	عداد تنازلي للنخلة والتمر أثناء النمو:
		• الكمبيوتر   : يظهر عند تمرير الماوس فوق النخلة أو حبة التمر.
		• الجوال/التابلت: يظهر عند الضغط على النخلة أو حبة التمر، ويبقى لحظات ثم يختفي.
		• النخلة : الوقت المتبقي حتى اكتمال نموها (خاصية GrowthEndAt من السيرفر).
		• التمر  : المرحلة الحالية والوقت المتبقي للمرحلة التالية (خاصية StageDueAt من السيرفر).
		• يتحدث كل ثانية، ويختفي تلقائياً عند اكتمال النمو أو نضج التمر.

	الأوقات يكتبها السيرفر بساعة Workspace:GetServerTimeNow() (نفس الساعة عند كل
	اللاعبين)، فالعداد لا يعتمد على ساعة جهاز اللاعب.
	للعرض فقط: لا يرسل أي شيء للسيرفر.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))

local settings = SharedConfig.GrowthTimer
local hideAttribute = SharedConfig.HideOthersToggle.Attribute

local player = Players.LocalPlayer

local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Exclude
raycastParams.IgnoreWater = true

------------------------------------------------------------------
-- BillboardGui واحد فقط يُنقل للهدف الحالي
------------------------------------------------------------------
local billboard = Instance.new("BillboardGui")
billboard.Name = "PalmGrowthTimer"
billboard.AlwaysOnTop = true
billboard.LightInfluence = 0
billboard.Size = UDim2.fromOffset(190, 34)
billboard.StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0)
billboard.MaxDistance = settings.MaxDistance
billboard.ResetOnSpawn = false
billboard.Enabled = false

local background = Instance.new("Frame")
background.Name = "Background"
background.Size = UDim2.fromScale(1, 1)
background.BackgroundColor3 = settings.BackColor
background.BackgroundTransparency = settings.BackTransparency
background.BorderSizePixel = 0
background.Parent = billboard

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = background

local label = Instance.new("TextLabel")
label.Name = "TimerText"
label.BackgroundTransparency = 1
label.Size = UDim2.new(1, -10, 1, -4)
label.Position = UDim2.fromOffset(5, 2)
label.Font = Enum.Font.GothamBold
label.TextScaled = true
label.TextColor3 = settings.TextColor
label.TextStrokeColor3 = settings.StrokeColor
label.TextStrokeTransparency = 0.4
label.Text = ""
label.Parent = background

local sizeLimit = Instance.new("UITextSizeConstraint")
sizeLimit.MaxTextSize = 18
sizeLimit.MinTextSize = 8
sizeLimit.Parent = label

billboard.Parent = player:WaitForChild("PlayerGui")

------------------------------------------------------------------
-- الحالة
------------------------------------------------------------------
local hoverTarget        -- الهدف تحت الماوس (كمبيوتر)
local tapTarget          -- الهدف الذي ضُغط عليه (جوال)
local tapExpiresAt = 0
local tapFolder          -- مجلد النخلة ومكان الحبة (لمتابعة نفس الحبة بعد تغيّر مرحلتها)
local tapSlot
local shownTarget
local lastTextUpdate = 0
local lastHoverCheck = 0
local HOVER_CHECK_INTERVAL = 0.1 -- فحص الماوس 10 مرات في الثانية (خفيف)

local function formatTime(seconds)
	seconds = math.max(0, math.ceil(seconds))
	local hours = math.floor(seconds / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	local secs = seconds % 60
	if hours > 0 then
		return string.format("%d:%02d:%02d", hours, minutes, secs)
	end
	return string.format("%d:%02d", minutes, secs)
end

------------------------------------------------------------------
-- إيجاد النخلة أو حبة التمر من البارت
------------------------------------------------------------------
local function getRuntimeFolder()
	return Workspace:FindFirstChild(SharedConfig.RuntimeFolderName)
end

-- يعيد موديل النخلة أو موديل التمر (أو nil)
local function findTarget(part)
	local runtimeFolder = getRuntimeFolder()
	if not runtimeFolder or not part or not part:IsDescendantOf(runtimeFolder) then
		return nil
	end

	local node = part
	local found
	while node and node ~= runtimeFolder do
		if node:IsA("Model") and node:GetAttribute("PlantId") ~= nil then
			found = node
		end
		if node:IsA("Folder") and node:GetAttribute("PlantId") ~= nil then
			-- نخلات الآخرين المخفية بزر الإخفاء لا يظهر لها عداد
			if player:GetAttribute(hideAttribute) == true and node:GetAttribute("OwnerUserId") ~= player.UserId then
				return nil
			end
			break
		end
		node = node.Parent
	end
	return found
end

-- النص والوقت المتبقي، أو nil إذا كان الهدف مكتمل النمو
local function getTimerText(model)
	if not model or not model.Parent then
		return nil
	end
	local now = Workspace:GetServerTimeNow()

	if model:GetAttribute("DateSlot") ~= nil then
		local stage = model:GetAttribute("DateStage")
		local stages = model:GetAttribute("DateStages")
		local dueAt = model:GetAttribute("StageDueAt")
		if type(stage) ~= "number" or type(stages) ~= "number" or type(dueAt) ~= "number" then
			return nil
		end
		if stage >= stages then
			return nil -- ناضجة
		end
		return string.format(settings.DateFormat, stage, stages, formatTime(dueAt - now))
	end

	if model:GetAttribute("Complete") == true then
		return nil
	end
	local endAt = model:GetAttribute("GrowthEndAt")
	if type(endAt) ~= "number" then
		return nil
	end
	if endAt - now <= 0 then
		-- انتهى الوقت: ننتظر السيرفر يعلن الاكتمال ونخفي العداد
		return nil
	end
	return string.format(settings.PalmFormat, formatTime(endAt - now))
end

local function findDateInSlot(folder, slot)
	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("Model") and child:GetAttribute("DateSlot") == slot then
			return child
		end
	end
	return nil
end

local function raycastFromScreen(screenPosition)
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local ray = camera:ViewportPointToRay(screenPosition.X, screenPosition.Y)
	local exclude = { billboard }
	if player.Character then
		table.insert(exclude, player.Character)
	end
	raycastParams.FilterDescendantsInstances = exclude
	local result = Workspace:Raycast(ray.Origin, ray.Direction * settings.MaxDistance, raycastParams)
	return result and result.Instance
end

------------------------------------------------------------------
-- العرض
------------------------------------------------------------------
local function hide()
	shownTarget = nil
	billboard.Enabled = false
	billboard.Adornee = nil
end

local function show(model, text)
	if shownTarget ~= model then
		shownTarget = model
		billboard.Adornee = model
		-- فوق أعلى نقطة في الموديل
		local ok, size = pcall(function()
			local _, boundsSize = model:GetBoundingBox()
			return boundsSize
		end)
		local height = (ok and size) and (size.Y * 0.5 + 1) or 1.5
		billboard.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	end
	label.Text = text
	billboard.Enabled = true
end

local function refresh(force)
	local now = os.clock()
	-- الجوال: الضغط له الأولوية لمدة محددة
	local target = hoverTarget
	if tapTarget and now < tapExpiresAt then
		target = tapTarget
	elseif tapTarget then
		tapTarget = nil
	end

	if not target then
		hide()
		return
	end

	if not force and target == shownTarget and now - lastTextUpdate < settings.UpdateInterval then
		return
	end

	local text = getTimerText(target)
	if not text then
		hide()
		if target == tapTarget then
			tapTarget = nil
		end
		return
	end
	lastTextUpdate = now
	show(target, text)
end

------------------------------------------------------------------
-- الكمبيوتر: تمرير الماوس
------------------------------------------------------------------
local function updateHover()
	if not UserInputService.MouseEnabled then
		hoverTarget = nil
		return
	end
	local mousePosition = UserInputService:GetMouseLocation()
	-- GetMouseLocation يشمل شريط Roblox العلوي، ViewportPointToRay يتوقعه كذلك
	local part = raycastFromScreen(mousePosition)
	local target = findTarget(part)
	if target ~= hoverTarget then
		hoverTarget = target
		refresh(true)
	end
end

------------------------------------------------------------------
-- الجوال والتابلت: الضغط على النخلة
------------------------------------------------------------------
UserInputService.TouchTapInWorld:Connect(function(position, processedByUI)
	if processedByUI then
		return
	end
	local camera = Workspace.CurrentCamera
	if not camera then return end
	local ray = camera:ViewportPointToRay(position.X, position.Y)
	local exclude = { billboard }
	if player.Character then
		table.insert(exclude, player.Character)
	end
	raycastParams.FilterDescendantsInstances = exclude
	local result = Workspace:Raycast(ray.Origin, ray.Direction * settings.MaxDistance, raycastParams)
	local target = findTarget(result and result.Instance)
	if target and getTimerText(target) then
		tapTarget = target
		tapExpiresAt = os.clock() + settings.TapShowTime
		tapFolder = target.Parent
		tapSlot = target:GetAttribute("DateSlot")
	else
		tapTarget = nil
	end
	refresh(true)
end)

------------------------------------------------------------------
-- حلقة خفيفة: فحص الماوس 10 مرات/ثانية وتحديث النص كل ثانية
------------------------------------------------------------------
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if now - lastHoverCheck >= HOVER_CHECK_INTERVAL then
		lastHoverCheck = now
		updateHover()
	end
	if shownTarget and not shownTarget.Parent then
		-- الهدف حُذف (انتقال التمر لمرحلة جديدة أو حذف النخلة)
		local old = shownTarget
		if hoverTarget == old then hoverTarget = nil end
		if tapTarget == old then
			-- الجوال: نكمل العرض على المرحلة الجديدة لنفس الحبة إن وجدت
			tapTarget = (tapFolder and tapFolder.Parent and tapSlot) and findDateInSlot(tapFolder, tapSlot) or nil
		end
		hide()
	end
	refresh(false)
end)

-- عند تفعيل زر الإخفاء نخفي العداد فوراً إذا كان على نخلة لاعب آخر
player:GetAttributeChangedSignal(hideAttribute):Connect(function()
	hoverTarget = nil
	tapTarget = nil
	hide()
end)
```

---

## 18. PalmVisibilityClient (جديد)
📍 `StarterPlayer > StarterPlayerScripts > PalmVisibilityClient` **(LocalScript)**

```lua
--[[
	PalmVisibilityClient  (LocalScript)  ← جديد
	المكان: StarterPlayer > StarterPlayerScripts > PalmVisibilityClient

	زر إخفاء/إظهار نخلات اللاعبين الآخرين:  StarterGui > TleGui > AfaAln11 (TextButton)
		• محلي للاعب فقط: يستخدم LocalTransparencyModifier (لا يتغير أي شيء في السيرفر
		  ولا عند باقي اللاعبين، ولا يُحذف أي شيء من Workspace، ولا يُحفظ في DataStore).
		• نخلات اللاعب نفسه تبقى ظاهرة دائماً.
		• يشمل النخلات والتمر الجديد، واللاعبين الذين يدخلون بعد التفعيل.
		• نص ولون الزر يوضحان الحالة الحالية.
		• يعمل على الكمبيوتر والجوال والتابلت (Activated).
		• الحالة لا تُحفظ: تبدأ "ظاهرة" في كل دخول.
	ملاحظة: الإخفاء بصري فقط، فالتصادم يبقى كما هو (لا يتغير شيء في العالم).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))

local toggleNames = SharedConfig.HideOthersToggle
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local hidden = false
local runtimeFolder
local folderConnections = {}
local boundButtons = setmetatable({}, { __mode = "k" })
local currentButton

-- أنواع العناصر المرئية التي تدعم LocalTransparencyModifier
local function setLocalHidden(instance, state)
	if instance:IsA("BasePart") or instance:IsA("Decal") then
		-- Texture يرث من Decal
		instance.LocalTransparencyModifier = state and 1 or 0
	elseif instance:IsA("ParticleEmitter") or instance:IsA("Beam") or instance:IsA("Trail")
		or instance:IsA("BillboardGui") or instance:IsA("SurfaceGui") or instance:IsA("Highlight") then
		-- عناصر بدون LocalTransparencyModifier: نخفيها محلياً بخاصية Enabled ونرجعها كما كانت
		if state then
			if instance:GetAttribute("PF_LocalEnabled") == nil then
				instance:SetAttribute("PF_LocalEnabled", instance.Enabled)
			end
			instance.Enabled = false
		else
			local original = instance:GetAttribute("PF_LocalEnabled")
			if original ~= nil then
				instance.Enabled = original
				instance:SetAttribute("PF_LocalEnabled", nil)
			end
		end
	end
end

-- مجلد لاعب آخر؟ (Player_<UserId> يحمل OwnerUserId)
local function isOtherPlayerFolder(folder)
	local owner = folder:GetAttribute("OwnerUserId")
	return owner ~= nil and owner ~= player.UserId
end

local function applyToFolder(folder, state)
	for _, descendant in ipairs(folder:GetDescendants()) do
		setLocalHidden(descendant, state)
	end
end

local function watchPlayerFolder(folder)
	if folderConnections[folder] then
		return
	end
	local connections = {}

	-- نخلة أو تمر جديد داخل مزرعة لاعب آخر
	table.insert(connections, folder.DescendantAdded:Connect(function(descendant)
		if hidden and isOtherPlayerFolder(folder) then
			setLocalHidden(descendant, true)
		end
	end))
	-- إذا ضُبطت خاصية المالك بعد إنشاء المجلد
	table.insert(connections, folder:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
		applyToFolder(folder, hidden and isOtherPlayerFolder(folder))
	end))
	table.insert(connections, folder.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			for _, connection in ipairs(connections) do
				connection:Disconnect()
			end
			folderConnections[folder] = nil
		end
	end))

	folderConnections[folder] = connections
	if hidden and isOtherPlayerFolder(folder) then
		applyToFolder(folder, true)
	end
end

local function applyAll()
	if not runtimeFolder then return end
	for _, child in ipairs(runtimeFolder:GetChildren()) do
		if child:IsA("Folder") or child:IsA("Model") then
			-- مجلد اللاعب نفسه يُعاد دائماً للوضع الطبيعي
			applyToFolder(child, hidden and isOtherPlayerFolder(child))
		end
	end
end

local function watchRuntimeFolder(folder)
	runtimeFolder = folder
	for _, child in ipairs(folder:GetChildren()) do
		watchPlayerFolder(child)
	end
	-- لاعب دخل بعد تفعيل الزر
	folder.ChildAdded:Connect(watchPlayerFolder)
end

------------------------------------------------------------------
-- الزر
------------------------------------------------------------------
local function updateButton()
	local button = currentButton
	if not button or not button.Parent then return end
	if button:IsA("TextButton") then
		button.Text = hidden and toggleNames.TextHidden or toggleNames.TextShown
	end
	button.BackgroundColor3 = hidden and toggleNames.ColorHidden or toggleNames.ColorShown
end

local function setHidden(state)
	hidden = state
	-- خاصية محلية (من العميل لا تنتقل للسيرفر) يقرؤها عداد النمو
	player:SetAttribute(toggleNames.Attribute, state)
	applyAll()
	updateButton()
end

local function bindButton(button)
	if not button or not button:IsA("GuiButton") or boundButtons[button] then
		return
	end
	boundButtons[button] = true
	currentButton = button
	button.Activated:Connect(function()
		setHidden(not hidden)
	end)
	updateButton()
end

local function findButton(screenGui)
	local button = screenGui:FindFirstChild(toggleNames.Button, true)
	if button then
		bindButton(button)
		return true
	end
	return false
end

local function watchScreenGui(screenGui)
	if screenGui.Name ~= toggleNames.ScreenGui then return end
	if not findButton(screenGui) then
		task.spawn(function()
			local button = screenGui:WaitForChild(toggleNames.Button, 10)
				or screenGui:FindFirstChild(toggleNames.Button, true)
			if button then
				bindButton(button)
			else
				warn("[PalmVisibilityClient] لم يتم العثور على TleGui > AfaAln11")
			end
		end)
	end
end

-- الواجهة قد تُعاد عند كل ظهور (ResetOnSpawn) فنعيد ربط الزر ونعرض الحالة الحالية
playerGui.ChildAdded:Connect(watchScreenGui)
for _, child in ipairs(playerGui:GetChildren()) do
	watchScreenGui(child)
end

------------------------------------------------------------------
-- التشغيل
------------------------------------------------------------------
player:SetAttribute(toggleNames.Attribute, false)

task.spawn(function()
	local folder = Workspace:WaitForChild(SharedConfig.RuntimeFolderName, 60)
	if folder then
		watchRuntimeFolder(folder)
	end
end)
```

---

## 19. SecretMissionClient (جديد)
📍 `StarterGui > SecrQw > SecretMissionClient` **(LocalScript)**

```lua
--[[
	SecretMissionClient  (LocalScript)  ← جديد
	المكان: StarterGui > SecrQw > SecretMissionClient

	واجهة المهمة السرية (عرض فقط، كل القرارات في السيرفر):
		• تُفتح SecrFrame عندما يطلب السيرفر ذلك بعد ضغط ProximityPrompt "MhmtZr11"
		  (RemoteEvent: OpenGui، النوع "Mission").
		• النص SecrNs يُكتب حرفاً حرفاً، وبعد اكتماله يظهر SecrZr1 و SecrZr2 تدريجياً.
		• SecrZr2 → إغلاق فقط.
		• SecrZr1 → يرسل طلب "StartMission" بدون أي بيانات؛ السيرفر يتحقق من الفلوس
		  (150,000) ويخصمها ويبدأ المهمة. إذا لم تكفِ الفلوس تصل رسالة واضحة ولا تبدأ المهمة.
		• عند نجاح البدء فقط (OpenGui: "MissionStarted"):
			تُغلق SecrFrame ويظهر SecrNsQw حرفاً حرفاً، يبقى 7 ثوانٍ ثم يختفي تدريجياً.
		• عوود اللاعبين الآخرين في Workspace تُخفى محلياً (كل لاعب يرى عوده فقط).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))

local remotesFolder = ReplicatedStorage:WaitForChild(RemoteNames.Folder)
local openGuiRemote = remotesFolder:WaitForChild(RemoteNames.OpenGui)
local startMissionRemote = remotesFolder:WaitForChild(RemoteNames.StartMission)

local GuiNames = SharedConfig.MissionGui
local Anim = SharedConfig.MissionAnimation

local player = Players.LocalPlayer
local gui = script.Parent

local frame = gui:WaitForChild(GuiNames.Frame)
local textLabel = frame:FindFirstChild(GuiNames.Text, true) or frame:WaitForChild(GuiNames.Text, 10)
local notifyLabel = gui:FindFirstChild(GuiNames.StartedLabel, true) or gui:WaitForChild(GuiNames.StartedLabel, 10)

local startButton = frame:FindFirstChild(GuiNames.StartButton, true) or frame:WaitForChild(GuiNames.StartButton, 10)
local closeButton = frame:FindFirstChild(GuiNames.CloseButton, true) or frame:WaitForChild(GuiNames.CloseButton, 10)

local buttons = {}
for _, button in ipairs({ startButton, closeButton }) do
	if button and button:IsA("GuiButton") then
		table.insert(buttons, button)
	end
end
if not (startButton and startButton:IsA("GuiButton")) or not (closeButton and closeButton:IsA("GuiButton")) then
	warn("[SecretMissionClient] لم يتم العثور على SecrZr1 أو SecrZr2 داخل SecrFrame")
end
if not textLabel then
	warn("[SecretMissionClient] لم يتم العثور على SecrNs داخل SecrFrame")
end
if not notifyLabel then
	warn("[SecretMissionClient] لم يتم العثور على SecrNsQw داخل SecrQw")
end

local animToken = 0
local notifyToken = 0
local lastStart = 0

------------------------------------------------------------------
-- حفظ القيم الأصلية للعناصر (حتى يعود الأنميشن لنفس التصميم دائماً)
------------------------------------------------------------------
local originals = {}

local function remember(instance)
	local data = { position = nil, props = {}, strokes = {} }
	if instance:IsA("GuiObject") then
		data.position = instance.Position
		data.props.BackgroundTransparency = instance.BackgroundTransparency
	end
	if instance:IsA("TextLabel") or instance:IsA("TextButton") then
		data.props.TextTransparency = instance.TextTransparency
		data.props.TextStrokeTransparency = instance.TextStrokeTransparency
	end
	if instance:IsA("ImageButton") or instance:IsA("ImageLabel") then
		data.props.ImageTransparency = instance.ImageTransparency
	end
	for _, child in ipairs(instance:GetChildren()) do
		if child:IsA("UIStroke") then
			data.strokes[child] = child.Transparency
		end
	end
	originals[instance] = data
end

for _, instance in ipairs({ textLabel, notifyLabel }) do
	if instance then remember(instance) end
end
for _, button in ipairs(buttons) do
	remember(button)
end

local fullText = textLabel and textLabel.Text or ""
local notifyText = notifyLabel and notifyLabel.Text or ""

local function setHidden(instance)
	local data = originals[instance]
	if not data then return end
	for prop in pairs(data.props) do
		instance[prop] = 1
	end
	for stroke in pairs(data.strokes) do
		if stroke.Parent then stroke.Transparency = 1 end
	end
end

local function restore(instance)
	local data = originals[instance]
	if not data then return end
	for prop, value in pairs(data.props) do
		instance[prop] = value
	end
	for stroke, value in pairs(data.strokes) do
		if stroke.Parent then stroke.Transparency = value end
	end
	if data.position then
		instance.Position = data.position
	end
end

-- toHidden = true: اختفاء تدريجي، وإلا ظهور تدريجي للقيم الأصلية
local function tween(instance, duration, toHidden)
	local data = originals[instance]
	if not data then return end
	local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local goal = {}
	for prop, value in pairs(data.props) do
		goal[prop] = toHidden and 1 or value
	end
	if data.position and not toHidden then
		goal.Position = data.position
	end
	TweenService:Create(instance, info, goal):Play()
	for stroke, value in pairs(data.strokes) do
		if stroke.Parent then
			TweenService:Create(stroke, info, { Transparency = toHidden and 1 or value }):Play()
		end
	end
end

------------------------------------------------------------------
-- كتابة النص حرفاً حرفاً (يدعم العربية: utf8.graphemes)
-- يعيد false إذا أُلغي الأنميشن قبل اكتماله
------------------------------------------------------------------
local function countGraphemes(text)
	local count = 0
	local ok = pcall(function()
		for _ in utf8.graphemes(text) do
			count += 1
		end
	end)
	if not ok then
		return utf8.len(text) or #text
	end
	return count
end

local function typeText(label, text, charDelay, isCurrent)
	label.Text = text
	label.MaxVisibleGraphemes = 0
	local total = countGraphemes(text)
	-- حد أعلى لمدة الكتابة حتى لا يطول النص الطويل جداً (أقصى 6 ثوانٍ)
	local step = 1
	if total * charDelay > 6 then
		step = math.ceil(total * charDelay / 6)
	end
	local shown = 0
	while shown < total do
		task.wait(charDelay)
		if not isCurrent() then
			return false
		end
		shown = math.min(total, shown + step)
		label.MaxVisibleGraphemes = shown
	end
	label.MaxVisibleGraphemes = -1
	return true
end

------------------------------------------------------------------
-- واجهة المهمة (SecrFrame)
------------------------------------------------------------------
local function resetVisuals()
	if textLabel then
		textLabel.MaxVisibleGraphemes = -1
		textLabel.Text = fullText
		restore(textLabel)
	end
	for _, button in ipairs(buttons) do
		restore(button)
		button.Visible = true
		button.Active = true
	end
end

local function playOpenAnimation()
	animToken += 1
	local token = animToken
	local function isCurrent()
		return token == animToken and frame.Visible
	end

	-- الأزرار مخفية حتى ينتهي النص
	for _, button in ipairs(buttons) do
		restore(button)
		setHidden(button)
		local data = originals[button]
		if data and data.position then
			button.Position = data.position + UDim2.fromOffset(0, Anim.ButtonOffsetY)
		end
		button.Visible = false
	end

	-- 1) النص حرفاً حرفاً
	if textLabel then
		restore(textLabel)
		if not typeText(textLabel, fullText, Anim.CharDelay, isCurrent) then
			return
		end
	end

	-- 2) الأزرار تظهر تدريجياً واحداً تلو الآخر
	for _, button in ipairs(buttons) do
		task.wait(Anim.ButtonDelay)
		if not isCurrent() then return end
		button.Visible = true
		button.Active = true
		tween(button, Anim.ButtonTime, false)
	end
end

local function open()
	-- نافذة واحدة: إذا كانت مفتوحة لا نعيد تشغيل الأنميشن
	if frame.Visible then
		return
	end
	gui.Enabled = true
	frame.Visible = true
	task.spawn(playOpenAnimation)
end

local function close()
	animToken += 1
	frame.Visible = false
	resetVisuals()
end

------------------------------------------------------------------
-- إشعار بدء المهمة (SecrNsQw)
------------------------------------------------------------------
local function hideNotify()
	if notifyLabel then
		notifyLabel.Visible = false
		notifyLabel.MaxVisibleGraphemes = -1
		notifyLabel.Text = notifyText
		restore(notifyLabel)
	end
end

local function showStartedNotify()
	if not notifyLabel then return end
	notifyToken += 1
	local token = notifyToken
	local function isCurrent()
		return token == notifyToken and notifyLabel.Parent ~= nil
	end

	restore(notifyLabel)
	gui.Enabled = true
	notifyLabel.Visible = true
	if not typeText(notifyLabel, notifyText, Anim.NotifyCharDelay, isCurrent) then
		return
	end

	task.wait(Anim.NotifyHold)
	if not isCurrent() then return end

	tween(notifyLabel, Anim.NotifyFadeTime, true)
	task.wait(Anim.NotifyFadeTime)
	if not isCurrent() then return end
	hideNotify()
end

------------------------------------------------------------------
-- أوامر السيرفر
------------------------------------------------------------------
openGuiRemote.OnClientEvent:Connect(function(kind)
	if kind == RemoteNames.GuiKinds.Mission then
		open()
	elseif kind == RemoteNames.GuiKinds.MissionStarted then
		-- يُرسل فقط بعد خصم الفلوس وبدء المهمة فعلياً في السيرفر
		close()
		task.spawn(showStartedNotify)
	end
end)

------------------------------------------------------------------
-- الأزرار
------------------------------------------------------------------
if startButton and startButton:IsA("GuiButton") then
	startButton.Activated:Connect(function()
		if not frame.Visible or not startButton.Visible then return end
		local now = os.clock()
		if now - lastStart < SharedConfig.ClientMissionCooldown then
			return
		end
		lastStart = now
		-- بدون أي بيانات: السعر والتحقق في السيرفر
		startMissionRemote:FireServer()
	end)
end

if closeButton and closeButton:IsA("GuiButton") then
	closeButton.Activated:Connect(close)
end

------------------------------------------------------------------
-- إخفاء عوود اللاعبين الآخرين محلياً (كل لاعب يرى عوده فقط)
------------------------------------------------------------------
local function applyOudVisibility(model)
	if not model:IsA("Model") then return end
	local owner = model:GetAttribute("OwnerUserId")
	if owner == nil then return end
	local hide = owner ~= player.UserId
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") or descendant:IsA("Decal") then
			descendant.LocalTransparencyModifier = hide and 1 or 0
		elseif hide and (descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") or descendant:IsA("Trail")
			or descendant:IsA("PointLight") or descendant:IsA("SpotLight") or descendant:IsA("SurfaceLight")) then
			descendant.Enabled = false
		end
	end
end

local function watchMissionFolder(folder)
	for _, child in ipairs(folder:GetChildren()) do
		applyOudVisibility(child)
	end
	folder.ChildAdded:Connect(function(child)
		-- ننتظر وصول بقية أجزاء الموديل
		task.wait()
		applyOudVisibility(child)
		if child:IsA("Model") then
			child.DescendantAdded:Connect(function()
				applyOudVisibility(child)
			end)
		end
	end)
	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("Model") then
			child.DescendantAdded:Connect(function()
				applyOudVisibility(child)
			end)
		end
	end
end

task.spawn(function()
	local folder = Workspace:FindFirstChild(SharedConfig.MissionRuntimeFolderName)
		or Workspace:WaitForChild(SharedConfig.MissionRuntimeFolderName, math.huge)
	if folder then
		watchMissionFolder(folder)
	end
end)

------------------------------------------------------------------
-- الحالة الابتدائية + الإغلاق التلقائي عند الابتعاد
------------------------------------------------------------------
frame.Visible = false
resetVisuals()
hideNotify()

local missionPart
local function getMissionPosition()
	if not missionPart or not missionPart.Parent then
		missionPart = Workspace:FindFirstChild(GuiNames.PromptPart, true)
	end
	if missionPart and missionPart:IsA("BasePart") then
		return missionPart.Position
	elseif missionPart and missionPart:IsA("Model") then
		return missionPart:GetPivot().Position
	end
	return nil
end

task.spawn(function()
	while gui.Parent do
		task.wait(1)
		local limit = SharedConfig.AutoCloseDistance
		if frame.Visible and limit and limit > 0 then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local position = getMissionPosition()
			if root and position and (position - root.Position).Magnitude > limit then
				close()
			end
		end
	end
end)
```

---

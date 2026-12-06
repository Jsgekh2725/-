--[[
	FanMissionService  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > FanMissionService

	مهمة MhmtMj8 (كل القرارات في السيرفر):
		1) ProximityPrompt "Mj8Pro" داخل Workspace > Mj8Part:
			• لم يقبل المهمة        → يفتح السيرفر واجهة MhmtMj8 (OpenGui: "FanOffer").
			• المهمة نشطة            → رسالة بالتقدّم (والشخصيات تلاحقه).
			• مكتملة ولم يستلم       → يُسجَّل الاستلام فوراً (منع التكرار)، يظهر نص MhmtMjNs2،
			                            وبعد انتهاء النص يحصل على بذرة "نخلة النفود" مرة واحدة.
			• استلم المكافأة         → رسالة أنه استلمها من قبل.
		2) RemoteEvent "FanMissionRespond" يقبل "accept" أو "decline" فقط:
			• لا يُقبل إلا إذا فتح السيرفر الواجهة لهذا اللاعب نفسه قبل قليل،
			  واللاعب قرب Mj8Part، ولم يقبل المهمة من قبل.
			• decline → إغلاق الواجهة فقط (لا بدء ولا مكافأة).
			• accept  → تبدأ المهمة وتلاحقه الشخصيات الخمس (خاصة به فقط).
		3) الإكمال (أحد الشرطين):
			• 7 ثوانٍ من المشي الفعلي: السيرفر يقيس تحرّك HumanoidRootPart نفسه
			  (السرعة الأفقية بين 3 و 60، على الأرض، حيّ، غير جالس، وفي اتجاه حركة اللاعب)،
			  ووقت التوقف لا يُحسب. لا يعتمد على ضغط الأزرار.
			• أو قتل الشخصيات الخمس بأي طريقة (السيرفر يرصد Humanoid.Died / سقوط الشخصية).
			  ضرر لاعب آخر (علامة creator) لا يُحتسب، فلا يكمل أحد مهمة غيره.
		   بعد الإكمال تختفي الشخصيات المتبقية واحدة تلو الأخرى ولا تعود أبداً.
		4) الموت: التقدّم محفوظ، الشخصيات تتوقف حتى يعود، ثم تكمل الملاحقة.
		5) الخروج: الشخصيات تُحذف، وعند العودة تظهر الشخصيات المتبقية حوله وتكمل المهمة.

	البيانات المحفوظة (قسم "fanMission" داخل ملف بيانات اللاعب - نفس DataService):
		{ seenGui, accepted, declined, declineCount, started, startedAt,
		  walkSeconds, defeated = {أرقام الشخصيات}, fansVanished,
		  completed, completedAt, rewardClaimed, rewardGiven, rewardAt }
	المكافأة والأدوات في نفس الملف، فتُحفظ معاً (لا تكرار ولا ضياع).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local RateLimiter = require(script.Parent.RateLimiter)
local PalmTypes = require(script.Parent.PalmTypes)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local FanMissionConfig = require(script.Parent.FanMissionConfig)
local FanNpc = require(script.Parent.FanNpc)
local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))

local GuiConfig = SharedConfig.FanMissionGui
local SceneNames = SharedConfig.FanScene

local FanMissionService = {}

local STATUS = { None = "none", Active = "active", Completed = "completed", Rewarded = "rewarded" }
local FAN_COUNT = #FanMissionConfig.FanUsernames

local promptLimiter = RateLimiter.new(FanMissionConfig.Cooldown)
local respondLimiter = RateLimiter.new(FanMissionConfig.Cooldown)

local states = {}      -- [userId] = الحالة المحفوظة
local offers = {}      -- [userId] = os.clock() وقت فتح الواجهة (في الذاكرة فقط)
local chasers = {}     -- [userId] = { [index] = { model, stop } }
local walkSamples = {} -- [userId] = { position, time }
local rewarding = {}   -- [userId] = true أثناء عرض نص المكافأة
local mainModel

------------------------------------------------------------------
-- الحالة والحفظ
------------------------------------------------------------------
local function defaultState()
	return {
		seenGui       = false,
		accepted      = false,
		declined      = false,
		declineCount  = 0,
		started       = false,
		startedAt     = nil,
		walkSeconds   = 0,
		defeated      = {},
		fansVanished  = false,
		completed     = false,
		completedAt   = nil,
		rewardClaimed = false,
		rewardGiven   = false,
		rewardAt      = nil,
	}
end

local function sanitize(saved)
	local state = defaultState()
	if type(saved) ~= "table" then
		return state
	end
	state.seenGui       = saved.seenGui == true
	state.accepted      = saved.accepted == true
	state.declined      = saved.declined == true
	state.declineCount  = math.clamp(math.floor(tonumber(saved.declineCount) or 0), 0, 1e6)
	state.started       = saved.started == true
	state.startedAt     = tonumber(saved.startedAt)
	local walk = tonumber(saved.walkSeconds) or 0
	if walk ~= walk then walk = 0 end
	state.walkSeconds   = math.clamp(walk, 0, FanMissionConfig.RequiredWalkSeconds)
	if type(saved.defeated) == "table" then
		local seen = {}
		for _, value in ipairs(saved.defeated) do
			local index = math.floor(tonumber(value) or 0)
			if index >= 1 and index <= FAN_COUNT and not seen[index] then
				seen[index] = true
				table.insert(state.defeated, index)
			end
		end
	end
	state.fansVanished  = saved.fansVanished == true
	state.completed     = saved.completed == true
	state.completedAt   = tonumber(saved.completedAt)
	state.rewardClaimed = saved.rewardClaimed == true
	state.rewardGiven   = saved.rewardGiven == true
	state.rewardAt      = tonumber(saved.rewardAt)

	-- تناسق الحالة (لا مكافأة بدون إكمال، ولا إكمال بدون قبول)
	if state.rewardGiven then
		state.rewardClaimed = true
	end
	if state.rewardClaimed then
		state.completed = true
	end
	if state.completed then
		state.accepted = true
		state.started = true
		state.fansVanished = true
	end
	if state.accepted then
		state.seenGui = true
		state.started = true
	end
	return state
end

local function serialize(state)
	return {
		seenGui       = state.seenGui,
		accepted      = state.accepted,
		declined      = state.declined,
		declineCount  = state.declineCount,
		started       = state.started,
		startedAt     = state.startedAt,
		walkSeconds   = math.floor(state.walkSeconds * 100 + 0.5) / 100,
		defeated      = table.clone(state.defeated),
		fansVanished  = state.fansVanished,
		completed     = state.completed,
		completedAt   = state.completedAt,
		rewardClaimed = state.rewardClaimed,
		rewardGiven   = state.rewardGiven,
		rewardAt      = state.rewardAt,
	}
end

local function getStatus(state)
	if state.rewardGiven then return STATUS.Rewarded end
	if state.completed then return STATUS.Completed end
	if state.accepted then return STATUS.Active end
	return STATUS.None
end

local function isDefeated(state, index)
	return table.find(state.defeated, index) ~= nil
end

-- خصائص على اللاعب للعرض عند العميل فقط (السيرفر لا يقرأها أبداً)
local function publish(player)
	local state = states[player.UserId]
	if not state or not player.Parent then return end
	player:SetAttribute(SceneNames.StatusAttribute, getStatus(state))
	player:SetAttribute("FanWalkSeconds", math.floor(state.walkSeconds))
	player:SetAttribute("FanDefeated", #state.defeated)
end

------------------------------------------------------------------
-- أدوات مساعدة
------------------------------------------------------------------
local partCache = {}

local function findInstance(name, className)
	local cached = partCache[name]
	if cached and cached.Parent and cached:IsDescendantOf(Workspace) then
		return cached
	end
	local found = Util.findWorkspaceDescendant(name, className)
	partCache[name] = found
	return found
end

local function isNearPrompt(player)
	local _, _, root = Util.getCharacterParts(player)
	if not root then return false end
	local position = Util.getInstancePosition(findInstance(FanMissionConfig.PromptPartName))
	if not position then return false end
	return (position - root.Position).Magnitude <= FanMissionConfig.MaxDistance
end

local function getRewardDef()
	return PalmTypes.get(FanMissionConfig.RewardPalmType)
end

local function getMainModel()
	if mainModel and mainModel.Parent and mainModel:IsDescendantOf(Workspace) then
		return mainModel
	end
	mainModel = findInstance(FanMissionConfig.MainModelName, "Model")
	return mainModel
end

------------------------------------------------------------------
-- شخصيات الملاحقة (لكل لاعب نسخته الخاصة)
------------------------------------------------------------------
local onFanDefeated

local function getChaseFolder(userId)
	return FanNpc.getSubFolder("Player_" .. userId)
end

local function despawnChasers(userId)
	local list = chasers[userId]
	chasers[userId] = nil
	if list then
		for _, entry in pairs(list) do
			entry.removing = true
			if entry.stop then entry.stop() end
			if entry.model and entry.model.Parent then
				entry.model:Destroy()
			end
		end
	end
	local folder = FanNpc.getRuntimeFolder():FindFirstChild("Player_" .. userId)
	if folder then
		folder:Destroy()
	end
end

-- هل الضرر من لاعب آخر؟ (علامة creator المعتادة في أسلحة Roblox)
local function getForeignAttacker(humanoid, ownerUserId)
	local tag = humanoid:FindFirstChild("creator")
	local attacker = tag and tag:IsA("ObjectValue") and tag.Value
	if attacker and attacker:IsA("Player") and attacker.UserId ~= ownerUserId then
		return attacker
	end
	return nil
end

local spawnChaser

local function getTargetRoot(player)
	return function()
		if not player.Parent then return nil end
		local _, _, root = Util.getCharacterParts(player)
		return root
	end
end

spawnChaser = function(player, index, position, lookAt)
	local userId = player.UserId
	local list = chasers[userId]
	if not list or list[index] then return end

	local entry = { removing = false }
	list[index] = entry -- حجز المكان قبل الانتظار (منع نسختين لنفس الشخصية)

	local model, humanoid = FanNpc.spawnChaser(index, position, lookAt, userId, getChaseFolder(userId))
	if chasers[userId] ~= list or entry.removing then
		if model then model:Destroy() end
		return
	end
	if not model then
		list[index] = nil
		return
	end
	entry.model = model

	-- حماية من ضرر لاعب آخر
	local lastHealth = humanoid.Health
	humanoid.HealthChanged:Connect(function(health)
		if health < lastHealth and health > 0 and getForeignAttacker(humanoid, userId) then
			humanoid.Health = lastHealth
			return
		end
		lastHealth = health
	end)

	local handled = false
	local function finish(byOwner)
		if handled then return end
		handled = true
		if entry.stop then entry.stop() end
		if entry.removing or chasers[userId] ~= list then return end
		list[index] = nil
		if byOwner then
			onFanDefeated(player, index, model)
		else
			-- لاعب آخر قتلها: لا تُحتسب، وتعود الشخصية
			if model.Parent then model:Destroy() end
			task.delay(1, function()
				local _, _, root = Util.getCharacterParts(player)
				local state = states[userId]
				if root and chasers[userId] == list and state and state.accepted and not state.completed then
					spawnChaser(player, index, root.Position + Vector3.new(math.random(-8, 8), 0, math.random(-8, 8)), root.Position)
				end
			end)
		end
	end

	humanoid.Died:Connect(function()
		finish(getForeignAttacker(humanoid, userId) == nil)
	end)
	-- سقوط خارج الخريطة أو حذف بأي طريقة أخرى = هزيمة
	model.Destroying:Connect(function()
		if not handled and not entry.removing and not entry.vanishing then
			finish(true)
		end
	end)

	entry.stop = FanNpc.startChase(model, index, getTargetRoot(player))
end

local function spawnRemaining(player, aroundPlayer)
	local state = states[player.UserId]
	if not state or not state.accepted or state.completed then return end
	if not chasers[player.UserId] then
		chasers[player.UserId] = {}
	end

	local ringPositions = FanNpc.getRingPositions(getMainModel())
	local _, _, root = Util.getCharacterParts(player)
	for index = 1, FAN_COUNT do
		if not isDefeated(state, index) and not chasers[player.UserId][index] then
			local position, lookAt
			if aroundPlayer and root then
				local angle = math.rad((index - 1) * (360 / FAN_COUNT))
				position = root.Position + Vector3.new(math.sin(angle), 0, math.cos(angle)) * FanMissionConfig.ResumeSpawnRadius
				lookAt = root.Position
			elseif ringPositions[index] then
				position = ringPositions[index]
				lookAt = root and root.Position or position + Vector3.new(0, 0, -1)
			elseif root then
				position = root.Position + Vector3.new(0, 0, FanMissionConfig.ResumeSpawnRadius)
				lookAt = root.Position
			end
			if position then
				task.spawn(spawnChaser, player, index, position, lookAt)
			end
		end
	end
end

-- اختفاء الشخصيات المتبقية واحدة تلو الأخرى
local function vanishChasers(player, state)
	local userId = player.UserId
	local list = chasers[userId]
	chasers[userId] = nil
	local order = {}
	if list then
		for index, entry in pairs(list) do
			entry.vanishing = true
			if entry.stop then entry.stop() end
			if entry.model then
				table.insert(order, { index = index, model = entry.model })
			end
		end
	end
	table.sort(order, function(a, b) return a.index < b.index end)

	task.spawn(function()
		for i, item in ipairs(order) do
			if i > 1 then
				task.wait(FanMissionConfig.VanishGap)
			end
			if item.model.Parent then
				item.model:SetAttribute("VanishTime", FanMissionConfig.VanishTime)
				FanNpc.vanish(item.model, FanMissionConfig.VanishTime)
			end
		end
		task.wait(FanMissionConfig.VanishTime)
		local folder = FanNpc.getRuntimeFolder():FindFirstChild("Player_" .. userId)
		if folder then folder:Destroy() end
		if states[userId] == state then
			state.fansVanished = true
			DataService.requestSave(player)
		end
	end)
end

------------------------------------------------------------------
-- الإكمال
------------------------------------------------------------------
local function completeMission(player, state, reason)
	if state.completed or not state.accepted then return end
	state.completed = true
	state.completedAt = os.time()
	walkSamples[player.UserId] = nil
	publish(player)
	vanishChasers(player, state)
	DataService.requestSave(player)
	local how = reason == "kills" and "هزمت الشخصيات الخمس" or "هربت من المعجبين"
	Remotes.notify(player, ("%s! ارجع إلى %s واضغط الزر لاستلام مكافأتك"):format(how, FanMissionConfig.MainModelName))
end

onFanDefeated = function(player, index, model)
	local state = states[player.UserId]
	if model and model.Parent then
		-- اختفاء خفيف للجثة
		model:SetAttribute("VanishTime", FanMissionConfig.VanishTime)
		FanNpc.vanish(model, FanMissionConfig.VanishTime + 1)
	end
	if not state or state.completed or not state.accepted or isDefeated(state, index) then
		return
	end
	table.insert(state.defeated, index)
	publish(player)
	DataService.requestSave(player)
	if #state.defeated >= FAN_COUNT then
		completeMission(player, state, "kills")
	else
		Remotes.notify(player, ("هزمت %d من %d"):format(#state.defeated, FAN_COUNT))
	end
end

------------------------------------------------------------------
-- قياس المشي الفعلي (السيرفر فقط)
------------------------------------------------------------------
local function sampleWalking(dt)
	for userId, state in pairs(states) do
		local player = Players:GetPlayerByUserId(userId)
		local list = chasers[userId]
		if player and state and state.accepted and not state.completed and DataService.isReady(player) then
			local _, humanoid, root = Util.getCharacterParts(player)
			if not root then
				walkSamples[userId] = nil -- ميت أو بدون شخصية: لا يُحسب شيء
			else
				local now = os.clock()
				local sample = walkSamples[userId]
				if sample and sample.root == root then
					local elapsed = now - sample.time
					local delta = root.Position - sample.position
					local flat = Vector3.new(delta.X, 0, delta.Z)
					local speed = elapsed > 0 and flat.Magnitude / elapsed or 0
					local onGround = humanoid.FloorMaterial ~= Enum.Material.Air
					local intends = humanoid.MoveDirection.Magnitude > 0.1
					if speed >= FanMissionConfig.WalkMinSpeed and speed <= FanMissionConfig.WalkMaxSpeed
						and onGround and intends and not humanoid.Sit then
						local before = math.floor(state.walkSeconds)
						state.walkSeconds = math.min(FanMissionConfig.RequiredWalkSeconds,
							state.walkSeconds + math.min(elapsed, dt * 2))
						if math.floor(state.walkSeconds) ~= before then
							publish(player)
							DataService.requestSave(player)
						end
						if state.walkSeconds >= FanMissionConfig.RequiredWalkSeconds then
							completeMission(player, state, "walk")
						end
					end
				end
				walkSamples[userId] = { root = root, position = root.Position, time = now }

				-- إعادة ظهور بعيدة: تنتقل الشخصيات البعيدة جداً قرب اللاعب
				if list and not state.completed and chasers[userId] == list then
					for index, entry in pairs(list) do
						local model = entry.model
						local fanRoot = model and model.Parent and model:FindFirstChild("HumanoidRootPart")
						if fanRoot and (fanRoot.Position - root.Position).Magnitude > FanMissionConfig.RelocateDistance then
							local angle = math.rad((index - 1) * (360 / FAN_COUNT))
							local position = root.Position + Vector3.new(math.sin(angle), 0, math.cos(angle)) * FanMissionConfig.ResumeSpawnRadius
							model:PivotTo(CFrame.lookAt(position + Vector3.new(0, 1, 0), Vector3.new(root.Position.X, position.Y + 1, root.Position.Z)))
						end
					end
				end
			end
		end
	end
end

------------------------------------------------------------------
-- المكافأة (بعد انتهاء نص MhmtMjNs2)
------------------------------------------------------------------
local function deliverReward(player, state)
	if state.rewardGiven or not state.completed or not state.rewardClaimed then
		return false
	end
	if states[player.UserId] ~= state or not player.Parent then
		return false
	end
	local rewardDef = getRewardDef()
	if not rewardDef or not InventoryService.hasTemplate(rewardDef.seedTool) then
		warn(("[FanMissionService] بذرة %s غير موجودة في ServerStorage"):format(rewardDef and rewardDef.seedTool or "?"))
		Remotes.notify(player, "المكافأة غير متاحة حالياً، اضغط الزر لاحقاً")
		return false
	end
	-- العلامة والأداة في نفس اللحظة، ويُحفظان معاً في نفس ملف البيانات
	state.rewardGiven = true
	state.rewardAt = os.time()
	if not InventoryService.giveTool(player, rewardDef.seedTool, FanMissionConfig.RewardAmount) then
		state.rewardGiven = false
		state.rewardAt = nil
		Remotes.notify(player, "تعذّر إعطاء المكافأة، اضغط الزر مرة أخرى")
		return false
	end
	publish(player)
	DataService.requestSave(player)
	Remotes.notify(player, ("حصلت على بذرة %s!"):format(rewardDef.seedTool))
	return true
end

local function startRewardSequence(player, state)
	local userId = player.UserId
	if rewarding[userId] then return end
	rewarding[userId] = true
	-- تسجيل الاستلام قبل عرض النص: الضغط مرة أخرى أو الخروج لا يكرر المكافأة
	state.rewardClaimed = true
	DataService.requestSave(player)
	Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.FanReward)
	task.delay(GuiConfig.RewardTypeTime + GuiConfig.RewardHold + GuiConfig.RewardFade, function()
		if rewarding[userId] then
			rewarding[userId] = nil
			deliverReward(player, state)
		end
	end)
end

------------------------------------------------------------------
-- زر Mj8Pro
------------------------------------------------------------------
local function onPrompt(player)
	if not promptLimiter:tryUse(player) then return end
	if not DataService.isReady(player) then
		Remotes.notify(player, "جاري تحميل بياناتك، انتظر لحظة")
		return
	end
	if not isNearPrompt(player) then return end
	local state = states[player.UserId]
	if not state then return end

	if state.rewardGiven then
		Remotes.notify(player, "استلمت مكافأة هذه المهمة من قبل")
		return
	end

	if state.completed then
		if rewarding[player.UserId] then return end
		if state.rewardClaimed then
			-- استلم سابقاً لكن خرج قبل وصول البذرة: تُعطى الآن بدون تكرار النص
			deliverReward(player, state)
		else
			startRewardSequence(player, state)
		end
		return
	end

	if state.accepted then
		if not chasers[player.UserId] then
			spawnRemaining(player, true)
		end
		Remotes.notify(player, ("المهمة نشطة: امشِ %d ثوانٍ (%d/%d) أو اهزم الشخصيات (%d/%d)"):format(
			FanMissionConfig.RequiredWalkSeconds, math.floor(state.walkSeconds), FanMissionConfig.RequiredWalkSeconds,
			#state.defeated, FAN_COUNT))
		return
	end

	-- لم يقبل بعد: فتح الواجهة (وتسجيل أن السيرفر فتحها لهذا اللاعب)
	offers[player.UserId] = os.clock()
	if not state.seenGui then
		state.seenGui = true
		DataService.requestSave(player)
	end
	Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.FanOffer)
end

------------------------------------------------------------------
-- الرد على الواجهة (MhmtMjZr1 / MhmtMjZr2)
------------------------------------------------------------------
local function onRespond(player, response)
	if type(response) ~= "string" then return end
	if response ~= RemoteNames.FanResponses.Accept and response ~= RemoteNames.FanResponses.Decline then
		return
	end
	if not respondLimiter:tryUse(player) then return end
	if not DataService.isReady(player) then return end

	local state = states[player.UserId]
	local openedAt = offers[player.UserId]
	-- لا يُقبل أي رد بدون واجهة فتحها السيرفر لهذا اللاعب نفسه
	if not state or not openedAt or os.clock() - openedAt > FanMissionConfig.OfferTimeout then
		return
	end
	offers[player.UserId] = nil

	if state.accepted then
		Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.FanClose)
		return
	end

	if response == RemoteNames.FanResponses.Decline then
		state.declined = true
		state.declineCount += 1
		DataService.requestSave(player)
		Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.FanClose)
		return
	end

	if not isNearPrompt(player) then
		Remotes.notify(player, "يجب أن تكون عند " .. FanMissionConfig.MainModelName)
		Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.FanClose)
		return
	end

	state.accepted = true
	state.started = true
	state.startedAt = os.time()
	state.walkSeconds = 0
	state.defeated = {}
	walkSamples[player.UserId] = nil
	publish(player)
	DataService.requestSave(player)

	Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.FanClose)
	spawnRemaining(player, false)
	Remotes.notify(player, ("المعجبون يلاحقونك! امشِ %d ثوانٍ أو اهزمهم"):format(FanMissionConfig.RequiredWalkSeconds))
end

------------------------------------------------------------------
-- أوامر الإدارة (من OwnerPanelService فقط بعد التحقق من الأونر)
------------------------------------------------------------------
function FanMissionService.getStatus(player)
	local state = states[player.UserId]
	if not state then return nil end
	local data = serialize(state)
	data.status = getStatus(state)
	data.defeatedCount = #state.defeated
	data.activeFans = 0
	for _ in pairs(chasers[player.UserId] or {}) do
		data.activeFans += 1
	end
	return data
end

function FanMissionService.adminReset(player)
	if not states[player.UserId] then return false end
	rewarding[player.UserId] = nil
	offers[player.UserId] = nil
	walkSamples[player.UserId] = nil
	despawnChasers(player.UserId)
	states[player.UserId] = defaultState()
	publish(player)
	DataService.requestSave(player)
	return true
end

function FanMissionService.adminComplete(player)
	local state = states[player.UserId]
	if not state then return false end
	if state.completed then return true end
	state.accepted = true
	state.started = true
	state.seenGui = true
	state.startedAt = state.startedAt or os.time()
	completeMission(player, state, "admin")
	return true
end

------------------------------------------------------------------
-- ربط الزر
------------------------------------------------------------------
local function bindPrompt(prompt)
	if not prompt:IsA("ProximityPrompt") or prompt:GetAttribute("PF_FanMissionBound") then
		return
	end
	prompt:SetAttribute("PF_FanMissionBound", true)
	prompt.Triggered:Connect(function(player)
		local ok, err = pcall(onPrompt, player)
		if not ok then
			warn("[FanMissionService] خطأ: " .. tostring(err))
		end
	end)
end

local function findPrompt()
	local part = findInstance(FanMissionConfig.PromptPartName)
	local prompt = part and part:FindFirstChild(FanMissionConfig.PromptName, true)
	if prompt then
		bindPrompt(prompt)
		return true
	end
	return false
end

local function buildSceneWhenReady()
	task.spawn(function()
		local model = getMainModel()
		local waited = 0
		while not model and waited < 60 do
			task.wait(2)
			waited += 2
			model = getMainModel()
		end
		if not model then
			warn(("[FanMissionService] الموديل %s غير موجود في Workspace (المشهد لن يظهر)"):format(FanMissionConfig.MainModelName))
			return
		end
		local ok, err = pcall(FanNpc.buildScene, model)
		if not ok then
			warn("[FanMissionService] تعذّر بناء المشهد: " .. tostring(err))
		end
	end)
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function FanMissionService.init()
	FanNpc.init()

	DataService.registerSection(FanMissionConfig.SaveSection, {
		setup = function(player, saved)
			states[player.UserId] = sanitize(saved)
			publish(player)
		end,
		getForSave = function(player)
			local state = states[player.UserId]
			return state and serialize(state) or nil
		end,
		cleanup = function(player)
			rewarding[player.UserId] = nil
			offers[player.UserId] = nil
			walkSamples[player.UserId] = nil
			despawnChasers(player.UserId)
			states[player.UserId] = nil
		end,
	})

	-- عند العودة: إكمال المهمة النشطة أو تسليم مكافأة معلّقة
	DataService.onPlayerReady(function(player)
		local state = states[player.UserId]
		if not state then return end
		task.wait(2) -- انتظار إعطاء الأدوات المحفوظة والشخصية
		if not player.Parent or states[player.UserId] ~= state then return end
		if state.completed then
			if state.rewardClaimed and not state.rewardGiven then
				deliverReward(player, state)
			end
			return
		end
		if state.accepted then
			local waited = 0
			while player.Parent and not Util.getCharacterParts(player) and waited < 20 do
				task.wait(0.5)
				waited += 0.5
			end
			if player.Parent and states[player.UserId] == state and not state.completed then
				spawnRemaining(player, true)
				Remotes.notify(player, "المعجبون ما زالوا يلاحقونك! أكمل المهمة")
			end
		end
	end)

	if not findPrompt() then
		warn(("[FanMissionService] لم يتم العثور على %s > %s، سيتم الربط عند إضافته"):format(
			FanMissionConfig.PromptPartName, FanMissionConfig.PromptName))
		local connection
		connection = Workspace.DescendantAdded:Connect(function(descendant)
			if descendant.Name == FanMissionConfig.PromptName or descendant.Name == FanMissionConfig.PromptPartName then
				task.defer(function()
					if connection and findPrompt() then
						connection:Disconnect()
						connection = nil
					end
				end)
			end
		end)
	end

	Remotes.get(RemoteNames.FanMissionRespond).OnServerEvent:Connect(function(player, response)
		local ok, err = pcall(onRespond, player, response)
		if not ok then
			warn("[FanMissionService] خطأ: " .. tostring(err))
		end
	end)

	-- حلقة واحدة خفيفة لكل اللاعبين النشطين فقط
	task.spawn(function()
		local interval = FanMissionConfig.WalkSampleInterval
		while true do
			task.wait(interval)
			local ok, err = pcall(sampleWalking, interval)
			if not ok then
				warn("[FanMissionService] خطأ في قياس المشي: " .. tostring(err))
			end
		end
	end)

	buildSceneWhenReady()

	Players.PlayerRemoving:Connect(function(player)
		promptLimiter:clear(player)
		respondLimiter:clear(player)
		offers[player.UserId] = nil
		walkSamples[player.UserId] = nil
		despawnChasers(player.UserId)
	end)
end

return FanMissionService

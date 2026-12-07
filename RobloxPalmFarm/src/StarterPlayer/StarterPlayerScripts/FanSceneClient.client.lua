--[[
	FanSceneClient  (LocalScript)  ← معدّل (التحديث الثامن)
	المكان: StarterPlayer > StarterPlayerScripts > FanSceneClient

	مشهد MhmtMj8 عند كل لاعب (عرض فقط، لا يؤثر على المهمة أو المكافأة):
	1) MhmtMj8 خائفة ومتوترة (Motor6D C0، R6 و R15):
		• حالات خوف متغيرة بانتقالات ناعمة: توتر، التفات يميناً ويساراً، يدين للدفاع،
		  ضم اليدين، يدين على الرأس، نظرة نحو المعجبين — ولا تتكرر نفس الحالة مرتين متتاليتين.
		• رجفة وتنفس سريع خفيف، وتراجع بسيط للخلف عند اقتراب اللاعبين، والنظر نحو من يتكلم.
	2) الشخصيات الخمس (R6): أنميشنات R6 (AnimationTracks تُحمَّل مرة واحدة لكل شخصية)
	   + TweenService للخطوة للأمام والالتفات ورفع اليد. لكل شخصية حركة أساسية وحركات ثانوية
	   وتوقيت مختلف (FanSceneData.FanBehaviors) فلا يتحركون بنفس الطريقة.
	3) الحوارات: فقاعات كلام حرفاً حرفاً (SpeechBubble)، جملة واحدة في كل مرة، رد MhmtMj8،
	   وانتظار بين الحوارات، بدون تكرار نفس الجملة متتالية (Shuffle).
	4) حالة المهمة لكل لاعب (الخاصية FanMission على اللاعب):
		• none      → المشهد كامل.
		• active    → الشخصيات الخمس خرجت تلاحقه: تُخفى عنده هي ومؤثراتها، وحوار المشهد يتوقف،
		              وتظهر جمل شخصيات الملاحقة فوق رؤوسهم (له فقط).
		• completed / rewarded → كل الحوارات والحركات تتوقف ولا تعود، MhmtMj8 تهدأ،
		              والشخصيات ومؤثراتها مخفية عنده نهائياً. باقي اللاعبين يرون حالتهم هم.
	5) الاختفاء التدريجي (Vanishing): تلاشٍ ناعم + إيقاف كل المؤثرات فوراً (Particles/Trails/Beams/
	   Fire/Smoke/Sparkles/Lights/Highlights)، ثم يحذفها السيرفر نهائياً.
	الأداء: حلقة جدولة واحدة كل 0.2 ثانية، Heartbeat واحد لـ MhmtMj8 فقط عند قرب الكاميرا.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))
local FanSceneData = require(SharedModules:WaitForChild("FanSceneData"))
local SpeechBubble = require(SharedModules:WaitForChild("SpeechBubble"))

local Scene = SharedConfig.FanScene
local Tags = FanSceneData.Tags
local Motion = FanSceneData.Motion
local Dialogue = FanSceneData.Dialogue
local player = Players.LocalPlayer

------------------------------------------------------------------
-- أدوات عامة
------------------------------------------------------------------
local function randRange(range)
	return range[1] + math.random() * (range[2] - range[1])
end

local function getStatus()
	return player:GetAttribute(Scene.StatusAttribute) or "none"
end

local function sceneVisibleForMe()
	return getStatus() == "none"
end

local function missionFinished()
	local status = getStatus()
	return status == "completed" or status == "rewarded"
end

local function cameraDistance(position)
	local camera = Workspace.CurrentCamera
	return camera and (camera.CFrame.Position - position).Magnitude or math.huge
end

-- كيس خلط: لا تتكرر نفس الجملة حتى تُقال كل الجمل
local function newBag(list)
	return { list = list or {}, order = {}, pos = 0 }
end

local function nextFromBag(bag)
	local count = #bag.list
	if count == 0 then return nil end
	if bag.pos >= #bag.order then
		local last = bag.order[#bag.order]
		bag.order = {}
		for i = 1, count do
			bag.order[i] = i
		end
		for i = count, 2, -1 do
			local j = math.random(1, i)
			bag.order[i], bag.order[j] = bag.order[j], bag.order[i]
		end
		if count > 1 and bag.order[1] == last then
			bag.order[1], bag.order[2] = bag.order[2], bag.order[1]
		end
		bag.pos = 0
	end
	bag.pos += 1
	return bag.list[bag.order[bag.pos]]
end

------------------------------------------------------------------
-- إخفاء محلي كامل (الأجزاء + التصادم + كل المؤثرات) مع إمكانية الإرجاع
------------------------------------------------------------------
local savedCollide = setmetatable({}, { __mode = "k" })
local savedEffects = setmetatable({}, { __mode = "k" })

local function isEffect(instance)
	return instance:IsA("ParticleEmitter") or instance:IsA("Trail") or instance:IsA("Beam")
		or instance:IsA("Fire") or instance:IsA("Smoke") or instance:IsA("Sparkles")
		or instance:IsA("Light") or instance:IsA("Highlight")
end

local function setEffectsEnabled(model, enabled, remember)
	for _, descendant in ipairs(model:GetDescendants()) do
		if isEffect(descendant) then
			if not enabled then
				if remember and savedEffects[descendant] == nil then
					savedEffects[descendant] = descendant.Enabled
				end
				descendant.Enabled = false
				if descendant:IsA("ParticleEmitter") then
					descendant:Clear()
				end
			elseif savedEffects[descendant] ~= nil then
				descendant.Enabled = savedEffects[descendant]
				savedEffects[descendant] = nil
			end
		end
	end
end

local function setLocalTransparency(model, value)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") or descendant:IsA("Decal") then
			descendant.LocalTransparencyModifier = value
		end
	end
end

local function setModelHidden(model, hidden)
	setLocalTransparency(model, hidden and 1 or 0)
	setEffectsEnabled(model, not hidden, true)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			if hidden then
				if savedCollide[descendant] == nil then
					savedCollide[descendant] = descendant.CanCollide
				end
				descendant.CanCollide = false
			elseif savedCollide[descendant] ~= nil then
				descendant.CanCollide = savedCollide[descendant]
				savedCollide[descendant] = nil
			end
		elseif descendant:IsA("Humanoid") then
			descendant.DisplayDistanceType = hidden and Enum.HumanoidDisplayDistanceType.None
				or Enum.HumanoidDisplayDistanceType.Viewer
		end
	end
end

------------------------------------------------------------------
-- 1) خوف MhmtMj8
------------------------------------------------------------------
local JOINT_NAMES = {
	neck = { "Neck" },
	root = { "RootJoint", "Root" },
	rArm = { "Right Shoulder", "RightShoulder" },
	lArm = { "Left Shoulder", "LeftShoulder" },
}

-- { دوران X, دوران Y, دوران Z } في فضاء الجزء الأب (راديان). look = مقدار الالتفات العشوائي.
local MOODS = {
	nervous    = { neck = { -0.12, 0, 0 }, root = { -0.05, 0, 0 }, rArm = { 0.25, 0, -0.12 }, lArm = { 0.25, 0, 0.12 }, look = 0.35 },
	lookAround = { neck = { -0.04, 0, 0 }, root = { -0.03, 0, 0 }, rArm = { 0.1, 0, -0.05 }, lArm = { 0.1, 0, 0.05 },  look = 0.8 },
	defensive  = { neck = { -0.05, 0, 0 }, root = { 0.07, 0, 0 },  rArm = { 1.35, 0, -0.3 },  lArm = { 1.35, 0, 0.3 },  look = 0.15 },
	hugSelf    = { neck = { -0.2, 0, 0 },  root = { -0.08, 0, 0 }, rArm = { 0.85, 0, -0.65 }, lArm = { 0.85, 0, 0.65 }, look = 0.25 },
	handsHead  = { neck = { -0.25, 0, 0 }, root = { -0.1, 0, 0 },  rArm = { 2.5, 0, -0.45 },  lArm = { 2.5, 0, 0.45 },  look = 0.1 },
	glance     = { neck = { -0.05, 0, 0 }, root = { 0.02, 0, 0 },  rArm = { 0.3, 0, -0.1 },   lArm = { 0.3, 0, 0.1 },   look = 0, focus = true },
	calm       = { neck = { 0, 0, 0 },     root = { 0, 0, 0 },     rArm = { 0, 0, 0 },        lArm = { 0, 0, 0 },        look = 0 },
}
local MOOD_POOL = { "nervous", "nervous", "lookAround", "lookAround", "defensive", "hugSelf", "glance", "glance" }

local Fear = {
	model = nil,
	joints = {},
	cur = {},
	mood = "nervous",
	moodUntil = 0,
	focus = nil,
	focusUntil = 0,
	glanceTarget = nil,
	back = 0,
	active = false,
	nearestRoot = nil,
	nearestDist = math.huge,
	nextScan = 0,
	nextBind = 0,
	accum = 0,
	seed = math.random() * 100,
}

local function restoreMain()
	for _, joint in pairs(Fear.joints) do
		if joint.motor.Parent then
			joint.motor.C0 = joint.original
		end
	end
	for key in pairs(Fear.cur) do
		Fear.cur[key] = { 0, 0, 0, 0, 0, 0 }
	end
	Fear.back = 0
	Fear.active = false
end

local function bindMain(model)
	if Fear.model and Fear.model ~= model then
		restoreMain()
	end
	Fear.model = model
	Fear.joints = {}
	Fear.cur = {}
	for key, names in pairs(JOINT_NAMES) do
		for _, name in ipairs(names) do
			local motor = model:FindFirstChild(name, true)
			if motor and motor:IsA("Motor6D") then
				Fear.joints[key] = { motor = motor, original = motor.C0 }
				break
			end
		end
		Fear.cur[key] = { 0, 0, 0, 0, 0, 0 }
	end
end

local function setMood(name, duration)
	if MOODS[name] then
		Fear.mood = name
		Fear.moodUntil = os.clock() + (duration or 3)
	end
end

local function getSceneHeads()
	local heads = {}
	for _, model in ipairs(CollectionService:GetTagged(Tags.Scene)) do
		local head = model:FindFirstChild("Head")
		if head then
			table.insert(heads, head)
		end
	end
	return heads
end

local function pickMood(now)
	local choice = Fear.mood
	for _ = 1, 6 do
		choice = MOOD_POOL[math.random(1, #MOOD_POOL)]
		if choice ~= Fear.mood then break end
	end
	Fear.mood = choice
	Fear.moodUntil = now + 2.5 + math.random() * 2.5
	if choice == "glance" then
		local heads = sceneVisibleForMe() and getSceneHeads() or {}
		if #heads > 0 then
			Fear.glanceTarget = heads[math.random(1, #heads)]
		elseif Fear.nearestRoot then
			Fear.glanceTarget = Fear.nearestRoot
		else
			Fear.glanceTarget = nil
		end
	end
end

local function lookAngles(mainRoot, head, targetPosition)
	local direction = mainRoot.CFrame:VectorToObjectSpace(targetPosition - head.Position)
	local flat = math.sqrt(direction.X * direction.X + direction.Z * direction.Z)
	local yaw = math.clamp(math.atan2(-direction.X, -direction.Z), -1, 1)
	local pitch = math.clamp(math.atan2(direction.Y, math.max(flat, 0.01)), -0.35, 0.35)
	return yaw, pitch
end

local function applyJoint(key, base, layer)
	local joint = Fear.joints[key]
	if not joint or not joint.motor.Parent then return end
	local original = joint.original
	local offset = Vector3.new(base[4] + layer[4], base[5] + layer[5], base[6] + layer[6])
	joint.motor.C0 = CFrame.new(original.Position + offset)
		* CFrame.Angles(base[1] + layer[1], base[2] + layer[2], base[3] + layer[3])
		* (original - original.Position)
end

local function scanNearest(mainRoot)
	local nearest, nearestDist = nil, math.huge
	for _, other in ipairs(Players:GetPlayers()) do
		local character = other.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			local distance = (root.Position - mainRoot.Position).Magnitude
			if distance < nearestDist then
				nearest, nearestDist = root, distance
			end
		end
	end
	Fear.nearestRoot, Fear.nearestDist = nearest, nearestDist
end

local function updateFear(dt, now, mainRoot)
	local model = Fear.model
	local head = model:FindFirstChild("Head")
	local calm = missionFinished()

	if now >= Fear.nextScan then
		Fear.nextScan = now + 0.3
		scanNearest(mainRoot)
	end
	if not calm and now >= Fear.moodUntil then
		pickMood(now)
	end

	local mood = calm and MOODS.calm or MOODS[Fear.mood]
	local closeAmount = 0
	if not calm and Fear.nearestDist < 10 then
		closeAmount = math.clamp((10 - Fear.nearestDist) / 6, 0, 1)
	end
	if closeAmount > 0.6 and Fear.mood ~= "handsHead" then
		mood = MOODS.defensive
	end
	Fear.back += (closeAmount * 0.9 - Fear.back) * (1 - math.exp(-dt * 3))

	-- اتجاه النظر: من يتكلم ← لاعب قريب جداً ← نظرة لمعجب ← التفات قلق
	local yaw, pitch = 0, 0
	local focusPosition
	if not calm and head then
		if Fear.focus and now < Fear.focusUntil and Fear.focus.Parent then
			focusPosition = Fear.focus.Position
		elseif closeAmount > 0.2 and Fear.nearestRoot and Fear.nearestRoot.Parent then
			focusPosition = Fear.nearestRoot.Position + Vector3.new(0, 1.5, 0)
		elseif mood.focus and Fear.glanceTarget and Fear.glanceTarget.Parent then
			focusPosition = Fear.glanceTarget.Position
		end
	end
	if focusPosition then
		yaw, pitch = lookAngles(mainRoot, head, focusPosition)
	elseif mood.look > 0 then
		yaw = (math.sin(now * 0.85) * 0.55 + math.noise(now * 0.5, Fear.seed) * 0.7) * mood.look
		pitch = math.noise(now * 0.4, Fear.seed + 3) * 0.08
	end

	-- الوضعية الأساسية (تنتقل بنعومة)
	local targets = {
		neck = { mood.neck[1] + pitch, mood.neck[2] + yaw, mood.neck[3], 0, 0, 0 },
		root = { mood.root[1] + Fear.back * 0.08, yaw * 0.25, mood.root[3], 0, 0, Fear.back },
		rArm = { mood.rArm[1], mood.rArm[2], mood.rArm[3], 0, calm and 0 or 0.07, 0 },
		lArm = { mood.lArm[1], mood.lArm[2], mood.lArm[3], 0, calm and 0 or 0.07, 0 },
	}
	local alpha = 1 - math.exp(-dt * (calm and 2.5 or 4.5))
	local maxDiff = 0
	for key, target in pairs(targets) do
		local cur = Fear.cur[key]
		if cur then
			for i = 1, 6 do
				local diff = target[i] - cur[i]
				cur[i] += diff * alpha
				maxDiff = math.max(maxDiff, math.abs(diff))
			end
		end
	end

	-- طبقات سريعة فوق الوضعية (رجفة، تنفس، تردد) – تتوقف عند الهدوء
	local k = calm and 0 or 1
	local breath = math.sin(now * 3.4)
	local shake = math.sin(now * 27) * 0.018 * k
	local layers = {
		neck = { 0, 0, math.sin(now * 9) * 0.008 * k, 0, 0, 0 },
		root = { 0, math.sin(now * 0.7) * 0.035 * k, (math.sin(now * 23) * 0.008 + math.sin(now * 31) * 0.006) * k,
			0, (breath * 0.015 - 0.04) * k, 0 },
		rArm = { math.sin(now * 1.7) * 0.04 * k, 0, shake, 0, breath * 0.02 * k, 0 },
		lArm = { math.sin(now * 1.9 + 1) * 0.04 * k, 0, -shake, 0, breath * 0.02 * k, 0 },
	}
	for key, cur in pairs(Fear.cur) do
		applyJoint(key, cur, layers[key] or { 0, 0, 0, 0, 0, 0 })
	end
	Fear.active = true

	if calm and maxDiff < 0.003 then
		restoreMain() -- هدأت تماماً: المفاصل الأصلية بالضبط، ولا تحديث بعدها
	end
end

local function onMainAdded(model)
	if model:IsA("Model") then
		bindMain(model)
	end
end
for _, model in ipairs(CollectionService:GetTagged(Tags.Main)) do
	onMainAdded(model)
end
CollectionService:GetInstanceAddedSignal(Tags.Main):Connect(onMainAdded)
CollectionService:GetInstanceRemovedSignal(Tags.Main):Connect(function(model)
	if model == Fear.model then
		restoreMain()
		Fear.model = nil
		Fear.joints = {}
	end
end)

RunService.Heartbeat:Connect(function(dt)
	local model = Fear.model
	if not model or not model.Parent then return end
	local mainRoot = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	if not mainRoot then return end
	local now = os.clock()
	-- مفاصل لم تصل بعد (StreamingEnabled): إعادة ربط كل ثانيتين
	if not Fear.joints.neck and now >= Fear.nextBind then
		Fear.nextBind = now + 2
		bindMain(model)
	end
	local distance = cameraDistance(mainRoot.Position)
	if distance > Scene.FearMaxDistance then
		if Fear.active then restoreMain() end
		return
	end
	if missionFinished() and not Fear.active then
		return
	end
	Fear.accum += dt
	if distance > 60 and Fear.accum < 1 / 30 then
		return -- تحديث أخف عند البعد
	end
	local step = math.min(Fear.accum, 0.1)
	Fear.accum = 0
	updateFear(step, now, mainRoot)
end)

------------------------------------------------------------------
-- 2) حركات الشخصيات الخمس
------------------------------------------------------------------
local fans = {}     -- [model] = ctrl
local chasers = {}  -- [model] = true

local function loadFanTracks(humanoid)
	local tracks = {}
	if humanoid.RigType ~= Enum.HumanoidRigType.R6 then
		return tracks -- لا تُستخدم أنميشنات R6 على Rig غير R6
	end
	local animator = humanoid:FindFirstChildOfClass("Animator") or humanoid:WaitForChild("Animator", 10)
	if not animator then return tracks end
	for name, id in pairs(FanSceneData.Animations) do
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if ok and track then
			if name == "idle" or name == "idleLook" or name == "walk" then
				track.Looped = true
				track.Priority = name == "walk" and Enum.AnimationPriority.Movement or Enum.AnimationPriority.Idle
			else
				track.Looped = false
				track.Priority = Enum.AnimationPriority.Action
			end
			tracks[name] = track
		end
	end
	return tracks
end

local function tweenCtrl(ctrl, instance, duration, goal, style, direction)
	local tween = TweenService:Create(instance,
		TweenInfo.new(duration, style or Enum.EasingStyle.Sine, direction or Enum.EasingDirection.InOut), goal)
	table.insert(ctrl.tweens, tween)
	tween:Play()
	return tween
end

local function stillCurrent(ctrl, token)
	return ctrl.token == token and ctrl.active and ctrl.model.Parent ~= nil and ctrl.root.Parent ~= nil
end

local function waitCtrl(ctrl, token, seconds)
	task.wait(seconds)
	return stillCurrent(ctrl, token)
end

local function playGesture(ctrl, token, name)
	local track = ctrl.tracks[name]
	if not track then
		return waitCtrl(ctrl, token, 1.5)
	end
	track:Play(0.25)
	local length = track.Length > 0 and track.Length or 2
	return waitCtrl(ctrl, token, math.clamp(length, 1.2, 3.5))
end

local ACTIONS = {}

ACTIONS.wave = function(ctrl, token)
	return playGesture(ctrl, token, "wave")
end

ACTIONS.point = function(ctrl, token)
	return playGesture(ctrl, token, "point")
end

ACTIONS.cheer = function(ctrl, token)
	return playGesture(ctrl, token, "cheer")
end

-- رفع اليد كأنه يطلب صورة (TweenService على مفصل الكتف)
ACTIONS.request = function(ctrl, token)
	local joint = ctrl.joints.rArm
	if not joint or not joint.motor.Parent then
		return playGesture(ctrl, token, "wave")
	end
	local original = joint.original
	local raised = CFrame.new(original.Position) * CFrame.Angles(2.85, 0, -0.15) * (original - original.Position)
	local raisedAlt = CFrame.new(original.Position) * CFrame.Angles(2.7, 0, -0.32) * (original - original.Position)
	tweenCtrl(ctrl, joint.motor, Motion.RaiseTime, { C0 = raised }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	if not waitCtrl(ctrl, token, Motion.RaiseTime) then return false end
	-- تحريك خفيف لليد المرفوعة
	local hold = randRange(Motion.RaiseHold)
	tweenCtrl(ctrl, joint.motor, hold * 0.5, { C0 = raisedAlt })
	if not waitCtrl(ctrl, token, hold * 0.5) then return false end
	tweenCtrl(ctrl, joint.motor, hold * 0.5, { C0 = raised })
	if not waitCtrl(ctrl, token, hold * 0.5) then return false end
	tweenCtrl(ctrl, joint.motor, 0.4, { C0 = original })
	return waitCtrl(ctrl, token, 0.4)
end

-- خطوة للأمام نحو MhmtMj8، توقف، ثم رجوع لمكانه
ACTIONS.step = function(ctrl, token)
	local walk = ctrl.tracks.walk
	local forward = ctrl.base * CFrame.new(0, 0, -Motion.StepDistance)
	if walk then
		walk:Play(0.2)
		walk:AdjustSpeed(0.7)
	end
	tweenCtrl(ctrl, ctrl.root, Motion.StepTime, { CFrame = forward })
	if not waitCtrl(ctrl, token, Motion.StepTime) then return false end
	if walk then walk:Stop(0.25) end
	if math.random() < 0.5 and ctrl.tracks.point then
		ctrl.tracks.point:Play(0.25)
	end
	if not waitCtrl(ctrl, token, randRange(Motion.StepPause)) then return false end
	if walk then
		walk:Play(0.2)
		walk:AdjustSpeed(0.6)
	end
	tweenCtrl(ctrl, ctrl.root, Motion.StepTime * 1.15, { CFrame = ctrl.base })
	if not waitCtrl(ctrl, token, Motion.StepTime * 1.15) then return false end
	if walk then walk:Stop(0.25) end
	return true
end

-- يلتفت لأصحابه ثم يعود ينظر إلى MhmtMj8
ACTIONS.turn = function(ctrl, token)
	local sign = (ctrl.index % 2 == 0) and 1 or -1
	if math.random() < 0.3 then sign = -sign end
	local turned = ctrl.base * CFrame.Angles(0, math.rad(Motion.TurnAngle) * sign, 0)
	tweenCtrl(ctrl, ctrl.root, Motion.TurnTime, { CFrame = turned })
	if not waitCtrl(ctrl, token, Motion.TurnTime + randRange(Motion.TurnHold)) then return false end
	tweenCtrl(ctrl, ctrl.root, Motion.TurnTime, { CFrame = ctrl.base })
	if not waitCtrl(ctrl, token, Motion.TurnTime) then return false end
	if math.random() < 0.5 then
		return playGesture(ctrl, token, "point")
	end
	return true
end

local function stopCtrl(ctrl)
	ctrl.token += 1
	ctrl.busy = false
	ctrl.active = false
	for _, tween in ipairs(ctrl.tweens) do
		tween:Cancel()
	end
	table.clear(ctrl.tweens)
	for _, track in pairs(ctrl.tracks) do
		if track.IsPlaying then
			track:Stop(0.3)
		end
	end
	if ctrl.root.Parent then
		ctrl.root.CFrame = ctrl.base
	end
	for _, joint in pairs(ctrl.joints) do
		if joint.motor.Parent then
			joint.motor.C0 = joint.original
		end
	end
end

local function startCtrl(ctrl, now)
	ctrl.active = true
	if ctrl.tracks.idle then
		ctrl.tracks.idle:Play(0.4)
	end
	ctrl.nextAt = now + randRange(Motion.FirstDelay) + (ctrl.index - 1) * 1.3
end

local function chooseAction(ctrl)
	local behavior = FanSceneData.FanBehaviors[ctrl.index] or FanSceneData.FanBehaviors[1]
	if math.random() < Motion.PrimaryChance and behavior.primary ~= ctrl.lastAction then
		return behavior.primary
	end
	local options = {}
	for _, action in ipairs(behavior.others) do
		if action ~= ctrl.lastAction then
			table.insert(options, action)
		end
	end
	return options[math.random(1, math.max(1, #options))] or behavior.primary
end

local function runAction(ctrl)
	ctrl.busy = true
	local token = ctrl.token
	local action = chooseAction(ctrl)
	ctrl.lastAction = action
	task.spawn(function()
		local ok, err = pcall(ACTIONS[action] or ACTIONS.wave, ctrl, token)
		if not ok then
			warn("[FanSceneClient] " .. tostring(err))
		end
		if ctrl.token == token then
			ctrl.busy = false
			ctrl.nextAt = os.clock() + randRange(Motion.ActionInterval)
		end
	end)
end

local function removeCtrl(model)
	local ctrl = fans[model]
	if not ctrl then return end
	fans[model] = nil
	stopCtrl(ctrl)
	for _, track in pairs(ctrl.tracks) do
		track:Destroy()
	end
	table.clear(ctrl.tracks)
end

local function applyHidden(ctrl)
	local hidden = not sceneVisibleForMe()
	if ctrl.hidden == hidden then return end
	ctrl.hidden = hidden
	if hidden and ctrl.active then
		stopCtrl(ctrl)
	end
	setModelHidden(ctrl.model, hidden)
end

local function addSceneFan(model)
	if fans[model] or not model:IsA("Model") then return end
	local humanoid = model:WaitForChild("Humanoid", 15)
	local root = model:WaitForChild("HumanoidRootPart", 15)
	local head = model:WaitForChild("Head", 15)
	local torso = model:WaitForChild("Torso", 15)
	if not humanoid or not root or not head or not model.Parent or fans[model] then return end
	local ctrl = {
		model = model,
		index = tonumber(model:GetAttribute("FanIndex")) or 1,
		humanoid = humanoid,
		root = root,
		head = head,
		base = root.CFrame,
		tracks = loadFanTracks(humanoid),
		joints = {},
		tweens = {},
		active = false,
		hidden = nil,
		busy = false,
		token = 0,
		nextAt = 0,
		lastAction = nil,
	}
	local shoulder = torso and torso:FindFirstChild("Right Shoulder")
	if shoulder and shoulder:IsA("Motor6D") then
		ctrl.joints.rArm = { motor = shoulder, original = shoulder.C0 }
	end
	fans[model] = ctrl
	applyHidden(ctrl)
end

for _, model in ipairs(CollectionService:GetTagged(Tags.Scene)) do
	task.spawn(addSceneFan, model)
end
CollectionService:GetInstanceAddedSignal(Tags.Scene):Connect(function(model)
	task.spawn(addSceneFan, model)
end)
CollectionService:GetInstanceRemovedSignal(Tags.Scene):Connect(removeCtrl)

-- حلقة جدولة واحدة لكل الشخصيات
task.spawn(function()
	while true do
		task.wait(0.2)
		local now = os.clock()
		local visible = sceneVisibleForMe()
		for model, ctrl in pairs(fans) do
			if not model.Parent or not ctrl.root.Parent then
				removeCtrl(model)
			else
				applyHidden(ctrl)
				local shouldRun = visible and cameraDistance(ctrl.root.Position) <= Motion.ActiveDistance
				if shouldRun and not ctrl.active then
					startCtrl(ctrl, now)
				elseif not shouldRun and ctrl.active then
					stopCtrl(ctrl)
				end
				if ctrl.active and not ctrl.busy and now >= ctrl.nextAt then
					runAction(ctrl)
				end
			end
		end
	end
end)

------------------------------------------------------------------
-- 3) الحوارات
------------------------------------------------------------------
local dialogueEpoch = 0
local fanBags = {}
for index, lines in pairs(FanSceneData.FanLines) do
	fanBags[index] = newBag(lines)
end
local mainBag = newBag(FanSceneData.MainLines)
local chaserBag = newBag(FanSceneData.ChaserLines)

local function getMainHead()
	return Fear.model and Fear.model.Parent and Fear.model:FindFirstChild("Head") or nil
end

local function sceneDialogueAllowed()
	if not sceneVisibleForMe() then return false end
	local head = getMainHead()
	return head ~= nil and cameraDistance(head.Position) <= Dialogue.MaxDistance
end

-- حوار المشهد: معجب يتكلم ← MhmtMj8 ترد (أحياناً) ← انتظار
task.spawn(function()
	task.wait(randRange(Dialogue.FirstDelay))
	local lastIndex
	while true do
		if sceneDialogueAllowed() then
			local epoch = dialogueEpoch
			local function isCurrent()
				return epoch == dialogueEpoch and sceneDialogueAllowed()
			end
			local candidates = {}
			for _, ctrl in pairs(fans) do
				if ctrl.active and ctrl.head.Parent and ctrl.index ~= lastIndex then
					table.insert(candidates, ctrl)
				end
			end
			if #candidates == 0 then
				for _, ctrl in pairs(fans) do
					if ctrl.active and ctrl.head.Parent then
						table.insert(candidates, ctrl)
					end
				end
			end
			local speaker = candidates[math.random(1, math.max(1, #candidates))]
			if speaker then
				lastIndex = speaker.index
				local line = nextFromBag(fanBags[speaker.index] or fanBags[1])
				Fear.focus = speaker.head
				Fear.focusUntil = os.clock() + 3
				local done = SpeechBubble.say(speaker.head, line, { isCurrent = isCurrent })
				if done and math.random() < Dialogue.ReplyChance then
					task.wait(randRange(Dialogue.ReplyDelay))
					local mainHead = getMainHead()
					if isCurrent() and mainHead then
						local reply = nextFromBag(mainBag)
						if reply then
							setMood(reply.mood, 4)
							SpeechBubble.say(mainHead, reply.text, { isCurrent = isCurrent })
						end
					end
				end
			end
			task.wait(randRange(Dialogue.ExchangeGap))
		else
			task.wait(1)
		end
	end
end)

-- جمل شخصيات الملاحقة (لصاحب المهمة فقط)
task.spawn(function()
	while true do
		task.wait(randRange(Dialogue.ChaserInterval))
		if getStatus() == "active" then
			local options = {}
			for model in pairs(chasers) do
				if model.Parent and model:GetAttribute(Scene.OwnerAttribute) == player.UserId
					and not model:GetAttribute("Vanishing") then
					local humanoid = model:FindFirstChildOfClass("Humanoid")
					local head = model:FindFirstChild("Head")
					if humanoid and humanoid.Health > 0 and head and cameraDistance(head.Position) <= Dialogue.ChaserDistance then
						table.insert(options, { model = model, head = head, humanoid = humanoid })
					end
				end
			end
			if #options > 0 then
				local pick = options[math.random(1, #options)]
				local epoch = dialogueEpoch
				task.spawn(SpeechBubble.say, pick.head, nextFromBag(chaserBag), {
					isCurrent = function()
						return epoch == dialogueEpoch and getStatus() == "active" and pick.model.Parent ~= nil
							and not pick.model:GetAttribute("Vanishing") and pick.humanoid.Health > 0
					end,
				})
			end
		end
	end
end)

------------------------------------------------------------------
-- 4) الاختفاء التدريجي (Vanishing) + إيقاف المؤثرات فوراً
------------------------------------------------------------------
local fading = {} -- [model] = { start, duration }
local fadeConnection

local function stepFades()
	local now = os.clock()
	local any = false
	for model, info in pairs(fading) do
		if not model.Parent then
			fading[model] = nil
		else
			any = true
			local alpha = math.clamp((now - info.start) / info.duration, 0, 1)
			setLocalTransparency(model, alpha * alpha * (3 - 2 * alpha))
			if alpha >= 1 then
				fading[model] = nil
			end
		end
	end
	if not any and fadeConnection then
		fadeConnection:Disconnect()
		fadeConnection = nil
	end
end

local function startFade(model)
	if fading[model] then return end
	setEffectsEnabled(model, false, false)
	if fans[model] then
		removeCtrl(model)
	end
	local duration = tonumber(model:GetAttribute("VanishTime")) or 0.8
	fading[model] = { start = os.clock(), duration = math.max(duration, 0.05) }
	if not fadeConnection then
		fadeConnection = RunService.Heartbeat:Connect(stepFades)
	end
end

local watched = setmetatable({}, { __mode = "k" })
local function watchVanish(model)
	if watched[model] or not model:IsA("Model") then return end
	watched[model] = true
	if model:GetAttribute("Vanishing") then
		startFade(model)
	end
	model:GetAttributeChangedSignal("Vanishing"):Connect(function()
		if model:GetAttribute("Vanishing") then
			startFade(model)
		end
	end)
end

for _, tag in ipairs({ Tags.Scene, Tags.Chaser }) do
	for _, model in ipairs(CollectionService:GetTagged(tag)) do
		watchVanish(model)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(watchVanish)
end
for _, model in ipairs(CollectionService:GetTagged(Tags.Chaser)) do
	chasers[model] = true
end
CollectionService:GetInstanceAddedSignal(Tags.Chaser):Connect(function(model)
	chasers[model] = true
end)
CollectionService:GetInstanceRemovedSignal(Tags.Chaser):Connect(function(model)
	chasers[model] = nil
	fading[model] = nil
end)

------------------------------------------------------------------
-- 5) تغيّر حالة المهمة: إيقاف الحوارات فوراً وإخفاء/إظهار المشهد
------------------------------------------------------------------
player:GetAttributeChangedSignal(Scene.StatusAttribute):Connect(function()
	dialogueEpoch += 1
	SpeechBubble.clearAll()
	Fear.focus = nil
	for _, ctrl in pairs(fans) do
		applyHidden(ctrl)
	end
end)

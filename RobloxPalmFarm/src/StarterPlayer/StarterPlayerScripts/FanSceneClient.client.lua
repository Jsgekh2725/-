--[[
	FanSceneClient  (LocalScript)  ← جديد
	المكان: StarterPlayer > StarterPlayerScripts > FanSceneClient

	مؤثرات مشهد MhmtMj8 عند العميل فقط (عرض، لا يؤثر على أي قرار في السيرفر):
		• MhmtMj8 خائفة ومتوترة: نظرات قلقة يميناً ويساراً، رجفة خفيفة، انحناء بسيط،
		  أكتاف مرفوعة قليلاً، وتردد خفيف في الوقوف (غير مبالغ فيه). تعمل مع R6 و R15
		  عبر Motor6D، وفقط عندما تكون الكاميرا قريبة (توفير الأداء).
		• بعد قبول اللاعب للمهمة، شخصيات المشهد الثابت تختفي عنده فقط
		  (لأنها خرجت تلاحقه، وبعد الإكمال لا تعود أبداً)؛ باقي اللاعبين يرونها كما هي.
		• اختفاء تدريجي خفيف لأي شخصية عليها الخاصية Vanishing (يحذفها السيرفر بعده).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))

local Scene = SharedConfig.FanScene
local player = Players.LocalPlayer

------------------------------------------------------------------
-- أدوات
------------------------------------------------------------------
local function setLocalTransparency(model, value)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") or descendant:IsA("Decal") then
			descendant.LocalTransparencyModifier = value
		end
	end
end

------------------------------------------------------------------
-- 1) خوف MhmtMj8 (Motor6D C0)
------------------------------------------------------------------
local JOINTS = {
	neck      = { "Neck" },
	root      = { "RootJoint", "Root" },
	rShoulder = { "Right Shoulder", "RightShoulder" },
	lShoulder = { "Left Shoulder", "LeftShoulder" },
}

local mainModel
local joints = {}   -- [key] = { motor, original }
local fearActive = false

local function findMotor(model, names)
	for _, name in ipairs(names) do
		local motor = model:FindFirstChild(name, true)
		if motor and motor:IsA("Motor6D") then
			return motor
		end
	end
	return nil
end

local function bindMainModel(model)
	mainModel = model
	joints = {}
	for key, names in pairs(JOINTS) do
		local motor = findMotor(model, names)
		if motor then
			joints[key] = { motor = motor, original = motor.C0 }
		end
	end
end

local function restoreJoints()
	for _, joint in pairs(joints) do
		if joint.motor.Parent then
			joint.motor.C0 = joint.original
		end
	end
	fearActive = false
end

-- تدوير حول مكان المفصل نفسه (في فضاء الجزء الأب) مع إزاحة اختيارية
local function pose(joint, rotation, offset)
	if not joint or not joint.motor.Parent then return end
	local original = joint.original
	joint.motor.C0 = CFrame.new(original.Position + (offset or Vector3.zero)) * rotation * (original - original.Position)
end

local seed = math.random() * 100

local function updateFear(t)
	-- نظرات قلقة: التفات بطيء + التفاتة سريعة أحياناً (ضوضاء ناعمة)
	local glance = math.noise(t * 0.45, seed) * 0.9
	local yaw = math.sin(t * 0.8) * 0.25 + glance * 0.35
	local pitch = -0.1 + math.sin(t * 1.6) * 0.04
	pose(joints.neck, CFrame.Angles(pitch, yaw, math.sin(t * 9) * 0.01))

	-- رجفة خفيفة + انحناء بسيط + تردد (تمايل خفيف للأمام والخلف)
	local tremble = math.sin(t * 22) * 0.012 + math.sin(t * 31) * 0.008
	local hesitate = math.noise(t * 0.3, seed + 7) * 0.06
	local sway = math.sin(t * 1.2) * 0.03
	pose(joints.root, CFrame.Angles(-0.07 + hesitate, sway * 0.5, sway + tremble), Vector3.new(0, -0.05, 0))

	-- أكتاف مرفوعة قليلاً وترتجف
	local shoulderShake = math.sin(t * 26) * 0.015
	pose(joints.rShoulder, CFrame.Angles(0, 0, shoulderShake), Vector3.new(0, 0.08, 0))
	pose(joints.lShoulder, CFrame.Angles(0, 0, -shoulderShake), Vector3.new(0, 0.08, 0))
	fearActive = true
end

local function findMainModel()
	local model = Workspace:FindFirstChild(Scene.MainModel, true)
	if model and model:IsA("Model") and model:FindFirstChildOfClass("Humanoid") then
		return model
	end
	return nil
end

task.spawn(function()
	while not mainModel do
		local model = findMainModel()
		if model then
			bindMainModel(model)
			break
		end
		task.wait(3)
	end
end)

RunService.Heartbeat:Connect(function()
	if not mainModel then return end
	if not mainModel.Parent then
		mainModel = nil
		joints = {}
		task.spawn(function()
			while not mainModel do
				local model = findMainModel()
				if model then
					bindMainModel(model)
					break
				end
				task.wait(3)
			end
		end)
		return
	end
	local camera = Workspace.CurrentCamera
	local root = mainModel:FindFirstChild("HumanoidRootPart") or mainModel.PrimaryPart
	if not camera or not root then return end
	if (camera.CFrame.Position - root.Position).Magnitude <= Scene.FearMaxDistance then
		updateFear(os.clock())
	elseif fearActive then
		restoreJoints()
	end
end)

------------------------------------------------------------------
-- 2) إخفاء شخصيات المشهد عند اللاعب الذي قبل المهمة
------------------------------------------------------------------
local runtime = Workspace:WaitForChild(Scene.RuntimeFolder, 60)

local function shouldHideScene()
	local status = player:GetAttribute(Scene.StatusAttribute)
	return status ~= nil and status ~= "none"
end

local function applySceneModel(model, hidden)
	setLocalTransparency(model, hidden and 1 or 0)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			-- محلياً فقط: لا يصطدم اللاعب بشخصيات غير مرئية عنده
			if descendant:GetAttribute("PF_OrigCollide") == nil then
				descendant:SetAttribute("PF_OrigCollide", descendant.CanCollide)
			end
			descendant.CanCollide = (not hidden) and descendant:GetAttribute("PF_OrigCollide") == true
		elseif descendant:IsA("Humanoid") then
			descendant.DisplayDistanceType = hidden and Enum.HumanoidDisplayDistanceType.None
				or Enum.HumanoidDisplayDistanceType.Viewer
		end
	end
end

local function getSceneFolder()
	return runtime and runtime:FindFirstChild(Scene.SceneFolder)
end

local function refreshScene()
	local folder = getSceneFolder()
	if not folder then return end
	local hidden = shouldHideScene()
	for _, model in ipairs(folder:GetChildren()) do
		if model:IsA("Model") then
			applySceneModel(model, hidden)
		end
	end
end

player:GetAttributeChangedSignal(Scene.StatusAttribute):Connect(refreshScene)

------------------------------------------------------------------
-- 3) الاختفاء التدريجي (Vanishing)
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
			setLocalTransparency(model, alpha)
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
	local duration = tonumber(model:GetAttribute("VanishTime")) or 0.8
	fading[model] = { start = os.clock(), duration = math.max(duration, 0.05) }
	if not fadeConnection then
		fadeConnection = RunService.Heartbeat:Connect(stepFades)
	end
end

local function watchFan(model)
	if not model:IsA("Model") or model:GetAttribute("PF_FanWatched") then return end
	model:SetAttribute("PF_FanWatched", true)
	if model:GetAttribute("Vanishing") then
		startFade(model)
	end
	model:GetAttributeChangedSignal("Vanishing"):Connect(function()
		if model:GetAttribute("Vanishing") then
			startFade(model)
		end
	end)
end

if runtime then
	local pendingRefresh = false
	local function scheduleRefresh()
		if pendingRefresh then return end
		pendingRefresh = true
		task.delay(0.2, function()
			pendingRefresh = false
			refreshScene()
		end)
	end

	for _, folder in ipairs(runtime:GetChildren()) do
		for _, model in ipairs(folder:GetChildren()) do
			watchFan(model)
		end
	end
	runtime.DescendantAdded:Connect(function(descendant)
		local parent = descendant.Parent
		if descendant:IsA("Model") and parent and parent.Parent == runtime then
			watchFan(descendant)
		end
		-- أجزاء أو شخصيات جديدة في المشهد (يُبنى بعد دخول اللاعب أحياناً)
		local folder = getSceneFolder()
		if folder and descendant:IsDescendantOf(folder) then
			scheduleRefresh()
		end
	end)
	refreshScene()
else
	warn("[FanSceneClient] لم يتم العثور على Workspace > " .. Scene.RuntimeFolder)
end

--[[
	╔══════════════════════════════════════════════════════════════════╗
	║  Msa3PhotoScene_Server  (Script عادي - يعمل على السيرفر)          ║
	╠══════════════════════════════════════════════════════════════════╣
	║  مكانه:   داخل السكن R6 (الموديل) الموجود في Workspace            ║
	║  ابنه:    LocalScript باسم  "Msa3PhotoScene_Client"               ║
	║                                                                  ║
	║  Workspace                                                       ║
	║  ├── <السكن R6>            (Model فيه Humanoid + Torso + ...)     ║
	║  │   └── Msa3PhotoScene_Server        (Script)                   ║
	║  │       └── Msa3PhotoScene_Client    (LocalScript)              ║
	║                                                                  ║
	║  لا يحتاج أي زر أو Part أو ProximityPrompt:                      ║
	║  المشهد يبدأ تلقائياً عندما يقترب اللاعب من السكن.               ║
	╚══════════════════════════════════════════════════════════════════╝

	وظيفة هذا السكربت:
	  1) يتحقق أن السكن الأب R6 ويجهزه للأنميشن (يثبّت HumanoidRootPart فقط).
	  2) يجهز قوالب الشخصيات الخمس بمظهرها الحقيقي (أو مظهر احتياطي)
	     داخل ReplicatedStorage (القوالب هناك لا تظهر لأحد في العالم).
	  3) ينسخ الـ LocalScript إلى PlayerGui لكل لاعب (حتى يشتغل عنده).
	  4) يراقب اقتراب كل لاعب من السكن، وعند اقترابه يرسل أمر بدء المشهد للاعب نفسه فقط.
	     الشخصيات تُنشأ عند اللاعب فقط (Client-Side) فلا يراها غيره أبداً.
	  5) يمنع المشاهد المكررة ويمسح جلسة اللاعب عند انتهاء المشهد أو خروجه.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

---------------------------------------------------------------------
-- الإعدادات
---------------------------------------------------------------------
local CONFIG = {
	TriggerDistance = 18, -- يبدأ المشهد عندما يقترب اللاعب من السكن لهذه المسافة (ستد)
	RearmDistance = 32, -- بعد انتهاء المشهد لازم يبتعد اللاعب لهذه المسافة ثم يرجع حتى يتكرر

	ClientScriptName = "Msa3PhotoScene_Client",
	RuntimeGuiName = "Msa3PhotoScene_Runtime",
	AssetsFolderName = "Msa3PhotoScene_Assets",

	-- لازم تكون نفس الأسماء الموجودة في سكربت الكلاينت
	NpcUsernames = { "4sweet74", "Marina52007", "mohmmedda", "noop17482", "BaffyMilana" },

	SceneDuration = 32, -- مدة المشهد بالثواني (قبل لقطة الصورة الختامية)
	Cooldown = 2, -- ثواني انتظار بعد انتهاء المشهد قبل السماح بمشهد جديد لنفس اللاعب
	SessionGrace = 30, -- وقت أمان إضافي لمسح الجلسة لو الكلاينت ما رد
	TemplateWaitTimeout = 15, -- أقصى انتظار لتحميل مظاهر الشخصيات
	ClientReadyTimeout = 10, -- أقصى انتظار لجاهزية سكربت الكلاينت
	LookupRetries = 3, -- عدد محاولات تحميل مظهر كل لاعب
}

-- ألوان المظهر الاحتياطي لكل شخصية (لو فشل تحميل المظهر الحقيقي)
local FALLBACK_LOOKS = {
	["4sweet74"] = { skin = Color3.fromRGB(234, 184, 146), shirt = Color3.fromRGB(255, 99, 146), pants = Color3.fromRGB(40, 40, 60) },
	["Marina52007"] = { skin = Color3.fromRGB(255, 214, 180), shirt = Color3.fromRGB(170, 120, 255), pants = Color3.fromRGB(60, 50, 90) },
	["mohmmedda"] = { skin = Color3.fromRGB(196, 140, 100), shirt = Color3.fromRGB(60, 160, 255), pants = Color3.fromRGB(30, 45, 80) },
	["noop17482"] = { skin = Color3.fromRGB(245, 200, 160), shirt = Color3.fromRGB(80, 200, 120), pants = Color3.fromRGB(45, 45, 45) },
	["BaffyMilana"] = { skin = Color3.fromRGB(255, 225, 200), shirt = Color3.fromRGB(255, 190, 60), pants = Color3.fromRGB(110, 60, 40) },
}
local DEFAULT_LOOK = { skin = Color3.fromRGB(245, 205, 48), shirt = Color3.fromRGB(13, 105, 172), pants = Color3.fromRGB(39, 70, 45) }

local function log(...)
	print("[Msa3PhotoScene]", ...)
end
local function warnf(...)
	warn("[Msa3PhotoScene]", ...)
end

---------------------------------------------------------------------
-- 1) التحقق من السكن الأساسي (الأب) وتجهيزه
---------------------------------------------------------------------
local mainRig = script.Parent
if not (mainRig and mainRig:IsA("Model")) then
	warnf("لازم يكون السكربت داخل موديل السكن R6 مباشرة. الأب الحالي:", mainRig and mainRig:GetFullName())
	return
end

local mainHumanoid = mainRig:FindFirstChildOfClass("Humanoid")
if not mainHumanoid then
	warnf("السكن", mainRig.Name, "ما فيه Humanoid. السكربت متوقف.")
	return
end
if mainHumanoid.RigType ~= Enum.HumanoidRigType.R6 then
	warnf("السكن", mainRig.Name, "ليس R6 (النظام يدعم R6 فقط). السكربت متوقف.")
	return
end

local mainTorso = mainRig:FindFirstChild("Torso")
local mainRoot = mainRig:FindFirstChild("HumanoidRootPart")
if not (mainTorso and mainTorso:IsA("BasePart")) then
	warnf("السكن", mainRig.Name, "ما فيه Torso (ليس R6 صحيح). السكربت متوقف.")
	return
end

-- نثبّت HumanoidRootPart فقط، ونفك تثبيت الأجزاء المرتبطة بالمفاصل،
-- حتى تتحرك الأطراف عن طريق Motor6D (الأجزاء المثبتة Anchored ما تتحرك بالمفاصل).
local function prepareMainRig()
	local anchorPart = (mainRoot and mainRoot:IsA("BasePart")) and mainRoot or mainTorso
	anchorPart.Anchored = true

	for _, part in mainRig:GetDescendants() do
		if part:IsA("BasePart") and part ~= anchorPart and part.Anchored then
			local ok, joints = pcall(part.GetJoints, part)
			if ok and #joints > 0 then
				part.Anchored = false
				-- لو الجزء مو مربوط فعلياً بالجسم سيطيح، فنرجع نثبته
				if not part:IsGrounded() then
					part.Anchored = true
				end
			end
		end
	end

	-- السكن دائماً موجود عند كل اللاعبين (مهم لو StreamingEnabled شغال)
	pcall(function()
		mainRig.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end)
	mainHumanoid.BreakJointsOnDeath = false

	-- تحقق من وجود المفاصل الأساسية
	local required = { Neck = "Head", ["Right Shoulder"] = "Right Arm", ["Left Shoulder"] = "Left Arm", ["Right Hip"] = "Right Leg", ["Left Hip"] = "Left Leg" }
	for motorName in required do
		local m = mainTorso:FindFirstChild(motorName)
		if not (m and m:IsA("Motor6D")) then
			warnf(("تنبيه: المفصل '%s' غير موجود في Torso السكن؛ الحركة الخاصة به ستُتجاهل."):format(motorName))
		end
	end
end
prepareMainRig()

---------------------------------------------------------------------
-- 3) مجلد الأصول + RemoteEvent + القوالب
---------------------------------------------------------------------
local assets = ReplicatedStorage:FindFirstChild(CONFIG.AssetsFolderName)
if not assets then
	assets = Instance.new("Folder")
	assets.Name = CONFIG.AssetsFolderName
	assets.Parent = ReplicatedStorage
end

local remote = assets:FindFirstChild("SceneEvent")
if not (remote and remote:IsA("RemoteEvent")) then
	if remote then
		remote:Destroy()
	end
	remote = Instance.new("RemoteEvent")
	remote.Name = "SceneEvent"
	remote.Parent = assets
end

local templatesFolder = assets:FindFirstChild("Templates")
if templatesFolder then
	templatesFolder:ClearAllChildren()
else
	templatesFolder = Instance.new("Folder")
	templatesFolder.Name = "Templates"
	templatesFolder.Parent = assets
end

---------------------------------------------------------------------
-- 4) بناء قوالب الشخصيات (R6 فقط)
---------------------------------------------------------------------
local R6_PARTS = { "HumanoidRootPart", "Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }

local function isValidR6(model)
	if not (model and model:IsA("Model")) then
		return false
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.RigType ~= Enum.HumanoidRigType.R6 then
		return false
	end
	for _, n in R6_PARTS do
		local p = model:FindFirstChild(n)
		if not (p and p:IsA("BasePart")) then
			return false
		end
	end
	local torso = model.Torso
	return torso:FindFirstChild("Neck") ~= nil and model.HumanoidRootPart:FindFirstChildOfClass("Motor6D") ~= nil
end

-- شخصية R6 مبنية يدوياً (آخر احتياط لو فشل كل شيء)
local function buildProceduralR6(name, look)
	look = look or DEFAULT_LOOK
	local model = Instance.new("Model")
	model.Name = name

	local function newPart(partName, size, color)
		local p = Instance.new("Part")
		p.Name = partName
		p.Size = size
		p.Color = color
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanCollide = false
		p.Parent = model
		return p
	end

	local root = newPart("HumanoidRootPart", Vector3.new(2, 2, 1), Color3.new(1, 1, 1))
	root.Transparency = 1
	root.Anchored = true
	local torso = newPart("Torso", Vector3.new(2, 2, 1), look.shirt)
	local head = newPart("Head", Vector3.new(2, 1, 1), look.skin)
	local leftArm = newPart("Left Arm", Vector3.new(1, 2, 1), look.skin)
	local rightArm = newPart("Right Arm", Vector3.new(1, 2, 1), look.skin)
	local leftLeg = newPart("Left Leg", Vector3.new(1, 2, 1), look.pants)
	local rightLeg = newPart("Right Leg", Vector3.new(1, 2, 1), look.pants)

	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	mesh.Parent = head

	local face = Instance.new("Decal")
	face.Name = "face"
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head

	torso.CFrame = root.CFrame
	head.CFrame = torso.CFrame * CFrame.new(0, 1.5, 0)
	leftArm.CFrame = torso.CFrame * CFrame.new(-1.5, 0, 0)
	rightArm.CFrame = torso.CFrame * CFrame.new(1.5, 0, 0)
	leftLeg.CFrame = torso.CFrame * CFrame.new(-0.5, -2, 0)
	rightLeg.CFrame = torso.CFrame * CFrame.new(0.5, -2, 0)

	local function motor(motorName, p0, p1, c0, c1)
		local m = Instance.new("Motor6D")
		m.Name = motorName
		m.Part0 = p0
		m.Part1 = p1
		m.C0 = c0
		m.C1 = c1
		m.Parent = p0
	end
	-- قيم المفاصل القياسية لـ R6
	motor("RootJoint", root, torso, CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0))
	motor("Neck", torso, head, CFrame.new(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), CFrame.new(0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0))
	motor("Right Shoulder", torso, rightArm, CFrame.new(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), CFrame.new(-0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0))
	motor("Left Shoulder", torso, leftArm, CFrame.new(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), CFrame.new(0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0))
	motor("Right Hip", torso, rightLeg, CFrame.new(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), CFrame.new(0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0))
	motor("Left Hip", torso, leftLeg, CFrame.new(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), CFrame.new(-0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0))

	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.Parent = model

	model.PrimaryPart = root
	return model
end

-- تنظيف القالب وتجهيزه ليكون شخصية عرض (بدون سكربتات، بدون تصادم)
local function sanitizeTemplate(model, username, source)
	model.Name = username

	for _, d in model:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("ModuleScript") or d:IsA("ForceField") or d:IsA("Animator") then
			d:Destroy()
		end
	end

	local hum = model:FindFirstChildOfClass("Humanoid")
	hum.DisplayName = username
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	hum.NameDisplayDistance = 70
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	pcall(function()
		hum.EvaluateStateMachine = false -- شخصية عرض: لا نحتاج آلة حالات Humanoid
	end)

	local root = model.HumanoidRootPart
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = (p == root)
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			p.Massless = true
		end
	end
	root.Transparency = 1
	model.PrimaryPart = root
	model:SetAttribute("Msa3AppearanceSource", source)
	return model
end

local function withRetries(fn, ...)
	local lastErr
	for attempt = 1, CONFIG.LookupRetries do
		local ok, result = pcall(fn, ...)
		if ok and result ~= nil then
			return result
		end
		lastErr = result
		task.wait(attempt * 1.25)
	end
	return nil, lastErr
end

local templateReady = {} -- [username] = true عند الجاهزية

local function buildTemplate(username)
	local model, source

	-- (أ) المظهر الحقيقي من اسم المستخدم
	local userId, err = withRetries(function()
		local id = Players:GetUserIdFromNameAsync(username)
		return (typeof(id) == "number" and id > 0) and id or nil
	end)

	if userId then
		local desc
		desc, err = withRetries(function()
			return Players:GetHumanoidDescriptionFromUserId(userId)
		end)
		if desc then
			local ok, result = pcall(function()
				return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R6)
			end)
			if ok and isValidR6(result) then
				model, source = result, "Avatar"
			else
				if ok and result then
					result:Destroy()
				end
				err = ok and "النموذج الناتج ليس R6 صالح" or result
			end
		end
	end

	-- (ب) احتياط 1: وصف افتراضي بألوان مميزة
	if not model then
		warnf(("تعذر تحميل مظهر %s (%s). سيتم استخدام مظهر احتياطي."):format(username, tostring(err)))
		local look = FALLBACK_LOOKS[username] or DEFAULT_LOOK
		local ok, result = pcall(function()
			local d = Instance.new("HumanoidDescription")
			d.HeadColor = look.skin
			d.LeftArmColor = look.skin
			d.RightArmColor = look.skin
			d.TorsoColor = look.shirt
			d.LeftLegColor = look.pants
			d.RightLegColor = look.pants
			return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R6)
		end)
		if ok and isValidR6(result) then
			model, source = result, "FallbackDescription"
		else
			if ok and result then
				result:Destroy()
			end
			-- (ج) احتياط 2: بناء يدوي كامل
			model, source = buildProceduralR6(username, look), "Procedural"
		end
	end

	sanitizeTemplate(model, username, source)
	local old = templatesFolder:FindFirstChild(username)
	if old then
		old:Destroy()
	end
	model.Parent = templatesFolder
	templateReady[username] = true
	log(("القالب جاهز: %s (%s)"):format(username, source))
end

for _, username in CONFIG.NpcUsernames do
	task.spawn(function()
		local ok, e = pcall(buildTemplate, username)
		if not ok then
			warnf("خطأ أثناء تجهيز", username, e)
			local fallback = sanitizeTemplate(buildProceduralR6(username, FALLBACK_LOOKS[username]), username, "Procedural")
			fallback.Parent = templatesFolder
			templateReady[username] = true
		end
	end)
end

local function allTemplatesReady()
	for _, username in CONFIG.NpcUsernames do
		if not templateReady[username] then
			return false
		end
	end
	return true
end

local function waitUntil(predicate, timeout)
	local deadline = os.clock() + timeout
	while not predicate() do
		if os.clock() > deadline then
			return false
		end
		task.wait(0.1)
	end
	return true
end

---------------------------------------------------------------------
-- 5) تثبيت سكربت الكلاينت عند كل لاعب
---------------------------------------------------------------------
local clientTemplate = script:WaitForChild(CONFIG.ClientScriptName, 15)
if not (clientTemplate and clientTemplate:IsA("LocalScript")) then
	warnf(("لم يتم العثور على LocalScript باسم '%s' داخل هذا السكربت. النظام لن يعمل بدونه."):format(CONFIG.ClientScriptName))
	return
end

local clientReady = {} -- [player] = true

local function installRuntime(player)
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 30)
	if not playerGui or playerGui:FindFirstChild(CONFIG.RuntimeGuiName) then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = CONFIG.RuntimeGuiName
	gui.ResetOnSpawn = false -- يبقى بعد موت اللاعب
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 50

	local rigRef = Instance.new("ObjectValue")
	rigRef.Name = "MainRig"
	rigRef.Value = mainRig
	rigRef.Parent = gui

	local ls = clientTemplate:Clone()
	ls.Enabled = true
	ls.Parent = gui

	gui.Parent = playerGui
end

---------------------------------------------------------------------
-- 6) الجلسات (مشهد واحد لكل لاعب) + منع التكرار
---------------------------------------------------------------------
local sessions = {} -- [player] = { id = string, expires = number }
local lastEnded = {} -- [player] = os.clock()

local function endSession(player, sessionId)
	local s = sessions[player]
	if s and (sessionId == nil or s.id == sessionId) then
		sessions[player] = nil
		lastEnded[player] = os.clock()
	end
end

remote.OnServerEvent:Connect(function(player, action, sessionId)
	if typeof(action) ~= "string" then
		return
	end
	if action == "Ready" then
		clientReady[player] = true
	elseif action == "Finished" then
		if typeof(sessionId) == "string" and #sessionId <= 64 then
			endSession(player, sessionId)
		end
	end
end)

local function startScene(player)
	if not (player and player.Parent == Players) then
		return false
	end
	if sessions[player] then
		return false -- عنده مشهد شغال: لا ننشئ مجموعة مكررة
	end
	if lastEnded[player] and os.clock() - lastEnded[player] < CONFIG.Cooldown then
		return false
	end

	local sessionId = HttpService:GenerateGUID(false)
	local session = {
		id = sessionId,
		expires = os.clock() + CONFIG.SceneDuration + CONFIG.TemplateWaitTimeout + CONFIG.ClientReadyTimeout + CONFIG.SessionGrace,
	}
	sessions[player] = session

	task.spawn(function()
		installRuntime(player)
		waitUntil(function()
			return clientReady[player] == true or player.Parent ~= Players
		end, CONFIG.ClientReadyTimeout)
		waitUntil(allTemplatesReady, CONFIG.TemplateWaitTimeout)

		if sessions[player] ~= session or player.Parent ~= Players then
			return
		end

		remote:FireClient(player, "Start", {
			sessionId = sessionId,
			rig = mainRig,
			duration = CONFIG.SceneDuration,
			usernames = CONFIG.NpcUsernames,
		})
	end)
	return true
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(installRuntime, player)
end)
for _, player in Players:GetPlayers() do
	task.spawn(installRuntime, player)
end

Players.PlayerRemoving:Connect(function(player)
	-- شخصيات اللاعب موجودة عنده فقط، فتنحذف تلقائياً بخروجه؛ نمسح بياناته هنا
	sessions[player] = nil
	lastEnded[player] = nil
	clientReady[player] = nil
end)

-- مسح أي جلسة علقت (مثلاً الكلاينت ما رد)
task.spawn(function()
	while true do
		task.wait(2)
		local now = os.clock()
		for player, s in sessions do
			if now > s.expires or player.Parent ~= Players then
				sessions[player] = nil
			end
		end
	end
end)

-- مراقبة اقتراب اللاعبين من السكن (بدل الزر)
local armed = {} -- [player] = true إذا كان مسموحاً بدء مشهد له
local proximityRoot = (mainRoot and mainRoot:IsA("BasePart")) and mainRoot or mainTorso

Players.PlayerRemoving:Connect(function(player)
	armed[player] = nil
end)

task.spawn(function()
	log("النظام جاهز. السكن:", mainRig:GetFullName(), "| مسافة البدء:", CONFIG.TriggerDistance)
	while true do
		task.wait(0.25)
		if not (proximityRoot.Parent and mainRig.Parent) then
			continue
		end
		local center = proximityRoot.Position
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if hrp and humanoid and humanoid.Health > 0 then
				local distance = (hrp.Position - center).Magnitude
				if armed[player] == nil then
					armed[player] = true
				end
				if distance > CONFIG.RearmDistance and not sessions[player] then
					armed[player] = true -- ابتعد بعد المشهد: نسمح بمشهد جديد عند رجوعه
				elseif distance <= CONFIG.TriggerDistance and armed[player] and not sessions[player] then
					if startScene(player) then
						armed[player] = false
					end
				end
			end
		end
	end
end)

--[[
	╔══════════════════════════════════════════════════════════════════╗
	║  Msa3PhotoScene_Client  (LocalScript)                            ║
	╠══════════════════════════════════════════════════════════════════╣
	║  ضعه كابن لسكربت  Msa3PhotoScene_Server  داخل السكن R6.          ║
	║  السيرفر ينسخه تلقائياً إلى PlayerGui لكل لاعب فيشتغل هناك.      ║
	║  (LocalScript داخل Workspace لا يعمل، لذلك لا تقلق من وجوده هنا) ║
	╚══════════════════════════════════════════════════════════════════╝

	كل شيء هنا يحدث عند اللاعب فقط:
	  - الشخصيات الخمس تُنسخ من القوالب داخل Workspace محلياً
	    (الأشياء التي ينشئها الكلاينت لا تنتقل للسيرفر ولا لغيره من اللاعبين).
	  - أنميشن الخوف للسكن الأساسي يتم بتعديل Motor6D.C0 محلياً
	    فلا يراه إلا هذا اللاعب، ولكل لاعب مشهده المستقل.
	  - في النهاية يُحذف كل شيء وتُرجع مفاصل السكن لوضعها الأصلي.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local runtimeGui = script.Parent

-- لو كان السكربت ما زال داخل السكن (ما انتقل إلى PlayerGui) لا نفعل شيئاً
if not runtimeGui:IsDescendantOf(player) then
	return
end

local assets = ReplicatedStorage:WaitForChild("Msa3PhotoScene_Assets", 60)
if not assets then
	warn("[Msa3PhotoScene] لم يتم العثور على مجلد الأصول في ReplicatedStorage")
	return
end
local remote = assets:WaitForChild("SceneEvent", 60)
local templatesFolder = assets:WaitForChild("Templates", 60)

---------------------------------------------------------------------
-- الإعدادات
---------------------------------------------------------------------
local CONFIG = {
	SpawnStagger = 0.38, -- الفاصل بين ظهور كل شخصية والتي بعدها
	SpawnBehindDistance = 13, -- مسافة نقطة الظهور خلف السكن
	RunSpeed = 17, -- سرعة الركض من نقطة الظهور لمكان الوقوف
	MinSpacing = 4.6, -- أقل مسافة بين أي شخصيتين (منع التداخل)
	MinClearFromMain = 5.2, -- أقل مسافة بين أي شخصية والسكن الأساسي
	EndDistance = 160, -- لو ابتعد اللاعب أكثر من هذا ينتهي المشهد
	TemplateWait = 4,
	BubbleMaxDistance = 90,
}

-- angle: الزاوية بالدرجات من أمام السكن (0 = أمامه، 180 = خلفه، موجب = يمين السكن)
-- الحلقة مفتوحة من الأمام (من -73 إلى +74 تقريباً) والتوزيع غير متساوٍ عمداً.
local NPC_SPECS = {
	{
		username = "4sweet74",
		angle = 74,
		radius = 6.6,
		behavior = "Caller",
		lines = { "تعال تعال! 👋", "هييي! التفت علينا!", "هنا هنا! 📸", "لا تهرب 😂" },
	},
	{
		username = "Marina52007",
		angle = 121,
		radius = 7.3,
		behavior = "Jumper",
		lines = { "صورة! صورة!! 📸", "يااااي لقيناه! 🤩", "سيلفي سيلفي!", "أخيراً شفناه!!" },
	},
	{
		username = "mohmmedda",
		angle = 177,
		radius = 6.4,
		behavior = "Talker",
		lines = {
			"يا أخي بس صورة وحدة!",
			"والله ما نطوّل 🙏",
			"أنا من أكبر معجبينك 😍",
			"اثبت اثبت… لا تتحرك!",
			"عادي نصور ستوري؟",
			"خلّك طبيعي 😁",
		},
	},
	{
		username = "noop17482",
		angle = 232,
		radius = 7.0,
		behavior = "Approacher",
		lines = { "ممكن سيلفي؟ 🤳", "بس ثانية وحدة…", "قرّب شوي 😁", "ابتسم ابتسم!" },
	},
	{
		username = "BaffyMilana",
		angle = 287,
		radius = 6.8,
		behavior = "WaverPointer",
		lines = { "هذا هو!! 👉", "شوفوا مين هنا!", "لوّح للكاميرا! 👋", "يا جماعة تعالوا!" },
	},
}

local MAIN_LINES = { "لا لا لا… 😰", "مين أنتم؟!", "ما أبي صور! 😨", "ابعدوا شوي…", "يا جماعة خلاص 😥", "ليش كلكم هنا؟!" }

local FALLBACK_LOOKS = {
	{ skin = Color3.fromRGB(234, 184, 146), shirt = Color3.fromRGB(255, 99, 146), pants = Color3.fromRGB(40, 40, 60) },
	{ skin = Color3.fromRGB(255, 214, 180), shirt = Color3.fromRGB(170, 120, 255), pants = Color3.fromRGB(60, 50, 90) },
	{ skin = Color3.fromRGB(196, 140, 100), shirt = Color3.fromRGB(60, 160, 255), pants = Color3.fromRGB(30, 45, 80) },
	{ skin = Color3.fromRGB(245, 200, 160), shirt = Color3.fromRGB(80, 200, 120), pants = Color3.fromRGB(45, 45, 45) },
	{ skin = Color3.fromRGB(255, 225, 200), shirt = Color3.fromRGB(255, 190, 60), pants = Color3.fromRGB(110, 60, 40) },
}

---------------------------------------------------------------------
-- أدوات عامة
---------------------------------------------------------------------
local rad = math.rad
local IDENTITY = CFrame.identity

local function A(x, y, z)
	return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0))
end

--[[ اتجاهات مفاصل R6 (محسوبة من قيم C0 القياسية):
	الكتف/الورك:  forward موجب = رفع الطرف للأمام
	              inward  موجب = نحو منتصف الجسم، سالب = للخارج (للجانب)
	              swing   موجب = تحريك الطرف المرفوع أفقياً نحو الداخل
	الرقبة:      down موجب = النظر للأسفل، yaw = يمين/يسار، roll = ميلان
	RootJoint:    back = إزاحة الجسم للخلف، up = للأعلى، lean موجب = انحناء للأمام ]]
local function arm(side, forward, inward, swing)
	forward, inward, swing = forward or 0, inward or 0, swing or 0
	if side == "R" then
		return A(inward, swing, forward)
	else
		return A(inward, -swing, -forward)
	end
end
local leg = arm
local function neck(down, yaw, roll)
	return A(down, roll, yaw)
end
local function root(back, up, lean, yaw, roll)
	return CFrame.new(0, back or 0, up or 0) * A(lean, roll, yaw)
end

local function pick(rng, list, last)
	if #list == 1 then
		return list[1]
	end
	local v
	repeat
		v = list[rng:NextInteger(1, #list)]
	until v ~= last
	return v
end

---------------------------------------------------------------------
-- Maid: تنظيف كل شيء (اتصالات، كائنات، تويينات، دوال)
---------------------------------------------------------------------
local Maid = {}
Maid.__index = Maid

function Maid.new()
	return setmetatable({ _tasks = {} }, Maid)
end

function Maid:give(t)
	table.insert(self._tasks, t)
	return t
end

function Maid:clean()
	local tasks = self._tasks
	for i = #tasks, 1, -1 do
		local t = tasks[i]
		tasks[i] = nil
		local ty = typeof(t)
		if ty == "RBXScriptConnection" then
			t:Disconnect()
		elseif ty == "Instance" then
			if t:IsA("Tween") then
				t:Cancel()
			end
			pcall(t.Destroy, t)
		elseif ty == "function" then
			pcall(t)
		elseif ty == "table" and t.Destroy then
			pcall(t.Destroy, t)
		end
	end
end

---------------------------------------------------------------------
-- RigAnimator: تحريك R6 بواسطة Motor6D.C0
--   C0 النهائي = C0 الأصلي * قنوات (Tween) * طبقات إجرائية (ارتجاف/مشي...)
--   دائماً نحسب من C0 الأصلي، فلا يحدث انحراف أو تشوه مع الوقت.
---------------------------------------------------------------------
local JOINT_DEFS = {
	Root = { name = "RootJoint", part1 = "Torso" },
	Neck = { name = "Neck", part1 = "Head" },
	RightArm = { name = "Right Shoulder", part1 = "Right Arm" },
	LeftArm = { name = "Left Shoulder", part1 = "Left Arm" },
	RightLeg = { name = "Right Hip", part1 = "Right Leg" },
	LeftLeg = { name = "Left Hip", part1 = "Left Leg" },
}
local CHANNEL_ORDER = { "pose", "gesture", "step" }

local function findMotor(model, def)
	local part1 = model:FindFirstChild(def.part1)
	if not part1 then
		return nil
	end
	local candidate
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") and d.Part1 == part1 then
			if d.Name == def.name then
				return d
			end
			candidate = candidate or d
		end
	end
	return candidate
end

local RigAnimator = {}
RigAnimator.__index = RigAnimator

function RigAnimator.new(model, stateFolder)
	local self = setmetatable({
		model = model,
		joints = {},
		layers = {},
		tweens = {},
		stateFolder = stateFolder,
		destroyed = false,
	}, RigAnimator)
	for key, def in JOINT_DEFS do
		local m = findMotor(model, def)
		if m then
			self.joints[key] = { motor = m, base = m.C0, channels = {} }
		end
	end
	return self
end

function RigAnimator:_channel(key, ch)
	local j = self.joints[key]
	if not j then
		return nil
	end
	local v = j.channels[ch]
	if not v then
		v = Instance.new("CFrameValue")
		v.Name = key .. "_" .. ch
		v.Value = IDENTITY
		v.Parent = self.stateFolder
		j.channels[ch] = v
	end
	return v
end

-- تحريك ناعم لعدة مفاصل على قناة معينة
function RigAnimator:pose(ch, targets, duration, style, direction)
	if self.destroyed then
		return nil
	end
	local last
	for key, cf in targets do
		local v = self:_channel(key, ch)
		if v then
			local tk = key .. "|" .. ch
			local old = self.tweens[tk]
			if old then
				old:Cancel()
				self.tweens[tk] = nil
			end
			if not duration or duration <= 0 then
				v.Value = cf
			else
				local tw = TweenService:Create(
					v,
					TweenInfo.new(duration, style or Enum.EasingStyle.Sine, direction or Enum.EasingDirection.InOut),
					{ Value = cf }
				)
				self.tweens[tk] = tw
				tw:Play()
				last = tw
			end
		end
	end
	return last
end

function RigAnimator:setLayer(name, fn)
	self.layers[name] = fn
end

function RigAnimator:update(t, dt)
	if self.destroyed then
		return
	end
	local results = {}
	for _, fn in self.layers do
		local r = fn(t, dt)
		if r then
			table.insert(results, r)
		end
	end
	for key, j in self.joints do
		if j.motor.Parent then
			local cf = j.base
			for _, ch in CHANNEL_ORDER do
				local v = j.channels[ch]
				if v then
					cf = cf * v.Value
				end
			end
			for _, r in results do
				local extra = r[key]
				if extra then
					cf = cf * extra
				end
			end
			j.motor.C0 = cf
		end
	end
end

-- رجوع ناعم للوضع الطبيعي
function RigAnimator:relax(duration)
	self.layers = {}
	for key, j in self.joints do
		local targets = {}
		for ch in j.channels do
			targets[key] = IDENTITY
			self:pose(ch, targets, duration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		end
	end
end

function RigAnimator:Destroy()
	if self.destroyed then
		return
	end
	self.destroyed = true
	for _, tw in self.tweens do
		tw:Cancel()
	end
	self.tweens = {}
	for _, j in self.joints do
		if j.motor.Parent then
			j.motor.C0 = j.base -- إرجاع المفصل لوضعه الأصلي بالضبط
		end
		for _, v in j.channels do
			v:Destroy()
		end
	end
end

---------------------------------------------------------------------
-- بناء شخصية R6 احتياطية محلياً (لو القالب ما وصل)
---------------------------------------------------------------------
local function buildProceduralR6(name, look)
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
	local rootPart = newPart("HumanoidRootPart", Vector3.new(2, 2, 1), Color3.new(1, 1, 1))
	rootPart.Transparency = 1
	rootPart.Anchored = true
	local torso = newPart("Torso", Vector3.new(2, 2, 1), look.shirt)
	local head = newPart("Head", Vector3.new(2, 1, 1), look.skin)
	local la = newPart("Left Arm", Vector3.new(1, 2, 1), look.skin)
	local ra = newPart("Right Arm", Vector3.new(1, 2, 1), look.skin)
	local ll = newPart("Left Leg", Vector3.new(1, 2, 1), look.pants)
	local rl = newPart("Right Leg", Vector3.new(1, 2, 1), look.pants)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	mesh.Parent = head
	local face = Instance.new("Decal")
	face.Name = "face"
	face.Texture = "rbxasset://textures/face.png"
	face.Parent = head

	local function motor(n, p0, p1, c0, c1)
		local m = Instance.new("Motor6D")
		m.Name = n
		m.Part0, m.Part1, m.C0, m.C1 = p0, p1, c0, c1
		m.Parent = p0
	end
	motor("RootJoint", rootPart, torso, CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0))
	motor("Neck", torso, head, CFrame.new(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), CFrame.new(0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0))
	motor("Right Shoulder", torso, ra, CFrame.new(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), CFrame.new(-0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0))
	motor("Left Shoulder", torso, la, CFrame.new(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), CFrame.new(0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0))
	motor("Right Hip", torso, rl, CFrame.new(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), CFrame.new(0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0))
	motor("Left Hip", torso, ll, CFrame.new(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), CFrame.new(-0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0))

	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.DisplayName = name
	hum.Parent = model
	model.PrimaryPart = rootPart
	return model
end

local function isUsableR6(model)
	if not (model and model:IsA("Model")) then
		return false
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.RigType ~= Enum.HumanoidRigType.R6 then
		return false
	end
	for _, n in { "HumanoidRootPart", "Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
		if not model:FindFirstChild(n) then
			return false
		end
	end
	return true
end

-- نسخة محلية من الشخصية (لا يراها أحد غير هذا اللاعب)
local function createNpcModel(username, index)
	local model
	local template = templatesFolder:FindFirstChild(username) or templatesFolder:WaitForChild(username, CONFIG.TemplateWait)
	if template then
		local ok, clone = pcall(function()
			return template:Clone()
		end)
		if ok and isUsableR6(clone) then
			model = clone
		elseif ok and clone then
			clone:Destroy()
		end
	end
	if not model then
		warn(("[Msa3PhotoScene] قالب %s غير متوفر، تم استخدام مظهر احتياطي محلي."):format(username))
		model = buildProceduralR6(username, FALLBACK_LOOKS[index] or FALLBACK_LOOKS[1])
	end

	model.Name = username
	local rootPart = model.HumanoidRootPart
	for _, d in model:GetDescendants() do
		if d:IsA("BaseScript") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = (d == rootPart)
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Massless = true
		end
	end
	rootPart.Transparency = 1
	model.PrimaryPart = rootPart

	local hum = model:FindFirstChildOfClass("Humanoid")
	hum.DisplayName = username
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.BreakJointsOnDeath = false
	pcall(function()
		hum.EvaluateStateMachine = false
	end)
	return model
end

-- شفافية محلية (LocalTransparencyModifier) لعمل ظهور/اختفاء ناعم
local function collectFadeables(model)
	local list = {}
	for _, d in model:GetDescendants() do
		if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") then
			table.insert(list, d)
		end
	end
	return list
end

local function setFade(list, alpha)
	for _, d in list do
		d.LocalTransparencyModifier = alpha
	end
end

---------------------------------------------------------------------
-- المشهد
---------------------------------------------------------------------
local activeScene = nil

local Scene = {}
Scene.__index = Scene

function Scene.new(payload)
	local self = setmetatable({}, Scene)
	self.sessionId = payload.sessionId
	self.rig = payload.rig
	self.prompt = payload.prompt
	self.duration = math.clamp(tonumber(payload.duration) or 32, 8, 300)
	self.alive = true
	self.phase = "intro" -- intro → main → finale → done
	self.maid = Maid.new()
	self.animators = {}
	self.npcs = {}
	self.rng = Random.new()
	self.t0 = os.clock()
	return self
end

function Scene:running()
	return self.alive and (self.phase == "intro" or self.phase == "main")
end

-- انتظار يرجع false إذا انتهى المشهد أثناء الانتظار
function Scene:wait(seconds)
	local deadline = os.clock() + seconds
	while os.clock() < deadline do
		task.wait(math.min(0.1, math.max(deadline - os.clock(), 0)))
		if not self:running() then
			return false
		end
	end
	return self:running()
end

function Scene:spawnLoop(fn, ...)
	local thread = task.spawn(function(...)
		local ok, err = pcall(fn, ...)
		if not ok and self.alive then
			warn("[Msa3PhotoScene] خطأ في حلقة أنميشن:", err)
		end
	end, ...)
	return thread
end

function Scene:tween(instance, info, props)
	local tw = TweenService:Create(instance, info, props)
	self.maid:give(tw)
	tw:Play()
	return tw
end

-- فقاعة كلام محلية (BillboardGui)
function Scene:say(head, text, duration)
	if not (self.alive and head and head.Parent) then
		return
	end
	local old = self.bubbles and self.bubbles[head]
	if old then
		old:Destroy()
	end
	self.bubbles = self.bubbles or {}

	local bb = Instance.new("BillboardGui")
	bb.Name = "Msa3Bubble"
	bb.Adornee = head
	bb.Size = UDim2.fromOffset(190, 54)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 3.3, 0)
	bb.MaxDistance = CONFIG.BubbleMaxDistance
	bb.LightInfluence = 0

	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 1)
	frame.Position = UDim2.fromScale(0.5, 0.82)
	frame.Size = UDim2.fromScale(0, 0)
	frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	frame.Parent = bb
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.35, 0)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(40, 40, 40)
	stroke.Thickness = 1.5
	stroke.Parent = frame

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, -12, 1, -6)
	label.Position = UDim2.fromOffset(6, 3)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextWrapped = true
	label.TextColor3 = Color3.fromRGB(25, 25, 25)
	label.Text = text
	label.Parent = frame
	local sizeLimit = Instance.new("UITextSizeConstraint")
	sizeLimit.MaxTextSize = 20
	sizeLimit.Parent = label

	local tail = Instance.new("TextLabel")
	tail.BackgroundTransparency = 1
	tail.AnchorPoint = Vector2.new(0.5, 0)
	tail.Position = UDim2.fromScale(0.5, 0.78)
	tail.Size = UDim2.fromOffset(16, 12)
	tail.Font = Enum.Font.GothamBold
	tail.Text = "▼"
	tail.TextScaled = true
	tail.TextColor3 = Color3.fromRGB(255, 255, 255)
	tail.TextStrokeTransparency = 0.6
	tail.TextTransparency = 1
	tail.Parent = bb

	bb.Parent = self.folder
	self.bubbles[head] = bb

	local popIn = TweenService:Create(frame, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1, 0.82) })
	popIn:Play()
	tail.TextTransparency = 0

	task.delay(duration or 2.2, function()
		if bb.Parent and self.bubbles and self.bubbles[head] == bb then
			local fade = TweenService:Create(frame, TweenInfo.new(0.2), { Size = UDim2.fromScale(0, 0) })
			fade:Play()
			tail.TextTransparency = 1
			fade.Completed:Wait()
			bb:Destroy()
			if self.bubbles and self.bubbles[head] == bb then
				self.bubbles[head] = nil
			end
		end
	end)
end

-- مؤثر دخان/لمعان محلي
function Scene:puff(position)
	if not self.alive then
		return
	end
	local p = Instance.new("Part")
	p.Name = "Msa3Puff"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(position)
	p.Parent = self.folder

	local att = Instance.new("Attachment")
	att.Parent = p

	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(240, 240, 240))
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.2) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime = NumberRange.new(0.5, 0.9)
	smoke.Speed = NumberRange.new(3, 7)
	smoke.SpreadAngle = Vector2.new(180, 180)
	smoke.Rate = 0
	smoke.LightInfluence = 0
	smoke.Parent = att

	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120))
	sparkle.Size = NumberSequence.new(0.6, 0)
	sparkle.Lifetime = NumberRange.new(0.4, 0.8)
	sparkle.Speed = NumberRange.new(5, 10)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.Rate = 0
	sparkle.LightInfluence = 0
	sparkle.Parent = att

	smoke:Emit(16)
	sparkle:Emit(10)
	task.delay(1.6, function()
		p:Destroy()
	end)
end

function Scene:flash()
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "Msa3PhotoFlash"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 100
	gui.ResetOnSpawn = false
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BackgroundTransparency = 0
	f.BorderSizePixel = 0
	f.Parent = gui
	local txt = Instance.new("TextLabel")
	txt.BackgroundTransparency = 1
	txt.AnchorPoint = Vector2.new(0.5, 0.5)
	txt.Position = UDim2.fromScale(0.5, 0.5)
	txt.Size = UDim2.fromScale(0.5, 0.15)
	txt.Font = Enum.Font.GothamBlack
	txt.TextScaled = true
	txt.Text = "📸 تِك!"
	txt.TextColor3 = Color3.fromRGB(30, 30, 30)
	txt.Parent = f
	gui.Parent = playerGui
	self.maid:give(gui)
	TweenService:Create(f, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(txt, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
	task.delay(1.2, function()
		gui:Destroy()
	end)
end

---------------------------------------------------------------------
-- حساب مواقع الحلقة غير المكتملة
---------------------------------------------------------------------
function Scene:computeLayout()
	local rootPart = self.rigRoot
	local center = rootPart.Position
	local look = rootPart.CFrame.LookVector
	local front = Vector3.new(look.X, 0, look.Z)
	front = front.Magnitude > 0.05 and front.Unit or Vector3.new(0, 0, -1)
	local right = front:Cross(Vector3.yAxis).Unit

	-- مستوى الأرض تحت السكن
	local legPart = self.rig:FindFirstChild("Left Leg")
	local hipOffset = rootPart.Size.Y / 2 + ((legPart and legPart:IsA("BasePart")) and legPart.Size.Y or 2)
	local groundY = center.Y - hipOffset

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude = { self.rig, self.folder }
	for _, plr in Players:GetPlayers() do
		if plr.Character then
			table.insert(exclude, plr.Character)
		end
	end
	params.FilterDescendantsInstances = exclude
	params.IgnoreWater = true

	local function groundAt(pos)
		local hit = workspace:Raycast(Vector3.new(pos.X, groundY + 6, pos.Z), Vector3.new(0, -14, 0), params)
		if hit and math.abs(hit.Position.Y - groundY) < 3 then
			return hit.Position.Y
		end
		return groundY
	end

	local flat = Vector3.new(center.X, 0, center.Z)
	local spots = {}
	for i, spec in NPC_SPECS do
		local a = rad(spec.angle)
		spots[i] = { angle = a, radius = math.max(spec.radius, CONFIG.MinClearFromMain) }
	end

	-- منع التداخل: نبعد أي شخصيتين قريبتين أكثر من اللازم
	local function planar(s)
		local a = s.angle
		return flat + (front * math.cos(a) + right * math.sin(a)) * s.radius
	end
	for _ = 1, 25 do
		local moved = false
		for i = 1, #spots do
			for j = i + 1, #spots do
				if (planar(spots[i]) - planar(spots[j])).Magnitude < CONFIG.MinSpacing then
					spots[i].radius += 0.25
					spots[j].radius += 0.25
					moved = true
				end
			end
		end
		if not moved then
			break
		end
	end

	self.center = center
	self.front = front
	self.right = right
	self.groundY = groundY
	self.layout = {}
	for i, s in spots do
		local p = planar(s)
		local gy = groundAt(p)
		-- نقاط ظهور متفرقة خلف السكن (يمين ← يسار حسب ترتيب الحلقة) حتى لا يتداخلوا عند الظهور
		local lateral = ((#spots + 1) / 2 - i) * 3.2
		local spawn = flat - front * CONFIG.SpawnBehindDistance + right * lateral + front * ((i % 2 == 0) and 0.8 or -0.8)
		self.layout[i] = {
			standXZ = p,
			standGroundY = gy,
			spawnXZ = spawn,
			spawnGroundY = groundAt(spawn),
		}
	end
end

-- CFrame شخصية واقفة على الأرض ومتجهة نحو السكن
function Scene:facingCFrame(xz, groundY, hipOffset)
	local pos = Vector3.new(xz.X, groundY + hipOffset, xz.Z)
	local target = Vector3.new(self.center.X, pos.Y, self.center.Z)
	if (target - pos).Magnitude < 0.05 then
		target = pos + self.front
	end
	return CFrame.lookAt(pos, target)
end

---------------------------------------------------------------------
-- أنميشن السكن الأساسي: خوف وتوتر (Loop مستمر وغير متزامن)
---------------------------------------------------------------------
function Scene:startMainFear()
	local m = RigAnimator.new(self.rig, self.stateFolder)
	self.mainAnim = m
	table.insert(self.animators, m)
	local rng = self.rng
	local seed = rng:NextNumber(0, 100)

	-- طبقة الارتجاف + التنفس السريع (Perlin noise = ناعم وغير متكرر)
	m:setLayer("tremble", function(t)
		local function n(k, f)
			return math.noise(t * f + 0.37, seed + k * 11.3, 0.71)
		end
		local breath = math.sin(t * 7.5) * 0.025
		return {
			Root = CFrame.new(n(1, 9) * 0.05, 0, breath + n(2, 11) * 0.03) * A(n(3, 12) * 2.2, 0, n(4, 10) * 1.8),
			Neck = A(n(5, 14) * 3, n(6, 9) * 2, n(7, 13) * 3),
			RightArm = A(n(8, 15) * 4, 0, n(9, 16) * 4),
			LeftArm = A(n(10, 15) * 4, 0, n(11, 16) * 4),
			RightLeg = A(0, 0, n(12, 13) * 1.5),
			LeftLeg = A(0, 0, n(13, 13) * 1.5),
		}
	end)

	-- ردة فعل أولى: "هاه؟!" يلتفت للخلف
	m:pose("pose", { Neck = neck(-6, 55, 0) }, 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	m:pose("pose", { RightArm = arm("R", 25, 10), LeftArm = arm("L", 25, 10) }, 0.2)
	self:say(self.rigHead, "هاه؟! 😳", 1.4)

	-- (1) الرأس: يلتفت يمين ويسار بسرعة ويراقبهم، وأحياناً ينزل ثم يرتفع بسرعة
	self:spawnLoop(function()
		if not self:wait(0.45) then
			return
		end
		local lastYaw = 55
		while self:running() do
			local r = rng:NextNumber()
			if r < 0.72 then
				local yaw = rng:NextNumber(22, 46) * (lastYaw > 0 and -1 or 1)
				lastYaw = yaw
				m:pose("pose", { Neck = neck(rng:NextNumber(-6, 5), yaw, rng:NextNumber(-6, 6)) }, rng:NextNumber(0.13, 0.22), Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				if not self:wait(rng:NextNumber(0.28, 0.75)) then
					break
				end
			elseif r < 0.9 then
				-- ينزل رأسه (خوف) ثم يرفعه بسرعة
				m:pose("pose", { Neck = neck(26, rng:NextNumber(-8, 8), 0) }, 0.32)
				if not self:wait(rng:NextNumber(0.45, 0.85)) then
					break
				end
				m:pose("pose", { Neck = neck(-12, rng:NextNumber(-20, 20), 0) }, 0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				if not self:wait(0.35) then
					break
				end
			else
				-- هز رأس سريع (ارتباك)
				for _ = 1, 3 do
					m:pose("pose", { Neck = neck(2, 14, 0) }, 0.09)
					if not self:wait(0.09) then
						break
					end
					m:pose("pose", { Neck = neck(2, -14, 0) }, 0.09)
					if not self:wait(0.09) then
						break
					end
				end
			end
		end
	end)

	-- (2) الذراعين: قريبة من الجسم كأنه يحمي نفسه، وأحياناً يرفعها لوجهه
	self:spawnLoop(function()
		if not self:wait(0.3) then
			return
		end
		while self:running() do
			if rng:NextNumber() < 0.18 then
				m:pose("pose", {
					RightArm = arm("R", 118, 8, 38),
					LeftArm = arm("L", 112, 8, 38),
				}, 0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				if not self:wait(rng:NextNumber(0.5, 0.9)) then
					break
				end
			end
			m:pose("pose", {
				RightArm = arm("R", rng:NextNumber(52, 72), rng:NextNumber(6, 14), rng:NextNumber(22, 34)),
				LeftArm = arm("L", rng:NextNumber(50, 70), rng:NextNumber(6, 14), rng:NextNumber(22, 34)),
			}, rng:NextNumber(0.3, 0.5))
			if not self:wait(rng:NextNumber(0.8, 1.6)) then
				break
			end
		end
	end)

	-- (3) التراجع للخلف بخطوات صغيرة ثم العودة لمكانه
	self:spawnLoop(function()
		local function stepTo(back, liftSide)
			local lift = liftSide == "R" and { RightLeg = leg("R", -22), LeftLeg = leg("L", 6) } or { LeftLeg = leg("L", -22), RightLeg = leg("R", 6) }
			lift.Root = root(back - 0.12, 0.06, -5)
			m:pose("step", lift, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			if not self:wait(0.2) then
				return false
			end
			m:pose("step", { Root = root(back, 0, -3), RightLeg = IDENTITY, LeftLeg = IDENTITY }, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			return self:wait(0.24)
		end
		local function stepForward(back, liftSide)
			local lift = liftSide == "R" and { RightLeg = leg("R", 18) } or { LeftLeg = leg("L", 18) }
			lift.Root = root(back + 0.1, 0.05, 2)
			m:pose("step", lift, 0.22)
			if not self:wait(0.22) then
				return false
			end
			m:pose("step", { Root = root(back, 0, 0), RightLeg = IDENTITY, LeftLeg = IDENTITY }, 0.18)
			return self:wait(0.25)
		end

		if not self:wait(rng:NextNumber(1.4, 2.2)) then
			return
		end
		while self:running() do
			-- خطوتين للخلف
			if not stepTo(0.35, "R") then
				break
			end
			if not stepTo(0.7, "L") then
				break
			end
			if not self:wait(rng:NextNumber(0.9, 1.8)) then
				break
			end
			-- يرجع لمكانه بخطوتين صغار
			if not stepForward(0.35, "L") then
				break
			end
			if not stepForward(0, "R") then
				break
			end
			if not self:wait(rng:NextNumber(2.2, 4.2)) then
				break
			end
		end
	end)

	-- (4) حركات ارتباك عشوائية خفيفة (لف الجذع/ميلان)
	self:spawnLoop(function()
		while self:wait(rng:NextNumber(1.6, 3.2)) do
			local yaw = rng:NextNumber(-12, 12)
			m:pose("gesture", { Root = root(0, 0, rng:NextNumber(-3, 4), yaw, rng:NextNumber(-3, 3)) }, rng:NextNumber(0.25, 0.4))
			if not self:wait(rng:NextNumber(0.5, 1.1)) then
				break
			end
			m:pose("gesture", { Root = IDENTITY }, 0.4)
		end
	end)

	-- (5) كلام السكن الخائف
	self:spawnLoop(function()
		local last
		if not self:wait(2.2) then
			return
		end
		while self:running() do
			last = pick(rng, MAIN_LINES, last)
			self:say(self.rigHead, last, 2)
			if not self:wait(rng:NextNumber(3.6, 6)) then
				break
			end
		end
	end)
end

---------------------------------------------------------------------
-- سلوكيات اللاعبين الخمسة (كل واحد مختلف وبتوقيت مختلف)
---------------------------------------------------------------------
local Behaviors = {}

-- 1) ينادي الشخصية بيده (تعال تعال)
function Behaviors.Caller(scene, npc)
	local m, rng = npc.anim, scene.rng
	m:pose("pose", { LeftArm = arm("L", 8, -14) }, 0.4) -- يد على الجنب
	while scene:running() do
		m:pose("pose", { RightArm = arm("R", 80, 0, 12), Neck = neck(-4, 0, 9) }, 0.25)
		if not scene:wait(0.25) then
			return
		end
		for _ = 1, rng:NextInteger(3, 5) do
			m:pose("pose", { RightArm = arm("R", 118, 0, 12) }, 0.15)
			if not scene:wait(0.15) then
				return
			end
			m:pose("pose", { RightArm = arm("R", 72, 0, 12) }, 0.15)
			if not scene:wait(0.15) then
				return
			end
		end
		m:pose("pose", { RightArm = arm("R", 10, 4), Neck = neck(0, rng:NextNumber(-8, 8), 0) }, 0.35)
		if not scene:wait(rng:NextNumber(0.6, 1.4)) then
			return
		end
	end
end

-- 2) يقفز بحماس بين فترة وأخرى
function Behaviors.Jumper(scene, npc)
	local m, rng = npc.anim, scene.rng
	npc.bounce = true
	while scene:running() do
		if not scene:wait(rng:NextNumber(1.1, 2.4)) then
			return
		end
		-- تجهيز (انحناء)
		m:pose("pose", {
			Root = root(0, -0.2, 14),
			RightArm = arm("R", -32, -6),
			LeftArm = arm("L", -32, -6),
			RightLeg = leg("R", 16),
			LeftLeg = leg("L", 16),
		}, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		if not scene:wait(0.16) then
			return
		end
		-- قفزة
		m:pose("pose", {
			Root = root(0, 1.9, -6),
			RightArm = arm("R", 165, -18),
			LeftArm = arm("L", 165, -18),
			RightLeg = leg("R", -14),
			LeftLeg = leg("L", 24),
			Neck = neck(-12, 0, 0),
		}, 0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		if not scene:wait(0.3) then
			return
		end
		-- نزول
		m:pose("pose", {
			Root = root(0, -0.12, 6),
			RightArm = arm("R", 70, -10),
			LeftArm = arm("L", 70, -10),
			RightLeg = IDENTITY,
			LeftLeg = IDENTITY,
			Neck = IDENTITY,
		}, 0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		if not scene:wait(0.22) then
			return
		end
		m:pose("pose", { Root = IDENTITY, RightArm = arm("R", 20, 4), LeftArm = arm("L", 20, 4) }, 0.28)
	end
end

-- 3) يحرك رأسه كأنه يتكلم ويشرح بيديه
function Behaviors.Talker(scene, npc)
	local m, rng = npc.anim, scene.rng
	local seed = rng:NextNumber(0, 50)
	m:setLayer("talk", function(t)
		return {
			Neck = A(math.sin(t * 9) * 5 + math.noise(t * 3, seed) * 6, math.sin(t * 2.7) * 5, math.noise(t * 2, seed + 4) * 16),
		}
	end)
	while scene:running() do
		if rng:NextNumber() < 0.25 then
			-- "افهمني!" يفتح يديه الاثنتين
			m:pose("pose", { RightArm = arm("R", 55, -22, -10), LeftArm = arm("L", 55, -22, -10) }, 0.25)
		else
			m:pose("pose", {
				RightArm = arm("R", rng:NextNumber(20, 65), rng:NextNumber(-8, 12), rng:NextNumber(0, 35)),
				LeftArm = arm("L", rng:NextNumber(5, 45), rng:NextNumber(-8, 12), rng:NextNumber(0, 30)),
			}, rng:NextNumber(0.25, 0.45))
		end
		if not scene:wait(rng:NextNumber(0.4, 0.8)) then
			return
		end
	end
end

-- 4) يقترب خطوة صغيرة ثم يرجع لمكانه
function Behaviors.Approacher(scene, npc)
	local m, rng = npc.anim, scene.rng
	local home = npc.home
	local toCenter = Vector3.new(scene.center.X - home.Position.X, 0, scene.center.Z - home.Position.Z)
	local maxStep = math.max(0, toCenter.Magnitude - CONFIG.MinClearFromMain + 0.6)
	local stepDist = math.min(1.5, maxStep)
	local near = home + toCenter.Unit * stepDist
	near = CFrame.lookAt(near.Position, Vector3.new(scene.center.X, near.Position.Y, scene.center.Z))

	while scene:running() do
		if not scene:wait(rng:NextNumber(1.2, 2.6)) then
			return
		end
		npc.walking = true
		scene:tween(npc.root, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = near })
		m:pose("pose", { RightArm = arm("R", 70, 6, 10), LeftArm = arm("L", 55, 6, 10), Root = root(0, 0, 8) }, 0.45)
		if not scene:wait(0.55) then
			return
		end
		npc.walking = false
		m:pose("pose", { Neck = neck(4, 0, 14) }, 0.3)
		if not scene:wait(rng:NextNumber(0.7, 1.3)) then
			return
		end
		npc.walking = true
		scene:tween(npc.root, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = home })
		m:pose("pose", { RightArm = arm("R", 12, 3), LeftArm = arm("L", 12, 3), Root = IDENTITY, Neck = IDENTITY }, 0.45)
		if not scene:wait(0.6) then
			return
		end
		npc.walking = false
	end
end

-- 5) يلوح بيد ويشير بالثانية نحو الشخصية الرئيسية
function Behaviors.WaverPointer(scene, npc)
	local m, rng = npc.anim, scene.rng
	while scene:running() do
		-- يلوّح باليسار فوق رأسه + يؤشر باليمين
		m:pose("pose", { LeftArm = arm("L", 165, 0), RightArm = arm("R", 88, 0, 10) }, 0.25)
		if not scene:wait(0.25) then
			return
		end
		for i = 1, rng:NextInteger(4, 6) do
			local side = (i % 2 == 0) and 22 or -22
			m:pose("pose", { LeftArm = arm("L", 165, side), RightArm = arm("R", (i % 2 == 0) and 94 or 82, 0, 10) }, 0.17)
			if not scene:wait(0.17) then
				return
			end
		end
		-- يؤشر بقوة "هذا هو!"
		m:pose("pose", { LeftArm = arm("L", 15, 4), RightArm = arm("R", 90, 0, 6), Root = root(0, 0, 10), Neck = neck(-6, 0, 0) }, 0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		if not scene:wait(rng:NextNumber(0.6, 1)) then
			return
		end
		m:pose("pose", { RightArm = arm("R", 10, 3), Root = IDENTITY, Neck = IDENTITY }, 0.35)
		if not scene:wait(rng:NextNumber(0.7, 1.5)) then
			return
		end
	end
end

---------------------------------------------------------------------
-- ظهور كل شخصية
---------------------------------------------------------------------
function Scene:spawnNpc(index, spec)
	if not self:running() then
		return
	end
	local model = createNpcModel(spec.username, index)
	if not self:running() then
		model:Destroy()
		return
	end
	local rootPart = model.HumanoidRootPart
	local legPart = model:FindFirstChild("Left Leg")
	local hipOffset = rootPart.Size.Y / 2 + (legPart and legPart.Size.Y or 2)
	local slot = self.layout[index]

	local spawnCF = self:facingCFrame(slot.spawnXZ, slot.spawnGroundY, hipOffset)
	local standCF = self:facingCFrame(slot.standXZ, slot.standGroundY, hipOffset)

	local fadeList = collectFadeables(model)
	setFade(fadeList, 1)
	rootPart.PivotOffset = IDENTITY
	model:PivotTo(spawnCF * CFrame.new(0, -2.4, 0))
	model.Parent = self.folder
	self.maid:give(model)

	local npc = {
		spec = spec,
		model = model,
		root = rootPart,
		head = model:FindFirstChild("Head"),
		home = standCF,
		fadeList = fadeList,
		walking = false,
		walkAmp = 0,
		bounce = false,
	}
	npc.anim = RigAnimator.new(model, self.stateFolder)
	table.insert(self.animators, npc.anim)
	self.npcs[index] = npc

	local phase = self.rng:NextNumber(0, math.pi * 2)
	local seed = self.rng:NextNumber(0, 100)
	-- طبقة الانتظار: تنفس + تمايل بسيط (لكل شخصية توقيت مختلف)
	npc.anim:setLayer("idle", function(t)
		local bounce = npc.bounce and math.abs(math.sin(t * 6 + phase)) * 0.08 or 0
		return {
			Root = CFrame.new(0, 0, math.sin(t * 2.2 + phase) * 0.025 + bounce) * A(math.sin(t * 1.3 + phase) * 1.2, 0, math.sin(t * 0.9 + phase) * 2),
			Neck = A(math.noise(t * 0.8, seed) * 6, 0, math.noise(t * 0.6, seed + 3) * 10),
		}
	end)
	-- طبقة المشي/الركض
	npc.anim:setLayer("walk", function(t, dt)
		npc.walkAmp += ((npc.walking and 1 or 0) - npc.walkAmp) * math.min(1, dt * 12)
		local a = npc.walkAmp
		if a < 0.01 then
			return nil
		end
		local s = math.sin(t * 14 + phase)
		return {
			RightLeg = leg("R", 32 * s * a),
			LeftLeg = leg("L", -32 * s * a),
			RightArm = arm("R", -26 * s * a),
			LeftArm = arm("L", 26 * s * a),
			Root = CFrame.new(0, 0, math.abs(s) * 0.16 * a),
		}
	end)

	-- ظهور: دخان + يطلع من الأرض مع تلاشي ناعم
	self:puff(spawnCF.Position)
	local fadeValue = Instance.new("NumberValue")
	fadeValue.Value = 1
	fadeValue.Parent = self.stateFolder
	fadeValue.Changed:Connect(function(v)
		setFade(fadeList, v)
	end)
	self:tween(fadeValue, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = 0 })
	local rise = self:tween(rootPart, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = spawnCF })
	rise.Completed:Wait()
	if not self:running() then
		return
	end

	-- يركض لمكانه في الحلقة وهو متجه نحو السكن
	npc.walking = true
	local dist = (standCF.Position - spawnCF.Position).Magnitude
	local runTime = math.clamp(dist / CONFIG.RunSpeed, 0.55, 1.4)
	local run = self:tween(rootPart, TweenInfo.new(runTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = standCF })
	run.Completed:Wait()
	npc.walking = false
	if not self:running() then
		return
	end

	-- أول جملة ثم سلوكه الخاص
	self:say(npc.head, spec.lines[1], 2)
	local behavior = Behaviors[spec.behavior]
	if behavior then
		self:spawnLoop(behavior, self, npc)
	end
	-- كلام دوري بتوقيت مختلف لكل شخصية
	self:spawnLoop(function()
		local last = spec.lines[1]
		local minGap, maxGap = 3, 5.5
		if spec.behavior == "Talker" then
			minGap, maxGap = 2, 3.4
		end
		if not self:wait(self.rng:NextNumber(1.5, 3.5) + index * 0.3) then
			return
		end
		while self:running() do
			last = pick(self.rng, spec.lines, last)
			self:say(npc.head, last, 2)
			if not self:wait(self.rng:NextNumber(minGap, maxGap)) then
				break
			end
		end
	end)
end

---------------------------------------------------------------------
-- بدء / إنهاء المشهد
---------------------------------------------------------------------
function Scene:start()
	local rig = self.rig
	if not (rig and rig.Parent) then
		local ref = runtimeGui:FindFirstChild("MainRig")
		rig = ref and ref.Value
		self.rig = rig
	end
	if not (rig and rig:IsA("Model")) then
		warn("[Msa3PhotoScene] السكن الأساسي غير متوفر عند الكلاينت")
		return false
	end
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if not hum or hum.RigType ~= Enum.HumanoidRigType.R6 then
		warn("[Msa3PhotoScene] السكن الأساسي ليس R6")
		return false
	end
	self.rigRoot = rig:FindFirstChild("HumanoidRootPart") or rig:FindFirstChild("Torso")
	self.rigHead = rig:FindFirstChild("Head")
	if not (self.rigRoot and self.rigHead) then
		warn("[Msa3PhotoScene] السكن ناقص (HumanoidRootPart/Head)")
		return false
	end

	-- مجلد محلي: كل ما بداخله موجود عند هذا اللاعب فقط
	self.folder = Instance.new("Folder")
	self.folder.Name = "Msa3PhotoScene_Local"
	self.folder.Parent = workspace
	self.maid:give(self.folder)
	self.stateFolder = Instance.new("Folder")
	self.stateFolder.Name = "AnimState"
	self.stateFolder.Parent = self.folder

	-- نخفي البرومبت عند هذا اللاعب فقط أثناء المشهد
	local prompt = self.prompt
	if prompt and prompt:IsA("ProximityPrompt") then
		local was = prompt.Enabled
		prompt.Enabled = false
		self.maid:give(function()
			if prompt.Parent then
				prompt.Enabled = was
			end
		end)
	end

	self:computeLayout()

	-- محرك التحديث (كل الأنميشن في اتصال واحد)
	self.maid:give(RunService.Heartbeat:Connect(function(dt)
		local t = os.clock() - self.t0
		for _, a in self.animators do
			a:update(t, dt)
		end
	end))

	-- مراقبة: ابتعاد اللاعب أو حذف السكن ينهي المشهد
	self:spawnLoop(function()
		local farTime = 0
		while self.alive and self.phase ~= "done" do
			task.wait(0.5)
			if not (self.rig.Parent and self.rigRoot.Parent) then
				self:stop(false)
				return
			end
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp and (hrp.Position - self.rigRoot.Position).Magnitude > CONFIG.EndDistance then
				farTime += 0.5
				if farTime >= 3 then
					self:stop(false)
					return
				end
			else
				farTime = 0
			end
		end
	end)

	self:startMainFear()

	for i, spec in NPC_SPECS do
		task.delay((i - 1) * CONFIG.SpawnStagger, function()
			local ok, err = pcall(self.spawnNpc, self, i, spec)
			if not ok then
				warn("[Msa3PhotoScene] فشل ظهور", spec.username, err)
			end
		end)
	end

	task.delay(#NPC_SPECS * CONFIG.SpawnStagger + 1.2, function()
		if self.phase == "intro" then
			self.phase = "main"
		end
	end)
	task.delay(self.duration, function()
		if self.alive and (self.phase == "intro" or self.phase == "main") then
			self:finale()
		end
	end)
	return true
end

-- اللقطة الختامية: "قولوا تشيز" + فلاش، ثم يختفون
function Scene:finale()
	self.phase = "finale"
	local rng = self.rng
	local m = self.mainAnim

	for _, npc in self.npcs do
		npc.walking = false
		npc.anim.layers.talk = nil
		if npc.root.Parent then
			self:tween(npc.root, TweenInfo.new(0.35), { CFrame = npc.home })
		end
		-- وضعية تصوير مختلفة لكل واحد
		npc.anim:pose("pose", {
			RightArm = arm("R", rng:NextNumber(140, 170), rng:NextNumber(-25, -10)),
			LeftArm = arm("L", rng:NextNumber(0, 60), rng:NextNumber(-10, 6)),
			Root = root(0, 0, rng:NextNumber(-4, 6), 0, rng:NextNumber(-6, 6)),
			Neck = neck(-4, 0, rng:NextNumber(-12, 12)),
		}, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end

	if m then
		m.layers.tremble = function(t)
			return { Root = A(math.noise(t * 16, 1.3) * 3, 0, math.noise(t * 16, 7.1) * 3) }
		end
		m:pose("step", { Root = IDENTITY, RightLeg = IDENTITY, LeftLeg = IDENTITY }, 0.25)
		m:pose("gesture", { Root = IDENTITY }, 0.25)
		m:pose("pose", { RightArm = arm("R", 128, 10, 42), LeftArm = arm("L", 124, 10, 42), Neck = neck(14, 0, 0) }, 0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end

	local leader = self.npcs[5] or self.npcs[1]
	if leader then
		self:say(leader.head, "قولوا تشيييز! 📸", 1.6)
	end
	task.wait(0.5)
	for i, npc in self.npcs do
		if npc ~= leader then
			task.delay(i * 0.08, function()
				self:say(npc.head, "تشيييز! 😁", 1.3)
			end)
		end
	end
	self:say(self.rigHead, "لاااا 😭", 1.4)
	task.wait(1.1)
	if not self.alive then
		return
	end
	self:flash()
	task.wait(1.2)
	if not self.alive then
		return
	end

	-- يختفون واحد ورا الثاني
	for i, npc in self.npcs do
		task.delay((i - 1) * 0.15, function()
			if not (self.alive and npc.model.Parent) then
				return
			end
			self:puff(npc.root.Position)
			local v = Instance.new("NumberValue")
			v.Value = 0
			v.Parent = self.stateFolder
			v.Changed:Connect(function(x)
				setFade(npc.fadeList, x)
			end)
			self:tween(v, TweenInfo.new(0.3), { Value = 1 })
			task.delay(0.35, function()
				if npc.model.Parent then
					npc.model.Parent = nil
				end
			end)
		end)
	end

	-- السكن يرتاح أخيراً
	task.wait(0.9)
	if not self.alive then
		return
	end
	if m then
		m:relax(0.6)
	end
	self:say(self.rigHead, "أخيراً… 😮‍💨", 1.6)
	task.wait(1.8)
	self:stop(true)
end

function Scene:stop(graceful)
	if not self.alive or self.stopping then
		return
	end
	self.stopping = true
	if not graceful and self.mainAnim and not self.mainAnim.destroyed then
		-- إنهاء مبكر: نرجع السكن بنعومة سريعة قبل الحذف
		self.phase = "done"
		self.mainAnim:relax(0.25)
		task.wait(0.3)
	end
	self.alive = false
	self.phase = "done"
	for _, a in self.animators do
		a:Destroy()
	end
	self.animators = {}
	self.maid:clean()
	if self.bubbles then
		for _, bb in self.bubbles do
			bb:Destroy()
		end
		self.bubbles = nil
	end
	if activeScene == self then
		activeScene = nil
	end
	remote:FireServer("Finished", self.sessionId)
end

---------------------------------------------------------------------
-- استقبال أوامر السيرفر
---------------------------------------------------------------------
remote.OnClientEvent:Connect(function(action, payload)
	if action ~= "Start" or typeof(payload) ~= "table" or typeof(payload.sessionId) ~= "string" then
		return
	end
	if activeScene then
		-- يوجد مشهد شغال: نرفض الطلب الجديد حتى لا تتكرر المجموعة
		remote:FireServer("Finished", payload.sessionId)
		return
	end
	local scene = Scene.new(payload)
	activeScene = scene
	local ok, result = pcall(scene.start, scene)
	if not (ok and result) then
		if not ok then
			warn("[Msa3PhotoScene] فشل بدء المشهد:", result)
		end
		scene.alive = true
		scene:stop(true)
	end
end)

-- لو انحذف هذا السكربت لأي سبب ننظف المشهد
script.Destroying:Connect(function()
	if activeScene then
		activeScene:stop(true)
	end
end)

remote:FireServer("Ready")

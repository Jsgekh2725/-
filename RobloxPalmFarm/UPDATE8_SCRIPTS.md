# التحديث الثامن – تطوير مهمة MhmtMj8 (كود كامل للسكربتات الجديدة والمعدّلة فقط)

انسخ كل سكربت كاملاً واستبدل القديم بنفس الاسم والمكان. السكربتات غير المذكورة هنا لم تتغير (FanMissionClient و OwnerPanelService وغيرها كما هي).

---

## 1. FanSceneData (جديد)
📍 `ReplicatedStorage > SharedModules > FanSceneData` **(ModuleScript)**

```lua
--[[
	FanSceneData  (ModuleScript)  ← جديد (التحديث الثامن)
	المكان: ReplicatedStorage > SharedModules > FanSceneData

	بيانات مشهد MhmtMj8 المشتركة بين السيرفر والعميل (عرض فقط، لا تؤثر على المهمة أو المكافأة):
		• أنميشنات R6 فقط (أنميشنات Roblox الرسمية لنظام R6، تعمل في أي لعبة).
		• تصرّف كل شخصية من الخمس (حركة أساسية + حركات ثانوية) حتى لا يتحركوا بنفس الطريقة.
		• الحوارات (فقاعات كلام تُكتب حرفاً حرفاً) وتوقيتاتها وشكل الفقاعة.
		• أسماء الـ Tags التي يضعها السيرفر على الشخصيات (CollectionService).

	لإضافة جملة: أضفها في القائمة المناسبة. لإضافة تصرّف لشخصية: عدّل FanBehaviors.
]]

local FanSceneData = {}

-- يضعها السيرفر، ويقرؤها العميل
FanSceneData.Tags = {
	Main   = "PF_FanMain",    -- MhmtMj8
	Scene  = "PF_FanScene",   -- الشخصيات الخمس الثابتة حول MhmtMj8
	Chaser = "PF_FanChaser",  -- شخصيات الملاحقة (خاصة بلاعب واحد)
	Effect = "PF_FanFx",      -- أي مؤثر تنشئه المهمة خارج موديلات الشخصيات
}

-- أنميشنات R6 الرسمية من Roblox (سكربت Animate الخاص بـ R6). لا تضع أنميشنات R15 هنا.
FanSceneData.Animations = {
	idle     = "rbxassetid://180435571",
	idleLook = "rbxassetid://180435792",
	walk     = "rbxassetid://180426354",
	wave     = "rbxassetid://128777973",
	point    = "rbxassetid://128853357",
	cheer    = "rbxassetid://129423030",
	laugh    = "rbxassetid://129423131",
}

------------------------------------------------------------------
-- تصرّف الشخصيات الخمس (بنفس ترتيب FanMissionConfig.FanUsernames)
--   wave    تلويح باليد
--   request رفع اليد كأنه يطلب صورة
--   step    خطوة للأمام نحو MhmtMj8 ثم توقف ورجوع
--   turn    يلتفت لأصحابه ثم يعود ينظر إلى MhmtMj8
--   cheer   حماس (أنميشن التشجيع)
--   point   يشير نحو MhmtMj8
------------------------------------------------------------------
FanSceneData.FanBehaviors = {
	[1] = { primary = "wave",    others = { "turn", "point" } },   -- 4sweet74
	[2] = { primary = "request", others = { "wave", "step" } },    -- Marina52007
	[3] = { primary = "step",    others = { "request", "turn" } }, -- mohmmedda
	[4] = { primary = "turn",    others = { "point", "wave" } },   -- noop17482
	[5] = { primary = "cheer",   others = { "step", "request" } }, -- BaffyMilana
}

FanSceneData.Motion = {
	PrimaryChance  = 0.6,          -- احتمال الحركة الأساسية للشخصية
	ActionInterval = { 4.5, 8.5 }, -- انتظار عشوائي بين حركتين لنفس الشخصية
	FirstDelay     = { 1, 3 },     -- بداية مختلفة لكل شخصية (+ 1.3 ثانية × رقمها)
	StepDistance   = 1.3,          -- طول الخطوة للأمام (ستود)
	StepTime       = 0.75,
	StepPause      = { 1.4, 2.4 },
	TurnAngle      = 35,           -- درجة
	TurnTime       = 0.6,
	TurnHold       = { 1, 1.8 },
	RaiseTime      = 0.35,
	RaiseHold      = { 1.2, 1.8 },
	ActiveDistance = 120,          -- لا تعمل الحركات إذا كانت الكاميرا أبعد من هذا (أداء)
}

------------------------------------------------------------------
-- الحوارات
------------------------------------------------------------------
FanSceneData.FanLines = {
	[1] = { "ممكن نتصور معك؟", "صورة وحدة بس!", "أنا من أكبر معجبينك!", "لحظة لحظة، ابتسم!" },
	[2] = { "تعال وقف معنا!", "ارفع يدك للصورة!", "وين رايح؟ باقي الصورة!", "قرّب شوي بس!" },
	[3] = { "يلا صورة جماعية!", "خلونا نقرب منه!", "الكل يبتسم!", "ما راح نطوّل عليك!" },
	[4] = { "لا تتحرك، خلنا نصور!", "ثبت ثبت… الفلاش!", "سيلفي بسرعة!", "طالع حلو والله!" },
	[5] = { "أخيراً لقيناك!", "ما صدقت إني شفتك!", "بحطها خلفية للجوال!", "وأخيراً قدرنا نشوفك!" },
}

-- ردود MhmtMj8 (mood = حركة الخوف التي تصاحب الجملة)
FanSceneData.MainLines = {
	{ text = "وش تبون مني؟",            mood = "defensive" },
	{ text = "يا ساتر!",                mood = "handsHead" },
	{ text = "تكفون ابتعدوا شوي!",      mood = "defensive" },
	{ text = "أحس إني تورطت!",          mood = "hugSelf" },
	{ text = "طيب طيب… بس لا تقربون!",  mood = "defensive" },
	{ text = "أنا مستعجل والله!",        mood = "lookAround" },
	{ text = "وش السالفة؟!",            mood = "lookAround" },
	{ text = "خلاص… صورة وحدة بس!",     mood = "hugSelf" },
}

-- جمل شخصيات الملاحقة (يراها اللاعب صاحب المهمة فقط)
FanSceneData.ChaserLines = {
	"لا تهرب! صورة وحدة بس!",
	"استنى! باقي الصورة!",
	"لا تتحرك، خلنا نصور!",
	"وين رايح؟ تعال!",
	"يلا صورة جماعية!",
	"ما راح تفلت منا!",
}

FanSceneData.Dialogue = {
	CharDelay      = 0.045,       -- سرعة ظهور الحروف
	HoldTime       = 2.4,         -- بقاء الجملة بعد اكتمالها
	FadeTime       = 0.45,        -- اختفاء تدريجي
	ReplyChance    = 0.8,         -- احتمال رد MhmtMj8 على الجملة
	ReplyDelay     = { 0.6, 1.2 },
	ExchangeGap    = { 6, 10 },   -- انتظار بين كل حوار والذي بعده (لا تكرار مزعج)
	FirstDelay     = { 2, 4 },
	MaxDistance    = 75,          -- الحوارات تعمل فقط إذا كانت الكاميرا أقرب من هذا
	ChaserInterval = { 7, 12 },
	ChaserDistance = 45,
}

FanSceneData.Bubble = {
	MaxWidth   = 230,
	TextSize   = 18,
	Font       = Enum.Font.GothamMedium,
	Background = Color3.fromRGB(255, 255, 255),
	TextColor  = Color3.fromRGB(35, 35, 35),
	Stroke     = Color3.fromRGB(205, 205, 205),
	HeadOffset = 2.3,  -- ارتفاع الفقاعة فوق الرأس (ستود)
	MaxDistance = 70,
}

return FanSceneData
```

---

## 2. SpeechBubble (جديد)
📍 `ReplicatedStorage > SharedModules > SpeechBubble` **(ModuleScript)**

```lua
--[[
	SpeechBubble  (ModuleScript)  ← جديد (التحديث الثامن)
	المكان: ReplicatedStorage > SharedModules > SpeechBubble

	فقاعة كلام بشكل فقاعات Roblox فوق رأس أي شخصية (للعميل فقط):
		• BillboardGui داخل PlayerGui (Adornee = الرأس)، فلا تُضاف أي عناصر داخل موديل الشخصية.
		• تظهر بنعومة، النص يُكتب حرفاً حرفاً، تبقى قليلاً ثم تختفي تدريجياً وتُحذف.
		• say() تنتظر حتى تنتهي الفقاعة (تُستدعى من خيط منفصل).
		• isCurrent() تُلغي الفقاعة فوراً (اختفاء سريع) عند انتهاء المهمة أو الابتعاد.
		• clearAll() يحذف كل الفقاعات (تنظيف شامل).
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local FanSceneData = require(script.Parent:WaitForChild("FanSceneData"))
local UiAnim = require(script.Parent:WaitForChild("UiAnim"))

local Style = FanSceneData.Bubble
local Dialogue = FanSceneData.Dialogue

local SpeechBubble = {}

local GUI_NAME = "PF_SpeechBubble"
local active = {} -- [BillboardGui] = true

local function getContainer()
	local player = Players.LocalPlayer
	return player and player:FindFirstChildOfClass("PlayerGui")
end

local function build(adornee, text)
	local gui = Instance.new("BillboardGui")
	gui.Name = GUI_NAME
	gui.Adornee = adornee
	gui.Size = UDim2.fromOffset(Style.MaxWidth + 24, 110)
	gui.StudsOffsetWorldSpace = Vector3.new(0, Style.HeadOffset, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = Style.MaxDistance
	gui.ResetOnSpawn = false
	gui.ClipsDescendants = false

	local bubble = Instance.new("Frame")
	bubble.Name = "Bubble"
	bubble.AnchorPoint = Vector2.new(0.5, 1)
	bubble.Position = UDim2.new(0.5, 0, 1, -8)
	bubble.Size = UDim2.fromOffset(0, 0)
	bubble.AutomaticSize = Enum.AutomaticSize.XY
	bubble.BackgroundColor3 = Style.Background
	bubble.BorderSizePixel = 0
	bubble.ZIndex = 2
	bubble.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = bubble

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 7)
	padding.PaddingBottom = UDim.new(0, 7)
	padding.PaddingLeft = UDim.new(0, 12)
	padding.PaddingRight = UDim.new(0, 12)
	padding.Parent = bubble

	local stroke = Instance.new("UIStroke")
	stroke.Color = Style.Stroke
	stroke.Thickness = 1.5
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = bubble

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Size = UDim2.fromOffset(0, 0)
	label.Font = Style.Font
	label.TextSize = Style.TextSize
	label.TextColor3 = Style.TextColor
	label.TextWrapped = true
	label.Text = text
	label.MaxVisibleGraphemes = 0
	label.ZIndex = 3
	label.Parent = bubble

	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(Style.MaxWidth - 24, 200)
	limit.Parent = label

	-- ذيل الفقاعة (مربع مائل نصفه ظاهر تحت الفقاعة)
	local tail = Instance.new("Frame")
	tail.Name = "Tail"
	tail.AnchorPoint = Vector2.new(0.5, 0.5)
	tail.Position = UDim2.new(0.5, 0, 1, -8)
	tail.Size = UDim2.fromOffset(12, 12)
	tail.Rotation = 45
	tail.BackgroundColor3 = Style.Background
	tail.BorderSizePixel = 0
	tail.ZIndex = 1
	tail.Parent = gui

	return gui, bubble, label, stroke, tail
end

local function setVisibility(parts, alpha, duration)
	local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(parts.bubble, info, { BackgroundTransparency = alpha }):Play()
	TweenService:Create(parts.tail, info, { BackgroundTransparency = alpha }):Play()
	TweenService:Create(parts.label, info, { TextTransparency = alpha }):Play()
	TweenService:Create(parts.stroke, info, { Transparency = alpha }):Play()
end

-- يعيد true إذا اكتملت الفقاعة، false إذا أُلغيت
function SpeechBubble.say(adornee, text, opts)
	opts = opts or {}
	local isCurrent = opts.isCurrent or function() return true end
	local container = getContainer()
	if not adornee or not adornee.Parent or not container or type(text) ~= "string" or text == "" then
		return false
	end

	local gui, bubble, label, stroke, tail = build(adornee, text)
	local parts = { bubble = bubble, label = label, stroke = stroke, tail = tail }
	bubble.BackgroundTransparency = 1
	tail.BackgroundTransparency = 1
	label.TextTransparency = 1
	stroke.Transparency = 1
	gui.Parent = container
	active[gui] = true
	setVisibility(parts, 0, 0.18)

	local function alive()
		return gui.Parent ~= nil and adornee.Parent ~= nil and isCurrent()
	end

	local total = UiAnim.countGraphemes(text)
	local charDelay = opts.charDelay or Dialogue.CharDelay
	local completed = true
	local started = os.clock()
	local shown = 0
	while shown < total do
		task.wait(charDelay)
		if not alive() then
			completed = false
			break
		end
		shown = math.min(total, math.floor((os.clock() - started) / charDelay) + 1)
		label.MaxVisibleGraphemes = shown
	end

	if completed then
		label.MaxVisibleGraphemes = -1
		local holdUntil = os.clock() + (opts.hold or Dialogue.HoldTime)
		while os.clock() < holdUntil do
			task.wait(0.1)
			if not alive() then
				completed = false
				break
			end
		end
	end

	local fade = completed and (opts.fade or Dialogue.FadeTime) or 0.2
	if gui.Parent then
		setVisibility(parts, 1, fade)
		task.wait(fade)
	end
	active[gui] = nil
	gui:Destroy()
	return completed
end

-- حذف كل الفقاعات فوراً
function SpeechBubble.clearAll()
	for gui in pairs(active) do
		active[gui] = nil
		gui:Destroy()
	end
end

return SpeechBubble
```

---

## 3. FanMissionConfig (معدّل)
📍 `ServerScriptService > Modules > FanMissionConfig` **(ModuleScript)**

```lua
--[[
	FanMissionConfig  (ModuleScript)  ← معدّل (التحديث الثامن)
	المكان: ServerScriptService > Modules > FanMissionConfig

	إعدادات مهمة MhmtMj8 (التصوير والملاحقة) - السيرفر فقط.

	الشخصيات الخمس (كلها R6 فقط):
		1) إذا وُجد موديل بنفس اسم اللاعب داخل ServerStorage > Mj8Fans:
		     • R6 صحيح → يُستخدم كما هو.
		     • R15     → يُحوَّل إلى R6 حقيقي (HumanoidDescription داخله إن وُجد،
		                 وإلا تُنقل الملابس والألوان والوجه والإكسسوارات المتوافقة).
		2) وإلا يُحمَّل مظهر اللاعب الحقيقي من Roblox:
		     Players:GetHumanoidDescriptionFromUserId ثم
		     Players:CreateHumanoidModelFromDescription(..., Enum.HumanoidRigType.R6)
		   فيكون الـ Rig الفعلي R6 بمفاصل R6 صحيحة، مع ملابس وإكسسوارات اللاعب المتوافقة.
		إذا فشل التحميل تتم إعادة المحاولة تلقائياً في الخلفية حتى ينجح، ولا يتوقف أي شيء آخر.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FanSceneData = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("FanSceneData"))

local FanMissionConfig = {}

-- مكان بدء المهمة واستلام المكافأة
FanMissionConfig.PromptPartName = "Mj8Part"
FanMissionConfig.PromptName     = "Mj8Pro"
FanMissionConfig.MaxDistance    = 25     -- أقصى مسافة من Mj8Part لقبول الطلبات
FanMissionConfig.Cooldown       = 1      -- تهدئة طلبات المهمة

-- الشخصية الخائفة
FanMissionConfig.MainModelName = "MhmtMj8"
-- إذا كانت MhmtMj8 بنظام R15 تُحوَّل إلى R6 بنفس مظهرها (الأصلية تُنقل إلى ServerStorage > Mj8Backup ولا تُحذف)
FanMissionConfig.ConvertMainToR6 = true

-- الشخصيات الخمس (بالترتيب حول MhmtMj8)
FanMissionConfig.FanUsernames = { "4sweet74", "Marina52007", "mohmmedda", "noop17482", "BaffyMilana" }
FanMissionConfig.FanTemplatesFolder = "Mj8Fans" -- ServerStorage > Mj8Fans > <اسم اللاعب> (اختياري)
FanMissionConfig.TemplateRetryDelays = { 3, 6, 12, 20, 30, 60 } -- ثواني بين محاولات تحميل المظهر (آخر قيمة تتكرر)

-- الحلقة غير المكتملة خلف MhmtMj8 وحولها (0° = أمامها مباشرة، الأمام يبقى مفتوحاً)
FanMissionConfig.RingRadius     = 6.5
FanMissionConfig.RingStartAngle = 65   -- درجة
FanMissionConfig.RingEndAngle   = 295  -- درجة
FanMissionConfig.MinFanSpacing  = 3.2  -- أقل مسافة بين شخصيتين (منع التداخل)
FanMissionConfig.SceneCheckInterval = 5 -- فحص دوري: أي شخصية مفقودة أو تالفة في المشهد تُعاد

-- شرط الإكمال
FanMissionConfig.RequiredWalkSeconds = 7
FanMissionConfig.WalkMinSpeed  = 3     -- أقل سرعة أفقية (ستود/ث) تُحسب مشياً
FanMissionConfig.WalkMaxSpeed  = 60    -- أكثر من هذا = انتقال/تلاعب، لا يُحسب
FanMissionConfig.WalkSampleInterval = 0.25

-- الملاحقة
FanMissionConfig.FanWalkSpeed    = 15   -- أبطأ قليلاً من اللاعب (16)
FanMissionConfig.FanHealth       = 100
FanMissionConfig.KeepDistance    = 4    -- مسافة يتوقفون عندها حول اللاعب
FanMissionConfig.SurroundRadius  = 4.5  -- كل شخصية تستهدف نقطة مختلفة حول اللاعب (لا يتكدسون)
FanMissionConfig.DirectChaseDistance = 30 -- أقرب من هذا مع خط رؤية واضح = MoveTo مباشر
FanMissionConfig.PathRecompute   = 1    -- أقل وقت بين حسابين لمسار Pathfinding (ثانية)
FanMissionConfig.PathGoalTolerance = 4  -- لا يُعاد حساب المسار إذا تحرك الهدف أقل من هذا
FanMissionConfig.ChaseTick       = 0.25 -- تحديث الملاحقة
FanMissionConfig.GestureInterval = { 4, 8 } -- تلويح/إشارة أثناء الوقوف قرب اللاعب
FanMissionConfig.ResumeSpawnRadius = 14 -- عند العودة للعبة تظهر الشخصيات المتبقية حول اللاعب
FanMissionConfig.RelocateDistance  = 160 -- إذا ابتعد اللاعب أكثر من هذا (إعادة ظهور بعيدة) تنتقل الشخصية قربه
FanMissionConfig.StuckTime         = 5   -- شخصية عالقة (لا تتحرك وهي بعيدة) تنتقل قرب اللاعب
FanMissionConfig.VoidMargin        = 60  -- سقوط قرب FallenPartsDestroyHeight = هزيمة (قبل أن يحذفها المحرك)
FanMissionConfig.OfferTimeout      = 120 -- مدة صلاحية الواجهة المفتوحة لقبول/رفض المهمة (ثانية)

-- الاختفاء بعد الإكمال (واحدة تلو الأخرى)
FanMissionConfig.VanishGap  = 0.5
FanMissionConfig.VanishTime = 0.8

-- المكافأة
FanMissionConfig.RewardPalmType = "Nafud" -- بذرة "نخلة النفود" من PalmTypes / ServerStorage
FanMissionConfig.RewardAmount   = 1

-- اسم قسم الحفظ (لا تغيّره بعد النشر)
FanMissionConfig.SaveSection = "fanMission"

-- أنميشنات R6 فقط (من FanSceneData، نفس القائمة عند العميل)
FanMissionConfig.Animations = FanSceneData.Animations

return FanMissionConfig
```

---

## 4. FanNpc (معدّل)
📍 `ServerScriptService > Modules > FanNpc` **(ModuleScript)**

```lua
--[[
	FanNpc  (ModuleScript)  ← معدّل (التحديث الثامن)
	المكان: ServerScriptService > Modules > FanNpc

	الشخصيات الخمس حول MhmtMj8 (السيرفر):
		• R6 فقط: كل قالب يُبنى بـ CreateHumanoidModelFromDescription(..., R6) ويُفحص
		  (الأجزاء الست + HumanoidRootPart + مفاصل Neck/Shoulders/Hips/RootJoint) قبل استخدامه.
		  الإكسسوارات غير المتوافقة مع R6 (Layered Clothing أو بدون نقطة تثبيت) تُزال فقط.
		• تحميل مضمون: لكل شخصية خيط تحميل مستقل يعيد المحاولة حتى ينجح؛ فشل شخصية
		  لا يوقف الباقي، وكل شخصية تظهر لحظة جاهزية قالبها (بدون توقيت ثابت).
		• مكان الظهور: Raycast للأرض (يحترم CanCollide) + فحص فراغ (GetPartBoundsInBox)
		  + مسافة بين الشخصيات، وارتفاع القدمين محسوب من أجزاء R6 (وليس من الإكسسوارات)،
		  و PrimaryPart = HumanoidRootPart حتى يتطابق PivotTo مع الجذر.
		• المشهد الثابت: مثبّت في السيرفر، والحركات والحوارات عند العميل (FanSceneClient)،
		  مع فحص دوري يعيد أي شخصية مفقودة أو تالفة.
		• الملاحقة: Pathfinding فقط عند وجود عائق، وإعادة الحساب فقط عند الحاجة.
		• التنظيف: stripEffects يوقف/يحذف ParticleEmitter و Trail و Beam و Fire و Smoke
		  و Sparkles والأضواء و Highlight والأصوات داخل الشخصية، قبل حذفها.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Util = require(script.Parent.Util)
local FanMissionConfig = require(script.Parent.FanMissionConfig)
local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))
local FanSceneData = require(SharedModules:WaitForChild("FanSceneData"))

local SceneNames = SharedConfig.FanScene
local Tags = FanSceneData.Tags
local R6 = Enum.HumanoidRigType.R6

local FanNpc = {}

local COLLISION_GROUP = "Mj8Fans"
local BACKUP_FOLDER = "Mj8Backup"
local FAN_COUNT = #FanMissionConfig.FanUsernames

local templates = {}      -- [index] = Model (R6 جاهز، خارج اللعبة)
local readyCallbacks = {} -- [index] = { callback ... }
local loading = {}        -- [index] = true
local userIds = {}        -- [index] = UserId (ذاكرة)
local runtimeFolder

local scene = {
	main = nil,       -- موديل MhmtMj8 الحالي
	slots = {},       -- [index] = Model
	spots = {},       -- [index] = CFrame (مكان الوقوف المحسوب)
	started = false,
}

------------------------------------------------------------------
-- مجلدات التشغيل ومجموعة التصادم
------------------------------------------------------------------
function FanNpc.getRuntimeFolder()
	if runtimeFolder and runtimeFolder.Parent then
		return runtimeFolder
	end
	runtimeFolder = Workspace:FindFirstChild(SceneNames.RuntimeFolder)
	if not runtimeFolder then
		runtimeFolder = Instance.new("Folder")
		runtimeFolder.Name = SceneNames.RuntimeFolder
		runtimeFolder.Parent = Workspace
	end
	return runtimeFolder
end

function FanNpc.getSubFolder(name)
	local root = FanNpc.getRuntimeFolder()
	local folder = root:FindFirstChild(name)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = root
	end
	return folder
end

local function setupCollisionGroup()
	pcall(function()
		PhysicsService:RegisterCollisionGroup(COLLISION_GROUP)
	end)
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable(COLLISION_GROUP, COLLISION_GROUP, false)
	end)
end

------------------------------------------------------------------
-- R6: الفحص والتحويل
------------------------------------------------------------------
local R6_PARTS = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "HumanoidRootPart" }
local R6_JOINTS = {
	{ "Torso", "Neck" }, { "Torso", "Left Shoulder" }, { "Torso", "Right Shoulder" },
	{ "Torso", "Left Hip" }, { "Torso", "Right Hip" }, { "HumanoidRootPart", "RootJoint" },
}

function FanNpc.isValidR6(model)
	if not model or not model:IsA("Model") then
		return false, "ليس موديلاً"
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return false, "لا يوجد Humanoid"
	end
	if humanoid.RigType ~= R6 then
		return false, "الـ Rig ليس R6"
	end
	for _, name in ipairs(R6_PARTS) do
		local part = model:FindFirstChild(name)
		if not part or not part:IsA("BasePart") then
			return false, "الجزء مفقود: " .. name
		end
	end
	for _, joint in ipairs(R6_JOINTS) do
		local motor = model[joint[1]]:FindFirstChild(joint[2])
		if not motor or not motor:IsA("Motor6D") or not motor.Part0 or not motor.Part1 then
			return false, "المفصل مفقود: " .. joint[2]
		end
	end
	return true
end

local function isRig(model)
	return model and model:IsA("Model")
		and model:FindFirstChildOfClass("Humanoid") ~= nil
		and model:FindFirstChild("HumanoidRootPart") ~= nil
end

local function buildFromDescription(description)
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(description, R6)
	end)
	if ok and model then
		return model
	end
	return nil, tostring(model)
end

-- البحث عن نقطة تثبيت داخل جسم الشخصية (وليس داخل الإكسسوارات)
local function findBodyAttachment(model, name)
	for _, partName in ipairs(R6_PARTS) do
		local part = model:FindFirstChild(partName)
		local attachment = part and part:FindFirstChild(name)
		if attachment and attachment:IsA("Attachment") then
			return attachment
		end
	end
	return nil
end

-- تثبيت إكسسوار بنقاط التثبيت (يعمل والموديل خارج اللعبة). يعيد false إذا لم يكن متوافقاً.
local function attachAccessory(model, accessory)
	local handle = accessory:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") or handle:FindFirstChildOfClass("WrapLayer") then
		return false
	end
	local accessoryAttachment = handle:FindFirstChildOfClass("Attachment")
	local bodyAttachment = accessoryAttachment and findBodyAttachment(model, accessoryAttachment.Name)
	if not bodyAttachment then
		return false
	end
	for _, child in ipairs(handle:GetChildren()) do
		if child:IsA("JointInstance") or child:IsA("WeldConstraint") then
			child:Destroy()
		end
	end
	handle.Anchored = false
	handle.CanCollide = false
	handle.Massless = true
	handle.CFrame = bodyAttachment.WorldCFrame * accessoryAttachment.CFrame:Inverse()
	local weld = Instance.new("Weld")
	weld.Name = "AccessoryWeld"
	weld.Part0 = handle
	weld.Part1 = bodyAttachment.Parent
	weld.C0 = accessoryAttachment.CFrame
	weld.C1 = bodyAttachment.CFrame
	weld.Parent = handle
	accessory.Parent = model
	return true
end

local function partColor(source, names)
	for _, name in ipairs(names) do
		local part = source:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			return part.Color
		end
	end
	return nil
end

-- نقل المظهر الكلاسيكي من أي Rig (R15 مثلاً) إلى R6 جديد
local function copyLook(source, target)
	for _, child in ipairs(target:GetChildren()) do
		if child:IsA("Shirt") or child:IsA("Pants") or child:IsA("ShirtGraphic") or child:IsA("BodyColors") then
			child:Destroy()
		end
	end
	for _, child in ipairs(source:GetChildren()) do
		if child:IsA("Shirt") or child:IsA("Pants") or child:IsA("ShirtGraphic") or child:IsA("BodyColors") then
			child:Clone().Parent = target
		end
	end
	if not target:FindFirstChildOfClass("BodyColors") then
		local colors = Instance.new("BodyColors")
		colors.HeadColor3     = partColor(source, { "Head" }) or colors.HeadColor3
		colors.TorsoColor3    = partColor(source, { "UpperTorso", "Torso" }) or colors.TorsoColor3
		colors.LeftArmColor3  = partColor(source, { "LeftUpperArm", "Left Arm" }) or colors.LeftArmColor3
		colors.RightArmColor3 = partColor(source, { "RightUpperArm", "Right Arm" }) or colors.RightArmColor3
		colors.LeftLegColor3  = partColor(source, { "LeftUpperLeg", "Left Leg" }) or colors.LeftLegColor3
		colors.RightLegColor3 = partColor(source, { "RightUpperLeg", "Right Leg" }) or colors.RightLegColor3
		colors.Parent = target
	end
	local sourceHead = source:FindFirstChild("Head")
	local sourceFace = sourceHead and sourceHead:FindFirstChildOfClass("Decal")
	local targetHead = target:FindFirstChild("Head")
	if sourceFace and targetHead then
		local face = targetHead:FindFirstChild("face") or targetHead:FindFirstChildOfClass("Decal")
		if face then
			face.Texture = sourceFace.Texture
		else
			sourceFace:Clone().Parent = targetHead
		end
	end
	for _, child in ipairs(source:GetChildren()) do
		if child:IsA("Accessory") then
			local copy = child:Clone()
			if not attachAccessory(target, copy) then
				copy:Destroy() -- غير متوافق مع R6: يُتجاهل فقط
			end
		end
	end
end

-- أي Rig → R6 حقيقي بنفس المظهر قدر الإمكان
local function convertToR6(source)
	local humanoid = source:FindFirstChildOfClass("Humanoid")
	local description = humanoid and humanoid:FindFirstChildOfClass("HumanoidDescription")
	if description then
		local model = buildFromDescription(description:Clone())
		if model then
			return model
		end
	end
	local model, err = buildFromDescription(Instance.new("HumanoidDescription"))
	if not model then
		return nil, err
	end
	copyLook(source, model)
	return model
end

-- تجهيز القالب مرة واحدة: إزالة السكربتات والإكسسوارات غير المتوافقة وضبط الجذر
local function sanitizeRig(model)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BaseScript") or descendant:IsA("ModuleScript") then
			descendant:Destroy()
		end
	end
	for _, child in ipairs(model:GetChildren()) do
		if child:IsA("Accessory") then
			local handle = child:FindFirstChild("Handle")
			local attachment = handle and handle:FindFirstChildOfClass("Attachment")
			if not handle or handle:FindFirstChildOfClass("WrapLayer")
				or not attachment or not findBodyAttachment(model, attachment.Name) then
				child:Destroy()
			elseif handle:IsA("BasePart") then
				handle.CanCollide = false
				handle.Massless = true
			end
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	root.Anchored = false
	root.Transparency = 1
	root.PivotOffset = CFrame.identity
	model.PrimaryPart = root
	if not humanoid:FindFirstChildOfClass("Animator") then
		Instance.new("Animator").Parent = humanoid
	end
	return model
end

------------------------------------------------------------------
-- تحميل القوالب (مضمون: إعادة المحاولة حتى النجاح، كل شخصية مستقلة)
------------------------------------------------------------------
local function tryLoadTemplate(index)
	local username = FanMissionConfig.FanUsernames[index]

	-- 1) موديل جاهز في ServerStorage > Mj8Fans
	local folder = ServerStorage:FindFirstChild(FanMissionConfig.FanTemplatesFolder)
	local provided = folder and folder:FindFirstChild(username)
	if isRig(provided) then
		local model
		if FanNpc.isValidR6(provided) then
			model = provided:Clone()
		else
			model = convertToR6(provided)
		end
		if model and FanNpc.isValidR6(model) then
			return model
		end
		warn(("[FanNpc] موديل %s في %s غير صالح، سيتم استخدام مظهر اللاعب من Roblox"):format(
			username, FanMissionConfig.FanTemplatesFolder))
	end

	-- 2) مظهر اللاعب الحقيقي من Roblox بنظام R6
	if not userIds[index] then
		local ok, userId = pcall(function()
			return Players:GetUserIdFromNameAsync(username)
		end)
		if not ok or type(userId) ~= "number" then
			return nil, "تعذّر معرفة UserId: " .. tostring(userId)
		end
		userIds[index] = userId
	end
	local ok, description = pcall(function()
		return Players:GetHumanoidDescriptionFromUserId(userIds[index])
	end)
	if not ok or not description then
		return nil, "تعذّر تحميل المظهر: " .. tostring(description)
	end
	local model, err = buildFromDescription(description)
	if not model then
		return nil, "تعذّر إنشاء R6: " .. tostring(err)
	end
	local valid, reason = FanNpc.isValidR6(model)
	if not valid then
		model:Destroy()
		return nil, reason
	end
	return model
end

local function startLoading(index)
	if loading[index] or templates[index] then return end
	loading[index] = true
	task.spawn(function()
		local delays = FanMissionConfig.TemplateRetryDelays
		local attempt = 0
		while not templates[index] do
			attempt += 1
			local ok, model, reason = pcall(tryLoadTemplate, index)
			if ok and model then
				local username = FanMissionConfig.FanUsernames[index]
				model.Name = username
				sanitizeRig(model)
				local humanoid = model:FindFirstChildOfClass("Humanoid")
				humanoid.DisplayName = username
				templates[index] = model
				local callbacks = readyCallbacks[index] or {}
				readyCallbacks[index] = nil
				for _, callback in ipairs(callbacks) do
					task.spawn(callback, model)
				end
				break
			end
			if attempt == 1 or attempt % 5 == 0 then
				warn(("[FanNpc] الشخصية %s غير جاهزة (محاولة %d): %s. ستتم إعادة المحاولة تلقائياً؛ يمكنك أيضاً وضع موديلها في ServerStorage > %s"):format(
					FanMissionConfig.FanUsernames[index], attempt, tostring(ok and reason or model),
					FanMissionConfig.FanTemplatesFolder))
			end
			task.wait(delays[math.min(attempt, #delays)])
		end
		loading[index] = nil
	end)
end

function FanNpc.getTemplate(index)
	return templates[index]
end

-- تُنفَّذ فوراً إذا كان القالب جاهزاً، وإلا لحظة جاهزيته
function FanNpc.whenTemplateReady(index, callback)
	if templates[index] then
		task.spawn(callback, templates[index])
		return
	end
	readyCallbacks[index] = readyCallbacks[index] or {}
	table.insert(readyCallbacks[index], callback)
	startLoading(index)
end

------------------------------------------------------------------
-- نسخة من القالب
------------------------------------------------------------------
local function prepareClone(index)
	local template = templates[index]
	if not template then return nil end
	local model = template:Clone()
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.CollisionGroup = COLLISION_GROUP
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	model.PrimaryPart = root
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
	model:SetAttribute("FanIndex", index)
	return model, humanoid, root
end

------------------------------------------------------------------
-- مكان الوقوف (أرض حقيقية + فراغ + بدون تداخل)
------------------------------------------------------------------
-- ارتفاع HumanoidRootPart فوق القدمين (من أجزاء الجسم فقط)
function FanNpc.getRootHeight(model, humanoid, root)
	if humanoid.RigType == R6 then
		local leg = model:FindFirstChild("Left Leg") or model:FindFirstChild("Right Leg")
		return root.Size.Y * 0.5 + (leg and leg.Size.Y or 2) + humanoid.HipHeight
	end
	return root.Size.Y * 0.5 + humanoid.HipHeight
end

local function buildIgnoreList(extra)
	local list = { FanNpc.getRuntimeFolder() }
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	if scene.main then
		table.insert(list, scene.main)
	end
	for _, instance in ipairs(extra or {}) do
		table.insert(list, instance)
	end
	return list
end

local function findGround(position, topY, depth, ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local origin = Vector3.new(position.X, topY, position.Z)
	local result = Workspace:Raycast(origin, Vector3.new(0, -depth, 0), params)
	return result and result.Position or nil
end

local function isSpaceClear(feet, ignore)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local box = CFrame.new(feet + Vector3.new(0, 2.65, 0))
	return #Workspace:GetPartBoundsInBox(box, Vector3.new(2.2, 4.7, 1.4), params) == 0
end

local function farFromOthers(position, avoid)
	for _, other in ipairs(avoid or {}) do
		local flat = Vector3.new(other.X - position.X, 0, other.Z - position.Z)
		if flat.Magnitude < FanMissionConfig.MinFanSpacing then
			return false
		end
	end
	return true
end

--[[
	يبحث عن مكان وقوف آمن حول center على زاوية angle (راديان، حسب baseCFrame) ونصف قطر radius.
	opts: { baseCFrame, refFeetY, lookAt, avoid = {Vector3}, rootHeight }
	يعيد CFrame للـ HumanoidRootPart
]]
function FanNpc.findStandCFrame(center, angle, radius, opts)
	local base = opts.baseCFrame or CFrame.new(center)
	local refFeetY = opts.refFeetY or (center.Y - 3)
	local rootHeight = opts.rootHeight or 3
	local ignore = buildIgnoreList()
	local radii = { radius, radius + 1, radius + 2 }
	if radius > 4 then
		table.insert(radii, radius - 1)
	end
	local angleOffsets = { 0, 8, -8, 16, -16, 24, -24 }
	local firstGround

	for _, r in ipairs(radii) do
		for _, offset in ipairs(angleOffsets) do
			local direction = (base * CFrame.Angles(0, angle + math.rad(offset), 0)).LookVector
			local flatDirection = Vector3.new(direction.X, 0, direction.Z)
			if flatDirection.Magnitude > 0 then
				flatDirection = flatDirection.Unit
				local position = Vector3.new(center.X, refFeetY, center.Z) + flatDirection * r
				local ground = findGround(position, refFeetY + 7, 30, ignore)
				if ground and math.abs(ground.Y - refFeetY) <= 8 then
					firstGround = firstGround or ground
					if farFromOthers(ground, opts.avoid) and isSpaceClear(ground, ignore) then
						local standPosition = ground + Vector3.new(0, rootHeight, 0)
						local look = opts.lookAt and Vector3.new(opts.lookAt.X, standPosition.Y, opts.lookAt.Z)
						if not look or (look - standPosition).Magnitude < 0.1 then
							look = standPosition - flatDirection
						end
						return CFrame.lookAt(standPosition, look)
					end
				end
			end
		end
	end

	-- لا يوجد مكان مثالي: أول أرض حقيقية، وإلا ارتفاع المرجع
	local feet = firstGround
		or (Vector3.new(center.X, refFeetY, center.Z) + (base * CFrame.Angles(0, angle, 0)).LookVector * Vector3.new(radius, 0, radius))
	local standPosition = Vector3.new(feet.X, (firstGround and firstGround.Y or refFeetY) + rootHeight, feet.Z)
	local look = opts.lookAt and Vector3.new(opts.lookAt.X, standPosition.Y, opts.lookAt.Z) or (standPosition + Vector3.new(0, 0, -1))
	if (look - standPosition).Magnitude < 0.1 then
		look = standPosition + Vector3.new(0, 0, -1)
	end
	return CFrame.lookAt(standPosition, look)
end

------------------------------------------------------------------
-- التأثيرات (تنظيف شامل)
------------------------------------------------------------------
-- destroy = false: إيقاف فوري (يظهر لكل اللاعبين) | true: حذف نهائي
function FanNpc.stripEffects(model, destroy)
	if not model then return end
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("ParticleEmitter") then
			descendant.Enabled = false
			descendant:Clear()
			if destroy then descendant:Destroy() end
		elseif descendant:IsA("Trail") or descendant:IsA("Beam") then
			descendant.Enabled = false
			if destroy then descendant:Destroy() end
		elseif descendant:IsA("Fire") or descendant:IsA("Smoke") or descendant:IsA("Sparkles") then
			descendant.Enabled = false
			if destroy then descendant:Destroy() end
		elseif descendant:IsA("Light") then
			descendant.Enabled = false
			if destroy then descendant:Destroy() end
		elseif descendant:IsA("Highlight") or descendant:IsA("ForceField") or descendant:IsA("Explosion") then
			descendant:Destroy()
		elseif descendant:IsA("Sound") then
			descendant:Stop()
			descendant:Destroy()
		elseif descendant:IsA("LayerCollector") then
			descendant.Enabled = false
			if destroy then descendant:Destroy() end
		end
	end
	-- Highlight موضوع خارج الموديل ويستهدفه (داخل مجلد المهمة أو بعلامة المهمة)
	local function clearAdorning(instance)
		if instance:IsA("Highlight") and instance.Adornee
			and (instance.Adornee == model or instance.Adornee:IsDescendantOf(model)) then
			instance:Destroy()
		end
	end
	for _, descendant in ipairs(FanNpc.getRuntimeFolder():GetDescendants()) do
		clearAdorning(descendant)
	end
	for _, tagged in ipairs(CollectionService:GetTagged(Tags.Effect)) do
		clearAdorning(tagged)
	end
end

-- حذف أي مؤثر أنشأته المهمة لهذا المالك (بعلامة PF_FanFx + خاصية FxOwner)
function FanNpc.purgeOwnedEffects(ownerKey)
	for _, tagged in ipairs(CollectionService:GetTagged(Tags.Effect)) do
		if tagged:GetAttribute("FxOwner") == ownerKey then
			tagged:Destroy()
		end
	end
end

local function stopTracks(humanoid)
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then return end
	for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
		track:Stop(0.2)
	end
end

function FanNpc.destroyModel(model)
	if not model then return end
	FanNpc.stripEffects(model, true)
	stopTracks(model:FindFirstChildOfClass("Humanoid"))
	if model.Parent then
		model:Destroy()
	end
end

------------------------------------------------------------------
-- الأنميشن (R6 فقط، تُحمَّل مرة واحدة لكل شخصية)
------------------------------------------------------------------
local function loadTracks(humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	local tracks = {}
	if not animator or humanoid.RigType ~= R6 then
		return tracks
	end
	for name, id in pairs(FanMissionConfig.Animations) do
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if ok and track then
			tracks[name] = track
		end
	end
	for name, track in pairs(tracks) do
		if name == "idle" or name == "idleLook" or name == "walk" then
			track.Looped = true
			track.Priority = name == "walk" and Enum.AnimationPriority.Movement or Enum.AnimationPriority.Idle
		else
			track.Looped = false
			track.Priority = Enum.AnimationPriority.Action
		end
	end
	return tracks
end

local function bindMovementAnimations(humanoid, tracks)
	if tracks.idle then tracks.idle:Play(0.2) end
	local walking = false
	return humanoid.Running:Connect(function(speed)
		local moving = speed > 0.5
		if moving == walking then return end
		walking = moving
		if moving then
			if tracks.idle then tracks.idle:Stop(0.25) end
			if tracks.walk then tracks.walk:Play(0.25) end
		else
			if tracks.walk then tracks.walk:Stop(0.25) end
			if tracks.idle then tracks.idle:Play(0.25) end
		end
	end)
end

------------------------------------------------------------------
-- MhmtMj8 (R6)
------------------------------------------------------------------
local function findMainModel()
	local model = Util.findWorkspaceDescendant(FanMissionConfig.MainModelName, "Model")
	if model and model:FindFirstChildOfClass("Humanoid") then
		return model
	end
	return nil
end

local function getMainFeetY(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	if not root then return nil end
	if humanoid and root.Name == "HumanoidRootPart" then
		return root.Position.Y - FanNpc.getRootHeight(model, humanoid, root)
	end
	local cf, size = model:GetBoundingBox()
	return cf.Position.Y - size.Y * 0.5
end

-- إذا كانت MhmtMj8 بنظام R15: تُبنى نسخة R6 بنفس المظهر في نفس المكان،
-- والأصلية تُنقل إلى ServerStorage > Mj8Backup (لا تُحذف).
local function ensureMainR6(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.RigType == R6 or not FanMissionConfig.ConvertMainToR6 then
		return model
	end
	if model:FindFirstChild(FanMissionConfig.PromptPartName, true) or model:FindFirstChild(FanMissionConfig.PromptName, true) then
		warn("[FanNpc] لم يتم تحويل MhmtMj8 إلى R6 لأن Mj8Part / Mj8Pro داخل الموديل نفسه. انقلهما خارجه.")
		return model
	end
	local r6, err = convertToR6(model)
	if not r6 or not FanNpc.isValidR6(r6) then
		warn("[FanNpc] تعذّر تحويل MhmtMj8 إلى R6: " .. tostring(err))
		if r6 then r6:Destroy() end
		return model
	end
	sanitizeRig(r6)
	local feetY = getMainFeetY(model)
	local newHumanoid = r6:FindFirstChildOfClass("Humanoid")
	local newRoot = r6:FindFirstChild("HumanoidRootPart")
	r6.Name = model.Name
	for key, value in pairs(model:GetAttributes()) do
		r6:SetAttribute(key, value)
	end
	newHumanoid.DisplayName = humanoid.DisplayName
	newHumanoid.DisplayDistanceType = humanoid.DisplayDistanceType
	newHumanoid.NameDisplayDistance = humanoid.NameDisplayDistance
	newHumanoid.HealthDisplayType = humanoid.HealthDisplayType
	newHumanoid.MaxHealth = humanoid.MaxHealth
	newHumanoid.Health = humanoid.Health
	newRoot.Anchored = true
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude < 0.01 then look = Vector3.new(0, 0, -1) end
	local position = Vector3.new(root.Position.X, feetY + FanNpc.getRootHeight(r6, newHumanoid, newRoot), root.Position.Z)
	r6:PivotTo(CFrame.lookAt(position, position + look.Unit))
	r6.Parent = model.Parent

	local backup = ServerStorage:FindFirstChild(BACKUP_FOLDER)
	if not backup then
		backup = Instance.new("Folder")
		backup.Name = BACKUP_FOLDER
		backup.Parent = ServerStorage
	end
	model.Parent = backup
	print("[FanNpc] تم تحويل MhmtMj8 إلى R6 (الأصلية محفوظة في ServerStorage > Mj8Backup)")
	return r6
end

function FanNpc.getMainModel()
	if scene.main and scene.main.Parent and scene.main:IsDescendantOf(Workspace) then
		return scene.main
	end
	return nil
end

------------------------------------------------------------------
-- المشهد الثابت حول MhmtMj8
------------------------------------------------------------------
local function getMainFrame()
	local main = FanNpc.getMainModel()
	local root = main and (main:FindFirstChild("HumanoidRootPart") or main.PrimaryPart)
	if not root then return nil end
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude < 0.01 then look = Vector3.new(0, 0, -1) end
	return CFrame.lookAt(root.Position, root.Position + look.Unit), root, getMainFeetY(main)
end

local function ringAngle(index)
	local alpha = FAN_COUNT > 1 and (index - 1) / (FAN_COUNT - 1) or 0.5
	return math.rad(FanMissionConfig.RingStartAngle + (FanMissionConfig.RingEndAngle - FanMissionConfig.RingStartAngle) * alpha)
end

-- مكان وقوف شخصية المشهد (يُستخدم أيضاً لظهور شخصيات الملاحقة من نفس المكان)
function FanNpc.getSceneSpot(index)
	if scene.spots[index] then
		return scene.spots[index]
	end
	local frame, mainRoot, feetY = getMainFrame()
	local template = templates[index]
	if not frame or not template then return nil end
	local humanoid = template:FindFirstChildOfClass("Humanoid")
	local root = template:FindFirstChild("HumanoidRootPart")
	local avoid = {}
	for otherIndex, spot in pairs(scene.spots) do
		if otherIndex ~= index then
			table.insert(avoid, spot.Position)
		end
	end
	local spot = FanNpc.findStandCFrame(mainRoot.Position, ringAngle(index), FanMissionConfig.RingRadius, {
		baseCFrame = frame,
		refFeetY = feetY,
		lookAt = mainRoot.Position,
		avoid = avoid,
		rootHeight = FanNpc.getRootHeight(template, humanoid, root),
	})
	scene.spots[index] = spot
	return spot
end

local function sceneSlotHealthy(index)
	local model = scene.slots[index]
	if not model or not model.Parent then return false end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root.Anchored or not model:FindFirstChild("Head") or not model:FindFirstChild("Torso")
		or not model:FindFirstChildOfClass("Humanoid") then
		return false
	end
	local spot = scene.spots[index]
	return spot == nil or (root.Position - spot.Position).Magnitude < 3
end

local function buildSceneSlot(index)
	if not FanNpc.getMainModel() or not templates[index] then return end
	local old = scene.slots[index]
	scene.slots[index] = nil
	if old then
		FanNpc.destroyModel(old)
	end
	local spot = FanNpc.getSceneSpot(index)
	if not spot then return end

	local ok, err = pcall(function()
		local model, humanoid, root = prepareClone(index)
		root.Anchored = true
		humanoid.MaxHealth = math.huge
		humanoid.Health = math.huge
		humanoid.BreakJointsOnDeath = false
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		humanoid.EvaluateStateMachine = false -- ثابت: لا يحاول السقوط أو القفز (الحركات عند العميل)
		local shield = Instance.new("ForceField")
		shield.Visible = false
		shield.Parent = model
		model:PivotTo(spot)
		CollectionService:AddTag(model, Tags.Scene)
		model.Parent = FanNpc.getSubFolder(SceneNames.SceneFolder)
		scene.slots[index] = model
	end)
	if not ok then
		warn(("[FanNpc] تعذّر إظهار %s في المشهد: %s"):format(FanMissionConfig.FanUsernames[index], tostring(err)))
	end
end

local function rebuildScene()
	scene.spots = {}
	for index = 1, FAN_COUNT do
		if templates[index] then
			buildSceneSlot(index)
		end
	end
end

-- يبدأ المشهد: يجد MhmtMj8 (ويحوّلها R6 عند الحاجة)، كل شخصية تظهر عند جاهزيتها،
-- وفحص دوري يعيد أي شخصية مفقودة أو تالفة. لا يتوقف إذا فشلت شخصية.
function FanNpc.startScene()
	if scene.started then return end
	scene.started = true
	for index = 1, FAN_COUNT do
		FanNpc.whenTemplateReady(index, function()
			if FanNpc.getMainModel() and not sceneSlotHealthy(index) then
				buildSceneSlot(index)
			end
		end)
	end
	task.spawn(function()
		local warned = false
		while true do
			local ok, err = pcall(function()
				if not FanNpc.getMainModel() then
					local found = findMainModel()
					if found then
						found = ensureMainR6(found)
						CollectionService:AddTag(found, Tags.Main)
						scene.main = found
						rebuildScene()
					elseif not warned then
						warned = true
						warn(("[FanNpc] الموديل %s غير موجود في Workspace (المشهد ينتظر إضافته)"):format(FanMissionConfig.MainModelName))
					end
				else
					for index = 1, FAN_COUNT do
						if templates[index] and not sceneSlotHealthy(index) then
							buildSceneSlot(index)
						end
					end
				end
			end)
			if not ok then
				warn("[FanNpc] خطأ في فحص المشهد: " .. tostring(err))
			end
			task.wait(scene.main and FanMissionConfig.SceneCheckInterval or 2)
		end
	end)
end

------------------------------------------------------------------
-- شخصيات الملاحقة (خاصة بلاعب واحد)
-- spot: CFrame للـ HumanoidRootPart (من getSceneSpot أو findStandCFrame)
-- يعيد model, humanoid, tracks أو nil إذا لم يكن القالب جاهزاً
------------------------------------------------------------------
function FanNpc.spawnChaser(index, spot, ownerUserId, parent)
	if not templates[index] or not spot then
		return nil
	end
	local model, humanoid, root = prepareClone(index)
	model:SetAttribute(SceneNames.OwnerAttribute, ownerUserId)
	humanoid.MaxHealth = FanMissionConfig.FanHealth
	humanoid.Health = FanMissionConfig.FanHealth
	humanoid.WalkSpeed = FanMissionConfig.FanWalkSpeed
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	root.Anchored = false
	model:PivotTo(spot)
	CollectionService:AddTag(model, Tags.Chaser)
	model.Parent = parent
	pcall(function()
		root:SetNetworkOwner(nil) -- حركة السيرفر (لا يتحكم بها أي لاعب)
	end)
	local tracks = loadTracks(humanoid)
	local connection = bindMovementAnimations(humanoid, tracks)
	model.Destroying:Connect(function()
		connection:Disconnect()
	end)
	return model, humanoid, tracks
end

-- مكان آمن حول اللاعب لشخصية ملاحقة
function FanNpc.getSpotAroundPlayer(index, playerRoot, radius, avoid)
	local template = templates[index]
	if not template or not playerRoot then return nil end
	local humanoid = template:FindFirstChildOfClass("Humanoid")
	local root = template:FindFirstChild("HumanoidRootPart")
	local character = playerRoot.Parent
	local playerHumanoid = character and character:FindFirstChildOfClass("Humanoid")
	local feetY = playerRoot.Position.Y - (playerHumanoid and FanNpc.getRootHeight(character, playerHumanoid, playerRoot) or 3)
	return FanNpc.findStandCFrame(playerRoot.Position, math.rad((index - 1) * (360 / FAN_COUNT)), radius, {
		refFeetY = feetY,
		lookAt = playerRoot.Position,
		avoid = avoid,
		rootHeight = FanNpc.getRootHeight(template, humanoid, root),
	})
end

------------------------------------------------------------------
-- الملاحقة. getTarget() يعيد HumanoidRootPart للاعب أو nil. يعيد دالة إيقاف.
------------------------------------------------------------------
function FanNpc.startChase(model, slot, getTarget, tracks)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	local running = true
	local path = PathfindingService:CreatePath({
		AgentRadius = 2,
		AgentHeight = 5,
		AgentCanJump = true,
		WaypointSpacing = 4,
	})
	local waypoints, waypointIndex, lastPathAt, lastGoal = nil, 0, -math.huge, nil
	local blockedConnection = path.Blocked:Connect(function(blockedIndex)
		if waypoints and blockedIndex >= waypointIndex then
			waypoints = nil -- يُعاد الحساب في الدورة القادمة
		end
	end)
	local losParams = RaycastParams.new()
	losParams.FilterType = Enum.RaycastFilterType.Exclude
	losParams.RespectCanCollide = true

	local slotAngle = math.rad((slot - 1) * (360 / FAN_COUNT))
	local offset = Vector3.new(math.sin(slotAngle), 0, math.cos(slotAngle)) * FanMissionConfig.SurroundRadius
	local nextGestureAt = os.clock() + math.random(20, 50) / 10

	local function stand()
		humanoid:MoveTo(root.Position)
	end

	task.spawn(function()
		while running and model.Parent and humanoid.Health > 0 and root.Parent do
			local targetRoot = getTarget()
			if not targetRoot then
				stand()
				waypoints = nil
			else
				local targetPosition = targetRoot.Position
				local goal = targetPosition + offset
				local flatDistance = Vector3.new(targetPosition.X - root.Position.X, 0, targetPosition.Z - root.Position.Z).Magnitude

				if flatDistance <= FanMissionConfig.KeepDistance then
					-- قريب بما يكفي: يقف وينظر للاعب، ويلوّح/يشير أحياناً (يريد صورة)
					stand()
					waypoints = nil
					local look = Vector3.new(targetPosition.X, root.Position.Y, targetPosition.Z)
					if (look - root.Position).Magnitude > 0.1 then
						root.CFrame = CFrame.lookAt(root.Position, look)
					end
					if tracks and os.clock() >= nextGestureAt then
						local interval = FanMissionConfig.GestureInterval
						nextGestureAt = os.clock() + interval[1] + math.random() * (interval[2] - interval[1])
						local options = { tracks.wave, tracks.point, tracks.cheer }
						local gesture = options[math.random(1, #options)]
						if gesture and not gesture.IsPlaying then
							gesture:Play(0.25)
						end
					end
				else
					losParams.FilterDescendantsInstances = { FanNpc.getRuntimeFolder(), targetRoot.Parent }
					local clear = flatDistance <= FanMissionConfig.DirectChaseDistance
						and Workspace:Raycast(root.Position, targetPosition - root.Position, losParams) == nil
					if clear then
						waypoints = nil
						humanoid:MoveTo(goal)
					else
						local now = os.clock()
						local goalMoved = not lastGoal or (goal - lastGoal).Magnitude > FanMissionConfig.PathGoalTolerance
						local needPath = not waypoints or not waypoints[waypointIndex] or goalMoved
						if needPath and now - lastPathAt >= FanMissionConfig.PathRecompute then
							lastPathAt = now
							lastGoal = goal
							local ok = pcall(function()
								path:ComputeAsync(root.Position, goal)
							end)
							if not running then break end
							if ok and path.Status == Enum.PathStatus.Success then
								waypoints = path:GetWaypoints()
								waypointIndex = math.min(2, #waypoints)
							else
								waypoints = nil
								humanoid:MoveTo(goal)
							end
						end
						if waypoints and waypoints[waypointIndex] then
							local waypoint = waypoints[waypointIndex]
							if waypoint.Action == Enum.PathWaypointAction.Jump then
								humanoid.Jump = true
							end
							humanoid:MoveTo(waypoint.Position)
							local flat = Vector3.new(waypoint.Position.X - root.Position.X, 0, waypoint.Position.Z - root.Position.Z)
							if flat.Magnitude < 3 then
								waypointIndex += 1
							end
						end
					end
				end
			end
			task.wait(FanMissionConfig.ChaseTick)
		end
		blockedConnection:Disconnect()
	end)

	return function()
		running = false
		if blockedConnection.Connected then
			blockedConnection:Disconnect()
		end
		if model.Parent and humanoid.Health > 0 and root.Parent then
			stand()
		end
	end
end

------------------------------------------------------------------
-- الاختفاء التدريجي: إيقاف الحركة والأنميشن والمؤثرات فوراً،
-- العميل يتولى التلاشي، ثم حذف نهائي مع كل ما بداخل الشخصية.
------------------------------------------------------------------
function FanNpc.vanish(model, duration)
	if not model or not model.Parent or model:GetAttribute("Vanishing") then return end
	model:SetAttribute("VanishTime", duration)
	model:SetAttribute("Vanishing", true)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		stopTracks(humanoid)
		if humanoid.Health > 0 then
			humanoid.WalkSpeed = 0
			humanoid:Move(Vector3.zero)
		end
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root.Parent then
		root.Anchored = true
	end
	FanNpc.stripEffects(model, false)
	task.delay(duration, function()
		FanNpc.destroyModel(model)
	end)
end

function FanNpc.init()
	setupCollisionGroup()
	FanNpc.getRuntimeFolder()
	for index = 1, FAN_COUNT do
		startLoading(index)
	end
end

return FanNpc
```

---

## 5. FanMissionService (معدّل)
📍 `ServerScriptService > Modules > FanMissionService` **(ModuleScript)**

```lua
--[[
	FanMissionService  (ModuleScript)  ← معدّل (التحديث الثامن)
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
		6) التحديث الثامن - جلسة لكل لاعب (closeSession): عند الاكتمال بالمشي أو القضاء على الخمسة
		   أو إعادة التعيين أو الخروج تتوقف الملاحقة و Pathfinding، تُلغى كل الاتصالات والمهام،
		   تختفي الشخصيات واحدة تلو الأخرى، وتُحذف كل مؤثراتها (Particles/Trails/Beams/Highlights/أضواء/أصوات).
		   الفحص الدوري يضمن ظهور كل شخصية غير مهزومة، ويعيد أي شخصية حُذفت بالخطأ (بدون احتسابها).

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
local sessions = {}    -- [userId] = جلسة الملاحقة (الشخصيات والاتصالات والمهام)
local walkSamples = {} -- [userId] = { position, time }
local rewarding = {}   -- [userId] = true أثناء عرض نص المكافأة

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

------------------------------------------------------------------
-- جلسة الملاحقة لكل لاعب: كل اتصال وخيط وشخصية تنشئها المهمة تُسجَّل هنا،
-- وتُنظَّف كلها مرة واحدة (اكتمال بالمشي / القضاء على الخمسة / إعادة تعيين / خروج).
------------------------------------------------------------------
local onFanDefeated
local spawnChaser

local function getChaseFolderName(userId)
	return "Player_" .. userId
end

local function openSession(player)
	local session = sessions[player.UserId]
	if session and not session.closed then
		return session
	end
	session = {
		player = player,
		closed = false,
		fans = {},         -- [index] = { model, humanoid, stop, removing, lastPosition, lastMovedAt }
		connections = {},
		threads = {},
		waiting = {},      -- [index] = true: ينتظر جاهزية قالب الشخصية
		cooldown = {},     -- [index] = os.clock(): لا تعود قبل هذا الوقت
		nextCheck = 0,
	}
	sessions[player.UserId] = session
	return session
end

local function track(session, connection)
	table.insert(session.connections, connection)
	return connection
end

local function getFanPositions(session, exceptIndex)
	local positions = {}
	for index, entry in pairs(session.fans) do
		local root = index ~= exceptIndex and entry.model and entry.model:FindFirstChild("HumanoidRootPart")
		if root then
			table.insert(positions, root.Position)
		end
	end
	return positions
end

-- mode: "destroy" (خروج / إعادة تعيين) أو "vanish" (اكتمال: اختفاء تدريجي واحدة تلو الأخرى)
local function closeSession(userId, mode, onFinished)
	local session = sessions[userId]
	if session then
		sessions[userId] = nil
	end
	if not session or session.closed then
		if not sessions[userId] then
			FanNpc.purgeOwnedEffects(userId)
		end
		if onFinished then onFinished() end
		return
	end
	session.closed = true

	-- إلغاء كل الاتصالات والمهام المؤقتة
	for _, connection in ipairs(session.connections) do
		if connection.Connected then
			connection:Disconnect()
		end
	end
	table.clear(session.connections)
	for _, thread in ipairs(session.threads) do
		if coroutine.status(thread) == "suspended" then
			pcall(task.cancel, thread)
		end
	end
	table.clear(session.threads)

	-- إيقاف الملاحقة و Pathfinding لكل شخصية
	local order = {}
	for index, entry in pairs(session.fans) do
		entry.removing = true
		if entry.stop then entry.stop() end
		if entry.model then
			table.insert(order, { index = index, model = entry.model })
		end
	end
	table.clear(session.fans)
	table.sort(order, function(a, b) return a.index < b.index end)

	-- حذف كل ما يخص هذه الجلسة (الشخصيات + الجثث + مؤثرات المهمة)
	local function finalCleanup()
		for _, item in ipairs(order) do
			FanNpc.destroyModel(item.model)
		end
		if not sessions[userId] then
			local folder = FanNpc.getRuntimeFolder():FindFirstChild(getChaseFolderName(userId))
			if folder then
				for _, model in ipairs(folder:GetChildren()) do
					FanNpc.destroyModel(model)
				end
				folder:Destroy()
			end
			FanNpc.purgeOwnedEffects(userId)
		end
	end

	if mode == "vanish" then
		task.spawn(function()
			for i, item in ipairs(order) do
				if i > 1 then
					task.wait(FanMissionConfig.VanishGap)
				end
				FanNpc.vanish(item.model, FanMissionConfig.VanishTime)
			end
			task.wait(FanMissionConfig.VanishTime + 0.2)
			finalCleanup()
			if onFinished then onFinished() end
		end)
	else
		finalCleanup()
		if onFinished then onFinished() end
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

local function getTargetRoot(player)
	return function()
		if not player.Parent then return nil end
		local _, _, root = Util.getCharacterParts(player)
		return root
	end
end

local function canHaveFans(session, index)
	local state = states[session.player.UserId]
	return not session.closed and state ~= nil and state.accepted and not state.completed
		and (index == nil or not isDefeated(state, index))
end

spawnChaser = function(session, index, spot)
	local player = session.player
	local userId = player.UserId
	if session.fans[index] or not canHaveFans(session, index) then return end

	-- القالب غير جاهز بعد: تظهر الشخصية لحظة جاهزيته (بدون توقيت ثابت)
	if not FanNpc.getTemplate(index) then
		if not session.waiting[index] then
			session.waiting[index] = true
			FanNpc.whenTemplateReady(index, function()
				session.waiting[index] = nil
				if not canHaveFans(session, index) or session.fans[index] then return end
				local _, _, root = Util.getCharacterParts(player)
				if root then
					spawnChaser(session, index, FanNpc.getSpotAroundPlayer(index, root,
						FanMissionConfig.ResumeSpawnRadius, getFanPositions(session)))
				end
			end)
		end
		return
	end
	if not spot then return end

	local entry = { removing = false, lastPosition = spot.Position, lastMovedAt = os.clock() }
	session.fans[index] = entry
	local ok, model, humanoid, tracks = pcall(FanNpc.spawnChaser, index, spot, userId,
		FanNpc.getSubFolder(getChaseFolderName(userId)))
	if not ok or not model then
		session.fans[index] = nil
		session.cooldown[index] = os.clock() + 2
		if not ok then
			warn(("[FanMissionService] تعذّر إظهار %s: %s"):format(FanMissionConfig.FanUsernames[index], tostring(model)))
		end
		return
	end
	entry.model = model
	entry.humanoid = humanoid

	-- حماية من ضرر لاعب آخر
	local lastHealth = humanoid.Health
	track(session, humanoid.HealthChanged:Connect(function(health)
		if health < lastHealth and health > 0 and getForeignAttacker(humanoid, userId) then
			humanoid.Health = lastHealth
			return
		end
		lastHealth = health
	end))

	local handled = false
	local function release()
		handled = true
		if entry.stop then entry.stop() end
		if session.fans[index] == entry then
			session.fans[index] = nil
		end
	end

	track(session, humanoid.Died:Connect(function()
		if handled or entry.removing or session.closed then return end
		release()
		if getForeignAttacker(humanoid, userId) then
			-- لاعب آخر قتلها: لا تُحتسب، وتعود الشخصية بعد لحظة
			FanNpc.destroyModel(model)
			session.cooldown[index] = os.clock() + 1.5
		else
			onFanDefeated(player, index, model)
		end
	end))

	-- حذف غير مقصود (ليس موتاً): لا يُحتسب، والفحص الدوري يعيد الشخصية
	track(session, model.Destroying:Connect(function()
		if handled or entry.removing or session.closed then return end
		release()
		session.cooldown[index] = os.clock() + 1
	end))

	entry.stop = FanNpc.startChase(model, index, getTargetRoot(player), tracks)
end

-- يضمن وجود كل شخصية غير مهزومة (useRing: الظهور من أماكنها حول MhmtMj8 عند القبول)
local function ensureFans(session, useRing)
	if not canHaveFans(session) then return end
	local player = session.player
	local state = states[player.UserId]
	local _, _, root = Util.getCharacterParts(player)
	local now = os.clock()
	for index = 1, FAN_COUNT do
		if not isDefeated(state, index) and not session.fans[index] and not session.waiting[index]
			and now >= (session.cooldown[index] or 0) then
			local spot = useRing and FanNpc.getSceneSpot(index) or nil
			if not spot and root then
				spot = FanNpc.getSpotAroundPlayer(index, root, FanMissionConfig.ResumeSpawnRadius, getFanPositions(session))
			end
			if spot or not FanNpc.getTemplate(index) then
				spawnChaser(session, index, spot)
			end
		end
	end
end

-- فحص الشخصيات: السقوط خارج الخريطة = هزيمة، والبعيدة جداً أو العالقة تنتقل قرب اللاعب
local function watchFans(session, playerRoot)
	local now = os.clock()
	local voidY = Workspace.FallenPartsDestroyHeight + FanMissionConfig.VoidMargin
	for index, entry in pairs(session.fans) do
		local model, humanoid = entry.model, entry.humanoid
		if model and model.Parent and humanoid and humanoid.Health > 0 then
			local fanRoot = model:FindFirstChild("HumanoidRootPart")
			if not fanRoot or fanRoot.Position.Y < voidY then
				humanoid.Health = 0
			elseif playerRoot then
				if (fanRoot.Position - entry.lastPosition).Magnitude > 1 then
					entry.lastPosition = fanRoot.Position
					entry.lastMovedAt = now
				end
				local distance = (fanRoot.Position - playerRoot.Position).Magnitude
				local stuck = now - entry.lastMovedAt > FanMissionConfig.StuckTime
					and distance > FanMissionConfig.KeepDistance + 8
				if distance > FanMissionConfig.RelocateDistance or stuck then
					local spot = FanNpc.getSpotAroundPlayer(index, playerRoot, FanMissionConfig.ResumeSpawnRadius,
						getFanPositions(session, index))
					if spot then
						model:PivotTo(spot)
						fanRoot.AssemblyLinearVelocity = Vector3.zero
						entry.lastPosition = spot.Position
						entry.lastMovedAt = now
					end
				end
			end
		end
	end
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
	DataService.requestSave(player)
	-- إيقاف الملاحقة واختفاء الشخصيات واحدة تلو الأخرى مع تنظيف كل مؤثراتها
	closeSession(player.UserId, "vanish", function()
		if states[player.UserId] == state then
			state.fansVanished = true
			DataService.requestSave(player)
		end
	end)
	local how = reason == "kills" and "هزمت الشخصيات الخمس" or "هربت من المعجبين"
	Remotes.notify(player, ("%s! ارجع إلى %s واضغط الزر لاستلام مكافأتك"):format(how, FanMissionConfig.MainModelName))
end

onFanDefeated = function(player, index, model)
	local state = states[player.UserId]
	-- اختفاء خفيف للجثة مع إيقاف مؤثراتها
	FanNpc.vanish(model, FanMissionConfig.VanishTime + 1)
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
-- قياس المشي الفعلي (السيرفر فقط) + فحص الشخصيات
------------------------------------------------------------------
local function sampleWalking(dt)
	for userId, state in pairs(states) do
		local player = Players:GetPlayerByUserId(userId)
		if player and state.accepted and not state.completed and DataService.isReady(player) then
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
			end

			-- مرة كل ثانية: ضمان ظهور الشخصيات وفحصها (حتى بعد الموت أو العودة للعبة)
			if not state.completed then
				local session = openSession(player)
				if os.clock() >= session.nextCheck then
					session.nextCheck = os.clock() + 1
					if root then
						ensureFans(session, false)
					end
					watchFans(session, root)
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
		ensureFans(openSession(player), false)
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
	-- الشخصيات تخرج من أماكنها حول MhmtMj8 وتبدأ الملاحقة
	ensureFans(openSession(player), true)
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
	local session = sessions[player.UserId]
	for _ in pairs(session and session.fans or {}) do
		data.activeFans += 1
	end
	return data
end

function FanMissionService.adminReset(player)
	if not states[player.UserId] then return false end
	rewarding[player.UserId] = nil
	offers[player.UserId] = nil
	walkSamples[player.UserId] = nil
	closeSession(player.UserId, "destroy")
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
			closeSession(player.UserId, "destroy")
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
			-- الشخصيات المتبقية تظهر حوله تلقائياً من الفحص الدوري (sampleWalking) عند جاهزية شخصيته
			Remotes.notify(player, "المعجبون ما زالوا يلاحقونك! أكمل المهمة")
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

	-- المشهد حول MhmtMj8 (ظهور مضمون + فحص دوري، كل شخصية مستقلة)
	FanNpc.startScene()

	Players.PlayerRemoving:Connect(function(player)
		promptLimiter:clear(player)
		respondLimiter:clear(player)
		offers[player.UserId] = nil
		walkSamples[player.UserId] = nil
		closeSession(player.UserId, "destroy")
	end)
end

return FanMissionService
```

---

## 6. FanSceneClient (معدّل)
📍 `StarterPlayer > StarterPlayerScripts > FanSceneClient` **(LocalScript)**

```lua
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
```

---

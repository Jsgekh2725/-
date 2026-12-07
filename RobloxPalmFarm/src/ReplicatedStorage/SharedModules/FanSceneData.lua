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

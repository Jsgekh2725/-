--[[
	FanMissionConfig  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > FanMissionConfig

	إعدادات مهمة MhmtMj8 (التصوير والملاحقة) - السيرفر فقط.

	الشخصيات الخمس:
		• إذا وُجد موديل بنفس اسم اللاعب داخل ServerStorage > Mj8Fans يُستخدم كما هو.
		• وإلا يُنشأ بمظهر اللاعب الحقيقي من Roblox
		  (Players:GetUserIdFromNameAsync ثم Players:CreateHumanoidModelFromUserId)،
		  فيحتفظ بشكله الأصلي ونوع الجسم R6 / R15 الخاص به.
]]

local FanMissionConfig = {}

-- مكان بدء المهمة واستلام المكافأة
FanMissionConfig.PromptPartName = "Mj8Part"
FanMissionConfig.PromptName     = "Mj8Pro"
FanMissionConfig.MaxDistance    = 25     -- أقصى مسافة من Mj8Part لقبول الطلبات
FanMissionConfig.Cooldown       = 1      -- تهدئة طلبات المهمة

-- الشخصية الخائفة
FanMissionConfig.MainModelName = "MhmtMj8"

-- الشخصيات الخمس (بالترتيب حول MhmtMj8)
FanMissionConfig.FanUsernames = { "4sweet74", "Marina52007", "mohmmedda", "noop17482", "BaffyMilana" }
FanMissionConfig.FanTemplatesFolder = "Mj8Fans" -- ServerStorage > Mj8Fans > <اسم اللاعب> (اختياري)

-- الحلقة غير المكتملة خلف MhmtMj8 وحولها (0° = أمامها مباشرة، الأمام يبقى مفتوحاً)
FanMissionConfig.RingRadius     = 6.5
FanMissionConfig.RingStartAngle = 65   -- درجة
FanMissionConfig.RingEndAngle   = 295  -- درجة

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
FanMissionConfig.ChaseTick       = 0.25 -- تحديث الملاحقة
FanMissionConfig.ResumeSpawnRadius = 14 -- عند العودة للعبة تظهر الشخصيات المتبقية حول اللاعب
FanMissionConfig.RelocateDistance  = 160 -- إذا ابتعد اللاعب أكثر من هذا (إعادة ظهور بعيدة) تنتقل الشخصية قربه
FanMissionConfig.OfferTimeout      = 120 -- مدة صلاحية الواجهة المفتوحة لقبول/رفض المهمة (ثانية)

-- الاختفاء بعد الإكمال (واحدة تلو الأخرى)
FanMissionConfig.VanishGap  = 0.5
FanMissionConfig.VanishTime = 0.8

-- المكافأة
FanMissionConfig.RewardPalmType = "Nafud" -- بذرة "نخلة النفود" من PalmTypes / ServerStorage
FanMissionConfig.RewardAmount   = 1

-- اسم قسم الحفظ (لا تغيّره بعد النشر)
FanMissionConfig.SaveSection = "fanMission"

-- أنميشنات Roblox الافتراضية (من سكربت Animate الأصلي) لكل نوع جسم
FanMissionConfig.Animations = {
	R15 = {
		idle  = "rbxassetid://507766388",
		walk  = "rbxassetid://507777826",
		wave  = "rbxassetid://507770239",
		point = "rbxassetid://507770453",
	},
	R6 = {
		idle  = "rbxassetid://180435571",
		walk  = "rbxassetid://180426354",
		wave  = "rbxassetid://128777973",
		point = "rbxassetid://128853357",
	},
}

return FanMissionConfig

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

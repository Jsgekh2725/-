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
local DateMutations = require(script.Parent.DateMutations)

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
	-- إذا لم تُنشأ أداة تمر نخلة العود بعد، تُستخدم أداة تمر التبر كقالب
	["تمر نخلة العود"] = { "تمر نخلة التبر" },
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
		-- التمر المطوّر (قولد / رينبو): أداة باسم خاص تُنسخ من قالب التمر العادي
		for _, mutationId in ipairs(DateMutations.Order) do
			table.insert(Config.Data.SavedTools, {
				key      = DateMutations.getSaveKey(def, mutationId),
				tool     = DateMutations.getToolName(def, mutationId),
				template = def.dateTool,
				kind     = "Date",
				palmType = def.id,
				mutation = mutationId,
			})
		end
	end
end

-- أداة المهمة السرية (المفتاح ثابت، لا تغيّره بعد النشر)
table.insert(Config.Data.SavedTools, { key = MissionConfig.OudSaveKey, tool = MissionConfig.OudToolName, kind = "Quest" })

------------------------------------------------------------------
-- أسماء مجلدات التشغيل داخل Workspace (ينشئها السيرفر تلقائياً)
------------------------------------------------------------------
Config.RuntimeFolderName = "PalmFarmRuntime"

return Config

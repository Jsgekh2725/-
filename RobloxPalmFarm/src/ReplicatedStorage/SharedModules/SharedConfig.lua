--[[
	SharedConfig  (ModuleScript)
	المكان: ReplicatedStorage > SharedModules > SharedConfig

	إعدادات يحتاجها العميل والسيرفر معاً.
	ملاحظة مهمة: القيم الحساسة (الأوقات، المسافات، الحدود، الأسعار) موجودة في
	ServerScriptService > Modules (Config / PalmTypes / ShopConfig) ويتم التحقق منها في السيرفر.
	القيم هنا للواجهة فقط ولا يُعتمد عليها في الحماية.
]]

local SharedConfig = {}

-- أسماء الواجهة الموجودة في StarterGui (لا تُغيّر)
SharedConfig.Gui = {
	ScreenGui = "TleGui",
	Frame     = "TleFrame",
	FarmButton = "MzrTle",
	ShopButton = "BayTle",
	SellButton = "SellTle",
}

-- واجهة المتجر
SharedConfig.ShopGui = {
	ScreenGui    = "ShopGui",
	Frame        = "ImageFrame",
	CloseButton  = "CloseShop",
	List         = "NojlFrame",
	Timer        = "GtReShop",
	ItemCount    = 5,          -- BayTle1..5 و Stock1..5
	ButtonPrefix = "BayTle",
	StockPrefix  = "Stock",
	PromptPart   = "BayPat",   -- للإغلاق التلقائي عند الابتعاد فقط
}

-- واجهة الفلوس
SharedConfig.MoneyGui = {
	ScreenGui = "MonyGui",
	Frame     = "MonyFrame",
	Text      = "MonyText",
}

-- واجهة البيع
SharedConfig.SellGui = {
	ScreenGui  = "SellItemTm",
	Frame      = "SellFrame",
	SellAll    = "SellZr1",
	SellHeld   = "SellZr2",
	Close      = "SellZr3",
	Text       = "SellNs",
	PromptName = "SellGui2",  -- للإغلاق التلقائي عند الابتعاد فقط
}

-- نصوص المتجر
SharedConfig.ShopText = {
	StockFormat   = "المخزون: %d",
	OutOfStock    = "نفد المخزون",
	Unavailable   = "غير متوفر",
	TimerFormat   = "%d:%02d", -- 5:00 ثم 4:59 ...
}

-- مجلد حالة المتجر الموحدة داخل ReplicatedStorage (ينشئه السيرفر، العميل يقرأ فقط)
SharedConfig.ShopStateFolder = "PalmShopState"

-- خاصية الرصيد على اللاعب (يضبطها السيرفر فقط)
SharedConfig.MoneyAttribute = "Money"

-- خاصية على الأدوات التي يعطيها السيرفر: "Seed" للبذور، "Date" للتمر
SharedConfig.ToolKindAttribute = "PF_Kind"

-- اسم أداة الزراعة الأولى (نفس الاسم الموجود في ServerStorage)
SharedConfig.SaplingToolName = "النخلة الاصيلة"

-- اسم أداة المجرفة (نفس الاسم الموجود في ServerStorage)
SharedConfig.ShovelToolName = "المجرفة"

-- مجلد النخلات المزروعة في Workspace (ينشئه السيرفر)
SharedConfig.RuntimeFolderName = "PalmFarmRuntime"

-- إعدادات واجهة المجرفة (للعرض فقط، الحماية في السيرفر)
SharedConfig.ShovelClientCooldown = 0.3
SharedConfig.ShovelRayDistance    = 500
SharedConfig.ShovelHitboxColor    = Color3.fromRGB(255, 40, 40) -- لون تحديد النخلة (Highlight)
SharedConfig.ShovelHighlightFillTransparency    = 0.45
SharedConfig.ShovelHighlightOutlineTransparency = 0
SharedConfig.ShovelHighlightAlwaysOnTop         = false -- true = يظهر التحديد حتى خلف الجدران

-- تهدئة من جهة العميل فقط لتقليل الطلبات (الحماية الحقيقية في السيرفر)
SharedConfig.ClientTeleportCooldown = 0.5 -- كولداون أزرار MzrTle و BayTle و SellTle
SharedConfig.ClientPlantCooldown    = 1.5
SharedConfig.ClientBuyCooldown      = 0.4
SharedConfig.ClientSellCooldown     = 0.6

-- إغلاق واجهة المتجر/البيع تلقائياً إذا ابتعد اللاعب (0 = بدون إغلاق تلقائي)
SharedConfig.AutoCloseDistance = 35

-- أنميشن واجهة البيع
SharedConfig.SellAnimation = {
	WordDelay      = 0.12, -- بين كل كلمة وأخرى
	TextFadeTime   = 0.25,
	ButtonDelay    = 0.12, -- بين ظهور كل زر وآخر
	ButtonTime     = 0.3,
	ButtonOffsetY  = 12,   -- الأزرار تصعد هذه المسافة (بكسل) أثناء ظهورها
}

------------------------------------------------------------------
-- التحديث الخامس
------------------------------------------------------------------

-- نافذة تأكيد حذف النخلة بالمجرفة
SharedConfig.ShovelConfirmGui = {
	ScreenGui = "MgaGui",
	Frame     = "MgaFrame",
	Confirm   = "MgaButt1", -- تأكيد الحذف
	Cancel    = "MgaButt2", -- إلغاء
}

-- واجهة المهمة السرية
SharedConfig.MissionGui = {
	ScreenGui    = "SecrQw",
	Frame        = "SecrFrame",
	StartButton  = "SecrZr1",  -- بدء المهمة (السيرفر يتحقق ويخصم 150,000)
	CloseButton  = "SecrZr2",  -- إغلاق فقط
	Text         = "SecrNs",   -- نص المهمة (يُكتب حرفاً حرفاً)
	StartedLabel = "SecrNsQw", -- إشعار بدء المهمة
	PromptPart   = "MhmtPart", -- للإغلاق التلقائي عند الابتعاد فقط
}

-- أنميشن واجهة المهمة
SharedConfig.MissionAnimation = {
	CharDelay       = 0.035, -- بين كل حرف وآخر (SecrNs)
	NotifyCharDelay = 0.04,  -- بين كل حرف وآخر (SecrNsQw)
	NotifyHold      = 7,     -- يبقى الإشعار 7 ثوانٍ بعد اكتمال الكتابة
	NotifyFadeTime  = 0.6,   -- ثم يختفي تدريجياً
	ButtonDelay     = 0.12,  -- بين ظهور كل زر وآخر
	ButtonTime      = 0.3,
	ButtonOffsetY   = 12,
}

-- مجلد عوود المهمة في Workspace (ينشئه السيرفر؛ كل لاعب يرى عوده فقط)
SharedConfig.MissionRuntimeFolderName = "SecretMissionRuntime"
SharedConfig.ClientMissionCooldown    = 1

-- زر إخفاء نخلات اللاعبين الآخرين (محلي فقط، لا يُحفظ ولا يغيّر العالم)
SharedConfig.HideOthersToggle = {
	ScreenGui   = "TleGui",
	Button      = "AfaAln11",
	TextShown   = "إخفاء نخلات الآخرين",
	TextHidden  = "إظهار نخلات الآخرين",
	ColorShown  = Color3.fromRGB(60, 140, 70),  -- النخلات ظاهرة
	ColorHidden = Color3.fromRGB(170, 55, 55),  -- النخلات مخفية
	Attribute   = "PF_HideOthers",              -- خاصية محلية على اللاعب (عند العميل فقط)
}

-- عداد وقت النمو: يتبع مؤشر الماوس (كمبيوتر) أو إصبع اللاعب (جوال/تابلت)
SharedConfig.GrowthTimer = {
	MaxDistance     = 120,  -- أقصى مسافة بين الكاميرا والهدف
	TouchHoldTime   = 1.5,  -- الجوال: يبقى العداد لحظة بعد رفع الإصبع ثم يختفي
	UpdateInterval  = 1,    -- تحديث النص كل ثانية
	RaycastInterval = 0.1,  -- فحص ما تحت المؤشر 10 مرات في الثانية (خفيف)
	CursorOffset    = Vector2.new(18, -12), -- مكان النص بجانب المؤشر
	TouchOffset     = Vector2.new(0, -70),  -- فوق الإصبع حتى لا يغطيه
	PalmFormat      = "اكتمال النخلة: %s",
	DateNextFormat  = "التمر %d/%d%s — المرحلة التالية: %s",
	DateRipeFormat  = "التمر %d/%d%s — جاهز للجمع بعد: %s",
	TextColor       = Color3.fromRGB(255, 255, 255),
	StrokeColor     = Color3.fromRGB(0, 0, 0),
	BackColor       = Color3.fromRGB(25, 25, 25),
	BackTransparency = 0.3,
}

------------------------------------------------------------------
-- التحديث السادس
------------------------------------------------------------------

-- تطويرات التمر (المظهر عند العميل فقط؛ النوع والسعر يحددهما السيرفر)
SharedConfig.Mutations = {
	Attribute          = "PF_Mutation", -- "Gold" / "Rainbow" على موديل التمر والأداة
	RainbowTag         = "PF_Rainbow",  -- CollectionService: كل ما يجب تلوينه بألوان قوس قزح
	RainbowCycle       = 7,     -- ثوانٍ لدورة ألوان كاملة (بطيء وناعم)
	RainbowUpdateRate  = 20,    -- تحديثات في الثانية
	RainbowMaxDistance = 220,   -- لا تُلوَّن التمور البعيدة عن الكاميرا (توفير الأداء)
	Labels = { Gold = " (قولد)", Rainbow = " (رينبو)" },
}

-- حالة اللعبة المشتركة (مضاعف الأموال وسرعة النمو) داخل ReplicatedStorage
SharedConfig.GameStateFolder = "PalmGameState"

-- إشعار تجديد المتجر (StarterGui > ShopGui > ShopRes)
SharedConfig.ShopRestockNotice = {
	Label    = "ShopRes",
	SoundId  = "rbxassetid://115037290162561",
	TypeTime = 2,    -- كتابة النص كاملاً خلال ثانيتين
	HoldTime = 5,    -- يبقى 5 ثوانٍ
	FadeTime = 0.6,  -- ثم يختفي تدريجياً
}

-- واجهة شراء ميزة الانتقال (StarterGui > JzrGui)
SharedConfig.TeleportGui = {
	ScreenGui = "JzrGui",
	Frame     = "JzrFrame",
	Buy       = "JzrButt1", -- الدفع (السيرفر يتحقق ويخصم)
	Close     = "JzrButt2", -- إغلاق فقط
	Text      = "JzrText",
	PromptPart = "TleProPart1", -- للإغلاق التلقائي عند الابتعاد فقط
	CharDelay     = 0.035,
	ButtonDelay   = 0.12,
	ButtonTime    = 0.3,
	ButtonOffsetY = 12,
	CloseTime     = 0.3,   -- اختفاء الفريم تدريجياً
	ClientCooldown = 1,
}

------------------------------------------------------------------
-- التحديث السابع: مهمة MhmtMj8 (التصوير والملاحقة)
------------------------------------------------------------------
SharedConfig.FanMissionGui = {
	ScreenGui   = "MhmtMj8",
	Frame       = "MhmtMjFrame",
	Accept      = "MhmtMjZr1",  -- قبول المهمة
	Decline     = "MhmtMjZr2",  -- رفض المهمة
	Text        = "MhmtMjNs1",  -- نص المهمة (حرفاً حرفاً)
	RewardText  = "MhmtMjNs2",  -- نص المكافأة (داخل ScreenGui مباشرة)
	PromptPart  = "Mj8Part",    -- للإغلاق التلقائي عند الابتعاد فقط
	CharDelay     = 0.035,
	ButtonDelay   = 0.12,
	ButtonTime    = 0.3,
	ButtonOffsetY = 12,
	CloseTime     = 0.3,
	ClientCooldown = 1,
	-- نص المكافأة: السيرفر يعطي البذرة بعد (RewardTypeTime + RewardHold + RewardFade)
	RewardTypeTime = 3,
	RewardHold     = 7,
	RewardFade     = 0.6,
}

-- المشهد (MhmtMj8 والشخصيات الخمس)
SharedConfig.FanScene = {
	MainModel      = "MhmtMj8",          -- الشخصية الخائفة في Workspace
	RuntimeFolder  = "FanSceneRuntime",  -- ينشئه السيرفر في Workspace
	SceneFolder    = "Scene",            -- الحلقة الثابتة حول MhmtMj8
	OwnerAttribute = "OwnerUserId",      -- على شخصيات الملاحقة (صاحب المهمة)
	StatusAttribute = "FanMission",      -- على اللاعب: none / active / completed / claimed
	FearMaxDistance = 140,               -- أنميشن الخوف يعمل فقط إذا كانت الكاميرا قريبة
}

return SharedConfig

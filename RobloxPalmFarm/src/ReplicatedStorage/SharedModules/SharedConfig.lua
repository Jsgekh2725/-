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

return SharedConfig

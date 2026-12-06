--[[
	OwnerConfig  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > OwnerConfig

	إعدادات لوحة تحكم الأونر وصلاحياتها (السيرفر فقط، لا يصل للاعبين):
		• OwnerUsernames : اسم حساب الأونر. السيرفر يحوّله إلى UserId الحقيقي من Roblox
		  (Players:GetUserIdFromNameAsync) عند التشغيل، والتحقق في كل طلب يتم بالـ UserId فقط.
		• OwnerUserIds   : UserId ثابت (اختياري). إذا كتبته هنا يُعتمد مباشرة بدون أي بحث،
		  وهو الأفضل لأنه لا يتأثر بتغيير اسم الحساب.
		• Sections : أقسام اللوحة والأوامر. الواجهة تُبنى تلقائياً من هذا الجدول،
		  وكل أمر له دالة تنفيذ بنفس الاسم في OwnerPanelService (Handlers).

	لإضافة صلاحية جديدة مستقبلاً:
		1) أضف عنصراً في القسم المناسب هنا (id, title, params ...).
		2) أضف دالة بنفس الـ id في Handlers داخل OwnerPanelService.
	لا حاجة لتعديل الواجهة.

	أنواع الحقول (params.type):
		"players"  لاعب من القائمة أو "جميع اللاعبين" (أو UserId مكتوب يدوياً)
		"player"   لاعب واحد من القائمة (أو UserId مكتوب يدوياً)
		"palmType" نوع نخلة/بذرة       "shopItem" بذرة من المتجر
		"number"   رقم (min / max / integer)      "bool" تشغيل / إيقاف
	sensitive = true : تأكيد قبل التنفيذ (في الواجهة، والسيرفر يرفض الطلب بدون تأكيد).
]]

local OwnerConfig = {}

OwnerConfig.OwnerUsernames = { "poxacot" }
OwnerConfig.OwnerUserIds = {}

-- الحماية
OwnerConfig.RateLimit = { maxRequests = 10, window = 5 } -- أقصى 10 طلبات كل 5 ثوانٍ
OwnerConfig.DefaultActionCooldown = 0.75                 -- منع تنفيذ نفس الأمر مرتين بالخطأ
OwnerConfig.ResolveRetryDelay = 30                       -- إعادة محاولة معرفة UserId إذا فشلت

-- السجل
OwnerConfig.Log = {
	StoreName   = "PalmFarmAdminLog_v1", -- DataStore خاص بسجل العمليات
	Key         = "log",
	MaxEntries  = 300,  -- آخر 300 عملية محفوظة
	FlushInterval = 30, -- حفظ السجل كل 30 ثانية (إذا كانت هناك عمليات جديدة)
}

-- واجهة اللوحة (يُنسخ LocalScript من ServerStorage للأونر فقط)
OwnerConfig.ClientScriptName = "OwnerPanelClient" -- LocalScript داخل ServerStorage
OwnerConfig.ScreenGuiName    = "OwnerPanelGui"

OwnerConfig.Sections = {
	{
		id = "players", title = "إدارة اللاعبين",
		actions = {
			{ id = "listPlayers", title = "عرض اللاعبين في السيرفر", params = {} },
			{ id = "giveSeed", title = "إعطاء بذور", params = {
				{ name = "target", type = "players", label = "اللاعب" },
				{ name = "palmType", type = "palmType", label = "نوع البذرة" },
				{ name = "amount", type = "number", label = "الكمية", min = 1, max = 100, integer = true, default = 1 },
			} },
			{ id = "giveMoney", title = "إعطاء فلوس", params = {
				{ name = "target", type = "players", label = "اللاعب" },
				{ name = "amount", type = "number", label = "المبلغ", min = 1, max = 1e12, integer = true, default = 1000 },
			} },
			{ id = "takeMoney", title = "خصم فلوس", sensitive = true, params = {
				{ name = "target", type = "player", label = "اللاعب" },
				{ name = "amount", type = "number", label = "المبلغ", min = 1, max = 1e15, integer = true, default = 1000 },
			} },
			{ id = "multiplyMoney", title = "مضاعفة أموال لاعب / الجميع", sensitive = true, params = {
				{ name = "target", type = "players", label = "اللاعب" },
				{ name = "factor", type = "number", label = "المضاعف", min = 2, max = 10, integer = true, default = 2 },
			} },
		},
	},
	{
		id = "shop", title = "إدارة المتجر",
		actions = {
			{ id = "shopState", title = "عرض المخزون الحالي", params = {} },
			{ id = "shopRestock", title = "تجديد المخزون فوراً", params = {} },
			{ id = "shopReset", title = "إعادة تعيين المخزون (تصفير)", sensitive = true, params = {} },
			{ id = "shopFillAll", title = "جعل كل البذور متوفرة", params = {} },
			{ id = "shopSetStock", title = "تحديد مخزون بذرة", params = {
				{ name = "item", type = "shopItem", label = "البذرة" },
				{ name = "amount", type = "number", label = "الكمية", min = 0, max = 9999, integer = true, default = 5 },
			} },
			{ id = "shopAddStock", title = "إضافة كمية للمخزون", params = {
				{ name = "item", type = "shopItem", label = "البذرة" },
				{ name = "amount", type = "number", label = "الكمية", min = 1, max = 9999, integer = true, default = 5 },
			} },
			{ id = "shopSetChance", title = "احتمال ظهور بذرة (%)", params = {
				{ name = "item", type = "shopItem", label = "البذرة" },
				{ name = "chance", type = "number", label = "الاحتمال %", min = 0, max = 100, default = 50 },
			} },
			{ id = "shopSetNextRestock", title = "وقت التجديد القادم", params = {
				{ name = "seconds", type = "number", label = "بعد (ثانية)", min = 1, max = 86400, integer = true, default = 60 },
			} },
		},
	},
	{
		id = "boost", title = "مضاعفة الأموال",
		actions = {
			{ id = "boostStatus", title = "حالة المضاعف", params = {} },
			{ id = "boostStart", title = "تشغيل مضاعف ×2 للأموال", params = {
				{ name = "minutes", type = "number", label = "المدة (دقيقة)", min = 1, max = 1440, integer = true, default = 30 },
			} },
			{ id = "boostStop", title = "إيقاف المضاعف", params = {} },
		},
	},
	{
		id = "palms", title = "النخيل والبذور",
		actions = {
			{ id = "giveOudSeeds", title = "إعطاء بذور العود", params = {
				{ name = "target", type = "players", label = "اللاعب" },
				{ name = "amount", type = "number", label = "الكمية", min = 1, max = 100, integer = true, default = 1 },
			} },
			{ id = "listPalms", title = "عرض نخلات لاعب", params = {
				{ name = "target", type = "player", label = "اللاعب" },
			} },
			{ id = "removePalm", title = "حذف نخلة لاعب", sensitive = true, params = {
				{ name = "target", type = "player", label = "اللاعب" },
				{ name = "plantId", type = "number", label = "رقم النخلة", min = 1, max = 1e9, integer = true, default = 1 },
			} },
			{ id = "setGrowthSpeed", title = "سرعة نمو النخيل والتمر", params = {
				{ name = "speed", type = "number", label = "السرعة (1 = طبيعي)", min = 0.25, max = 20, default = 1 },
			} },
			{ id = "mutationStatus", title = "حالة تطويرات التمر", params = {} },
			{ id = "setMutationChances", title = "احتمالات قولد ورينبو (%)", params = {
				{ name = "gold", type = "number", label = "قولد %", min = 0, max = 100, default = 1 },
				{ name = "rainbow", type = "number", label = "رينبو %", min = 0, max = 100, default = 0.5 },
			} },
			{ id = "setMutationsEnabled", title = "تشغيل / إيقاف التطويرات", params = {
				{ name = "enabled", type = "bool", label = "مفعّلة", default = true },
			} },
		},
	},
	{
		id = "missions", title = "إدارة المهام",
		actions = {
			{ id = "missionStatus", title = "حالة المهمة السرية", params = {
				{ name = "target", type = "player", label = "اللاعب" },
			} },
			{ id = "missionReset", title = "إعادة تعيين المهمة", sensitive = true, params = {
				{ name = "target", type = "player", label = "اللاعب" },
			} },
			{ id = "missionComplete", title = "إكمال المهمة", sensitive = true, params = {
				{ name = "target", type = "player", label = "اللاعب" },
				{ name = "giveReward", type = "bool", label = "إعطاء المكافأة", default = true },
			} },
			{ id = "missionGiveReward", title = "إعطاء مكافأة المهمة", params = {
				{ name = "target", type = "player", label = "اللاعب" },
				{ name = "amount", type = "number", label = "عدد البذور", min = 1, max = 100, integer = true, default = 1 },
			} },
			{ id = "fanMissionStatus", title = "حالة مهمة MhmtMj8", params = {
				{ name = "target", type = "player", label = "اللاعب" },
			} },
			{ id = "fanMissionReset", title = "إعادة تعيين مهمة MhmtMj8", sensitive = true, params = {
				{ name = "target", type = "player", label = "اللاعب" },
			} },
			{ id = "fanMissionComplete", title = "إكمال مهمة MhmtMj8 (يستلم البذرة من الزر)", sensitive = true, params = {
				{ name = "target", type = "player", label = "اللاعب" },
			} },
		},
	},
	{
		id = "general", title = "الإدارة العامة",
		actions = {
			{ id = "viewLogs", title = "سجل العمليات الإدارية", params = {
				{ name = "count", type = "number", label = "عدد العمليات", min = 5, max = 100, integer = true, default = 25 },
			} },
		},
	},
}

return OwnerConfig

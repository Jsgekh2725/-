--[[
	ShopConfig  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > ShopConfig

	كل إعدادات المتجر في مكان واحد (السيرفر فقط، لا يقرأها العميل):
		• Items: كل زر في المتجر مرتبط بنوع نخلة من PalmTypes.
			button     اسم الزر داخل NojlFrame
			stockLabel اسم النص الذي يعرض المخزون
			palmType   معرّف النوع في PalmTypes (منه تُعرف البذرة)
			price      السعر بالفلوس
			chance     احتمال توفر هذا النوع عند كل تحديث (1 = 100%)
			minStock / maxStock  الكمية العشوائية عند التوفر (أكبر من صفر)

	لإضافة بذرة جديدة للمتجر: أضف سطراً في Items بنفس الشكل (وزراً ونصاً بنفس الأسماء في الواجهة).
]]

local ShopConfig = {}

-- مكان فتح المتجر في Workspace
ShopConfig.PromptPartName = "BayPat"
ShopConfig.PromptName     = "ShopGuiPr"

-- أقصى مسافة بين اللاعب و BayPat لتنفيذ الشراء
ShopConfig.MaxDistance = 30

-- منع تكرار الشراء بسبب الضغط السريع
ShopConfig.PurchaseCooldown = 0.35

-- إعادة تحديث المخزون كل 5 دقائق (موحّد لكل لاعبي السيرفر)
ShopConfig.RestockInterval = 300

ShopConfig.Items = {
	{ button = "BayTle1", stockLabel = "Stock1", palmType = "Asil",     price = 100,   chance = 1.00, minStock = 5, maxStock = 10 },
	{ button = "BayTle2", stockLabel = "Stock2", palmType = "Nafud",    price = 300,   chance = 0.67, minStock = 3, maxStock = 6 },
	{ button = "BayTle3", stockLabel = "Stock3", palmType = "Shamikha", price = 1500,  chance = 0.33, minStock = 2, maxStock = 4 },
	{ button = "BayTle4", stockLabel = "Stock4", palmType = "Wadiah",   price = 5000,  chance = 0.18, minStock = 1, maxStock = 3 },
	{ button = "BayTle5", stockLabel = "Stock5", palmType = "Tibr",     price = 25000, chance = 0.10, minStock = 1, maxStock = 2 },
}

return ShopConfig

--[[
	PromptTeleportConfig  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > PromptTeleportConfig

	أزرار الانتقال عبر ProximityPrompt (السيرفر فقط). كل عنصر في List:
		id          معرّف ثابت يُحفظ في DataStore (لا تغيّره بعد النشر)
		partName    البارت في Workspace الذي يحتوي الزر
		promptName  اسم ProximityPrompt داخل البارت
		targetName  البارت الذي يُنقل اللاعب فوقه
		cost        سعر فتح الميزة مرة واحدة (0 = مجاني بدون واجهة)
		gui         "TeleportBuy" = تفتح واجهة الدفع JzrGui قبل الشراء (للأزرار المدفوعة)

	لإضافة زر انتقال جديد: أضف جدولاً في List فقط.
]]

local PromptTeleportConfig = {}

PromptTeleportConfig.List = {
	{
		id         = "tp1",
		partName   = "TleProPart1",
		promptName = "TlePro1",
		targetName = "JzrPartTle1",
		cost       = 15000,
		gui        = "TeleportBuy",
	},
	{
		id         = "tp2",
		partName   = "TleProPart2",
		promptName = "TlePro2",
		targetName = "JzrPartTle2",
		cost       = 0,
		gui        = nil,
	},
}

PromptTeleportConfig.Cooldown       = 2    -- ثوانٍ بين كل انتقال (منع الضغط المتكرر)
PromptTeleportConfig.BuyCooldown    = 1    -- تهدئة طلب الشراء
PromptTeleportConfig.MaxDistance    = 25   -- أقصى مسافة بين اللاعب وبارت الزر لقبول الطلب
PromptTeleportConfig.ExtraHeight    = 0.5  -- ارتفاع بسيط فوق سطح بارت الوصول
PromptTeleportConfig.SaveSection    = "promptTeleports" -- اسم قسم الحفظ (لا تغيّره بعد النشر)

return PromptTeleportConfig

--[[
	SharedConfig  (ModuleScript)
	المكان: ReplicatedStorage > SharedModules > SharedConfig

	إعدادات يحتاجها العميل والسيرفر معاً.
	ملاحظة مهمة: القيم الحساسة (الأوقات، المسافات، الحدود) موجودة في
	ServerScriptService > Modules > Config ويتم التحقق منها في السيرفر.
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

-- اسم أداة الزراعة (نفس الاسم الموجود في ServerStorage)
SharedConfig.SaplingToolName = "النخلة الاصيلة"

-- تهدئة من جهة العميل فقط لتقليل الطلبات (الحماية الحقيقية في السيرفر)
SharedConfig.ClientTeleportCooldown = 0.5 -- كولداون أزرار MzrTle و BayTle و SellTle
SharedConfig.ClientPlantCooldown    = 1.5

return SharedConfig

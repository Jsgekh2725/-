--[[
	PalmFarmBootstrap  (Script - عادي وليس ModuleScript)
	المكان: ServerScriptService > PalmFarmBootstrap

	نقطة تشغيل واحدة لكل أنظمة السيرفر.
	كل نظام موجود في ModuleScript مستقل داخل ServerScriptService > Modules،
	وهذا السكربت يتولى الترتيب الصحيح للتهيئة فقط:

		1) Remotes   : إنشاء مجلد RemoteEvents والأحداث داخل ReplicatedStorage
		2) Runtime   : إنشاء مجلد الأشياء المؤقتة في Workspace
		3) FarmService : توزيع المزارع
		4) TeleportService : أزرار الانتقال
		5) DateService / PalmGrowthService : النمو
		6) PlantingService : الزراعة
		7) HarvestService : جمع التمر (طيران التمر نحو اللاعب)
		7.5) ShovelService : حذف النخيل بالمجرفة
		8) InventoryService : حفظ واسترجاع الأدوات والبذور
		8.1) MoneyService : الفلوس
		8.2) ShopService : متجر البذور والمخزون الموحّد
		8.3) SellService : بيع التمر
		8.4) SecretMissionService : المهمة السرية (العود الضايع ← بذرة نخلة العود)
		8.5) PromptTeleportService : أزرار الانتقال TlePro1 (مدفوع) و TlePro2 (مجاني)
		8.55) FanMissionService : مهمة MhmtMj8 (المشهد، الملاحقة، بذرة نخلة النفود)
		8.6) OwnerPanelService : لوحة تحكم الأونر (UserId فقط)
	0) LiveSettings (أول نظام): سرعة النمو ومضاعف الأموال المشترك
		9) DataService : الحفظ في DataStore واسترجاع تقدّم اللاعب

	أنواع النخيل في PalmTypes، وإعدادات المتجر في ShopConfig، وإعدادات المهمة السرية
	في MissionConfig، وتطويرات التمر في DateMutations، والانتقال في PromptTeleportConfig،
	وصلاحيات الأونر في OwnerConfig، ومهمة MhmtMj8 في FanMissionConfig (ModuleScripts بدون init).

	لإضافة نظام جديد مستقبلاً: أنشئ ModuleScript داخل Modules يحتوي دالة init()
	ثم أضف سطراً واحداً في القائمة أدناه. لا حاجة لتعديل أي نظام آخر.
]]

local ServerScriptService = game:GetService("ServerScriptService")
local Modules = ServerScriptService:WaitForChild("Modules")

-- بذرة عشوائية مختلفة لكل سيرفر
math.randomseed(os.clock() * 1e6 % 2 ^ 31)

local Remotes = require(Modules:WaitForChild("Remotes"))
local Runtime = require(Modules:WaitForChild("Runtime"))

-- يجب أن تُنشأ الـ RemoteEvents ومجلدات التشغيل قبل أي نظام آخر
Remotes.init()
Runtime.init()

local systems = {
	{ name = "LiveSettings",      module = require(Modules:WaitForChild("LiveSettings")) },
	{ name = "FarmService",       module = require(Modules:WaitForChild("FarmService")) },
	{ name = "TeleportService",   module = require(Modules:WaitForChild("TeleportService")) },
	{ name = "DateService",       module = require(Modules:WaitForChild("DateService")) },
	{ name = "PalmGrowthService", module = require(Modules:WaitForChild("PalmGrowthService")) },
	{ name = "PlantingService",   module = require(Modules:WaitForChild("PlantingService")) },
	{ name = "HarvestService",    module = require(Modules:WaitForChild("HarvestService")) },
	{ name = "ShovelService",     module = require(Modules:WaitForChild("ShovelService")) },
	{ name = "InventoryService",  module = require(Modules:WaitForChild("InventoryService")) },
	{ name = "MoneyService",      module = require(Modules:WaitForChild("MoneyService")) },
	{ name = "ShopService",       module = require(Modules:WaitForChild("ShopService")) },
	{ name = "SellService",       module = require(Modules:WaitForChild("SellService")) },
	-- قبل DataService حتى يُسجَّل قسم حفظ المهمة قبل تحميل أي لاعب
	{ name = "SecretMissionService", module = require(Modules:WaitForChild("SecretMissionService")) },
	{ name = "PromptTeleportService", module = require(Modules:WaitForChild("PromptTeleportService")) },
	-- قبل DataService حتى يُسجَّل قسم حفظ مهمة MhmtMj8 قبل تحميل أي لاعب
	{ name = "FanMissionService", module = require(Modules:WaitForChild("FanMissionService")) },
	{ name = "OwnerPanelService", module = require(Modules:WaitForChild("OwnerPanelService")) },
	-- DataService آخر نظام: يحمّل البيانات ثم يسترجع النخلات والأدوات
	{ name = "DataService",       module = require(Modules:WaitForChild("DataService")) },
}

for _, system in ipairs(systems) do
	if type(system.module.init) == "function" then
		local ok, err = pcall(system.module.init)
		if ok then
			print(("[PalmFarm] تم تشغيل %s"):format(system.name))
		else
			warn(("[PalmFarm] فشل تشغيل %s: %s"):format(system.name, tostring(err)))
		end
	end
end

print("[PalmFarm] النظام جاهز")

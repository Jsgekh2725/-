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
		7) HarvestService : جمع التمر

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
	{ name = "FarmService",       module = require(Modules:WaitForChild("FarmService")) },
	{ name = "TeleportService",   module = require(Modules:WaitForChild("TeleportService")) },
	{ name = "DateService",       module = require(Modules:WaitForChild("DateService")) },
	{ name = "PalmGrowthService", module = require(Modules:WaitForChild("PalmGrowthService")) },
	{ name = "PlantingService",   module = require(Modules:WaitForChild("PlantingService")) },
	{ name = "HarvestService",    module = require(Modules:WaitForChild("HarvestService")) },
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

-- تنظيف نخلات ومزرعة اللاعب عند تحرير مزرعته
local PlantRegistry = require(Modules:WaitForChild("PlantRegistry"))
local FarmService = require(Modules:WaitForChild("FarmService"))
FarmService.onFarmReleased(function(player)
	PlantRegistry.clearPlayer(player.UserId)
	Runtime.clearPlayer(player)
end)

print("[PalmFarm] النظام جاهز")

--[[
	MissionConfig  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > MissionConfig

	إعدادات المهمة السرية في مكان واحد (السيرفر فقط).
	لا يعتمد على أي ModuleScript آخر (يستخدمه Config لحفظ أداة العود).
]]

local MissionConfig = {}

-- مكان المهمة في Workspace
MissionConfig.PromptPartName = "MhmtPart"   -- البارت الذي يحتوي زر المهمة
MissionConfig.PromptName     = "MhmtZr11"   -- ProximityPrompt بدء/إنهاء المهمة
MissionConfig.SpawnPartName  = "MhmtAly"    -- يظهر العود فوق سطح هذا البارت

-- السعر والمكافأة
MissionConfig.Cost           = 150000        -- فلوس
MissionConfig.RewardPalmType = "Oud"         -- نوع البذرة في PalmTypes (بذرة "نخلة العود")
MissionConfig.RewardAmount   = 1

-- أداة العود (Tool داخل ServerStorage)
MissionConfig.OudToolName = "العود الضايع"
MissionConfig.OudSaveKey  = "lostOud"        -- مفتاح الحفظ داخل inventory (لا تغيّره بعد النشر)

-- العود في العالم
MissionConfig.PickupHeightOffset = 0.05      -- رفع بسيط جداً فوق سطح MhmtAly
MissionConfig.PickupSpread       = 2.5       -- تباعد نسخ اللاعبين المختلفين حتى لا تتداخل
MissionConfig.PickupDistance     = 10        -- مسافة زر "التقاط"
MissionConfig.RuntimeFolderName  = "SecretMissionRuntime"

-- الحماية
MissionConfig.MaxDistance = 25               -- أقصى مسافة من MhmtPart لبدء/إنهاء المهمة
MissionConfig.Cooldown    = 1                -- تهدئة طلبات المهمة

return MissionConfig

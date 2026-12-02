--[[
	PlantRegistry  (ModuleScript)
	المكان: ServerScriptService > Modules > PlantRegistry

	الذاكرة المركزية لكل النخلات الموجودة في السيرفر.
	كل نخلة = جدول (plant) يحتوي:
		id          رقم فريد
		userId      مالك المزرعة
		farmIndex   رقم المزرعة
		position    مكان الزراعة
		palmType    معرّف نوع النخلة (من PalmTypes)
		typeDef     جدول نوع النخلة (الموديلات، الأوقات، أداة التمر...)
		state       "soil" | "growing" | "complete"
		model       موديل النخلة (قد يكون nil قبل بدء النمو)
		alive       false بعد الحذف (لإيقاف أي عملية مؤجلة)
		dates       [slotName] = dateObject
		dateCount   عدد حبات التمر الموجودة حالياً (نامية أو ناضجة)

	أي نظام مستقبلي (سقاية، تسميد، أمراض…) يضيف حقوله الخاصة على نفس الجدول.
]]

local PalmTypes = require(script.Parent.PalmTypes)

local PlantRegistry = {}

local plantsByUser = {}  -- [userId] = { [plantId] = plant }
local plantsById = {}    -- [plantId] = plant
local nextId = 0

-- palmType: معرّف النوع (أي قيمة غير معروفة تعود للنوع الافتراضي)
function PlantRegistry.create(player, farmIndex, position, palmType)
	nextId += 1
	local typeDef = PalmTypes.resolve(palmType)
	local plant = {
		id        = nextId,
		userId    = player.UserId,
		farmIndex = farmIndex,
		position  = position,
		palmType  = typeDef.id,
		typeDef   = typeDef,
		state     = "soil",
		model     = nil,
		alive     = true,
		dates     = {},
		dateCount = 0,
	}

	plantsByUser[player.UserId] = plantsByUser[player.UserId] or {}
	plantsByUser[player.UserId][plant.id] = plant
	plantsById[plant.id] = plant
	return plant
end

function PlantRegistry.get(plantId)
	return plantsById[plantId]
end

function PlantRegistry.getPlayerPlants(userId)
	return plantsByUser[userId] or {}
end

function PlantRegistry.countPlayerPlants(userId)
	local count = 0
	for _ in pairs(plantsByUser[userId] or {}) do
		count += 1
	end
	return count
end

-- هل يوجد نخلة قريبة جداً من هذه النقطة في نفس المزرعة؟
function PlantRegistry.isTooClose(userId, position, minSpacing)
	for _, plant in pairs(plantsByUser[userId] or {}) do
		if plant.alive and (plant.position - position).Magnitude < minSpacing then
			return true
		end
	end
	return false
end

-- البحث عن النخلة التي يملكها هذا الموديل (يستخدم في التفاعل)
function PlantRegistry.findByModel(model)
	for _, plant in pairs(plantsById) do
		if plant.alive and plant.model == model then
			return plant
		end
	end
	return nil
end

-- حذف نخلة بالكامل (تُستخدم في المجرفة): الموديل، التربة، التمر، ومجلدها
function PlantRegistry.remove(plant)
	if not plant then return end
	plant.alive = false
	plant.spawnDueAt = nil
	plant.growth = nil
	if plant.model then
		plant.model:Destroy()
		plant.model = nil
	end
	if plant.soil then
		plant.soil:Destroy()
		plant.soil = nil
	end
	for _, date in pairs(plant.dates) do
		if date.model then
			date.model:Destroy()
			date.model = nil
		end
		date.collected = true
	end
	plant.dates = {}
	plant.dateCount = 0
	plant.dateAttachParts = nil

	-- مجلد النخلة يحتوي كل ما يخصها (التمر، التربة...)
	if plant.container then
		plant.container:Destroy()
		plant.container = nil
	end

	plantsById[plant.id] = nil
	local userPlants = plantsByUser[plant.userId]
	if userPlants then
		userPlants[plant.id] = nil
	end
end

function PlantRegistry.clearPlayer(userId)
	local userPlants = plantsByUser[userId]
	if not userPlants then return end
	for _, plant in pairs(userPlants) do
		plant.alive = false
		plantsById[plant.id] = nil
		-- الموديلات نفسها تُحذف مع مجلد اللاعب في Runtime.clearPlayer
	end
	plantsByUser[userId] = nil
end

return PlantRegistry

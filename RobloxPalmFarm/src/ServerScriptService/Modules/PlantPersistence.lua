--[[
	PlantPersistence  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > PlantPersistence

	تحويل النخلات والتمر إلى بيانات قابلة للحفظ، وإعادة إنشائها من البيانات.
	لا تُحفظ الموديلات نفسها، بل:
		x, z            الموقع النسبي داخل GatPart (لأن المزرعة قد تختلف في سيرفر آخر)
		state           "soil" | "growing" | "complete"
		soilRemaining   الوقت المتبقي لبدء النمو (لحالة soil)
		growth          { total, revealed, nextRemaining } (لحالة growing)
		dates           { { slot, stage, ripe, remaining } } (لحالة complete)
		spawnRemaining  الوقت المتبقي لظهور حبة جديدة (لحالة complete)

	الوقت لا يمر واللاعب خارج اللعبة: يُحفظ المتبقي ويُستكمل بعد العودة.
]]

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Runtime = require(script.Parent.Runtime)
local FarmService = require(script.Parent.FarmService)
local PlantRegistry = require(script.Parent.PlantRegistry)
local PalmGrowthService = require(script.Parent.PalmGrowthService)
local DateService = require(script.Parent.DateService)

local PlantPersistence = {}

local VALID_STATES = { soil = true, growing = true, complete = true }

local function safeNumber(value, default)
	local number = tonumber(value)
	if not number or number ~= number or number == math.huge or number == -math.huge then
		return default
	end
	return number
end

------------------------------------------------------------------
-- الحفظ: كل نخلات اللاعب كبيانات
------------------------------------------------------------------
function PlantPersistence.serializePlayer(userId)
	local list = {}
	local plants = {}
	for _, plant in pairs(PlantRegistry.getPlayerPlants(userId)) do
		if plant.alive and plant.localPosition then
			table.insert(plants, plant)
		end
	end
	table.sort(plants, function(a, b) return a.id < b.id end)

	for _, plant in ipairs(plants) do
		local entry = {
			x     = plant.localPosition.X,
			z     = plant.localPosition.Z,
			state = plant.state,
		}

		if plant.state == "soil" or plant.state == "growing" then
			local growth = PalmGrowthService.serialize(plant)
			if plant.state == "soil" then
				entry.soilRemaining = growth and growth.soilRemaining or 0
			elseif growth then
				entry.growth = growth
			end
		elseif plant.state == "complete" then
			local dates, spawnRemaining = DateService.serialize(plant)
			entry.dates = dates
			entry.spawnRemaining = spawnRemaining
		end

		table.insert(list, entry)
	end

	return list
end

------------------------------------------------------------------
-- الاسترجاع: إعادة إنشاء النخلات في مزرعة اللاعب الحالية
------------------------------------------------------------------
function PlantPersistence.restorePlayer(player, farmIndex, savedPlants)
	local basePart = FarmService.getBasePart(farmIndex)
	if not basePart then
		warn("[PlantPersistence] لم يتم العثور على أرضية المزرعة " .. tostring(farmIndex))
		return false
	end

	-- منع التكرار: أي نخلات سابقة لهذا اللاعب في هذا السيرفر تُحذف قبل الاسترجاع
	PlantRegistry.clearPlayer(player.UserId)
	Runtime.clearPlayer(player)

	if type(savedPlants) ~= "table" then
		return true
	end

	local half = basePart.Size * 0.5
	local restored = 0

	for _, saved in ipairs(savedPlants) do
		if restored >= Config.Planting.MaxPalmsPerFarm then
			break
		end

		if type(saved) == "table" and VALID_STATES[saved.state] then
			-- الموقع داخل حدود المزرعة الحالية
			local localX = math.clamp(safeNumber(saved.x, 0), -half.X, half.X)
			local localZ = math.clamp(safeNumber(saved.z, 0), -half.Z, half.Z)
			local approx = basePart.CFrame:PointToWorldSpace(Vector3.new(localX, half.Y, localZ))
			local surfacePoint = Util.getTopSurfacePoint(basePart, approx)

			-- منع تكرار نخلة في نفس المكان
			if not PlantRegistry.isTooClose(player.UserId, surfacePoint, 0.5) then
				local plant = PlantRegistry.create(player, farmIndex, surfacePoint)
				plant.localPosition = basePart.CFrame:PointToObjectSpace(surfacePoint)
				plant.container = Runtime.createPlantContainer(player, plant.id)

				if saved.state == "soil" then
					local maxDelay = Config.Soil.HoldTime + Config.Soil.FadeTime + Config.Soil.GrowthDelayAfterFade
					local remaining = math.clamp(safeNumber(saved.soilRemaining, 0), 0, maxDelay)
					PalmGrowthService.scheduleStart(plant, remaining)

				elseif saved.state == "growing" then
					local growth = type(saved.growth) == "table" and saved.growth or {}
					local total = math.clamp(
						safeNumber(growth.total, Config.Growth.MinTotalTime),
						1,
						math.max(Config.Growth.MaxTotalTime, Config.Growth.MinTotalTime)
					)
					PalmGrowthService.start(plant, {
						total         = total,
						revealed      = math.max(0, math.floor(safeNumber(growth.revealed, 0))),
						nextRemaining = math.max(0, safeNumber(growth.nextRemaining, 0)),
					})

				elseif saved.state == "complete" then
					if PalmGrowthService.restoreComplete(plant) then
						DateService.restore(plant, saved.dates, saved.spawnRemaining)
					end
				end

				restored += 1
			end
		end
	end

	return true
end

return PlantPersistence

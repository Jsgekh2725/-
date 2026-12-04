--[[
	PlantPersistence  (ModuleScript)
	المكان: ServerScriptService > Modules > PlantPersistence

	تحويل النخلات والتمر إلى بيانات قابلة للحفظ، وإعادة إنشائها من البيانات.
	لا تُحفظ الموديلات نفسها، بل (الصيغة 2):
		fmt             = 2 (رقم صيغة النخلة)
		x, z            الموقع النسبي داخل GatPart (لأن المزرعة قد تختلف في سيرفر آخر)
		type            معرّف نوع النخلة (PalmTypes)
		state           "soil" | "growing" | "complete"
		growthStartAt   وقت Unix لبدء النمو (لحالة soil)
		growth          { startAt, total } بتوقيت Unix (لحالة growing)
		dates           { { slot, stage, ripe, dueAt, m } } (لحالة complete، m = تطوير الحبة)
		spawnDueAt      وقت Unix لظهور حبة جديدة (لحالة complete)

	استمرار النمو أثناء الغياب:
		كل الأوقات مطلقة (Unix)، فعند العودة يُحسب ما مر فعلاً:
			soil     → إذا حان وقت النمو يبدأ من وقته الحقيقي (وقد يكتمل مباشرة)
			growing  → إذا انتهت المدة تظهر مكتملة، وإلا يُستكمل من النقطة الصحيحة
			complete → DateService يحاكي مراحل التمر والحبات الجديدة التي ظهرت

	التوافق مع البيانات القديمة (الصيغة 1: أوقات متبقية بدون نوع):
		تُحوّل تلقائياً، ويُعتبر نوعها "النخلة الأصيلة".
]]

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Runtime = require(script.Parent.Runtime)
local PalmTypes = require(script.Parent.PalmTypes)
local FarmService = require(script.Parent.FarmService)
local PlantRegistry = require(script.Parent.PlantRegistry)
local PalmGrowthService = require(script.Parent.PalmGrowthService)
local DateService = require(script.Parent.DateService)

local PlantPersistence = {}

local FORMAT = 2
local VALID_STATES = { soil = true, growing = true, complete = true }

local function safeNumber(value, default)
	local number = tonumber(value)
	if not number or number ~= number or number == math.huge or number == -math.huge then
		return default
	end
	return number
end

local function soilDelay()
	return Config.Soil.HoldTime + Config.Soil.FadeTime + Config.Soil.GrowthDelayAfterFade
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
		if plant.rawSaved then
			-- نخلة تعذّر استرجاعها: تُحفظ بياناتها الأصلية كما هي حتى لا تضيع
			table.insert(list, plant.rawSaved)
		else
			local entry = {
				fmt   = FORMAT,
				x     = plant.localPosition.X,
				z     = plant.localPosition.Z,
				type  = plant.palmType,
				state = plant.state,
			}

			if plant.state == "soil" or plant.state == "growing" then
				local growth = PalmGrowthService.serialize(plant)
				if plant.state == "soil" then
					entry.growthStartAt = growth and growth.growthStartAt or Util.now()
				elseif growth then
					entry.growth = growth
				end
			elseif plant.state == "complete" then
				local dates, spawnDueAt = DateService.serialize(plant)
				entry.dates = dates
				entry.spawnDueAt = spawnDueAt
			end

			table.insert(list, entry)
		end
	end

	return list
end

------------------------------------------------------------------
-- تحويل نخلة محفوظة (قديمة أو جديدة) إلى الصيغة 2 بأوقات Unix
------------------------------------------------------------------
local function normalize(saved, def, now)
	local entry = {
		state = saved.state,
		growthStartAt = nil,
		growth = nil,
		dates = {},
		spawnDueAt = nil,
	}

	local isNew = saved.fmt == FORMAT

	if saved.state == "soil" then
		if isNew then
			entry.growthStartAt = safeNumber(saved.growthStartAt, now)
		else
			entry.growthStartAt = now + math.clamp(safeNumber(saved.soilRemaining, 0), 0, soilDelay())
		end
		-- لا يمكن أن يكون أبعد من مدة التربة (حماية من بيانات خاطئة)
		entry.growthStartAt = math.min(entry.growthStartAt, now + soilDelay())

	elseif saved.state == "growing" then
		local growth = type(saved.growth) == "table" and saved.growth or {}
		local total = math.clamp(safeNumber(growth.total, def.growthTime.min), 1, def.growthTime.max * 4) -- ×4 يسمح بإبطاء النمو من لوحة الأونر
		local startAt
		if isNew then
			startAt = safeNumber(growth.startAt, now)
		else
			-- القديمة: { total, revealed, nextRemaining } → وقت البدء التقريبي
			local count = math.max(1, PalmGrowthService.getPartCount(def))
			local interval = total / count
			local revealed = math.clamp(math.floor(safeNumber(growth.revealed, 0)), 0, count)
			local nextRemaining = math.clamp(safeNumber(growth.nextRemaining, interval), 0, interval)
			startAt = now - (revealed * interval + (interval - nextRemaining))
		end
		entry.growth = { startAt = math.min(startAt, now), total = total }

	elseif saved.state == "complete" then
		if type(saved.dates) == "table" then
			for _, savedDate in ipairs(saved.dates) do
				if type(savedDate) == "table" then
					local dueAt
					if isNew then
						dueAt = safeNumber(savedDate.dueAt, nil)
					elseif savedDate.remaining ~= nil then
						dueAt = now + math.max(0, safeNumber(savedDate.remaining, 0))
					end
					table.insert(entry.dates, {
						slot  = savedDate.slot,
						stage = savedDate.stage,
						ripe  = savedDate.ripe,
						dueAt = dueAt,
						m     = savedDate.m, -- تطوير الحبة (قولد / رينبو)
					})
				end
			end
		end
		if isNew then
			entry.spawnDueAt = safeNumber(saved.spawnDueAt, nil)
		elseif saved.spawnRemaining ~= nil then
			entry.spawnDueAt = now + math.max(0, safeNumber(saved.spawnRemaining, 0))
		end
	end

	return entry
end

------------------------------------------------------------------
-- إنشاء نخلة واحدة بالحالة الصحيحة حسب الوقت الحقيقي
------------------------------------------------------------------
local function restorePlant(plant, entry, now)
	local def = plant.typeDef

	if entry.state == "soil" then
		if entry.growthStartAt > now then
			-- ما زالت في مرحلة التربة (بدون إعادة تأثير الدائرة الترابية)
			PalmGrowthService.scheduleStartAt(plant, entry.growthStartAt)
			return
		end
		-- حان وقت النمو أثناء الغياب: النمو بدأ في وقته الحقيقي
		entry.state = "growing"
		entry.growth = { startAt = entry.growthStartAt, total = PalmGrowthService.randomTotalTime(def) }
	end

	if entry.state == "growing" then
		local growth = entry.growth
		local completedAt = growth.startAt + growth.total
		if completedAt > now then
			PalmGrowthService.start(plant, growth.startAt, growth.total)
			return
		end
		-- اكتملت أثناء الغياب: تظهر مكتملة، ودورة التمر تبدأ من وقت الاكتمال الحقيقي
		if PalmGrowthService.restoreComplete(plant) then
			DateService.restore(plant, {}, completedAt + (def.firstDateDelay or 7))
		end
		return
	end

	if entry.state == "complete" then
		if PalmGrowthService.restoreComplete(plant) then
			DateService.restore(plant, entry.dates, entry.spawnDueAt)
		end
	end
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
	local now = Util.now()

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
				local def = PalmTypes.resolve(saved.type)
				local plant = PlantRegistry.create(player, farmIndex, surfacePoint, def.id)
				plant.localPosition = basePart.CFrame:PointToObjectSpace(surfacePoint)
				plant.container = Runtime.createPlantContainer(player, plant.id)

				local ok, err = pcall(function()
					restorePlant(plant, normalize(saved, def, now), now)
				end)
				if not ok then
					warn("[PlantPersistence] فشل استرجاع نخلة: " .. tostring(err))
					plant.rawSaved = saved
				end

				restored += 1
			end
		end
	end

	return true
end

return PlantPersistence

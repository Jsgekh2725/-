--[[
	DateService  (ModuleScript)
	المكان: ServerScriptService > Modules > DateService

	نظام ظهور التمر ونموه بثلاث مراحل، لكل نوع نخلة مراحله وأوقاته الخاصة
	(من PalmTypes):
		• بعد اكتمال النخلة ينتظر firstDateDelay ثم تبدأ أول حبة.
		• المكان يُختار عشوائياً من أماكن ظهور التمر الخاصة بنوع النخلة
		  (dateAttachParts أو القائمة الافتراضية)، ومن الأماكن الفارغة فقط.
		• المراحل: المرحلة 1 ← (dateStageTime) ← المرحلة 2 ← (dateStageTime) ← المرحلة 3.
		• التغيير فوري بدون أي تدريج، وكل المراحل بنفس نقطة الظهور.
		• التمر معلّق أسفل بارت الظهور: أعلى نقطة في موديل التمر تلامس السطح
		  السفلي للبارت تماماً (حساب دقيق في كل مرحلة، بلا اختراق ولا فراغ).
		• بعد نضج الحبة ينتظر newDateTime ثم تبدأ حبة جديدة.
		• الحد الأقصى maxDates حبات في نفس الوقت لكل نخلة (5).

	الأوقات بتوقيت Unix الحقيقي (Util.now):
		• كل حبة تحفظ وقت انتقالها للمرحلة التالية (stageDueAt).
		• كل نخلة تحفظ وقت ظهور الحبة الجديدة (spawnDueAt) - مؤقت واحد فقط لكل نخلة.
		• عند عودة اللاعب يُحاكى كل ما حدث أثناء غيابه بنفس القواعد (simulate)،
		  فيرى المراحل التي وصلت لها الحبات والحبات الجديدة التي ظهرت.

	التفاعل: ينشئ ProximityPrompt على الحبة الناضجة فقط، وتنفيذ الجمع
	يتم في HarvestService عبر DateService.OnPromptTriggered.

	التحديث السادس:
		• تطويرات التمر (DateMutations): يُحدَّد التطوير عشوائياً في السيرفر مرة واحدة
		  عند إنشاء الحبة (مباشرة أو أثناء محاكاة الغياب)، ويُحفظ مع الحبة (الحقل m)
		  ويظهر على كل مراحلها، ولا يتغير حتى الجمع.
		• سرعة النمو من لوحة الأونر (LiveSettings) تُطبَّق على المؤقتات الجديدة.
		• إذا لم توجد أماكن التمر بالأسماء المحددة داخل موديل النخلة (مثل Palm6)
		  تُختار تلقائياً البارتات المرقمة في أعلى النخلة.
]]

local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local PalmTypes = require(script.Parent.PalmTypes)
local DateMutations = require(script.Parent.DateMutations)
local LiveSettings = require(script.Parent.LiveSettings)

local DateService = {}

-- يضبطها HarvestService عند التهيئة (حقن تبعية لتجنّب التبعية الدائرية)
DateService.OnPromptTriggered = nil

-- حد أمان لعدد الأحداث التي تُحاكى عند العودة (يكفي لأي غياب طويل لأن الحد 5 حبات)
local MAX_SIMULATION_STEPS = 500

------------------------------------------------------------------
-- أدوات مساعدة خاصة بنوع النخلة
------------------------------------------------------------------
local function getDef(plant)
	return plant.typeDef or PalmTypes.getDefault()
end

local function finalStageOf(plant)
	return PalmTypes.getFinalStage(getDef(plant))
end

local function maxDatesOf(plant)
	return math.min(getDef(plant).maxDates or Config.Dates.MaxPerPalm, Config.Dates.MaxPerPalm)
end

local function randomStageDelay(plant)
	return LiveSettings.scaleDuration(PalmTypes.randomIn(getDef(plant).dateStageTime))
end

local function randomNewDateDelay(plant)
	return LiveSettings.scaleDuration(PalmTypes.randomIn(getDef(plant).newDateTime))
end

local function getStageTemplate(plant, stage)
	local modelName = getDef(plant).dateStages[stage]
	if not modelName then
		return nil
	end
	local template = ServerStorage:FindFirstChild(modelName)
	if template and template:IsA("Model") then
		return template
	end
	warn(("[DateService] الموديل %s غير موجود في ServerStorage"):format(modelName))
	return nil
end

------------------------------------------------------------------
-- أماكن التمر المتاحة داخل موديل النخلة (حسب نوعها)
------------------------------------------------------------------
-- عدد الأماكن التي تُختار تلقائياً إذا لم توجد الأسماء المحددة
local AUTO_ATTACH_COUNT = 16

-- بديل تلقائي: البارتات المرقمة في أعلى النخلة (رأسها)، مرتبة بالاسم حتى تبقى
-- نفس الأماكن في كل مرة (مهم لاسترجاع التمر المحفوظ في مكانه).
local function collectAutoAttachParts(model)
	local numbered = Util.getNumberedParts(model)
	if #numbered == 0 then
		return {}
	end
	table.sort(numbered, function(a, b)
		if a.Position.Y == b.Position.Y then
			return a.Name < b.Name
		end
		return a.Position.Y > b.Position.Y
	end)
	local parts = {}
	local count = math.min(AUTO_ATTACH_COUNT, math.max(1, math.floor(#numbered * 0.3)))
	for index = 1, count do
		local part = numbered[index]
		if not parts[part.Name] then
			parts[part.Name] = part
		end
	end
	return parts
end

local function collectAttachParts(plant)
	local parts = {}
	if not plant.model then
		return parts
	end
	local found = false
	for _, name in ipairs(PalmTypes.getAttachParts(getDef(plant))) do
		local part = plant.model:FindFirstChild(name, true)
		if part and part:IsA("BasePart") then
			parts[name] = part
			found = true
		end
	end
	if not found then
		parts = collectAutoAttachParts(plant.model)
	end
	return parts
end

local function ensureAttachParts(plant)
	if not plant.dateAttachParts and plant.model then
		plant.dateAttachParts = collectAttachParts(plant)
	end
	return plant.dateAttachParts
end

local function pickSlot(plant)
	local attachParts = ensureAttachParts(plant)
	if not attachParts then
		return nil
	end

	-- نختار فقط من الأماكن الفارغة حتى لا تظهر حبتان في نفس المكان
	local free = {}
	for name, part in pairs(attachParts) do
		if not plant.dates[name] and part.Parent then
			table.insert(free, name)
		end
	end

	if #free == 0 then
		return nil
	end

	table.sort(free)
	local name = free[math.random(1, #free)]
	return name, attachParts[name]
end

-- نقطة الظهور: منتصف السطح السفلي لبارت الظهور
local function getSpawnPoint(attachPart)
	return Util.getBottomSurfacePoint(attachPart)
end

local function hasGrowingDate(plant)
	for _, date in pairs(plant.dates) do
		if not date.ripe and not date.collected then
			return true
		end
	end
	return false
end

------------------------------------------------------------------
-- إنشاء موديل مرحلة معينة في نفس نقطة الظهور
------------------------------------------------------------------
local function buildStageModel(plant, date, stage)
	local template = getStageTemplate(plant, stage)
	if not template then
		return nil
	end

	local model = template:Clone()
	model.Name = template.Name
	Util.anchorModel(model)

	-- التمر معلّق أسفل البارت: أعلاه يلامس السطح السفلي تماماً (نفس النقطة لكل المراحل)
	Util.placeModelBelowSurface(model, date.basePosition, Util.getVisibleParts(model, false))

	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = false
			descendant.CanTouch = false
		end
	end

	model:SetAttribute("OwnerUserId", plant.userId)
	model:SetAttribute("PlantId", plant.id)
	model:SetAttribute("PalmType", plant.palmType)
	model:SetAttribute("DateSlot", date.slotName)
	model:SetAttribute("DateStage", stage)
	model:SetAttribute("DateStages", finalStageOf(plant))
	if date.mutation then
		-- قولد / رينبو: نفس المظهر في كل المراحل
		DateMutations.applyVisual(model, date.mutation)
	end
	model.Parent = plant.container
	return model
end

------------------------------------------------------------------
-- زر التفاعل على الحبة الناضجة
------------------------------------------------------------------
local function addPrompt(plant, date)
	local model = date.model
	if not model then return end
	if date.prompt and date.prompt.Parent then return end

	local adornee = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not adornee then return end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CollectDatePrompt"
	prompt.ActionText = "جمع التمر"
	prompt.ObjectText = DateMutations.getToolName(getDef(plant), date.mutation) or getDef(plant).dateTool
	prompt.HoldDuration = 0
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = Config.Dates.HarvestDistance
	prompt:SetAttribute("OwnerUserId", plant.userId)
	prompt.Parent = adornee

	date.prompt = prompt

	prompt.Triggered:Connect(function(player)
		if DateService.OnPromptTriggered then
			DateService.OnPromptTriggered(player, plant, date)
		end
	end)
end

------------------------------------------------------------------
-- مؤقت ظهور الحبة الجديدة (واحد فقط لكل نخلة)
------------------------------------------------------------------
-- تشغيل المؤقت الفعلي للوقت المحفوظ في plant.spawnDueAt
local function armSpawnTimer(plant)
	if not plant.spawnDueAt then return end
	plant.spawnToken = (plant.spawnToken or 0) + 1
	local token = plant.spawnToken
	local dueAt = plant.spawnDueAt

	task.delay(math.max(0, dueAt - Util.now()), function()
		if not plant.alive or plant.spawnToken ~= token then
			return
		end
		plant.spawnDueAt = nil
		DateService.trySpawnDate(plant, dueAt)
	end)
end

local function scheduleSpawnAt(plant, dueAt)
	if not plant.alive or plant.state ~= "complete" then return end
	if plant.spawnDueAt then return end -- يوجد مؤقت قائم بالفعل
	if plant.dateCount >= maxDatesOf(plant) then return end

	plant.spawnDueAt = dueAt
	armSpawnTimer(plant)
end

------------------------------------------------------------------
-- مؤقت الانتقال للمرحلة التالية (خاص بكل حبة)
------------------------------------------------------------------
local advanceStage

local function scheduleStageAt(plant, date, dueAt)
	date.token = (date.token or 0) + 1
	local token = date.token
	date.stageDueAt = dueAt
	-- للعرض عند العميل فقط (عداد الوقت المتبقي للمرحلة التالية)
	if date.model then
		date.model:SetAttribute("StageDueAt", Util.toClientTime(dueAt))
	end

	task.delay(math.max(0, dueAt - Util.now()), function()
		if date.token ~= token then return end
		advanceStage(plant, date, dueAt)
	end)
end

local function onDateRipe(plant, date, at)
	date.ripe = true
	date.stageDueAt = nil
	addPrompt(plant, date)

	-- بعد النضج ننتظر newDateTime ثم تبدأ حبة جديدة إذا كان العدد أقل من الحد
	if plant.dateCount < maxDatesOf(plant) then
		scheduleSpawnAt(plant, at + randomNewDateDelay(plant))
	end
end

-- at = الوقت الذي كان يجب أن يحدث فيه الانتقال (للحفاظ على تسلسل الأوقات)
advanceStage = function(plant, date, at)
	if not plant.alive or date.collected then
		return
	end

	local finalStage = finalStageOf(plant)
	local nextStage = date.stage + 1
	if nextStage > finalStage then
		return
	end

	local newModel = buildStageModel(plant, date, nextStage)
	if not newModel then
		return
	end

	-- استبدال فوري: نحذف القديم بعد إنشاء الجديد في نفس المكان
	if date.model then
		date.model:Destroy()
	end
	date.model = newModel
	date.stage = nextStage

	if nextStage < finalStage then
		scheduleStageAt(plant, date, at + randomStageDelay(plant))
	else
		onDateRipe(plant, date, at)
	end
end

------------------------------------------------------------------
-- بيانات حبة (بدون موديل) وحجز مكانها فوراً لمنع تجاوز الحد
------------------------------------------------------------------
-- mutation: تطوير الحبة (يُحدَّد مرة واحدة فقط عند إنشائها، أو من البيانات المحفوظة)
local function createDateData(plant, slotName, attachPart, stage, mutation)
	local date = {
		slotName     = slotName,
		mutation     = mutation,
		stage        = stage,
		ripe         = false,
		collected    = false,
		model        = nil,
		prompt       = nil,
		stageDueAt   = nil,
		token        = 0,
		basePosition = getSpawnPoint(attachPart),
	}
	plant.dates[slotName] = date
	plant.dateCount += 1
	return date
end

local function removeDateData(plant, date)
	if plant.dates[date.slotName] == date then
		plant.dates[date.slotName] = nil
		plant.dateCount = math.max(0, plant.dateCount - 1)
	end
end

------------------------------------------------------------------
-- بدء حبة تمر جديدة
------------------------------------------------------------------
function DateService.trySpawnDate(plant, at)
	if not plant or not plant.alive then return end
	if plant.state ~= "complete" then return end
	if not plant.model or not plant.model.Parent then return end
	if plant.dateCount >= maxDatesOf(plant) then return end

	at = at or Util.now()

	local slotName, attachPart = pickSlot(plant)
	if not slotName or not attachPart then
		-- لا توجد أماكن فارغة الآن؛ عند جمع حبة يُعاد الجدول تلقائياً
		return
	end

	local date = createDateData(plant, slotName, attachPart, 1, DateMutations.roll())
	local model = buildStageModel(plant, date, 1)
	if not model then
		removeDateData(plant, date)
		return
	end
	date.model = model

	scheduleStageAt(plant, date, at + randomStageDelay(plant))
end

------------------------------------------------------------------
-- تحرير مكان حبة بعد جمعها (يستدعيه HarvestService)
-- detachModel = true: لا يُحذف الموديل بل يُعاد (لطيرانه نحو اللاعب)
------------------------------------------------------------------
function DateService.releaseDate(plant, date, detachModel)
	if not plant or not date then return nil end
	if plant.dates[date.slotName] ~= date then
		return nil
	end
	removeDateData(plant, date)
	date.collected = true
	date.token = (date.token or 0) + 1

	local detached = nil
	if date.model then
		if detachModel then
			detached = date.model
		else
			date.model:Destroy()
		end
		date.model = nil
	end

	-- أصبح هناك مكان متاح: إذا لم تكن هناك حبة تنمو ولا مؤقت قائم نبدأ المؤقت
	if not hasGrowingDate(plant) and not plant.spawnDueAt then
		scheduleSpawnAt(plant, Util.now() + randomNewDateDelay(plant))
	end

	return detached
end

------------------------------------------------------------------
-- تُستدعى من PalmGrowthService عند اكتمال نمو النخلة
-- completedAt = وقت الاكتمال الحقيقي (قد يكون في الماضي إذا اكتملت أثناء الغياب)
------------------------------------------------------------------
function DateService.onPalmComplete(plant, completedAt)
	if not plant.alive or not plant.model then return end

	plant.dateAttachParts = collectAttachParts(plant)

	local count = 0
	for _ in pairs(plant.dateAttachParts) do count += 1 end
	if count == 0 then
		warn(("[DateService] لا توجد بارتات صالحة لظهور التمر في النخلة %s"):format(getDef(plant).palmModel))
		return
	end

	scheduleSpawnAt(plant, (completedAt or Util.now()) + (getDef(plant).firstDateDelay or 7))
end

------------------------------------------------------------------
-- محاكاة ما حدث أثناء الغياب (على البيانات فقط، بدون موديلات)
-- نفس قواعد اللعب المباشر بالضبط: انتقال المراحل، النضج، ظهور الحبات الجديدة.
------------------------------------------------------------------
local function simulate(plant, now)
	local finalStage = finalStageOf(plant)
	local maxDates = maxDatesOf(plant)

	for _ = 1, MAX_SIMULATION_STEPS do
		-- أقرب حدث مستحق: انتقال مرحلة حبة، أو ظهور حبة جديدة
		local nextDate, nextTime = nil, nil
		for _, date in pairs(plant.dates) do
			if not date.ripe and date.stageDueAt and date.stageDueAt <= now then
				if not nextTime or date.stageDueAt < nextTime then
					nextDate, nextTime = date, date.stageDueAt
				end
			end
		end

		local spawnDue = plant.spawnDueAt
		local spawnFirst = spawnDue and spawnDue <= now and (not nextTime or spawnDue <= nextTime)

		if spawnFirst then
			plant.spawnDueAt = nil
			if plant.dateCount < maxDates then
				local slotName, attachPart = pickSlot(plant)
				if slotName and attachPart then
					local date = createDateData(plant, slotName, attachPart, 1, DateMutations.roll())
					date.stageDueAt = spawnDue + randomStageDelay(plant)
				end
			end
		elseif nextDate then
			local at = nextDate.stageDueAt
			nextDate.stage = math.min(nextDate.stage + 1, finalStage)
			if nextDate.stage >= finalStage then
				nextDate.ripe = true
				nextDate.stageDueAt = nil
				if plant.dateCount < maxDates and not plant.spawnDueAt then
					plant.spawnDueAt = at + randomNewDateDelay(plant)
				end
			else
				nextDate.stageDueAt = at + randomStageDelay(plant)
			end
		else
			break
		end
	end
end

------------------------------------------------------------------
-- الحفظ: بيانات التمر الحالية لهذه النخلة (أوقات Unix مطلقة)
------------------------------------------------------------------
function DateService.serialize(plant)
	local dates = {}
	for slotName, date in pairs(plant.dates) do
		if not date.collected then
			local entry = {
				slot  = slotName,
				stage = date.stage,
				ripe  = date.ripe == true,
			}
			if not date.ripe and date.stageDueAt then
				entry.dueAt = date.stageDueAt
			end
			if date.mutation then
				entry.m = date.mutation
			end
			table.insert(dates, entry)
		end
	end
	table.sort(dates, function(a, b) return a.slot < b.slot end)

	return dates, plant.spawnDueAt
end

------------------------------------------------------------------
-- الاسترجاع: إعادة التمر ثم استكمال ما حدث أثناء الغياب
-- savedDates : قائمة { slot, stage, ripe, dueAt } (dueAt = وقت Unix للمرحلة التالية)
-- spawnDueAt : وقت Unix لظهور الحبة الجديدة (أو nil)
------------------------------------------------------------------
function DateService.restore(plant, savedDates, spawnDueAt)
	if not plant or not plant.alive or plant.state ~= "complete" or not plant.model then
		return
	end

	local now = Util.now()
	local finalStage = finalStageOf(plant)
	local maxDates = maxDatesOf(plant)
	local def = getDef(plant)

	plant.dateAttachParts = collectAttachParts(plant)
	plant.spawnDueAt = nil

	-- 1) بيانات الحبات المحفوظة (بدون موديلات)
	if type(savedDates) == "table" then
		for _, saved in ipairs(savedDates) do
			if plant.dateCount >= maxDates then
				break
			end
			local slotName = type(saved) == "table" and tostring(saved.slot) or nil
			local attachPart = slotName and plant.dateAttachParts[slotName]

			-- تجاهل أي حبة مكانها غير موجود أو مكرر (منع التكرار)
			if attachPart and not plant.dates[slotName] then
				local stage = math.clamp(math.floor(tonumber(saved.stage) or 1), 1, finalStage)
				local date = createDateData(plant, slotName, attachPart, stage, DateMutations.sanitize(saved.m))
				if stage >= finalStage or saved.ripe == true then
					date.stage = finalStage
					date.ripe = true
				else
					local dueAt = tonumber(saved.dueAt)
					if not dueAt or dueAt ~= dueAt then
						dueAt = now + randomStageDelay(plant)
					end
					-- لا يمكن أن يكون الموعد أبعد من أقصى مدة مرحلة (حماية من بيانات خاطئة)
					date.stageDueAt = math.min(dueAt, now + math.max(def.dateStageTime.max, LiveSettings.scaleDuration(def.dateStageTime.max)))
				end
			end
		end
	end

	-- 2) مؤقت الحبة الجديدة المحفوظ
	local savedSpawn = tonumber(spawnDueAt)
	if savedSpawn and savedSpawn == savedSpawn and plant.dateCount < maxDates then
		local maxDelay = math.max(def.firstDateDelay or 0, def.newDateTime.max)
		plant.spawnDueAt = math.min(savedSpawn, now + maxDelay)
	end

	-- 3) محاكاة الوقت الذي مر أثناء الغياب
	simulate(plant, now)

	-- 4) إنشاء الموديلات بالحالة النهائية وتشغيل المؤقتات للوقت المتبقي
	local dates = {}
	for _, date in pairs(plant.dates) do
		table.insert(dates, date)
	end
	table.sort(dates, function(a, b) return a.slotName < b.slotName end)

	for _, date in ipairs(dates) do
		local model = buildStageModel(plant, date, date.stage)
		if model then
			date.model = model
			if date.ripe then
				addPrompt(plant, date)
			else
				scheduleStageAt(plant, date, date.stageDueAt or (now + randomStageDelay(plant)))
			end
		else
			removeDateData(plant, date)
		end
	end

	if plant.spawnDueAt then
		armSpawnTimer(plant)
	elseif not hasGrowingDate(plant) and plant.dateCount < maxDates then
		-- لا توجد حبة تنمو ولا مؤقت: نستمر بالدورة الطبيعية
		scheduleSpawnAt(plant, now + randomNewDateDelay(plant))
	end
end

------------------------------------------------------------------
-- التحقق من قوالب كل الأنواع عند بدء السيرفر (تحذيرات فقط)
------------------------------------------------------------------
function DateService.init()
	for _, def in ipairs(PalmTypes.getPlantable()) do
		for _, modelName in ipairs(def.dateStages) do
			local template = ServerStorage:FindFirstChild(modelName)
			if not template or not template:IsA("Model") then
				warn(("[DateService] الموديل %s (%s) غير موجود في ServerStorage"):format(modelName, def.displayName))
			end
		end
	end
end

return DateService

--[[
	DateService  (ModuleScript)
	المكان: ServerScriptService > Modules > DateService

	نظام ظهور التمر ونموه بثلاث مراحل:
		• بعد اكتمال النخلة ينتظر 7 ثوانٍ ثم تبدأ أول حبة.
		• المكان يُختار عشوائياً من البارتات:
		  221, 168, 196, 170, 153, 181, 182, 210, 129, 158, 211, 160, 186, 189, 161, 166
		  مع التأكد من وجود البارت فعلياً، والاختيار من الأماكن الفارغة فقط.
		• المراحل: Palm11 ← (20-30 ث عشوائي) ← Palm12 ← (20-30 ث عشوائي) ← Palm13.
		• التغيير فوري بدون أي تدريج، وكل المراحل بنفس نقطة الظهور.
		• التمر معلّق أسفل بارت الظهور: أعلى نقطة في موديل التمر تلامس السطح
		  السفلي للبارت تماماً (حساب دقيق في كل مرحلة، بلا اختراق ولا فراغ).
		• بعد وصول الحبة إلى Palm13 ينتظر 30-40 ث عشوائياً ثم تبدأ حبة جديدة.
		• الحد الأقصى 5 حبات في نفس الوقت لكل نخلة.

	مؤقت الحبات الجديدة واحد فقط لكل نخلة (plant.spawnDueAt)، لذلك لا يمكن أن
	تتداخل عدة دورات ظهور. كل الأوقات محفوظة كأوقات استحقاق، فيمكن حفظ المتبقي
	منها واستكماله بعد عودة اللاعب.

	التفاعل: ينشئ ProximityPrompt على الحبة الناضجة فقط، وتنفيذ الجمع
	يتم في HarvestService عبر DateService.OnPromptTriggered.
]]

local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)

local DateService = {}

-- يضبطها HarvestService عند التهيئة (حقن تبعية لتجنّب التبعية الدائرية)
DateService.OnPromptTriggered = nil

local stageTemplates = {}  -- [stageIndex] = Model
local finalStage = #Config.DateStageModels

------------------------------------------------------------------
-- أدوات مساعدة
------------------------------------------------------------------
local function randomBetween(minValue, maxValue)
	return minValue + math.random() * (maxValue - minValue)
end

local function randomStageDelay()
	return randomBetween(Config.Dates.StageDelayMin, Config.Dates.StageDelayMax)
end

local function randomNewDateDelay()
	return randomBetween(Config.Dates.NewDateDelayMin, Config.Dates.NewDateDelayMax)
end

local function maxSpawnDelay()
	return math.max(Config.Dates.FirstDelay, Config.Dates.NewDateDelayMax)
end

------------------------------------------------------------------
-- تحميل موديلات المراحل من ServerStorage
------------------------------------------------------------------
local function loadTemplates()
	for stage, modelName in ipairs(Config.DateStageModels) do
		local template = ServerStorage:FindFirstChild(modelName)
		if template and template:IsA("Model") then
			stageTemplates[stage] = template
		else
			warn(("[DateService] الموديل %s غير موجود في ServerStorage"):format(modelName))
		end
	end
end

------------------------------------------------------------------
-- أماكن التمر المتاحة داخل موديل النخلة (الأسماء الجديدة فقط)
------------------------------------------------------------------
local function collectAttachParts(palmModel)
	local parts = {}
	for _, name in ipairs(Config.DateAttachPartNames) do
		local part = palmModel:FindFirstChild(name, true)
		if part and part:IsA("BasePart") then
			parts[name] = part
		end
	end
	return parts
end

local function ensureAttachParts(plant)
	if not plant.dateAttachParts and plant.model then
		plant.dateAttachParts = collectAttachParts(plant.model)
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
	local template = stageTemplates[stage]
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
	model:SetAttribute("DateSlot", date.slotName)
	model:SetAttribute("DateStage", stage)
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
	prompt.ObjectText = Config.DateToolName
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
local function scheduleSpawn(plant, delay)
	if not plant.alive or plant.state ~= "complete" then return end
	if plant.spawnDueAt then return end -- يوجد مؤقت قائم بالفعل
	if plant.dateCount >= Config.Dates.MaxPerPalm then return end

	delay = math.max(0, delay)
	plant.spawnToken = (plant.spawnToken or 0) + 1
	local token = plant.spawnToken
	plant.spawnDueAt = os.clock() + delay

	task.delay(delay, function()
		if not plant.alive or plant.spawnToken ~= token then
			return
		end
		plant.spawnDueAt = nil
		DateService.trySpawnDate(plant)
	end)
end

------------------------------------------------------------------
-- مؤقت الانتقال للمرحلة التالية (خاص بكل حبة)
------------------------------------------------------------------
local advanceStage

local function scheduleStage(plant, date, delay)
	delay = math.max(0, delay)
	date.token = (date.token or 0) + 1
	local token = date.token
	date.stageDueAt = os.clock() + delay

	task.delay(delay, function()
		if date.token ~= token then return end
		advanceStage(plant, date)
	end)
end

local function onDateRipe(plant, date)
	date.ripe = true
	date.stageDueAt = nil
	addPrompt(plant, date)

	-- بعد Palm13 ننتظر 30-40 ث ثم تبدأ حبة جديدة إذا كان العدد أقل من 5
	if plant.dateCount < Config.Dates.MaxPerPalm then
		scheduleSpawn(plant, randomNewDateDelay())
	end
end

advanceStage = function(plant, date)
	if not plant.alive or date.collected then
		return
	end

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
		scheduleStage(plant, date, randomStageDelay())
	else
		onDateRipe(plant, date)
	end
end

------------------------------------------------------------------
-- إنشاء كائن حبة وحجز مكانها (بدون أي انتظار لمنع تجاوز الحد)
------------------------------------------------------------------
local function createDate(plant, slotName, attachPart, stage)
	local date = {
		slotName     = slotName,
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

	local model = buildStageModel(plant, date, stage)
	if not model then
		plant.dates[slotName] = nil
		plant.dateCount -= 1
		return nil
	end
	date.model = model
	return date
end

------------------------------------------------------------------
-- بدء حبة تمر جديدة
------------------------------------------------------------------
function DateService.trySpawnDate(plant)
	if not plant or not plant.alive then return end
	if plant.state ~= "complete" then return end
	if not plant.model or not plant.model.Parent then return end
	if plant.dateCount >= Config.Dates.MaxPerPalm then return end

	local slotName, attachPart = pickSlot(plant)
	if not slotName or not attachPart then
		-- لا توجد أماكن فارغة الآن؛ عند جمع حبة يُعاد الجدول تلقائياً
		return
	end

	local date = createDate(plant, slotName, attachPart, 1)
	if not date then
		return
	end

	scheduleStage(plant, date, randomStageDelay())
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
	plant.dates[date.slotName] = nil
	plant.dateCount = math.max(0, plant.dateCount - 1)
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
		scheduleSpawn(plant, randomNewDateDelay())
	end

	return detached
end

------------------------------------------------------------------
-- تُستدعى من PalmGrowthService عند اكتمال نمو النخلة
------------------------------------------------------------------
function DateService.onPalmComplete(plant)
	if not plant.alive or not plant.model then return end

	plant.dateAttachParts = collectAttachParts(plant.model)

	local count = 0
	for _ in pairs(plant.dateAttachParts) do count += 1 end
	if count == 0 then
		warn("[DateService] لا توجد بارتات صالحة لظهور التمر في هذه النخلة")
		return
	end

	scheduleSpawn(plant, Config.Dates.FirstDelay)
end

------------------------------------------------------------------
-- الحفظ: بيانات التمر الحالية لهذه النخلة
------------------------------------------------------------------
function DateService.serialize(plant)
	local now = os.clock()
	local dates = {}
	for slotName, date in pairs(plant.dates) do
		if not date.collected then
			local entry = {
				slot  = slotName,
				stage = date.stage,
				ripe  = date.ripe == true,
			}
			if not date.ripe and date.stageDueAt then
				entry.remaining = math.max(0, date.stageDueAt - now)
			end
			table.insert(dates, entry)
		end
	end
	table.sort(dates, function(a, b) return a.slot < b.slot end)

	local spawnRemaining
	if plant.spawnDueAt then
		spawnRemaining = math.max(0, plant.spawnDueAt - now)
	end

	return dates, spawnRemaining
end

------------------------------------------------------------------
-- الاسترجاع: إعادة التمر بنفس مكانه ومرحلته والوقت المتبقي
-- savedDates     : قائمة { slot, stage, ripe, remaining }
-- spawnRemaining : الوقت المتبقي لظهور حبة جديدة (أو nil)
------------------------------------------------------------------
function DateService.restore(plant, savedDates, spawnRemaining)
	if not plant or not plant.alive or plant.state ~= "complete" or not plant.model then
		return
	end

	plant.dateAttachParts = collectAttachParts(plant.model)

	if type(savedDates) == "table" then
		for _, saved in ipairs(savedDates) do
			if plant.dateCount >= Config.Dates.MaxPerPalm then
				break
			end
			local slotName = type(saved) == "table" and tostring(saved.slot) or nil
			local attachPart = slotName and plant.dateAttachParts[slotName]

			-- تجاهل أي حبة مكانها غير موجود أو مكرر (منع التكرار)
			if attachPart and not plant.dates[slotName] then
				local stage = math.clamp(math.floor(tonumber(saved.stage) or 1), 1, finalStage)
				local date = createDate(plant, slotName, attachPart, stage)
				if date then
					if stage >= finalStage then
						date.ripe = true
						addPrompt(plant, date)
					else
						local remaining = tonumber(saved.remaining)
						if not remaining or remaining ~= remaining then
							remaining = randomStageDelay()
						end
						scheduleStage(plant, date, math.clamp(remaining, 0, Config.Dates.StageDelayMax))
					end
				end
			end
		end
	end

	-- استكمال مؤقت الحبة الجديدة من الوقت المتبقي (وليس من الصفر)
	local remaining = tonumber(spawnRemaining)
	if remaining and remaining == remaining then
		scheduleSpawn(plant, math.clamp(remaining, 0, maxSpawnDelay()))
	elseif not hasGrowingDate(plant) and plant.dateCount < Config.Dates.MaxPerPalm then
		-- لا توجد حبة تنمو ولا مؤقت محفوظ: نستمر بالدورة الطبيعية
		scheduleSpawn(plant, randomNewDateDelay())
	end
end

function DateService.init()
	loadTemplates()
end

return DateService

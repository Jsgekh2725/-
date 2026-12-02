--[[
	DateService  (ModuleScript)
	المكان: ServerScriptService > Modules > DateService

	نظام ظهور التمر ونموه بثلاث مراحل:
		• بعد اكتمال النخلة ينتظر 7 ثوانٍ ثم يظهر أول تمر.
		• المكان يُختار عشوائياً من البارتات: 57, 97, 67, 70, 38, 59, 31, 147
		  (مع التأكد من وجود البارت فعلياً، وتفضيل الأماكن الفارغة).
		• المراحل: Palm11 ثم Palm12 بعد 7 ثوانٍ ثم Palm13 بعد 7 ثوانٍ.
		• التغيير فوري بدون أي تدريج، ونفس المكان والاتجاه في كل المراحل.
		• بعد وصول الحبة للمرحلة الأخيرة ينتظر 7 ثوانٍ ثم تبدأ حبة جديدة.
		• الحد الأقصى 5 حبات في نفس الوقت لكل نخلة.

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
-- أماكن التمر المتاحة داخل موديل النخلة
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

local function pickSlot(plant)
	local attachParts = plant.dateAttachParts
	if not attachParts then
		return nil
	end

	local free, all = {}, {}
	for name, part in pairs(attachParts) do
		table.insert(all, name)
		if not plant.dates[name] then
			table.insert(free, name)
		end
	end

	if #free > 0 then
		local name = free[math.random(1, #free)]
		return name, attachParts[name]
	end

	-- لا توجد أماكن فارغة: نسمح بإعادة الاستخدام فقط إذا كانت الأماكن أقل من الحد
	if #all > 0 then
		return nil
	end
	return nil
end

------------------------------------------------------------------
-- إنشاء موديل مرحلة معينة في نفس المكان والاتجاه
------------------------------------------------------------------
local function buildStageModel(plant, date, stage)
	local template = stageTemplates[stage]
	if not template then
		return nil
	end

	local model = template:Clone()
	model.Name = template.Name
	Util.anchorModel(model)
	Util.placeModelCenterAt(model, date.basePosition)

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
-- الانتقال إلى المرحلة التالية
------------------------------------------------------------------
local function advanceStage(plant, date)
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
		task.delay(Config.Dates.StageDelay, function()
			advanceStage(plant, date)
		end)
	else
		-- المرحلة الأخيرة: جاهز للجمع
		date.ripe = true
		addPrompt(plant, date)

		-- بعد 7 ثوانٍ من نضوج هذه الحبة نحاول بدء حبة جديدة
		task.delay(Config.Dates.DelayAfterRipe, function()
			DateService.trySpawnDate(plant)
		end)
	end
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
	if not slotName or not attachPart or not attachPart.Parent then
		return
	end

	-- حجز المكان وزيادة العدد فوراً (بدون أي انتظار) لمنع التجاوز
	local date = {
		slotName   = slotName,
		stage      = 0,
		ripe       = false,
		collected  = false,
		model      = nil,
		basePosition = attachPart.Position,
	}
	plant.dates[slotName] = date
	plant.dateCount += 1

	local model = buildStageModel(plant, date, 1)
	if not model then
		-- فشل الإنشاء: نحرر المكان
		plant.dates[slotName] = nil
		plant.dateCount -= 1
		return
	end
	date.model = model
	date.stage = 1

	task.delay(Config.Dates.StageDelay, function()
		advanceStage(plant, date)
	end)
end

------------------------------------------------------------------
-- تحرير مكان حبة بعد جمعها (يستدعيه HarvestService)
------------------------------------------------------------------
function DateService.releaseDate(plant, date)
	if not plant or not date then return end
	if plant.dates[date.slotName] ~= date then
		return
	end
	plant.dates[date.slotName] = nil
	plant.dateCount = math.max(0, plant.dateCount - 1)

	if date.model then
		date.model:Destroy()
		date.model = nil
	end

	-- السماح ببدء حبة جديدة فوراً إذا كان العدد أقل من الحد
	DateService.trySpawnDate(plant)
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

	task.delay(Config.Dates.FirstDelay, function()
		DateService.trySpawnDate(plant)
	end)
end

function DateService.init()
	loadTemplates()
end

return DateService

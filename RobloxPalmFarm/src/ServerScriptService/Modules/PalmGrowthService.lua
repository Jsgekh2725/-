--[[
	PalmGrowthService  (ModuleScript)
	المكان: ServerScriptService > Modules > PalmGrowthService

	نظام نمو النخلة:
		• ينسخ الموديل Palm1 من ServerStorage ويضعه في مكان الزراعة.
		• قاعدة النخلة تلامس سطح GatPart تماماً (حساب دقيق لأدنى نقطة مرئية).
		• كل البارتات المرقمة مخفية في البداية.
		• يظهر بارت جديد حسب الترتيب الرقمي، والظهور فوري بدون تدريج شفافية.
		• زمن الاكتمال الكامل بين 90 و 120 ثانية، ويُقسّم تلقائياً على عدد البارتات.
		• النخلة مثبتة (Anchored) ولا تسقط ولا تتحرك.
		• يدعم نمو عدة نخلات لعدة لاعبين في نفس الوقت (خيط مستقل لكل نخلة).
		• يدعم الحفظ: يمكن استكمال النمو من نفس النقطة بعد عودة اللاعب.

	حالة النمو محفوظة في plant.growth:
		total      الزمن الكلي للنمو
		interval   الفاصل بين ظهور كل بارت
		revealed   عدد البارتات الظاهرة
		count      عدد البارتات المرقمة
		nextDueAt  وقت ظهور البارت التالي (os.clock)
]]

local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local DateService = require(script.Parent.DateService)

local PalmGrowthService = {}

local palmTemplate

function PalmGrowthService.init()
	palmTemplate = ServerStorage:FindFirstChild(Config.PalmModelName)
	if not palmTemplate or not palmTemplate:IsA("Model") then
		warn(("[PalmGrowthService] الموديل %s غير موجود في ServerStorage"):format(Config.PalmModelName))
		palmTemplate = nil
	end
end

------------------------------------------------------------------
-- إنشاء نسخة النخلة في مكان الزراعة (مشتركة بين الزراعة الجديدة والاسترجاع)
------------------------------------------------------------------
local function buildPalmModel(plant)
	if not palmTemplate then
		warn("[PalmGrowthService] لا يمكن إنشاء النخلة: الموديل غير متوفر")
		return nil
	end

	local model = palmTemplate:Clone()
	model.Name = Config.PalmModelName

	local numbered, unnumbered = Util.getNumberedParts(model)
	if #numbered == 0 then
		warn("[PalmGrowthService] الموديل لا يحتوي بارتات مرقمة")
		model:Destroy()
		return nil
	end

	Util.anchorModel(model)

	-- القاعدة تُحسب من البارتات المرقمة المرئية (أجزاء النخلة الحقيقية)،
	-- فلا تؤثر بارتات مساعدة شفافة أو PrimaryPart مخفي على الارتفاع.
	local shapeParts = Util.getVisibleParts(model, true)
	Util.placeModelOnSurface(model, plant.position, shapeParts, "lowestPart")

	model:SetAttribute("OwnerUserId", plant.userId)
	model:SetAttribute("PlantId", plant.id)

	return model, numbered, unnumbered
end

local function finishGrowth(plant, model, unnumbered)
	if Config.Growth.HideUnnumberedParts then
		for _, part in ipairs(unnumbered) do
			-- نُظهر فقط ما أخفيناه نحن (لا نغيّر بارتات شفافة أصلاً)
			if part.Parent and part:GetAttribute("PF_Transparency") ~= nil then
				Util.setPartVisible(part, true)
				part.Anchored = true
			end
		end
	end

	plant.state = "complete"
	plant.growth = nil
	model:SetAttribute("Complete", true)
end

------------------------------------------------------------------
-- جدولة بدء النمو بعد مرحلة التربة (تُحفظ المدة المتبقية)
------------------------------------------------------------------
function PalmGrowthService.scheduleStart(plant, delay)
	if not plant or not plant.alive then return end
	delay = math.max(0, delay or 0)

	plant.state = "soil"
	plant.growthStartAt = os.clock() + delay
	plant.startToken = (plant.startToken or 0) + 1
	local token = plant.startToken

	task.delay(delay, function()
		if not plant.alive or plant.state ~= "soil" or plant.startToken ~= token then
			return
		end
		plant.growthStartAt = nil
		PalmGrowthService.start(plant)
	end)
end

------------------------------------------------------------------
-- بدء نمو نخلة (جديدة، أو استكمال نخلة محفوظة عبر resume)
-- resume = { total = number, revealed = number, nextRemaining = number }
------------------------------------------------------------------
function PalmGrowthService.start(plant, resume)
	if not plant or not plant.alive then return end
	if plant.model then return end -- منع إنشاء نخلتين لنفس الزراعة

	local model, numbered, unnumbered = buildPalmModel(plant)
	if not model then return end

	local count = #numbered

	-- إخفاء البارتات قبل وضع الموديل في العالم
	for _, part in ipairs(numbered) do
		Util.setPartVisible(part, false)
	end
	if Config.Growth.HideUnnumberedParts then
		for _, part in ipairs(unnumbered) do
			Util.setPartVisible(part, false)
		end
	end

	local total
	if resume and type(resume.total) == "number" and resume.total > 0 then
		total = resume.total
	else
		total = Config.Growth.MinTotalTime
			+ math.random() * (Config.Growth.MaxTotalTime - Config.Growth.MinTotalTime)
	end
	local interval = total / count

	local revealed = 0
	local firstWait = interval
	if resume then
		revealed = math.clamp(math.floor(tonumber(resume.revealed) or 0), 0, count)
		firstWait = math.clamp(tonumber(resume.nextRemaining) or interval, 0, interval)
	end

	-- إظهار ما كان ظاهراً قبل الخروج مباشرة
	for index = 1, revealed do
		Util.setPartVisible(numbered[index], true)
		numbered[index].Anchored = true
	end

	model.Parent = plant.container
	plant.model = model
	plant.state = "growing"
	plant.growth = {
		total     = total,
		interval  = interval,
		revealed  = revealed,
		count     = count,
		nextDueAt = os.clock() + firstWait,
	}

	-- خيط مستقل لكل نخلة: لا حلقات عامة ولا استهلاك دائم للأداء
	task.spawn(function()
		local growth = plant.growth
		while growth.revealed < count do
			local waitTime = growth.nextDueAt - os.clock()
			if waitTime > 0 then
				task.wait(waitTime)
			end

			if not plant.alive or plant.model ~= model or not model.Parent then
				return
			end

			growth.revealed += 1
			local part = numbered[growth.revealed]
			if part and part.Parent then
				Util.setPartVisible(part, true)
				part.Anchored = true
			end
			growth.nextDueAt += interval
		end

		if not plant.alive or plant.model ~= model or not model.Parent then
			return
		end

		finishGrowth(plant, model, unnumbered)
		DateService.onPalmComplete(plant)
	end)
end

------------------------------------------------------------------
-- إنشاء نخلة مكتملة مباشرة (عند الاسترجاع من الحفظ)
-- لا تبدأ دورة التمر هنا؛ يتولاها DateService.restore بالحالة المحفوظة.
------------------------------------------------------------------
function PalmGrowthService.restoreComplete(plant)
	if not plant or not plant.alive then return false end
	if plant.model then return true end

	local model, _, unnumbered = buildPalmModel(plant)
	if not model then return false end

	model.Parent = plant.container
	plant.model = model
	finishGrowth(plant, model, unnumbered)
	return true
end

------------------------------------------------------------------
-- بيانات الحفظ
------------------------------------------------------------------
function PalmGrowthService.serialize(plant)
	if plant.state == "soil" then
		local remaining = 0
		if plant.growthStartAt then
			remaining = math.max(0, plant.growthStartAt - os.clock())
		end
		return { soilRemaining = remaining }
	elseif plant.state == "growing" and plant.growth then
		local growth = plant.growth
		return {
			total         = growth.total,
			revealed      = growth.revealed,
			nextRemaining = math.max(0, growth.nextDueAt - os.clock()),
		}
	end
	return nil
end

return PalmGrowthService

--[[
	PalmGrowthService  (ModuleScript)
	المكان: ServerScriptService > Modules > PalmGrowthService

	نظام نمو النخلة (لكل نوع موديله ومدة نموه من PalmTypes):
		• ينسخ موديل النوع (Palm1..Palm5) من ServerStorage ويضعه في مكان الزراعة.
		• قاعدة النخلة تلامس سطح GatPart تماماً (حساب دقيق لأدنى نقطة مرئية).
		• كل البارتات المرقمة مخفية في البداية.
		• يظهر بارت جديد حسب الترتيب الرقمي، والظهور فوري بدون تدريج شفافية.
		• مدة الاكتمال عشوائية ضمن growthTime الخاص بالنوع، وتُقسّم على عدد البارتات.
		• النخلة مثبتة (Anchored) ولا تسقط ولا تتحرك.
		• يدعم نمو عدة نخلات لعدة لاعبين في نفس الوقت (خيط مستقل لكل نخلة).

	الأوقات بتوقيت Unix الحقيقي (Util.now)، لذلك النمو يستمر أثناء غياب اللاعب:
		plant.growthStartAt   وقت بدء النمو (لحالة soil)
		plant.growth = {
			startAt   وقت بدء النمو
			total     المدة الكلية
			interval  الفاصل بين ظهور كل بارت
			revealed  عدد البارتات الظاهرة
			count     عدد البارتات المرقمة
		}
	عند العودة يُحسب عدد البارتات الظاهرة من الوقت الذي مر فعلاً، وإذا انتهى
	النمو أثناء الغياب تظهر النخلة مكتملة مباشرة.
]]

local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local PalmTypes = require(script.Parent.PalmTypes)
local DateService = require(script.Parent.DateService)
local LiveSettings = require(script.Parent.LiveSettings)

local PalmGrowthService = {}

local partCountCache = {} -- [modelName] = عدد البارتات المرقمة

local function getDef(plant)
	return plant.typeDef or PalmTypes.getDefault()
end

local function getTemplate(def)
	local template = ServerStorage:FindFirstChild(def.palmModel)
	if template and template:IsA("Model") then
		return template
	end
	return nil
end

function PalmGrowthService.init()
	for _, def in ipairs(PalmTypes.getPlantable()) do
		if not getTemplate(def) then
			warn(("[PalmGrowthService] الموديل %s (%s) غير موجود في ServerStorage"):format(def.palmModel, def.displayName))
		end
	end
end

-- مدة نمو عشوائية حسب النوع (مع سرعة النمو من لوحة الأونر)
function PalmGrowthService.randomTotalTime(def)
	return LiveSettings.scaleDuration(PalmTypes.randomIn(def.growthTime))
end

-- عدد البارتات المرقمة في موديل النوع (يُستخدم لتحويل بيانات الحفظ القديمة)
function PalmGrowthService.getPartCount(def)
	local cached = partCountCache[def.palmModel]
	if cached then
		return cached
	end
	local template = getTemplate(def)
	if not template then
		return 0
	end
	local numbered = Util.getNumberedParts(template)
	partCountCache[def.palmModel] = #numbered
	return #numbered
end

------------------------------------------------------------------
-- إنشاء نسخة النخلة في مكان الزراعة (مشتركة بين الزراعة الجديدة والاسترجاع)
------------------------------------------------------------------
local function buildPalmModel(plant)
	local def = getDef(plant)
	local template = getTemplate(def)
	if not template then
		warn(("[PalmGrowthService] لا يمكن إنشاء النخلة: الموديل %s غير متوفر"):format(def.palmModel))
		return nil
	end

	local model = template:Clone()
	model.Name = def.palmModel

	local numbered, unnumbered = Util.getNumberedParts(model)
	if #numbered == 0 then
		warn(("[PalmGrowthService] الموديل %s لا يحتوي بارتات مرقمة"):format(def.palmModel))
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
	model:SetAttribute("PalmType", def.id)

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
	model:SetAttribute("GrowthEndAt", nil)
end

------------------------------------------------------------------
-- جدولة بدء النمو بعد مرحلة التربة
------------------------------------------------------------------
-- startAt = وقت Unix لبدء النمو
function PalmGrowthService.scheduleStartAt(plant, startAt)
	if not plant or not plant.alive then return end

	plant.state = "soil"
	plant.growthStartAt = startAt
	plant.startToken = (plant.startToken or 0) + 1
	local token = plant.startToken

	task.delay(math.max(0, startAt - Util.now()), function()
		if not plant.alive or plant.state ~= "soil" or plant.startToken ~= token then
			return
		end
		plant.growthStartAt = nil
		-- النمو يبدأ من الوقت المحدد بالضبط (وليس من لحظة تنفيذ المؤقت)
		PalmGrowthService.start(plant, startAt)
	end)
end

-- delay = ثوانٍ من الآن (تُستخدم عند الزراعة الجديدة)
function PalmGrowthService.scheduleStart(plant, delay)
	PalmGrowthService.scheduleStartAt(plant, Util.now() + math.max(0, delay or 0))
end

------------------------------------------------------------------
-- بدء نمو نخلة أو استكماله
-- startAt : وقت Unix لبدء النمو (الافتراضي: الآن)
-- total   : المدة الكلية (الافتراضي: عشوائية حسب النوع)
-- إذا انتهت المدة بالفعل (مثلاً أثناء الغياب) تكتمل النخلة مباشرة.
------------------------------------------------------------------
function PalmGrowthService.start(plant, startAt, total)
	if not plant or not plant.alive then return end
	if plant.model then return end -- منع إنشاء نخلتين لنفس الزراعة

	local def = getDef(plant)
	local now = Util.now()
	startAt = tonumber(startAt) or now
	if startAt > now then
		startAt = now
	end
	total = tonumber(total)
	if not total or total ~= total or total <= 0 then
		total = PalmGrowthService.randomTotalTime(def)
	end

	local model, numbered, unnumbered = buildPalmModel(plant)
	if not model then return end

	local count = #numbered
	local interval = total / count

	-- إخفاء البارتات قبل وضع الموديل في العالم
	for _, part in ipairs(numbered) do
		Util.setPartVisible(part, false)
	end
	if Config.Growth.HideUnnumberedParts then
		for _, part in ipairs(unnumbered) do
			Util.setPartVisible(part, false)
		end
	end

	-- عدد البارتات التي كان يجب أن تظهر حتى الآن (حسب الوقت الحقيقي)
	local revealed = math.clamp(math.floor((now - startAt) / interval), 0, count)
	for index = 1, revealed do
		Util.setPartVisible(numbered[index], true)
		numbered[index].Anchored = true
	end

	-- للعرض عند العميل فقط (عداد الوقت المتبقي لاكتمال النخلة)
	model:SetAttribute("GrowthStartAt", Util.toClientTime(startAt))
	model:SetAttribute("GrowthEndAt", Util.toClientTime(startAt + total))

	model.Parent = plant.container
	plant.model = model
	plant.state = "growing"
	plant.growthStartAt = nil
	plant.growth = {
		startAt  = startAt,
		total    = total,
		interval = interval,
		revealed = revealed,
		count    = count,
	}

	-- خيط مستقل لكل نخلة: لا حلقات عامة ولا استهلاك دائم للأداء
	task.spawn(function()
		local growth = plant.growth
		while growth.revealed < count do
			local dueAt = growth.startAt + (growth.revealed + 1) * growth.interval
			local waitTime = dueAt - Util.now()
			if waitTime > 0 then
				task.wait(waitTime)
			end

			if not plant.alive or plant.model ~= model or not model.Parent then
				return
			end

			-- إظهار كل البارتات المستحقة (قد تكون أكثر من واحد إذا تأخر السيرفر)
			local shouldBe = math.clamp(math.floor((Util.now() - growth.startAt) / growth.interval), growth.revealed + 1, count)
			while growth.revealed < shouldBe do
				growth.revealed += 1
				local part = numbered[growth.revealed]
				if part and part.Parent then
					Util.setPartVisible(part, true)
					part.Anchored = true
				end
			end
		end

		if not plant.alive or plant.model ~= model or not model.Parent then
			return
		end

		local completedAt = growth.startAt + growth.total
		finishGrowth(plant, model, unnumbered)
		DateService.onPalmComplete(plant, completedAt)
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
-- بيانات الحفظ (أوقات Unix مطلقة)
------------------------------------------------------------------
function PalmGrowthService.serialize(plant)
	if plant.state == "soil" then
		return { growthStartAt = plant.growthStartAt or Util.now() }
	elseif plant.state == "growing" and plant.growth then
		return {
			startAt = plant.growth.startAt,
			total   = plant.growth.total,
		}
	end
	return nil
end

return PalmGrowthService

--[[
	PalmGrowthService  (ModuleScript)
	المكان: ServerScriptService > Modules > PalmGrowthService

	نظام نمو النخلة:
		• ينسخ الموديل Palm1 من ServerStorage ويضعه في مكان الزراعة.
		• كل البارتات المرقمة مخفية في البداية.
		• يظهر بارت جديد حسب الترتيب الرقمي، والظهور فوري بدون تدريج شفافية.
		• زمن الاكتمال الكامل بين 90 و 120 ثانية، ويُقسّم تلقائياً على عدد البارتات.
		• النخلة مثبتة (Anchored) ولا تسقط ولا تتحرك.
		• يدعم نمو عدة نخلات لعدة لاعبين في نفس الوقت (خيط مستقل لكل نخلة).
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
-- بدء نمو نخلة جديدة لهذه الزراعة
------------------------------------------------------------------
function PalmGrowthService.start(plant)
	if not plant or not plant.alive then return end
	if not palmTemplate then
		warn("[PalmGrowthService] لا يمكن بدء النمو: الموديل غير متوفر")
		return
	end

	local model = palmTemplate:Clone()
	model.Name = Config.PalmModelName

	local numbered, unnumbered = Util.getNumberedParts(model)
	if #numbered == 0 then
		warn("[PalmGrowthService] الموديل لا يحتوي بارتات مرقمة")
		model:Destroy()
		return
	end

	-- تثبيت كامل ثم إخفاء البارتات
	Util.anchorModel(model)
	for _, part in ipairs(numbered) do
		Util.setPartVisible(part, false)
	end
	if Config.Growth.HideUnnumberedParts then
		for _, part in ipairs(unnumbered) do
			Util.setPartVisible(part, false)
		end
	end

	Util.placeModelBottomAt(model, plant.position)

	model:SetAttribute("OwnerUserId", plant.userId)
	model:SetAttribute("PlantId", plant.id)
	model.Parent = plant.container

	plant.model = model
	plant.state = "growing"

	local totalTime = Config.Growth.MinTotalTime
		+ math.random() * (Config.Growth.MaxTotalTime - Config.Growth.MinTotalTime)
	local interval = totalTime / #numbered

	plant.growthTotalTime = totalTime

	-- خيط مستقل لكل نخلة: لا حلقات عامة ولا استهلاك دائم للأداء
	task.spawn(function()
		for index, part in ipairs(numbered) do
			task.wait(interval)

			if not plant.alive or plant.model ~= model or not model.Parent then
				return
			end

			if part.Parent then
				Util.setPartVisible(part, true)
				part.Anchored = true
			end

			plant.growthProgress = index / #numbered
		end

		if not plant.alive or plant.model ~= model or not model.Parent then
			return
		end

		if Config.Growth.HideUnnumberedParts then
			for _, part in ipairs(unnumbered) do
				if part.Parent then
					Util.setPartVisible(part, true)
					part.Anchored = true
				end
			end
		end

		plant.state = "complete"
		model:SetAttribute("Complete", true)

		DateService.onPalmComplete(plant)
	end)
end

return PalmGrowthService

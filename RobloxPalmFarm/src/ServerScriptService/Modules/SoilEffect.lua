--[[
	SoilEffect  (ModuleScript)
	المكان: ServerScriptService > Modules > SoilEffect

	تأثير التربة عند الزراعة:
		• دائرة ترابية واحدة فقط لكل عملية زراعة، بلون بني غامق.
		• الشكل غير مثالي (بيضاوي قليلاً بنسبة عشوائية) لكنه قطعة واحدة.
		• تظهر فوق سطح المزرعة في نفس مكان الزراعة.
		• تبقى 3 ثوانٍ ثم يبدأ لونها بالاختفاء تدريجياً حتى يعود لون الأرض، ثم تُحذف.

	الحماية من التكرار: الدائرة تُنشأ داخل مجلد النخلة نفسها باسم ثابت،
	وإذا كانت موجودة مسبقاً لا تُنشأ دائرة ثانية.
]]

local TweenService = game:GetService("TweenService")

local Config = require(script.Parent.Config)

local SoilEffect = {}

SoilEffect.SoilName = "PalmSoil"

------------------------------------------------------------------
-- إنشاء الدائرة الترابية (واحدة فقط لكل مجلد زراعة)
------------------------------------------------------------------
function SoilEffect.play(parent, position)
	if not parent then
		return nil
	end

	-- منع إنشاء أكثر من دائرة لنفس عملية الزراعة
	local existing = parent:FindFirstChild(SoilEffect.SoilName)
	if existing then
		return existing
	end

	local settings = Config.Soil
	local random = Random.new()

	-- عدم انتظام بسيط: قطر مختلف قليلاً على كل محور
	local diameter = settings.Diameter
	local irregular = settings.Irregularity
	local sizeA = diameter * (1 - random:NextNumber(0, irregular))
	local sizeB = diameter * (1 - random:NextNumber(0, irregular))

	local soil = Instance.new("Part")
	soil.Name = SoilEffect.SoilName
	soil.Shape = Enum.PartType.Cylinder
	-- محور الأسطوانة هو X، لذلك نديرها 90 درجة لتصبح قرصاً مسطحاً
	soil.Size = Vector3.new(settings.Thickness, sizeA, sizeB)
	soil.CFrame = CFrame.new(position.X, position.Y + settings.HeightOffset + settings.Thickness * 0.5, position.Z)
		* CFrame.Angles(0, random:NextNumber(0, math.pi * 2), math.rad(90))
	soil.Anchored = true
	soil.CanCollide = false
	soil.CanTouch = false
	soil.CanQuery = false
	soil.CastShadow = false
	soil.Material = Enum.Material.Ground
	soil.Color = settings.Color
	soil.Transparency = 0
	soil.Parent = parent

	return soil
end

------------------------------------------------------------------
-- اختفاء تدريجي ثم حذف
------------------------------------------------------------------
function SoilEffect.fade(soil, onFinished)
	if not soil or not soil.Parent then
		if onFinished then onFinished() end
		return
	end

	-- منع تشغيل الاختفاء مرتين على نفس الدائرة
	if soil:GetAttribute("Fading") then
		return
	end
	soil:SetAttribute("Fading", true)

	local info = TweenInfo.new(Config.Soil.FadeTime, Enum.EasingStyle.Linear)
	TweenService:Create(soil, info, { Transparency = 1 }):Play()

	task.delay(Config.Soil.FadeTime + 0.1, function()
		if soil and soil.Parent then
			soil:Destroy()
		end
		if onFinished then
			onFinished()
		end
	end)
end

return SoilEffect

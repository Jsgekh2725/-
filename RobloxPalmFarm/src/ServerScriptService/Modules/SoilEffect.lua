--[[
	SoilEffect  (ModuleScript)
	المكان: ServerScriptService > Modules > SoilEffect

	تأثير التربة عند الزراعة:
		• دائرة ترابية صغيرة بلون بني غامق، غير مكتملة وغير مثالية.
		• تظهر فوق سطح المزرعة في نفس مكان الضغط.
		• تبقى 3 ثوانٍ ثم يبدأ لونها بالاختفاء تدريجياً حتى يعود لون الأرض.
	الدالة play تعيد الموديل، ودالة fade تتولى الاختفاء ثم الحذف.
]]

local TweenService = game:GetService("TweenService")

local Config = require(script.Parent.Config)

local SoilEffect = {}

------------------------------------------------------------------
-- إنشاء الدائرة الترابية
------------------------------------------------------------------
function SoilEffect.play(parent, position, surfacePart)
	local soil = Instance.new("Model")
	soil.Name = "PalmSoil"

	local settings = Config.Soil
	local baseY = position.Y + settings.HeightOffset
	local random = Random.new()

	local count = settings.PatchCount
	for index = 1, count do
		-- توزيع القطع على شكل دائرة غير منتظمة مع فراغات عشوائية
		if random:NextNumber() >= settings.MissingChance then
			local angle = (index / count) * math.pi * 2 + random:NextNumber(-0.25, 0.25)
			local distance = settings.Radius * math.sqrt(random:NextNumber(0.05, 1))
			local offset = Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)

			local patch = Instance.new("Part")
			patch.Name = "SoilPatch"
			patch.Shape = Enum.PartType.Cylinder
			local diameter = random:NextNumber(0.7, 1.7)
			patch.Size = Vector3.new(0.08, diameter, diameter)
			-- تدوير الأسطوانة لتصبح قرصاً مسطحاً على الأرض
			patch.CFrame = CFrame.new(position.X + offset.X, baseY, position.Z + offset.Z)
				* CFrame.Angles(0, random:NextNumber(0, math.pi * 2), math.rad(90))
			patch.Anchored = true
			patch.CanCollide = false
			patch.CanTouch = false
			patch.CanQuery = false
			patch.CastShadow = false
			patch.Material = Enum.Material.Ground
			patch.Color = settings.Color:Lerp(Color3.fromRGB(40, 25, 12), random:NextNumber(0, 0.5))
			patch.Transparency = random:NextNumber(0, 0.15)
			patch.Parent = soil
		end
	end

	-- ضمان وجود قطعة واحدة على الأقل
	if #soil:GetChildren() == 0 then
		local patch = Instance.new("Part")
		patch.Name = "SoilPatch"
		patch.Shape = Enum.PartType.Cylinder
		patch.Size = Vector3.new(0.08, 1.4, 1.4)
		patch.CFrame = CFrame.new(position.X, baseY, position.Z) * CFrame.Angles(0, 0, math.rad(90))
		patch.Anchored = true
		patch.CanCollide = false
		patch.CanQuery = false
		patch.Material = Enum.Material.Ground
		patch.Color = settings.Color
		patch.Parent = soil
	end

	soil.PrimaryPart = soil:FindFirstChildWhichIsA("BasePart")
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

	local info = TweenInfo.new(Config.Soil.FadeTime, Enum.EasingStyle.Linear)
	for _, patch in ipairs(soil:GetChildren()) do
		if patch:IsA("BasePart") then
			TweenService:Create(patch, info, { Transparency = 1 }):Play()
		end
	end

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

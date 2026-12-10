--[[
	Environment (ModuleScript)
	المكان: ReplicatedStorage > CinematicModules > Environment

	يبني ساحة المعركة + الإضاءة السينمائية (وقت الغروب الذهبي)
	ويحفظ إعدادات الإضاءة الأصلية ويرجعها بعد النهاية.
]]

local Lighting = game:GetService("Lighting")

local Util = require(script.Parent.Util)

local Env = {}
local V = Vector3.new
local rad = math.rad

local saved = nil
local LIGHT_PROPS = {
	"Brightness", "ClockTime", "Ambient", "OutdoorAmbient", "ExposureCompensation",
	"EnvironmentDiffuseScale", "EnvironmentSpecularScale", "GlobalShadows", "ColorShift_Top", "ShadowSoftness",
}

---------------------------------------------------------------------
-- الإضاءة
---------------------------------------------------------------------
function Env.setupLighting()
	saved = { props = {}, disabled = {} }
	for _, k in ipairs(LIGHT_PROPS) do
		saved.props[k] = Lighting[k]
	end
	-- نطفي مؤثرات المكان الأصلية مؤقتاً
	for _, c in ipairs(Lighting:GetChildren()) do
		if c:IsA("PostEffect") or c:IsA("Atmosphere") then
			if c.ClassName ~= "Atmosphere" then
				if c.Enabled then
					table.insert(saved.disabled, c)
					c.Enabled = false
				end
			else
				c.Parent = nil
				table.insert(saved.disabled, c)
			end
		end
	end

	Lighting.ClockTime = 17.4
	Lighting.Brightness = 2.6
	Lighting.Ambient = Color3.fromRGB(70, 62, 78)
	Lighting.OutdoorAmbient = Color3.fromRGB(120, 110, 130)
	Lighting.ExposureCompensation = 0.1
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.25
	Lighting.ColorShift_Top = Color3.fromRGB(255, 220, 170)

	local fx = {}
	fx.atmosphere = Util.create("Atmosphere", {
		Name = "CineAtmosphere", Density = 0.32, Offset = 0.15, Color = Color3.fromRGB(230, 200, 170),
		Decay = Color3.fromRGB(120, 90, 110), Glare = 0.4, Haze = 1.6,
	}, Lighting)
	fx.bloom = Util.create("BloomEffect", { Name = "CineBloom", Intensity = 0.9, Size = 32, Threshold = 1.4 }, Lighting)
	fx.cc = Util.create("ColorCorrectionEffect", {
		Name = "CineCC", Contrast = 0.14, Saturation = 0.16, Brightness = 0.02, TintColor = Color3.fromRGB(255, 244, 230),
	}, Lighting)
	fx.rays = Util.create("SunRaysEffect", { Name = "CineRays", Intensity = 0.08, Spread = 0.8 }, Lighting)
	fx.dof = Util.create("DepthOfFieldEffect", {
		Name = "CineDOF", Enabled = false, FarIntensity = 0.25, FocusDistance = 20, InFocusRadius = 25, NearIntensity = 0.4,
	}, Lighting)
	Env.fx = fx
	return fx
end

-- أجواء حسب المشهد
function Env.mood(name, dur)
	local fx = Env.fx
	if not fx then
		return
	end
	dur = dur or 1.5
	if name == "golden" then
		Util.tween(fx.cc, { TintColor = Color3.fromRGB(255, 244, 230), Saturation = 0.16, Contrast = 0.14 }, dur)
		Util.tween(fx.atmosphere, { Color = Color3.fromRGB(230, 200, 170), Density = 0.32 }, dur)
		Util.tween(Lighting, { ClockTime = 17.4, Brightness = 2.6 }, dur)
	elseif name == "frozen" then
		Util.tween(fx.cc, { TintColor = Color3.fromRGB(220, 238, 255), Saturation = 0.05, Contrast = 0.16 }, dur)
		Util.tween(fx.atmosphere, { Color = Color3.fromRGB(200, 225, 245), Density = 0.4 }, dur)
		Util.tween(Lighting, { ClockTime = 16.8, Brightness = 2.3 }, dur)
	elseif name == "doom" then
		Util.tween(fx.cc, { TintColor = Color3.fromRGB(255, 215, 170), Saturation = 0.28, Contrast = 0.26, Brightness = -0.02 }, dur)
		Util.tween(fx.atmosphere, { Color = Color3.fromRGB(200, 120, 70), Decay = Color3.fromRGB(90, 40, 30), Density = 0.42 }, dur)
		Util.tween(Lighting, { ClockTime = 17.9, Brightness = 2.1 }, dur)
	elseif name == "victory" then
		Util.tween(fx.cc, { TintColor = Color3.fromRGB(255, 240, 210), Saturation = 0.22, Contrast = 0.18, Brightness = 0.03 }, dur)
		Util.tween(fx.atmosphere, { Color = Color3.fromRGB(240, 200, 150), Decay = Color3.fromRGB(130, 90, 100), Density = 0.3 }, dur)
		Util.tween(Lighting, { ClockTime = 17.6, Brightness = 2.7 }, dur)
	end
end

function Env.restoreLighting()
	if not saved then
		return
	end
	for k, v in pairs(saved.props) do
		pcall(function()
			Lighting[k] = v
		end)
	end
	for _, name in ipairs({ "CineAtmosphere", "CineBloom", "CineCC", "CineRays", "CineDOF" }) do
		local c = Lighting:FindFirstChild(name)
		if c then
			c:Destroy()
		end
	end
	for _, c in ipairs(saved.disabled) do
		if c:IsA("Atmosphere") then
			c.Parent = Lighting
		else
			c.Enabled = true
		end
	end
	saved = nil
	Env.fx = nil
end

---------------------------------------------------------------------
-- الساحة
---------------------------------------------------------------------
function Env.build(origin)
	local folder = Instance.new("Folder")
	folder.Name = "CinematicArena"
	local O = origin
	local function P(props)
		local p = Util.part(props, folder)
		p.CastShadow = props.CastShadow ~= false
		return p
	end

	-- الأرض
	P({ Name = "Ground", Size = V(900, 4, 900), CFrame = CFrame.new(O + V(0, -2, 0)), Color = Color3.fromRGB(96, 128, 78), Material = Enum.Material.Grass })
	-- حلبة حجرية دائرية
	P({ Name = "ArenaRing", Shape = Enum.PartType.Cylinder, Size = V(0.4, 132, 132), CFrame = CFrame.new(O + V(0, -0.15, 0)) * CFrame.Angles(0, 0, rad(90)), Color = Color3.fromRGB(150, 140, 128), Material = Enum.Material.Slate })
	P({ Name = "ArenaInner", Shape = Enum.PartType.Cylinder, Size = V(0.42, 120, 120), CFrame = CFrame.new(O + V(0, -0.14, 0)) * CFrame.Angles(0, 0, rad(90)), Color = Color3.fromRGB(176, 164, 148), Material = Enum.Material.Cobblestone })
	-- خطوط زخرفية بالوسط: نصف ذهبي ونصف جليدي
	P({ Name = "CenterGold", Size = V(2, 0.1, 50), CFrame = CFrame.new(O + V(0, 0.02, 30)), Color = Color3.fromRGB(255, 196, 60), Material = Enum.Material.Neon, CastShadow = false })
	P({ Name = "CenterIce", Size = V(2, 0.1, 50), CFrame = CFrame.new(O + V(0, 0.02, -30)), Color = Color3.fromRGB(120, 200, 255), Material = Enum.Material.Neon, CastShadow = false })

	-- أعمدة حول الحلبة
	for i = 0, 15 do
		local a = (i / 16) * math.pi * 2
		local pos = O + V(math.cos(a) * 70, 0, math.sin(a) * 70)
		local gold = math.sin(a) > 0
		local h = 14 + (i % 2) * 4
		P({ Size = V(4, h, 4), CFrame = CFrame.new(pos + V(0, h / 2, 0)), Color = Color3.fromRGB(120, 112, 104), Material = Enum.Material.Slate })
		P({ Size = V(5, 1.2, 5), CFrame = CFrame.new(pos + V(0, h + 0.6, 0)), Color = Color3.fromRGB(90, 84, 78), Material = Enum.Material.Slate })
		local orb = P({ Shape = Enum.PartType.Ball, Size = V(2.4, 2.4, 2.4), CFrame = CFrame.new(pos + V(0, h + 2.4, 0)), Color = gold and Color3.fromRGB(255, 196, 60) or Color3.fromRGB(110, 195, 255), Material = Enum.Material.Neon, CastShadow = false })
		local l = Instance.new("PointLight")
		l.Color = orb.Color
		l.Range = 16
		l.Brightness = 1.5
		l.Parent = orb
		P({ Size = V(5.5, 1, 5.5), CFrame = CFrame.new(pos + V(0, 0.5, 0)), Color = Color3.fromRGB(100, 94, 88), Material = Enum.Material.Slate })
	end

	-- صخور
	local rng = Random.new(77)
	for _ = 1, 40 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(80, 200)
		local s = rng:NextNumber(3, 12)
		P({ Size = V(s * rng:NextNumber(1, 1.8), s * rng:NextNumber(0.6, 1.2), s), CFrame = CFrame.new(O + V(math.cos(a) * d, s * 0.3, math.sin(a) * d)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)), Color = Color3.fromRGB(118, 112, 106), Material = Enum.Material.Rock })
	end

	-- أشجار صنوبر
	for _ = 1, 55 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(95, 260)
		local pos = O + V(math.cos(a) * d, 0, math.sin(a) * d)
		local h = rng:NextNumber(18, 34)
		P({ Size = V(2, h * 0.4, 2), CFrame = CFrame.new(pos + V(0, h * 0.2, 0)), Color = Color3.fromRGB(90, 62, 40), Material = Enum.Material.Wood })
		for k = 0, 3 do
			local w = (h * 0.42) * (1 - k * 0.22)
			local snowy = d > 150
			P({ Size = V(w, h * 0.22, w), CFrame = CFrame.new(pos + V(0, h * 0.3 + k * h * 0.17, 0)) * CFrame.Angles(0, rad(45 * k), 0), Color = snowy and Color3.fromRGB(220, 232, 240) or Color3.fromRGB(46, 92, 58), Material = snowy and Enum.Material.Snow or Enum.Material.Grass })
		end
	end

	-- جبال بعيدة
	for i = 0, 13 do
		local a = (i / 14) * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
		local d = rng:NextNumber(380, 430)
		local h = rng:NextNumber(110, 200)
		local w = rng:NextNumber(150, 230)
		local pos = O + V(math.cos(a) * d, 0, math.sin(a) * d)
		local cf = CFrame.lookAt(pos, O) * CFrame.Angles(rad(rng:NextNumber(-6, 6)), 0, 0)
		local m = Util.part({ Size = V(w, h, w * 0.8), CFrame = cf * CFrame.new(0, h * 0.25, 0) * CFrame.Angles(0, rad(45), rad(45)), Color = Color3.fromRGB(110, 104, 120), Material = Enum.Material.Rock, CastShadow = false }, folder)
		local cap = Util.part({ Size = m.Size * 0.32, CFrame = m.CFrame * CFrame.new(m.Size.X * 0.34, m.Size.Y * 0.34, 0), Color = Color3.fromRGB(240, 245, 255), Material = Enum.Material.Snow, CastShadow = false }, folder)
		cap.Size = V(m.Size.X * 0.32, m.Size.Y * 0.32, m.Size.Z * 1.01)
	end

	folder.Parent = workspace
	Env.folder = folder
	Env.origin = O
	Env.groundY = O.Y
	return folder
end

function Env.destroy()
	if Env.folder then
		Env.folder:Destroy()
		Env.folder = nil
	end
end

return Env

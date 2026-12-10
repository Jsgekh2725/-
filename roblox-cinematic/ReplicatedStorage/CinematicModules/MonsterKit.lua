--[[
	MonsterKit (ModuleScript)
	المكان: ReplicatedStorage > CinematicModules > MonsterKit

	أدوات مشتركة لبناء الوحوش العملاقة:
	- هيكل عظمي بنفس أسماء مفاصل R6 (حتى يشتغل نظام Rig عليهم)
	- قطع تفاصيل ملحومة بإحداثيات محلية
	- عملات، كريستالات ثلج، شقوق متوهجة
	- وضعيات (Poses) الوحوش
]]

local Util = require(script.Parent.Util)

local Kit = {}
local V = Vector3.new
local rad = math.rad

---------------------------------------------------------------------
-- الهيكل
---------------------------------------------------------------------
-- d: legH, legW, legD, hipX, torsoW, torsoH, torsoD, headS, armW, armL, neckGap, color, mat
function Kit.skeleton(name, d)
	local model = Instance.new("Model")
	model.Name = name
	local function P(props)
		local p = Util.part(props, model)
		p.Material = props.Material or d.mat
		p.Color = props.Color or d.color
		return p
	end
	local yHip = d.legH
	local yTorso = d.legH + d.torsoH / 2
	local yTop = d.legH + d.torsoH
	local hs = d.headS

	local root = Util.part({ Name = "Root", Size = V(1, 1, 1), Transparency = 1, CFrame = CFrame.new(0, yTorso, 0) }, model)
	local torso = P({ Name = "Torso", Size = V(d.torsoW, d.torsoH, d.torsoD), CFrame = CFrame.new(0, yTorso, 0), Anchored = false })
	local head = P({ Name = "Head", Size = V(hs, hs * 0.9, hs), CFrame = CFrame.new(0, yTop + d.neckGap + hs * 0.45, -0.4), Anchored = false })
	local ax = d.torsoW / 2 + d.armW / 2 + 0.2
	local ys = yTop - d.armW * 0.55
	local armY = ys - d.armL / 2 + d.armW / 2
	local ra = P({ Name = "RightArm", Size = V(d.armW, d.armL, d.armW), CFrame = CFrame.new(ax, armY, 0), Anchored = false })
	local la = P({ Name = "LeftArm", Size = V(d.armW, d.armL, d.armW), CFrame = CFrame.new(-ax, armY, 0), Anchored = false })
	local rl = P({ Name = "RightLeg", Size = V(d.legW, d.legH, d.legD), CFrame = CFrame.new(d.hipX, d.legH / 2, 0), Anchored = false })
	local ll = P({ Name = "LeftLeg", Size = V(d.legW, d.legH, d.legD), CFrame = CFrame.new(-d.hipX, d.legH / 2, 0), Anchored = false })
	local jh = hs * 0.3
	local jaw = P({
		Name = "Jaw",
		Size = V(hs * 0.78, jh, hs * 0.75),
		CFrame = head.CFrame * CFrame.new(0, -hs * 0.45 - jh * 0.35, -hs * 0.14),
		Anchored = false,
	})

	local joints = {
		Root = Util.motor("Root", root, torso, V(0, yTorso, 0)),
		Neck = Util.motor("Neck", torso, head, V(0, yTop, -0.4)),
		RS = Util.motor("RS", torso, ra, V(ax, ys, 0)),
		LS = Util.motor("LS", torso, la, V(-ax, ys, 0)),
		RH = Util.motor("RH", torso, rl, V(d.hipX, yHip, 0)),
		LH = Util.motor("LH", torso, ll, V(-d.hipX, yHip, 0)),
		Jaw = Util.motor("Jaw", head, jaw, (jaw.CFrame * CFrame.new(0, jh / 2, hs * 0.35)).Position),
	}
	root.PivotOffset = root.CFrame:Inverse()
	model.PrimaryPart = root
	return model, {
		root = root, torso = torso, head = head, jaw = jaw,
		ra = ra, la = la, rl = rl, ll = ll,
	}, joints
end

---------------------------------------------------------------------
-- تفاصيل
---------------------------------------------------------------------
-- قطعة ملحومة بإحداثيات محلية للطرف
function Kit.D(limb, size, localCF, color, mat, extra)
	local p = Util.part({
		Size = size,
		Color = color or limb.Color,
		Material = mat or limb.Material,
		Anchored = false,
		CFrame = limb.CFrame * localCF,
	}, limb.Parent)
	if extra then
		for k, v in pairs(extra) do
			p[k] = v
		end
	end
	Util.weld(limb, p)
	return p
end

-- اسطوانة محلية بين نقطتين
function Kit.CL(limb, a, b, thick, color, mat, extra)
	local wa, wb = limb.CFrame * a, limb.CFrame * b
	local p = Util.cylinder(wa, wb, thick, { Color = color or limb.Color, Material = mat or limb.Material, Anchored = false }, limb.Parent)
	if extra then
		for k, v in pairs(extra) do
			p[k] = v
		end
	end
	Util.weld(limb, p)
	return p
end

-- مكعب ممدود محلي بين نقطتين (قرون/أشواك)
function Kit.BM(limb, a, b, w, color, mat, extra)
	local wa, wb = limb.CFrame * a, limb.CFrame * b
	local p = Util.beam(wa, wb, w, w, { Color = color or limb.Color, Material = mat or limb.Material, Anchored = false }, limb.Parent)
	if extra then
		for k, v in pairs(extra) do
			p[k] = v
		end
	end
	Util.weld(limb, p)
	return p
end

-- كرة
function Kit.ball(limb, localPos, size, color, mat, transparency)
	local p = Kit.D(limb, V(size, size, size), CFrame.new(localPos), color, mat)
	p.Shape = Enum.PartType.Ball
	p.Transparency = transparency or 0
	return p
end

-- عملة على سطح (normal: اتجاه السطح المحلي)
function Kit.coin(limb, localPos, normal, r, color, rimColor, neonColor)
	local up = math.abs(normal.Y) > 0.9 and Vector3.zAxis or Vector3.yAxis
	local base = CFrame.lookAt(localPos, localPos + normal, up) * CFrame.Angles(0, math.pi / 2, 0)
	local coin = Kit.D(limb, V(r * 0.28, r * 2, r * 2), base * CFrame.Angles(Util.rand(0, 6.28), 0, 0), color, Enum.Material.Foil)
	coin.Shape = Enum.PartType.Cylinder
	if rimColor then
		local rim = Kit.D(limb, V(r * 0.2, r * 2.3, r * 2.3), base * CFrame.new(-r * 0.06, 0, 0), rimColor, Enum.Material.Metal)
		rim.Shape = Enum.PartType.Cylinder
	end
	if neonColor then
		Kit.D(limb, V(r * 0.3, r * 0.75, r * 0.75), base * CFrame.new(r * 0.08, 0, 0) * CFrame.Angles(rad(15), 0, 0), neonColor, Enum.Material.Neon)
	end
	return coin
end

-- عملات عشوائية على أسطح طرف
function Kit.scatterCoins(limb, count, rMin, rMax, colors)
	local s = limb.Size
	local normals = { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1) }
	local list = {}
	for _ = 1, count do
		local n = normals[Util.randInt(1, 4)]
		local r = Util.rand(rMin, rMax)
		local pos
		if n.X ~= 0 then
			pos = V(n.X * (s.X / 2 + r * 0.05), Util.rand(-0.42, 0.42) * s.Y, Util.rand(-0.38, 0.38) * s.Z)
		else
			pos = V(Util.rand(-0.38, 0.38) * s.X, Util.rand(-0.42, 0.42) * s.Y, n.Z * (s.Z / 2 + r * 0.05))
		end
		local c = Kit.coin(limb, pos, n, r, colors[Util.randInt(1, #colors)])
		table.insert(list, c)
	end
	return list
end

-- شقوق متوهجة مخفية (تظهر عند الهزيمة)
function Kit.cracks(limb, count, color, list)
	local s = limb.Size
	for _ = 1, count do
		local face = Util.randInt(1, 4)
		local len = Util.rand(0.25, 0.55) * math.max(s.X, s.Y)
		local cf
		if face == 1 then
			cf = CFrame.new(Util.rand(-0.35, 0.35) * s.X, Util.rand(-0.35, 0.35) * s.Y, -s.Z / 2 - 0.06)
		elseif face == 2 then
			cf = CFrame.new(Util.rand(-0.35, 0.35) * s.X, Util.rand(-0.35, 0.35) * s.Y, s.Z / 2 + 0.06)
		elseif face == 3 then
			cf = CFrame.new(s.X / 2 + 0.06, Util.rand(-0.35, 0.35) * s.Y, Util.rand(-0.35, 0.35) * s.Z) * CFrame.Angles(0, rad(90), 0)
		else
			cf = CFrame.new(-s.X / 2 - 0.06, Util.rand(-0.35, 0.35) * s.Y, Util.rand(-0.35, 0.35) * s.Z) * CFrame.Angles(0, rad(90), 0)
		end
		local rot = Util.rand(0, 180)
		-- شق متعرج من 3 قطع
		local seg = len / 3
		local x, y = 0, 0
		local a = rot
		for i = 1, 3 do
			a += Util.rand(-35, 35)
			local piece = Kit.D(limb, V(Util.rand(0.22, 0.4), seg, 0.12), cf * CFrame.new(x, y, 0) * CFrame.Angles(0, 0, rad(a)) * CFrame.new(0, seg / 2, 0), color, Enum.Material.Neon)
			piece.Transparency = 1
			piece.CastShadow = false
			piece:SetAttribute("Order", i)
			table.insert(list, piece)
			x += -math.sin(rad(a)) * seg
			y += math.cos(rad(a)) * seg
		end
	end
end

-- كريستالة ثلج (منشور ماسي + قلب متوهج)
function Kit.crystal(limb, localPos, dir, w, len, list, colors)
	dir = dir.Unit
	local up = math.abs(dir.Y) > 0.95 and Vector3.zAxis or Vector3.yAxis
	local cf = CFrame.lookAt(localPos, localPos + dir, up) * CFrame.new(0, 0, -len * 0.4) * CFrame.Angles(0, 0, rad(45))
	local c = Kit.D(limb, V(w, w, len), cf, colors.Ice, Enum.Material.Glass, { Transparency = 0.15, Reflectance = 0.25, CastShadow = false })
	local core = Kit.D(limb, V(w * 0.38, w * 0.38, len * 0.8), cf, colors.IceGlow, Enum.Material.Neon, { CastShadow = false })
	local tip = Kit.D(limb, V(w * 0.7, w * 0.7, w * 0.7), cf * CFrame.new(0, 0, -len / 2) * CFrame.Angles(rad(45), rad(45), 0), colors.Ice, Enum.Material.Glass, { Transparency = 0.15, Reflectance = 0.25, CastShadow = false })
	if list then
		table.insert(list, c)
		table.insert(list, core)
		table.insert(list, tip)
	end
	return c, core
end

function Kit.crystalCluster(limb, localPos, dir, count, minL, maxL, list, colors)
	for _ = 1, count do
		local jitter = V(Util.rand(-1, 1), Util.rand(-0.6, 0.6), Util.rand(-1, 1))
		local d = (dir.Unit + jitter * 0.55)
		local l = Util.rand(minL, maxL)
		Kit.crystal(limb, localPos + jitter * 0.8, d, l * Util.rand(0.22, 0.32), l, list, colors)
	end
end

function Kit.light(parent, color, range, brightness, list)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
	if list then
		table.insert(list, l)
	end
	return l
end

function Kit.emitter(parent, o)
	local e = Instance.new("ParticleEmitter")
	e.Texture = o.texture or "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(o.c0, o.c1 or o.c0)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.s0 or 1), NumberSequenceKeypoint.new(1, o.s1 or 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.t0 or 0), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(o.life or 1, (o.life or 1) * 1.5)
	e.Speed = NumberRange.new(o.speed or 2, (o.speed or 2) * 1.5)
	e.Rate = o.rate or 10
	e.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	e.Acceleration = o.accel or Vector3.zero
	e.LightEmission = o.light or 0.6
	e.Drag = o.drag or 0
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-60, 60)
	if o.surface then
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	end
	if o.volume then
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	end
	if o.dir then
		e.EmissionDirection = o.dir
	end
	e.Parent = parent
	Util.registerEmitter(e)
	return e
end

---------------------------------------------------------------------
-- وضعيات الوحوش
---------------------------------------------------------------------
Kit.Poses = {
	rest = {},
	crouch = { Root = V(-30, 0, 0), RH = V(30, 0, 0), LH = V(30, 0, 0), RootPos = V(0, -2.5, 0.8), RS = V(40, 0, 12), LS = V(40, 0, -12), Neck = V(-30, 0, 0) },
	rise = { Root = V(-14, 0, 0), RH = V(14, 0, 0), LH = V(14, 0, 0), RootPos = V(0, -0.8, 0), RS = V(20, 0, 20), LS = V(20, 0, -20), Neck = V(-10, 0, 0) },
	roar = { Neck = V(28, 0, 0), Jaw = V(-38, 0, 0), RS = V(25, 0, 58), LS = V(25, 0, -58), Root = V(10, 0, 0), RH = V(-10, 0, 0), LH = V(-10, 0, 0) },
	flex = { RS = V(0, 0, 105), LS = V(0, 0, -105), Root = V(8, 0, 0), Neck = V(22, 0, 0), Jaw = V(-34, 0, 0), RH = V(-8, 0, 10), LH = V(-8, 0, -10) },
	raise = { RS = V(172, 0, 8), LS = V(-25, 0, -22), Root = V(14, 22, 0), Neck = V(10, -12, 0), RH = V(-14, -22, 4), LH = V(-10, -22, -6), Jaw = V(-12, 0, 0) },
	slam = { Root = V(-36, -16, 0), RS = V(-12, 0, 6), LS = V(-30, 0, -25), RH = V(40, 16, 8), LH = V(32, 16, -8), RootPos = V(0, -1.6, 0.6), Neck = V(28, 0, 0), Jaw = V(-18, 0, 0) },
	surprised = { Root = V(10, 0, 0), Neck = V(6, 0, 0), RS = V(32, 0, 26), LS = V(22, 0, -22), RH = V(-10, 0, 0), LH = V(-10, 0, 0), Jaw = V(-14, 0, 0) },
	lookDown = { Neck = V(-30, 0, 0), Root = V(-10, 0, 0), RH = V(10, 0, 0), LH = V(10, 0, 0), RS = V(8, 0, 10), LS = V(8, 0, -10) },
	hurt = { Root = V(18, 0, -8), Neck = V(22, 0, 10), RS = V(40, 0, 52), LS = V(30, 0, -62), Jaw = V(-26, 0, 0), RH = V(-18, 0, 0), LH = V(-10, 0, 0) },
	lying = { RS = V(0, 0, 50), LS = V(0, 0, -50), RH = V(0, 0, 10), LH = V(0, 0, -10) },
	pushUp = { Root = V(-25, 0, 0), RS = V(-55, 0, 25), LS = V(-55, 0, -25), RH = V(25, 0, 10), LH = V(25, 0, -10), Neck = V(-10, 0, 0) },
	kneel = { RH = V(-80, 0, 6), LH = V(-80, 0, -6), RootPos = V(0, -6, 0.5), Root = V(-12, 0, 0), RS = V(8, 0, 14), LS = V(8, 0, -14), Neck = V(-28, 0, 0) },
	kneelWeak = { RH = V(-80, 0, 6), LH = V(-80, 0, -6), RootPos = V(0, -6.2, 0.5), Root = V(-30, 0, 8), RS = V(0, 0, 6), LS = V(0, 0, -4), Neck = V(-40, 0, 12), Jaw = V(-20, 0, 0) },
	sweepWind = { Root = V(0, -55, 0), RS = V(-10, 0, 88), LS = V(22, 0, -22), RH = V(0, 55, 0), LH = V(0, 55, 0), Neck = V(0, 35, 0) },
	sweepHit = { Root = V(-6, 58, 0), RS = V(88, 0, -38), LS = V(-22, 0, -32), RH = V(0, -58, 0), LH = V(0, -58, 0), Neck = V(0, -25, 0) },
	chargeRun = { Root = V(-24, 0, 0), RS = V(-40, 0, 22), LS = V(-40, 0, -22), Neck = V(22, 0, 0), RH = V(24, 0, 0), LH = V(24, 0, 0), Jaw = V(-20, 0, 0) },
	tackle = { Root = V(-30, 32, 0), RS = V(70, 0, 40), LS = V(-55, 0, -20), Neck = V(18, -20, 0), RH = V(34, -32, 0), LH = V(24, -32, 0), Jaw = V(-30, 0, 0) },
	loom = { Root = V(-18, 0, 0), Neck = V(-20, 0, 0), RS = V(22, 0, 22), LS = V(22, 0, -22), RH = V(18, 0, 0), LH = V(18, 0, 0) },
	-- الشجرة
	treeRise = { Root = V(-20, 0, 0), Neck = V(-25, 0, 0), RS = V(30, 0, 38), LS = V(30, 0, -38), RH = V(20, 0, 0), LH = V(20, 0, 0) },
	treeRoar = { Neck = V(30, 0, 0), Jaw = V(-42, 0, 0), RS = V(40, 0, 72), LS = V(40, 0, -72), Root = V(12, 0, 0), RH = V(-12, 0, 0), LH = V(-12, 0, 0) },
	swingWind = { Root = V(0, -50, 0), RS = V(-15, 0, 95), LS = V(25, 0, -25), RH = V(0, 50, 0), LH = V(0, 50, 0), Neck = V(0, 30, 0), Jaw = V(-10, 0, 0) },
	swingHit = { Root = V(-4, 56, 0), RS = V(90, 0, -30), LS = V(-20, 0, -35), RH = V(0, -56, 0), LH = V(0, -56, 0), Neck = V(0, -25, 0), Jaw = V(-25, 0, 0) },
	block = { RS = V(95, 0, -48), LS = V(95, 0, 48), Root = V(-8, 0, 0), RH = V(8, 0, 0), LH = V(8, 0, 0), Neck = V(-12, 0, 0) },
	rootUp = { RS = V(165, 0, 22), LS = V(165, 0, -22), Root = V(10, 0, 0), Neck = V(15, 0, 0), RH = V(-10, 0, 0), LH = V(-10, 0, 0), Jaw = V(-30, 0, 0) },
	rootSlam = { RS = V(35, 0, 10), LS = V(35, 0, -10), Root = V(-25, 0, 0), RH = V(25, 0, 0), LH = V(25, 0, 0), Neck = V(18, 0, 0), RootPos = V(0, -1.5, 0), Jaw = V(-30, 0, 0) },
	weakened = { Root = V(-20, 0, 10), Neck = V(-30, 0, 8), RS = V(10, 0, 10), LS = V(5, 0, -5), RootPos = V(0, -1, 0), RH = V(20, 0, 0), LH = V(20, 0, 0) },
	victory = { RS = V(150, 0, 40), LS = V(150, 0, -40), Neck = V(25, 0, 0), Jaw = V(-32, 0, 0), Root = V(8, 0, 0) },
}

return Kit

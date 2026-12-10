--[[
	MonsterTree (ModuleScript)
	المكان: ReplicatedStorage > CinematicModules > MonsterTree

	وحش شجرة الثلج العملاق (Giant Frozen Tree Creature) - مستوحى من الكونسبت:
	لحاء خشبي، أغصان مغطاة بالثلج، قرون أغصان، كريستالات ثلج زرقاء متوهجة،
	جذور ضخمة، أوراق جليدية، ضباب بارد حول القاعدة.

	MonsterTree.build(parent, cf) → Rig
]]

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Rig = require(script.Parent.Rig)
local Kit = require(script.Parent.MonsterKit)

local MonsterTree = {}

local V = Vector3.new
local CF = CFrame.new
local rad = math.rad
local D, CL = Kit.D, Kit.CL

function MonsterTree.build(parent, cf)
	local C = Config.Colors
	local WOOD = Enum.Material.Wood
	local SNOW = Enum.Material.Snow
	local NEON = Enum.Material.Neon
	local GLASS = Enum.Material.Glass
	local leafColor = Color3.fromRGB(170, 225, 255)

	local d = {
		legH = 11, legW = 5.4, legD = 5.4, hipX = 3.4,
		torsoW = 11, torsoH = 13, torsoD = 8,
		headS = 5.8, armW = 3.6, armL = 17, neckGap = 0.3,
		color = C.Bark, mat = WOOD,
	}
	local model, P, joints = Kit.skeleton("SnowTreeMonster", d)
	local torso, head, jaw = P.torso, P.head, P.jaw
	jaw.Color = C.BarkDark

	local refs = { eyes = {}, glow = {}, crystals = {}, lights = {}, branches = {}, snow = {}, emitters = {}, leaves = {} }

	local function barkStrips(limb, n, faceZ)
		local s = limb.Size
		for _ = 1, n do
			local col = (Util.rand(0, 1) > 0.5) and C.BarkDark or C.BarkLight
			local z = faceZ * (s.Z / 2 + 0.25)
			D(limb, V(Util.rand(0.7, 1.3), s.Y * Util.rand(0.6, 0.95), 0.8),
				CF(Util.rand(-0.4, 0.4) * s.X, Util.rand(-0.1, 0.1) * s.Y, z) * CFrame.Angles(0, 0, rad(Util.rand(-7, 7))), col, WOOD)
		end
	end
	local function snowLump(limb, pos, size)
		local b = Kit.ball(limb, pos, size, C.Snow, SNOW)
		table.insert(refs.snow, b)
		return b
	end
	local function leaves(limb, pos, size)
		for _ = 1, 3 do
			local l = Kit.ball(limb, pos + V(Util.rand(-1, 1), Util.rand(-0.5, 0.8), Util.rand(-1, 1)) * size * 0.5,
				size * Util.rand(0.6, 1), leafColor, GLASS, 0.3)
			l.CastShadow = false
			table.insert(refs.leaves, l)
		end
	end

	-----------------------------------------------------------------
	-- الجذع
	-----------------------------------------------------------------
	barkStrips(torso, 9, -1)
	barkStrips(torso, 6, 1)
	for _, sx in ipairs({ -1, 1 }) do
		D(torso, V(0.8, 11, 6), CF(sx * 5.7, 0, 0) * CFrame.Angles(0, 0, rad(sx * 4)), C.BarkDark, WOOD)
		D(torso, V(4.6, 1.2, 7.4), CF(sx * 3.4, 6.9, 0), C.Snow, SNOW)           -- ثلج الكتف
		snowLump(torso, V(sx * 4.4, 7.3, -1.2), 2.6)
		snowLump(torso, V(sx * 2.6, 7.1, 1.8), 2.0)
	end
	-- قلب كريستالي في الصدر
	D(torso, V(3.8, 3.8, 0.7), CF(0, 2.6, -4.15) * CFrame.Angles(0, 0, rad(45)), C.BarkDark, WOOD)
	local heart = D(torso, V(2.3, 2.3, 0.9), CF(0, 2.6, -4.35) * CFrame.Angles(0, 0, rad(45)), C.IceGlow, NEON)
	table.insert(refs.glow, heart)
	refs.heart = heart
	Kit.light(heart, C.IceGlow, 28, 3, refs.lights)
	local knot = D(torso, V(0.5, 1.7, 1.7), CF(2.8, -3.2, -4.2) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(35, 22, 15), WOOD)
	knot.Shape = Enum.PartType.Cylinder
	-- عناقيد كريستال
	Kit.crystalCluster(torso, V(0, 3, 4), V(0, 0.6, 1), 7, 2.5, 6.5, refs.crystals, C)
	Kit.crystalCluster(torso, V(4.5, 6, 0), V(0.7, 1, 0), 5, 2, 5, refs.crystals, C)
	Kit.crystalCluster(torso, V(-4.5, 6, 0), V(-0.7, 1, 0), 5, 2, 5, refs.crystals, C)

	-----------------------------------------------------------------
	-- الرأس
	-----------------------------------------------------------------
	D(head, V(6.2, 1.2, 1.4), CF(0, 1.0, -2.9) * CFrame.Angles(rad(-15), 0, 0), C.BarkDark, WOOD)
	for _, sx in ipairs({ -1, 1 }) do
		D(head, V(1.7, 1.0, 0.3), CF(sx * 1.3, 0.15, -2.95), Color3.fromRGB(20, 14, 10), WOOD)
		local eye = D(head, V(1.15, 0.45, 0.3), CF(sx * 1.3, 0.15, -3.05) * CFrame.Angles(0, 0, rad(12 * sx)), C.IceGlow, NEON)
		table.insert(refs.eyes, eye)
		table.insert(refs.glow, eye)
		D(head, V(1.2, 2.3, 3.2), CF(sx * 3.0, -0.6, -0.8), C.BarkDark, WOOD)
	end
	D(head, V(1, 1.7, 1.1), CF(0, -0.7, -3.1), C.BarkLight, WOOD)               -- أنف
	D(head, V(6.4, 1.0, 6.4), CF(0, 2.95, 0), C.Snow, SNOW)                     -- ثلج الراس
	local mouthGlow = D(head, V(3.4, 0.35, 2.4), CF(0, -2.55, -1.4), C.IceGlow, NEON)
	table.insert(refs.glow, mouthGlow)
	refs.eyeLight = Kit.light(head, C.IceGlow, 14, 2.5, refs.lights)
	for i = -2, 2 do
		local tooth = D(jaw, V(0.5, 0.8, 0.5), CF(i * 0.8, 1.0, -1.8), C.Ice, Enum.Material.Ice)
		tooth.CastShadow = false
	end
	-- قرون أغصان
	for _, sx in ipairs({ -1, 1 }) do
		local a = V(sx * 1.8, 2.6, 0.3)
		local b = V(sx * 4.6, 7.6, 1.0)
		table.insert(refs.branches, CL(head, a, b, 1.25, C.BarkDark, WOOD))
		local m = (a + b) / 2
		table.insert(refs.branches, CL(head, m, V(sx * 7.2, 8.8, 0.2), 0.75, C.Bark, WOOD))
		table.insert(refs.branches, CL(head, b, V(sx * 4.0, 10.8, -0.6), 0.65, C.Bark, WOOD))
		table.insert(refs.branches, CL(head, b, V(sx * 6.2, 10.2, 1.6), 0.55, C.Bark, WOOD))
		snowLump(head, b + V(0, 0.4, 0), 1.4)
		snowLump(head, V(sx * 7.0, 9.1, 0.2), 1.0)
		leaves(head, V(sx * 4.0, 11.2, -0.6), 1.6)
		leaves(head, V(sx * 6.4, 10.6, 1.6), 1.4)
		Kit.crystalCluster(head, V(sx * 3.2, 5.4, 0.7), V(sx, 0.8, 0), 2, 1.2, 2.4, refs.crystals, C)
	end

	-----------------------------------------------------------------
	-- الأذرع (أغصان)
	-----------------------------------------------------------------
	for _, info in ipairs({ { P.ra, 1 }, { P.la, -1 } }) do
		local arm, sx = info[1], info[2]
		barkStrips(arm, 3, -1)
		for _, y in ipairs({ 4, -1, -5 }) do
			D(arm, V(4.1, 0.7, 4.1), CF(0, y, 0) * CFrame.Angles(0, rad(Util.rand(0, 40)), 0), C.BarkDark, WOOD)
		end
		D(arm, V(4.4, 0.9, 4.4), CF(0, 8.5, 0), C.Snow, SNOW)
		snowLump(arm, V(sx * 0.6, 8.9, 0), 2.2)
		-- أغصان جانبية
		local t1a, t1b = V(sx * 1.5, 2.5, 0), V(sx * 5.4, 6.4, 0.8)
		table.insert(refs.branches, CL(arm, t1a, t1b, 0.85, C.Bark, WOOD))
		table.insert(refs.branches, CL(arm, (t1a + t1b) / 2, V(sx * 4.6, 8.2, -0.6), 0.5, C.Bark, WOOD))
		snowLump(arm, t1b + V(0, 0.3, 0), 1.2)
		leaves(arm, t1b + V(sx * 0.4, 0.6, 0), 1.5)
		local t2a, t2b = V(sx * 1.4, -2.5, 0.6), V(sx * 4.6, -0.8, 3.2)
		table.insert(refs.branches, CL(arm, t2a, t2b, 0.6, C.Bark, WOOD))
		leaves(arm, t2b, 1.1)
		-- مخالب
		for i, x in ipairs({ -1.2, -0.4, 0.4, 1.2 }) do
			local claw = CL(arm, V(x, -7.8, -0.4), V(x * 1.9, -11.8 - (i % 2) * 0.6, -2.4), 0.7, C.BarkDark, WOOD)
			table.insert(refs.branches, claw)
		end
		CL(arm, V(-sx * 1.4, -6.8, -0.6), V(-sx * 2.6, -9.5, -2.8), 0.7, C.BarkDark, WOOD)
		Kit.crystalCluster(arm, V(sx * 1.6, -3, 0), V(sx, 0.4, 0.2), 3, 1.4, 3, refs.crystals, C)
	end

	-----------------------------------------------------------------
	-- الأرجل والجذور
	-----------------------------------------------------------------
	for _, info in ipairs({ { P.rl, 1 }, { P.ll, -1 } }) do
		local leg, sx = info[1], info[2]
		barkStrips(leg, 3, -1)
		barkStrips(leg, 2, 1)
		D(leg, V(6.2, 1.0, 6.2), CF(0, -4.4, 0), C.Snow, SNOW)
		for i = 0, 4 do
			local a = rad(-60 + i * 60 + (sx > 0 and 30 or -30))
			local dir = V(math.sin(a) * sx, 0, -math.cos(a))
			local r = CL(leg, V(dir.X * 1.6, -4.0, dir.Z * 1.6), V(dir.X * 6, -5.6, dir.Z * 6), Util.rand(1.1, 1.6), C.Bark, WOOD)
			r.Name = "Root"
			table.insert(refs.branches, r)
		end
		Kit.crystalCluster(leg, V(sx * 2.4, 1, -1), V(sx, 0.5, -0.4), 2, 1.2, 2.6, refs.crystals, C)
	end

	-----------------------------------------------------------------
	-- ضباب + ثلج متساقط + أضواء
	-----------------------------------------------------------------
	local base = Util.part({ Name = "MistBase", Size = V(16, 1, 16), Transparency = 1, CFrame = CF(0, 0.5, 0) }, model)
	Util.weld(P.root, base)
	table.insert(refs.emitters, Kit.emitter(base, {
		texture = "rbxasset://textures/particles/smoke_main.dds",
		c0 = Color3.fromRGB(215, 235, 255), s0 = 5, s1 = 9, life = 3.5, speed = 1.2, rate = 14,
		light = 0.2, t0 = 0.55, volume = true, spread = 60,
	}))
	local top = Util.part({ Name = "SnowFall", Size = V(30, 1, 30), Transparency = 1, CFrame = CF(0, 36, 0) }, model)
	Util.weld(P.root, top)
	table.insert(refs.emitters, Kit.emitter(top, {
		c0 = Color3.new(1, 1, 1), s0 = 0.45, s1 = 0.3, life = 6, speed = 3, rate = 30, light = 0.5,
		volume = true, dir = Enum.NormalId.Bottom, spread = 20, accel = V(0, -1, 0),
	}))
	table.insert(refs.emitters, Kit.emitter(torso, {
		c0 = Color3.fromRGB(170, 220, 255), s0 = 0.6, s1 = 0, life = 1.6, speed = 1.5, rate = 12, light = 1, surface = true,
	}))
	for _, c in ipairs(refs.crystals) do
		if c.Material == NEON then
			table.insert(refs.glow, c)
		end
	end

	model:PivotTo(cf or CFrame.new())
	model.Parent = parent
	local rig = Rig.new(model, joints, {
		poses = Kit.Poses,
		head = head,
		arms = { R = P.ra, L = P.la },
		centerY = 17.5,
		lift = 3,
	})
	rig.refs = refs
	rig.kind = "tree"
	rig.parts = P
	return rig
end

-- خفض/رفع التوهج الجليدي
function MonsterTree.setGlow(rig, amount, dur)
	dur = dur or 0.4
	for _, p in ipairs(rig.refs.glow) do
		Util.tween(p, { Transparency = 1 - amount }, dur)
	end
	local grey = Color3.fromRGB(120, 130, 140)
	for _, c in ipairs(rig.refs.crystals) do
		if c.Material ~= Enum.Material.Neon then
			local base = c:GetAttribute("BaseColor") or c.Color
			c:SetAttribute("BaseColor", base)
			Util.tween(c, { Color = base:Lerp(grey, 1 - amount) }, dur)
		end
	end
	for _, l in ipairs(rig.refs.lights) do
		local b = l:GetAttribute("Base") or l.Brightness
		l:SetAttribute("Base", b)
		Util.tween(l, { Brightness = b * amount }, dur)
	end
end

return MonsterTree

--[[
	MonsterRobux (ModuleScript)
	المكان: ReplicatedStorage > CinematicModules > MonsterRobux

	وحش الروبوكس الذهبي (Golden Robux Beast) - مستوحى من الكونسبت:
	جسم ذهبي مكعبات، صدر فيه عملة روبوكس متوهجة، عيون ذهبية،
	قبضات ضخمة، عملات منتشرة على الجسم، شقوق مخفية للهزيمة.

	MonsterRobux.build(parent, cf, { mega = true }) → Rig
	mega = النسخة الثانية (poxacot المتحول) أضخم وأكثر رعباً
]]

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Rig = require(script.Parent.Rig)
local Kit = require(script.Parent.MonsterKit)

local MonsterRobux = {}

local V = Vector3.new
local CF = CFrame.new
local rad = math.rad
local Ry90 = CFrame.Angles(0, math.pi / 2, 0)
local RyM90 = CFrame.Angles(0, -math.pi / 2, 0)
local D, BM = Kit.D, Kit.BM

function MonsterRobux.build(parent, cf, opts)
	opts = opts or {}
	local mega = opts.mega == true
	local C = Config.Colors
	local gold = mega and Color3.fromRGB(236, 160, 20) or C.Gold
	local goldL = mega and Color3.fromRGB(255, 198, 56) or C.GoldLight
	local goldD = mega and Color3.fromRGB(170, 104, 12) or C.GoldDark
	local deep = mega and Color3.fromRGB(110, 60, 8) or C.GoldDeep
	local glow = C.GoldGlow
	local accent = mega and C.MegaGlow or C.GoldGlow
	local METAL = Enum.Material.Metal
	local NEON = Enum.Material.Neon
	local FOIL = Enum.Material.Foil

	local d = {
		legH = 9, legW = 5, legD = 5.5, hipX = 3.3,
		torsoW = 12, torsoH = 10, torsoD = 7.5,
		headS = 5.5, armW = 5, armL = 13, neckGap = 0.5,
		color = gold, mat = METAL,
	}
	local model, P, joints = Kit.skeleton(mega and "MegaRobuxMonster" or "RobuxMonster", d)
	local torso, head, jaw = P.torso, P.head, P.jaw
	jaw.Color = goldD

	local refs = { eyes = {}, glow = {}, cracks = {}, lights = {}, fists = {}, emitters = {}, coins = {} }

	-----------------------------------------------------------------
	-- الجذع
	-----------------------------------------------------------------
	for _, sx in ipairs({ -1, 1 }) do
		D(torso, V(5.2, 3.6, 1), CF(sx * 2.9, 2.3, -3.9), goldL)                -- عضلات الصدر
		D(torso, V(5.4, 0.4, 1.15), CF(sx * 2.9, 0.4, -3.95), deep)
		D(torso, V(1, 6.2, 5.2), CF(sx * 6.3, 0.4, 0), goldD)                   -- ألواح جانبية
		D(torso, V(3, 7, 1), CF(sx * 2.6, 0.6, 3.9), goldD)                     -- ألواح ظهر
		D(torso, V(2.2, 1.2, 1.2), CF(sx * 4.6, 4.6, -3.4), goldL)              -- ترقوة
	end
	D(torso, V(8, 3.2, 1), CF(0, -2.9, -3.85), goldD)                          -- بطن
	for i = -1, 1 do
		D(torso, V(8.4, 0.35, 1.25), CF(0, -2.9 + i * 1.05, -3.95), deep)
	end
	D(torso, V(1.2, 3.2, 1.25), CF(0, -2.9, -3.95), deep)
	D(torso, V(6.2, 1.5, 5.2), CF(0, 5.3, 0), goldD)                          -- ياقة
	D(torso, V(12.6, 1.2, 8.1), CF(0, -4.4, 0), deep)                          -- حزام
	local buckle = D(torso, V(1.8, 1.0, 0.4), CF(0, -4.4, -4.15) * CFrame.Angles(0, 0, rad(45)), accent, NEON)
	table.insert(refs.glow, buckle)
	-- عملات خلفية (عادم)
	for i = 1, 3 do
		local c = D(torso, V(0.9, 2.1, 2.1), CF(0, 3 - i * 2.2, 4.3) * RyM90, goldL, FOIL)
		c.Shape = Enum.PartType.Cylinder
	end

	-- قلب الصدر: عملة روبوكس متوهجة
	local rim = D(torso, V(1.2, 6.6, 6.6), CF(0, 1.4, -4.2) * Ry90, deep, METAL)
	rim.Shape = Enum.PartType.Cylinder
	if mega then
		local ring = D(torso, V(0.7, 7.6, 7.6), CF(0, 1.4, -3.95) * Ry90, accent, NEON)
		ring.Shape = Enum.PartType.Cylinder
		table.insert(refs.glow, ring)
	end
	local coinCore = D(torso, V(1.3, 5.5, 5.5), CF(0, 1.4, -4.45) * Ry90, goldL, FOIL)
	coinCore.Shape = Enum.PartType.Cylinder
	local core = D(torso, V(2.4, 2.4, 0.5), CF(0, 1.4, -5.1) * CFrame.Angles(0, 0, rad(15)), glow, NEON)
	D(torso, V(1.1, 1.1, 0.56), CF(0, 1.4, -5.14) * CFrame.Angles(0, 0, rad(15)), deep, METAL)
	refs.core = core
	table.insert(refs.glow, core)
	Kit.light(core, glow, mega and 34 or 22, mega and 4 or 3, refs.lights)

	if mega then
		-- أشواك على الظهر وعروق متوهجة
		for i = -1, 1 do
			BM(torso, V(i * 3, 2.5, 3.8), V(i * 4.2, 6.5, 7.5), 1.3, goldL, METAL)
			BM(torso, V(i * 4.2, 6.5, 7.5), V(i * 4.5, 7.6, 8.6), 0.7, accent, NEON)
		end
		for i = 1, 6 do
			local x = Util.rand(-5, 5)
			local vein = D(torso, V(0.25, Util.rand(2, 4), 0.15), CF(x, Util.rand(-3, 3), -3.86) * CFrame.Angles(0, 0, rad(Util.rand(-40, 40))), accent, NEON)
			table.insert(refs.glow, vein)
		end
		-- حزام عملات
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			local n = V(math.sin(a), 0, -math.cos(a))
			local pos = V(n.X * 6.4, -4.4, n.Z * 4.2)
			Kit.coin(torso, pos, n, 0.7, goldL, deep)
		end
	end

	-----------------------------------------------------------------
	-- الرأس
	-----------------------------------------------------------------
	D(head, V(5.9, 1.2, 5.9), CF(0, 2.3, 0), goldL)                            -- خوذة
	D(head, V(6.0, 0.9, 1.3), CF(0, 0.95, -2.8) * CFrame.Angles(rad(-12), 0, 0), goldD) -- حاجب
	for _, sx in ipairs({ -1, 1 }) do
		local eye = D(head, V(1.5, 0.5, 0.4), CF(sx * 1.25, 0.2, -2.85) * CFrame.Angles(0, 0, rad(14 * sx)), glow, NEON)
		table.insert(refs.eyes, eye)
		table.insert(refs.glow, eye)
		D(head, V(1.1, 2.1, 3.2), CF(sx * 2.95, -0.5, -0.6), goldD)             -- خدود
		local bolt = D(head, V(0.8, 1.7, 1.7), CF(sx * 3.05, 0.5, 0.6), goldL)
		bolt.Shape = Enum.PartType.Cylinder
	end
	local emblem = D(head, V(1, 1, 0.3), CF(0, 1.85, -3.05) * CFrame.Angles(0, 0, rad(45)), glow, NEON)
	table.insert(refs.glow, emblem)
	local mouthGlow = D(head, V(3.6, 0.35, 2.6), CF(0, -2.42, -1.3), accent, NEON)
	table.insert(refs.glow, mouthGlow)
	refs.eyeLight = Kit.light(head, glow, mega and 18 or 12, 2.5, refs.lights)
	-- الفك
	for _, sx in ipairs({ -1, 1 }) do
		BM(jaw, V(sx * 1.5, 0.6, -1.7), V(sx * 1.4, 1.5, -1.8), 0.5, goldL, METAL)  -- أنياب
	end
	D(jaw, V(4.4, 0.35, 0.4), CF(0, -0.3, -2.0), deep)

	if mega then
		for _, sx in ipairs({ -1, 1 }) do
			BM(head, V(sx * 2.4, 1.9, 0), V(sx * 4.6, 5.4, 1.2), 1.15, goldL, METAL)    -- قرون
			BM(head, V(sx * 4.6, 5.4, 1.2), V(sx * 5.0, 6.8, 1.6), 0.6, accent, NEON)
		end
		for i = -1, 1 do
			BM(head, V(i * 1.6, 2.8, -1), V(i * 1.9, 4.4 - math.abs(i) * 0.6, -1.2), 0.7, goldL, METAL) -- تاج
			local tip = D(head, V(0.5, 0.5, 0.5), CF(i * 1.9, 4.5 - math.abs(i) * 0.6, -1.2), accent, NEON)
			table.insert(refs.glow, tip)
		end
	end

	-----------------------------------------------------------------
	-- الأذرع والقبضات
	-----------------------------------------------------------------
	for _, info in ipairs({ { P.ra, 1, "R" }, { P.la, -1, "L" } }) do
		local arm, sx, key = info[1], info[2], info[3]
		D(arm, V(7.4, 3.4, 7.4), CF(sx * 0.4, 5.6, 0), goldL)                       -- كتفية
		D(arm, V(6.6, 1, 6.6), CF(sx * 0.4, 3.6, 0), goldD)
		Kit.coin(arm, V(sx * 4.15, 5.6, 0), V(sx, 0, 0), 1.4, goldL, deep, glow)
		for _, y in ipairs({ 1.6, -0.9 }) do
			D(arm, V(5.6, 0.8, 5.6), CF(0, y, 0), deep)
		end
		D(arm, V(5.8, 4.2, 5.8), CF(0, -3.4, 0), goldD)                            -- ساعد
		local fist = D(arm, V(6.8, 6.2, 6.8), CF(0, -8.3, -0.2), gold)             -- قبضة
		fist.Name = "Fist" .. key
		refs.fists[key] = fist
		for i = 0, 3 do
			D(fist, V(1.4, 1.5, 1.3), CF(-2.25 + i * 1.5, 1.2, -3.55), goldL)        -- مفاصل الأصابع
			D(fist, V(1.4, 1.4, 1.0), CF(-2.25 + i * 1.5, -1.0, -3.45), goldD)
		end
		D(fist, V(1.6, 2.6, 2.4), CF(-sx * 3.6, 0.6, -1.2), goldL)                 -- إبهام
		Kit.coin(fist, V(0, 0.5, 3.45), V(0, 0, 1), 1.3, goldL, deep, glow)
		if mega then
			for i = -1, 1 do
				BM(arm, V(sx * 1.5 + i * 1.6, 7.1, i * 1.8), V(sx * 2.6 + i * 2.2, 10.2, i * 2.4), 1.1, goldL, METAL)
			end
			BM(arm, V(sx * 2.4, -1.2, 1.8), V(sx * 4.8, -2.2, 4.5), 1.0, goldL, METAL)
			BM(fist, V(-1.5, 2.6, -2.6), V(-1.6, 4.0, -3.4), 0.6, accent, NEON)
			BM(fist, V(1.5, 2.6, -2.6), V(1.6, 4.0, -3.4), 0.6, accent, NEON)
		end
	end

	-----------------------------------------------------------------
	-- الأرجل
	-----------------------------------------------------------------
	for _, leg in ipairs({ P.rl, P.ll }) do
		D(leg, V(5.6, 3, 6), CF(0, 2.6, 0), goldD)
		D(leg, V(3.4, 2.4, 1.2), CF(0, 0.2, -3.1), goldL)                          -- ركبة
		D(leg, V(5.4, 3, 6), CF(0, -2.2, 0), gold)
		D(leg, V(6.4, 2.2, 8.6), CF(0, -3.4, -1.3), goldD)                         -- قدم
		for i = -1, 1 do
			D(leg, V(1.6, 1.4, 1.5), CF(i * 2, -3.8, -5.7), goldL)                 -- أصابع
		end
	end

	-----------------------------------------------------------------
	-- عملات منتشرة + شقوق مخفية
	-----------------------------------------------------------------
	local coinColors = { goldL, gold, Color3.fromRGB(255, 225, 120) }
	for _, limb in ipairs({ torso, P.ra, P.la, P.rl, P.ll, head }) do
		local n = (limb == torso) and 8 or (limb == head and 2 or 5)
		for _, c in ipairs(Kit.scatterCoins(limb, n, 0.45, 0.85, coinColors)) do
			table.insert(refs.coins, c)
		end
	end
	local crackColor = mega and Color3.fromRGB(255, 200, 90) or Color3.fromRGB(255, 240, 160)
	Kit.cracks(torso, 7, crackColor, refs.cracks)
	Kit.cracks(head, 3, crackColor, refs.cracks)
	for _, limb in ipairs({ P.ra, P.la, P.rl, P.ll }) do
		Kit.cracks(limb, 3, crackColor, refs.cracks)
	end

	-----------------------------------------------------------------
	-- جسيمات
	-----------------------------------------------------------------
	table.insert(refs.emitters, Kit.emitter(torso, {
		c0 = Color3.fromRGB(255, 230, 120), s0 = 0.7, s1 = 0, life = 1.4, speed = 2, rate = mega and 20 or 8,
		light = 1, surface = true, accel = V(0, 3, 0),
	}))
	if mega then
		for _, part in ipairs({ torso, P.ra, P.la }) do
			table.insert(refs.emitters, Kit.emitter(part, {
				texture = "rbxasset://textures/particles/fire_main.dds",
				c0 = Color3.fromRGB(255, 210, 80), c1 = Color3.fromRGB(255, 110, 20),
				s0 = 3, s1 = 0.5, life = 0.8, speed = 3, rate = 22, light = 1, surface = true,
				accel = V(0, 10, 0), t0 = 0.3,
			}))
		end
		Kit.light(torso, accent, 45, 2, refs.lights)
	end

	-----------------------------------------------------------------
	-- Rig
	-----------------------------------------------------------------
	model:PivotTo(cf or CFrame.new())
	model.Parent = parent
	local rig = Rig.new(model, joints, {
		poses = Kit.Poses,
		head = head,
		arms = { R = refs.fists.R, L = refs.fists.L },
		centerY = 14,
		lift = 3.2,
	})
	rig.refs = refs
	rig.kind = mega and "mega" or "robux"
	rig.parts = P
	return rig
end

-- تشغيل/إطفاء التوهج (عيون، قلب، ...)
function MonsterRobux.setGlow(rig, amount, dur)
	dur = dur or 0.3
	for _, p in ipairs(rig.refs.glow) do
		Util.tween(p, { Transparency = 1 - amount }, dur)
	end
	for _, l in ipairs(rig.refs.lights) do
		local base = l:GetAttribute("Base") or l.Brightness
		l:SetAttribute("Base", base)
		Util.tween(l, { Brightness = base * amount }, dur)
	end
end

-- إظهار الشقوق تدريجياً (0 → 1)
function MonsterRobux.revealCracks(rig, fraction, dur)
	local list = rig.refs.cracks
	local n = math.floor(#list * fraction)
	for i = 1, n do
		local c = list[i]
		if c.Transparency > 0.5 then
			Util.delay(Util.rand(0, dur or 0.5), function()
				Util.tween(c, { Transparency = 0 }, 0.08)
			end)
		end
	end
end

return MonsterRobux

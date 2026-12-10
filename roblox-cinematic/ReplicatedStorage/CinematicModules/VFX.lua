--[[
	VFX (ModuleScript)
	المكان: ReplicatedStorage > CinematicModules > VFX

	كل التأثيرات البصرية (تتأثر بالسلو موشن):
	shockwave, dust, debris, groundCracks, crater, burst, chargeOrb,
	arcs, iceSpread, iceExplosion, disintegrate, poof, popText, stomp, explosion
]]

local Debris = game:GetService("Debris")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Kit = require(script.Parent.MonsterKit)

local VFX = {}
local V = Vector3.new
local rad = math.rad

VFX.TEX = {
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	spark = "rbxasset://textures/particles/sparkles_main.dds",
}

function VFX.init(parent, groundY)
	VFX.folder = Instance.new("Folder")
	VFX.folder.Name = "CineVFX"
	VFX.folder.Parent = parent
	VFX.groundY = groundY or 0
end

local function anchor(pos)
	return Util.part({ Name = "FX", Size = V(1, 1, 1), Transparency = 1, CFrame = CFrame.new(pos) }, VFX.folder)
end

local function emitter(parent, o)
	o.texture = VFX.TEX[o.tex or "spark"]
	return Kit.emitter(parent, o)
end
VFX.emitter = emitter

-- انفجار جسيمات لحظي
function VFX.burst(pos, o)
	local a = anchor(pos)
	local e = emitter(a, o)
	e.Rate = 0
	e:Emit(o.count or 20)
	Debris:AddItem(a, 10)
	return e
end

---------------------------------------------------------------------
-- محاكاة بسيطة (قطع تطير وتسقط مع السلو موشن)
---------------------------------------------------------------------
-- items: { {part=, v=Vector3, spin=Vector3} }
function VFX.simulate(items, o)
	o = o or {}
	local g = o.gravity or 110
	local gy = o.groundY or VFX.groundY
	local life = o.life or 3
	local t = 0
	local unbind
	for _, it in ipairs(items) do
		it.cf = it.part.CFrame
		it.base = it.part.Transparency
	end
	unbind = Util.bindUpdate(function(_, sdt)
		t += sdt
		for _, it in ipairs(items) do
			local p = it.part
			if p.Parent then
				if not it.rest then
					it.v += V(0, -g * sdt, 0)
					local np = it.cf.Position + it.v * sdt
					local half = math.min(p.Size.X, p.Size.Y, p.Size.Z) / 2
					if o.bounce ~= false and np.Y < gy + half and it.v.Y < 0 then
						np = V(np.X, gy + half, np.Z)
						it.v = V(it.v.X * 0.45, -it.v.Y * 0.3, it.v.Z * 0.45)
						if math.abs(it.v.Y) < 4 then
							it.rest = true
						end
					end
					local s = it.spin or Vector3.zero
					it.cf = CFrame.new(np) * (it.cf - it.cf.Position) * CFrame.Angles(s.X * sdt, s.Y * sdt, s.Z * sdt)
					p.CFrame = it.cf
				end
				if t > life then
					p.Transparency = math.min(1, it.base + (t - life) / 0.6)
				end
			end
		end
		if t > life + 0.7 then
			unbind()
			for _, it in ipairs(items) do
				if o.keep ~= true then
					it.part:Destroy()
				end
			end
		end
	end)
end

---------------------------------------------------------------------
-- موجة صدمة
---------------------------------------------------------------------
function VFX.shockwave(pos, o)
	o = o or {}
	local color = o.color or Config.Colors.GoldGlow
	local r = o.radius or 30
	local dur = o.dur or 0.8
	local y = (o.groundY or VFX.groundY) + 0.25
	local center = V(pos.X, y, pos.Z)
	-- حلقة من قطع
	local n = 28
	local segs = {}
	for i = 1, n do
		local s = Util.part({ Size = V(1, 0.5, 0.8), Color = color, Material = Enum.Material.Neon, CastShadow = false }, VFX.folder)
		segs[i] = s
	end
	Util.tweenFn(dur, function(e, lin)
		local rr = 1 + (r - 1) * e
		local segLen = (2 * math.pi * rr / n) * 1.05
		for i, s in ipairs(segs) do
			local a = (i / n) * math.pi * 2
			s.Size = V(segLen, (o.height or 1.2) * (1 - lin) + 0.1, 0.8 + rr * 0.03)
			s.CFrame = CFrame.new(center) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -rr)
			s.Transparency = lin
		end
	end, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	-- قرص أرضي
	local disc = Util.part({
		Shape = Enum.PartType.Cylinder, Size = V(0.2, 2, 2), Color = color, Material = Enum.Material.Neon,
		Transparency = 0.5, CastShadow = false, CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.pi / 2),
	}, VFX.folder)
	Util.tween(disc, { Size = V(0.2, r * 1.6, r * 1.6), Transparency = 1 }, dur * 0.8, Enum.EasingStyle.Quart)
	-- كرة طاقة
	if o.sphere ~= false then
		local sph = Util.part({
			Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Color = color, Material = Enum.Material.ForceField,
			CastShadow = false, CFrame = CFrame.new(o.sphereAt or pos),
		}, VFX.folder)
		Util.tween(sph, { Size = Vector3.one * r * (o.sphereScale or 1.3), Transparency = 1 }, dur * 1.1, Enum.EasingStyle.Quart)
		Debris:AddItem(sph, dur * 6 + 2)
	end
	Debris:AddItem(disc, dur * 6 + 2)
	task.delay(dur * 6 + 1, function()
		for _, s in ipairs(segs) do
			s:Destroy()
		end
	end)
end

---------------------------------------------------------------------
-- غبار + حطام + شقوق + حفرة
---------------------------------------------------------------------
function VFX.dust(pos, o)
	o = o or {}
	local c = o.color or Color3.fromRGB(190, 170, 140)
	VFX.burst(pos + V(0, 1, 0), {
		tex = "smoke", c0 = c, c1 = c:Lerp(Color3.new(1, 1, 1), 0.3),
		s0 = o.size or 6, s1 = (o.size or 6) * 2.2, t0 = 0.25, life = o.life or 2.2, speed = o.speed or 18,
		spread = 80, drag = 4, light = 0, count = o.count or 30, accel = V(0, 2, 0),
	})
end

function VFX.debris(pos, o)
	o = o or {}
	local items = {}
	for _ = 1, (o.count or 18) do
		local s = Util.rand(o.minSize or 0.6, o.maxSize or 2.2)
		local p = Util.part({
			Size = V(s, s * Util.rand(0.5, 1), s * Util.rand(0.6, 1.2)),
			Color = (o.colors and o.colors[Util.randInt(1, #o.colors)]) or o.color or Color3.fromRGB(105, 98, 90),
			Material = o.material or Enum.Material.Slate,
			CFrame = CFrame.new(pos + V(Util.rand(-1, 1), 0.6, Util.rand(-1, 1)) * (o.spawnR or 2))
				* CFrame.Angles(Util.rand(0, 6), Util.rand(0, 6), Util.rand(0, 6)),
		}, VFX.folder)
		local dir = V(Util.rand(-1, 1), 0, Util.rand(-1, 1))
		if dir.Magnitude < 0.1 then
			dir = V(1, 0, 0)
		end
		local f = o.force or 30
		table.insert(items, {
			part = p,
			v = dir.Unit * Util.rand(0.3, 1) * f + V(0, Util.rand(0.6, 1.4) * (o.up or f * 1.2), 0),
			spin = V(Util.rand(-8, 8), Util.rand(-8, 8), Util.rand(-8, 8)),
		})
	end
	VFX.simulate(items, { life = o.life or 3.5, groundY = o.groundY })
end

function VFX.groundCracks(pos, o)
	o = o or {}
	local n = o.count or 8
	local len = o.length or 14
	local y = (o.groundY or VFX.groundY) + 0.04
	local parts = {}
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + Util.rand(-0.3, 0.3)
		local p0 = V(pos.X, y, pos.Z)
		for s = 1, 3 do
			local l = len / 3 * Util.rand(0.7, 1.25)
			a += Util.rand(-0.45, 0.45)
			local p1 = p0 + V(math.cos(a), 0, math.sin(a)) * l
			local w = (o.width or 0.7) * (1 - (s - 1) * 0.25)
			local part = Util.part({
				Size = V(w, 0.1, 0.05),
				Color = o.color or Color3.fromRGB(30, 26, 24),
				Material = o.glow and Enum.Material.Neon or Enum.Material.Slate,
				CastShadow = false,
			}, VFX.folder)
			local from, to = p0, p1
			part.CFrame = CFrame.lookAt(from, to)
			Util.delay((s - 1) * 0.07, function()
				Util.tweenFn(0.12, function(e)
					local cur = from:Lerp(to, e)
					part.Size = V(w, 0.1, math.max((cur - from).Magnitude, 0.05))
					part.CFrame = CFrame.lookAt((from + cur) / 2, to)
				end)
			end)
			table.insert(parts, part)
			p0 = p1
		end
	end
	task.delay(o.stay or 7, function()
		for _, p in ipairs(parts) do
			Util.tween(p, { Transparency = 1 }, 1)
			Debris:AddItem(p, 1.5)
		end
	end)
	return parts
end

function VFX.crater(pos, o)
	o = o or {}
	local r = o.radius or 6
	local y = o.groundY or VFX.groundY
	local rocks = {}
	for i = 1, (o.count or 10) do
		local a = (i / (o.count or 10)) * math.pi * 2 + Util.rand(-0.2, 0.2)
		local s = Util.rand(1.5, 3) * r / 6
		local p = Util.part({
			Size = V(s * 1.4, s, s), Color = o.color or Color3.fromRGB(110, 100, 92), Material = Enum.Material.Slate,
		}, VFX.folder)
		local at = V(pos.X + math.cos(a) * r, y, pos.Z + math.sin(a) * r)
		local final = CFrame.lookAt(at, V(pos.X, y, pos.Z)) * CFrame.Angles(rad(-35), 0, 0) * CFrame.new(0, s * 0.2, 0)
		p.CFrame = final * CFrame.new(0, -s * 1.5, 0)
		Util.tween(p, { CFrame = final }, 0.15, Enum.EasingStyle.Back)
		table.insert(rocks, p)
	end
	task.delay(o.stay or 8, function()
		for _, p in ipairs(rocks) do
			Util.tween(p, { CFrame = p.CFrame * CFrame.new(0, -4, 0), Transparency = 1 }, 1.2)
			Debris:AddItem(p, 1.5)
		end
	end)
end

-- خطوة وحش
function VFX.stomp(pos, scale, color)
	scale = scale or 1
	VFX.dust(pos, { size = 3 * scale, count = 10, speed = 10 * scale, life = 1.4, color = color })
	VFX.shockwave(pos, { radius = 9 * scale, dur = 0.5, height = 0.5, sphere = false, color = Color3.fromRGB(230, 220, 200) })
	if scale > 1.4 then
		VFX.groundCracks(pos, { count = 5, length = 5 * scale, width = 0.4 * scale, stay = 4 })
	end
end

-- انفجار روبلوكس كلاسيكي (صوت + وميض) بدون ضرر
function VFX.explosion(pos, radius)
	if not Config.UseClassicExplosionSound then
		return
	end
	local ex = Instance.new("Explosion")
	ex.Position = pos
	ex.BlastRadius = radius or 4
	ex.BlastPressure = 0
	ex.DestroyJointRadiusPercent = 0
	ex.ExplosionType = Enum.ExplosionType.NoCraters
	ex.Visible = false
	ex.Parent = VFX.folder
end

---------------------------------------------------------------------
-- طاقة
---------------------------------------------------------------------
-- كرة شحن ملتصقة بقطعة. ترجع handle:release()
function VFX.chargeOrb(part, o)
	o = o or {}
	local color = o.color or Config.Colors.GoldGlow
	local orb = Util.part({ Shape = Enum.PartType.Ball, Size = V(0.5, 0.5, 0.5), Color = color, Material = Enum.Material.Neon, CastShadow = false }, VFX.folder)
	local shell = Util.part({ Shape = Enum.PartType.Ball, Size = V(1, 1, 1), Color = color, Material = Enum.Material.ForceField, CastShadow = false }, VFX.folder)
	local light = Kit.light(orb, color, 20, 3)
	local e = emitter(orb, { c0 = color, s0 = 1.2, s1 = 0, life = 0.5, speed = -14, rate = 60, light = 1 })
	e.Shape = Enum.ParticleEmitterShape.Sphere
	e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	local size = o.size or 6
	local offset = o.offset or CFrame.new()
	local unbind = Util.attach(orb, function()
		local cf = part.CFrame * offset
		shell.CFrame = cf
		return cf
	end)
	Util.tween(orb, { Size = Vector3.one * size }, o.dur or 1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Util.tween(shell, { Size = Vector3.one * size * 1.6, Transparency = 0.3 }, o.dur or 1.2)
	Util.tween(light, { Range = 40, Brightness = 6 }, o.dur or 1.2)
	local h = {}
	function h.release()
		unbind()
		local pos = orb.Position
		VFX.burst(pos, { c0 = color, s0 = 2, s1 = 0, life = 0.6, speed = 30, count = 40, light = 1 })
		orb:Destroy()
		shell:Destroy()
		return pos
	end
	return h
end

-- برق/أقواس طاقة متقطعة حول نقطة
function VFX.arcs(getCenter, o)
	o = o or {}
	local color = o.color or Config.Colors.GoldGlow
	local r = o.radius or 6
	local pool = {}
	for i = 1, (o.count or 4) * 5 do
		pool[i] = Util.part({ Size = V(0.18, 0.18, 1), Color = color, Material = Enum.Material.Neon, CastShadow = false, Transparency = 1 }, VFX.folder)
	end
	local stop = false
	task.spawn(function()
		local t0 = os.clock()
		while not stop and os.clock() - t0 < (o.dur or 1.5) do
			local c = type(getCenter) == "function" and getCenter() or getCenter
			local idx = 1
			for _ = 1, (o.count or 4) do
				local p0 = c + Util.rng:NextUnitVector() * r * 0.3
				local p1 = c + Util.rng:NextUnitVector() * r
				local prev = p0
				for s = 1, 5 do
					local nxt = p0:Lerp(p1, s / 5) + Util.rng:NextUnitVector() * r * 0.12
					local seg = pool[idx]
					idx += 1
					seg.Size = V(o.width or 0.18, o.width or 0.18, (nxt - prev).Magnitude)
					seg.CFrame = CFrame.lookAt((prev + nxt) / 2, nxt)
					seg.Transparency = 0
					prev = nxt
				end
			end
			task.wait(0.06)
		end
		for _, p in ipairs(pool) do
			p:Destroy()
		end
	end)
	return function()
		stop = true
	end
end

---------------------------------------------------------------------
-- ثلج وجليد
---------------------------------------------------------------------
function VFX.iceSpread(pos, o)
	o = o or {}
	local C = Config.Colors
	local r = o.radius or 22
	local dur = o.dur or 1.2
	local y = (o.groundY or VFX.groundY) + 0.08
	local center = V(pos.X, y, pos.Z)
	local disc = Util.part({
		Shape = Enum.PartType.Cylinder, Size = V(0.15, 1, 1), Color = Color3.fromRGB(200, 232, 255),
		Material = Enum.Material.Ice, Reflectance = 0.2, CastShadow = false,
		CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.pi / 2),
	}, VFX.folder)
	local glowDisc = Util.part({
		Shape = Enum.PartType.Cylinder, Size = V(0.1, 1, 1), Color = C.IceGlow, Material = Enum.Material.Neon,
		Transparency = 0.4, CastShadow = false, CFrame = CFrame.new(center + V(0, 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2),
	}, VFX.folder)
	Util.tween(disc, { Size = V(0.15, r * 2, r * 2) }, dur, Enum.EasingStyle.Quart)
	Util.tween(glowDisc, { Size = V(0.1, r * 2.1, r * 2.1), Transparency = 1 }, dur * 1.2, Enum.EasingStyle.Quart)
	local light = Kit.light(anchor(center + V(0, 3, 0)), C.IceGlow, r * 1.5, 0)
	Util.tween(light, { Brightness = 4 }, dur)
	VFX.burst(center + V(0, 1, 0), {
		tex = "smoke", c0 = Color3.fromRGB(220, 240, 255), s0 = 4, s1 = 10, t0 = 0.4, life = 3, speed = 10,
		spread = 85, drag = 2, count = 25, light = 0.2,
	})
	-- كريستالات تطلع من الأرض مع انتشار الثلج
	local spikes = {}
	for i = 1, (o.spikes or 18) do
		local a = Util.rand(0, math.pi * 2)
		local dist = Util.rand(0.25, 0.95) * r
		local at = center + V(math.cos(a) * dist, 0, math.sin(a) * dist)
		local len = Util.rand(2, 5.5) * (o.spikeScale or 1)
		local dir = (V(math.cos(a), 0, math.sin(a)) * Util.rand(0.2, 0.7) + V(0, 1, 0)).Unit
		local cf = CFrame.lookAt(at, at + dir) * CFrame.Angles(0, 0, rad(45))
		local p = Util.part({ Size = V(len * 0.28, len * 0.28, len), Color = C.Ice, Material = Enum.Material.Glass, Transparency = 0.15, Reflectance = 0.3, CastShadow = false }, VFX.folder)
		p.CFrame = cf * CFrame.new(0, 0, len * 0.6)
		local final = cf * CFrame.new(0, 0, -len * 0.3)
		Util.delay(dur * dist / r, function()
			Util.tween(p, { CFrame = final }, 0.18, Enum.EasingStyle.Back)
		end)
		table.insert(spikes, p)
	end
	local h = { disc = disc, light = light, spikes = spikes }
	function h.melt(t)
		t = t or 1.5
		for _, p in ipairs(spikes) do
			Util.tween(p, { Transparency = 1, Size = p.Size * 0.3 }, t)
			Debris:AddItem(p, t + 0.5)
		end
		Util.tween(disc, { Transparency = 1 }, t * 2)
		Util.tween(light, { Brightness = 0 }, t)
		Debris:AddItem(disc, t * 2 + 0.5)
		Debris:AddItem(light.Parent, t + 0.5)
	end
	return h
end

function VFX.iceExplosion(pos, o)
	o = o or {}
	local C = Config.Colors
	local r = o.radius or 20
	VFX.shockwave(pos, { color = C.IceGlow, radius = r * 1.5, dur = 1, sphereAt = pos, groundY = o.groundY })
	local flash = Util.part({ Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Color = Color3.fromRGB(220, 240, 255), Material = Enum.Material.Neon, CFrame = CFrame.new(pos), CastShadow = false }, VFX.folder)
	Util.tween(flash, { Size = Vector3.one * r * 1.3, Transparency = 1 }, 0.6, Enum.EasingStyle.Quart)
	Debris:AddItem(flash, 3)
	VFX.burst(pos, { c0 = Color3.new(1, 1, 1), c1 = C.Ice, s0 = 1.2, s1 = 0.2, life = 2.5, speed = 35, count = 120, light = 1, drag = 1.5, accel = V(0, -6, 0) })
	VFX.burst(pos, { tex = "smoke", c0 = Color3.fromRGB(225, 240, 255), s0 = 6, s1 = 14, t0 = 0.3, life = 3, speed = 16, count = 30, drag = 3 })
	local items = {}
	for _ = 1, (o.shards or 26) do
		local len = Util.rand(1.5, 4)
		local p = Util.part({
			Size = V(len * 0.3, len * 0.3, len), Color = C.Ice, Material = Enum.Material.Glass, Transparency = 0.15,
			Reflectance = 0.3, CFrame = CFrame.new(pos + Util.rng:NextUnitVector() * 3) * CFrame.Angles(Util.rand(0, 6), Util.rand(0, 6), 0),
			CastShadow = false,
		}, VFX.folder)
		table.insert(items, { part = p, v = Util.rng:NextUnitVector() * Util.rand(25, 55) + V(0, 25, 0), spin = V(Util.rand(-10, 10), Util.rand(-10, 10), 0) })
	end
	VFX.simulate(items, { life = 2.5, groundY = o.groundY })
end

---------------------------------------------------------------------
-- تفكك الوحش إلى عملات ذهبية تطير للأعلى
---------------------------------------------------------------------
function VFX.disintegrate(model, o)
	o = o or {}
	local dur = o.dur or 2.5
	local color = o.color or Config.Colors.GoldLight
	local parts = {}
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 1 then
			table.insert(parts, p)
		end
	end
	table.sort(parts, function(a, b)
		return a.Position.Y < b.Position.Y
	end)
	local budget = o.coins or 140
	local per = math.max(1, math.floor(budget / math.max(#parts, 1) + 0.5))
	for i, p in ipairs(parts) do
		local delayT = (i / #parts) * dur * (0.8 + Util.rand(0, 0.2))
		Util.delay(delayT, function()
			if not p.Parent then
				return
			end
			local items = {}
			local n = (p.Size.Magnitude > 4) and per + 1 or per
			for _ = 1, n do
				if budget <= 0 then
					break
				end
				budget -= 1
				local s = (o.coinSize or 1) * Util.rand(0.6, 1.2)
				local local3 = V(Util.rand(-0.5, 0.5) * p.Size.X, Util.rand(-0.5, 0.5) * p.Size.Y, Util.rand(-0.5, 0.5) * p.Size.Z)
				local c = Util.part({
					Shape = Enum.PartType.Cylinder, Size = V(s * 0.25, s, s), Color = color,
					Material = (Util.rand(0, 1) > 0.5) and Enum.Material.Neon or Enum.Material.Foil,
					CFrame = (p.CFrame * CFrame.new(local3)) * CFrame.Angles(Util.rand(0, 6), Util.rand(0, 6), 0),
					CastShadow = false,
				}, VFX.folder)
				table.insert(items, { part = c, v = V(Util.rand(-4, 4), Util.rand(6, 16), Util.rand(-4, 4)), spin = V(Util.rand(-6, 6), Util.rand(-6, 6), 0) })
			end
			VFX.simulate(items, { gravity = -14, bounce = false, life = Util.rand(1.5, 2.5) })
			Util.tween(p, { Transparency = 1 }, 0.35)
			for _, ch in ipairs(p:GetChildren()) do
				if ch:IsA("PointLight") or ch:IsA("ParticleEmitter") then
					ch.Enabled = false
				end
			end
		end)
	end
	-- لمعان عام
	local cf, size = model:GetBoundingBox()
	local a = Util.part({ Size = size, Transparency = 1, CFrame = cf }, VFX.folder)
	local e = emitter(a, { c0 = color, s0 = 1.4, s1 = 0, life = 2, speed = 4, rate = 80, light = 1, volume = true, accel = V(0, 8, 0) })
	task.delay(dur + 0.5, function()
		e.Enabled = false
		Debris:AddItem(a, 4)
	end)
end

---------------------------------------------------------------------
-- كرتوني
---------------------------------------------------------------------
function VFX.poof(pos, o)
	o = o or {}
	local scale = o.scale or 1
	local color = o.color or Color3.new(1, 1, 1)
	for _ = 1, 9 do
		local b = Util.part({
			Shape = Enum.PartType.Ball, Size = Vector3.one * Util.rand(1.2, 2) * scale, Color = color,
			CFrame = CFrame.new(pos + Util.rng:NextUnitVector() * 0.8 * scale), CastShadow = false,
		}, VFX.folder)
		local to = b.Position + Util.rng:NextUnitVector() * 2.4 * scale + V(0, 0.8, 0)
		Util.tween(b, { Size = b.Size * 2.2, Transparency = 1, CFrame = CFrame.new(to) }, 0.6, Enum.EasingStyle.Quad)
		Debris:AddItem(b, 2)
	end
	-- نجوم
	local a = anchor(pos)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(8 * scale, 0, 8 * scale, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Parent = a
	for i = 1, 7 do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Text = "★"
		t.Font = Enum.Font.GothamBlack
		t.TextScaled = true
		t.TextColor3 = (i % 2 == 0) and Color3.fromRGB(255, 230, 80) or Color3.new(1, 1, 1)
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Size = UDim2.fromScale(0.16, 0.16)
		t.Position = UDim2.fromScale(0.5, 0.5)
		t.Parent = bb
		local ang = (i / 7) * math.pi * 2
		Util.tween(t, { Position = UDim2.fromScale(0.5 + math.cos(ang) * 0.42, 0.5 + math.sin(ang) * 0.42), Rotation = 180, TextTransparency = 1 }, 0.9, Enum.EasingStyle.Quad)
	end
	VFX.burst(pos, { c0 = Color3.fromRGB(255, 240, 150), s0 = 0.8, s1 = 0, life = 0.8, speed = 12, count = 25, light = 1 })
	Debris:AddItem(a, 2)
end

-- نص كوميكس ينبثق في العالم
function VFX.popText(pos, text, o)
	o = o or {}
	local a = anchor(pos)
	local size = o.size or 6
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(size, 0, size * 0.42, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Parent = a
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.LuckiestGuy
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = o.color or Color3.fromRGB(255, 230, 80)
	t.Rotation = o.rotation or Util.rand(-12, 12)
	t.Parent = bb
	local st = Instance.new("UIStroke")
	st.Thickness = 4
	st.Color = Color3.fromRGB(20, 15, 10)
	st.Parent = t
	local sc = Instance.new("UIScale")
	sc.Scale = 0
	sc.Parent = t
	Util.tween(sc, { Scale = 1 }, 0.25, Enum.EasingStyle.Back)
	Util.tween(bb, { StudsOffsetWorldSpace = V(0, o.rise or 2, 0) }, o.life or 1.4, Enum.EasingStyle.Sine)
	Util.delay((o.life or 1.4) * 0.7, function()
		Util.tween(t, { TextTransparency = 1 }, 0.35)
		Util.tween(st, { Transparency = 1 }, 0.35)
	end)
	Debris:AddItem(a, (o.life or 1.4) + 6)
end

-- هالة مستمرة على قطعة (ترجع emitter)
function VFX.aura(part, o)
	o = o or {}
	return emitter(part, {
		tex = o.tex or "fire", c0 = o.color or Config.Colors.GoldGlow, c1 = o.color2 or Config.Colors.Gold,
		s0 = o.size or 2, s1 = 0.2, life = o.life or 0.7, speed = o.speed or 3, rate = o.rate or 40, light = 1,
		surface = true, accel = V(0, o.up or 8, 0), t0 = 0.2,
	})
end

-- درع روبلوكس الكلاسيكي (عند الرسبون)
function VFX.forceField(model, t)
	local ff = Instance.new("ForceField")
	ff.Visible = true
	ff.Parent = model
	Debris:AddItem(ff, t or 2)
end

function VFX.clear()
	if VFX.folder then
		VFX.folder:ClearAllChildren()
	end
end

return VFX

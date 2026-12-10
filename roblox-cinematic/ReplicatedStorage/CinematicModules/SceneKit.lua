--[[
	SceneKit (ModuleScript)
	المكان: ReplicatedStorage > CinematicModules > SceneKit

	أدوات مشتركة للمشاهد: عملة الروبوكس، كرة الطاقة، خطوات الوحوش،
	ضربة أرضية كاملة (impact)، أشواك الجليد، تكسير الأغصان.
]]

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local VFX = require(script.Parent.VFX)

local Kit = {}
local V = Vector3.new
local rad = math.rad

---------------------------------------------------------------------
-- عملة الروبوكس (محورها X = وجه العملة)
---------------------------------------------------------------------
function Kit.makeCoin(parent, r)
	local C = Config.Colors
	local model = Instance.new("Model")
	model.Name = "RobuxCoin"
	local body = Util.part({ Name = "Body", Shape = Enum.PartType.Cylinder, Size = V(r * 0.3, r * 2, r * 2), Color = C.GoldLight, Material = Enum.Material.Foil, Reflectance = 0.1 }, model)
	local rim = Util.part({ Shape = Enum.PartType.Cylinder, Size = V(r * 0.24, r * 2.25, r * 2.25), Color = C.GoldDark, Material = Enum.Material.Metal }, model)
	local ring = Util.part({ Shape = Enum.PartType.Cylinder, Size = V(r * 0.34, r * 1.55, r * 1.55), Color = C.Gold, Material = Enum.Material.Metal }, model)
	local emblem = Util.part({ Size = V(r * 0.38, r * 0.8, r * 0.8), Color = C.GoldGlow, Material = Enum.Material.Neon, CFrame = CFrame.Angles(rad(15), 0, 0) }, model)
	local hole = Util.part({ Size = V(r * 0.4, r * 0.36, r * 0.36), Color = C.GoldDeep, Material = Enum.Material.Metal, CFrame = CFrame.Angles(rad(15), 0, 0) }, model)
	for _, p in ipairs({ rim, ring, emblem, hole }) do
		Util.weld(body, p)
	end
	local light = Instance.new("PointLight")
	light.Color = C.GoldGlow
	light.Range = 6
	light.Brightness = 1
	light.Parent = body
	model.PrimaryPart = body
	model.Parent = parent
	return model, { body = body, emblem = emblem, light = light }
end

function Kit.coinGlow(refs, amount, dur)
	Util.tween(refs.light, { Brightness = 1 + amount * 9, Range = 6 + amount * 24 }, dur or 0.4)
	Util.tween(refs.emblem, { Color = Config.Colors.GoldGlow:Lerp(Color3.new(1, 1, 1), amount * 0.6) }, dur or 0.4)
end

---------------------------------------------------------------------
-- كرة طاقة ذهبية (بقايا الوحش)
---------------------------------------------------------------------
function Kit.makeOrb(parent, pos, color)
	color = color or Config.Colors.GoldGlow
	local model = Instance.new("Model")
	model.Name = "EnergyOrb"
	local core = Util.part({ Name = "Core", Shape = Enum.PartType.Ball, Size = V(2.4, 2.4, 2.4), Color = color, Material = Enum.Material.Neon, CastShadow = false, CFrame = CFrame.new(pos) }, model)
	local shell = Util.part({ Shape = Enum.PartType.Ball, Size = V(4, 4, 4), Color = color, Material = Enum.Material.ForceField, CastShadow = false, CFrame = CFrame.new(pos) }, model)
	Util.weld(core, shell)
	core.Anchored = true
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = 18
	l.Brightness = 3
	l.Parent = core
	VFX.emitter(core, { c0 = color, s0 = 0.8, s1 = 0, life = 1.2, speed = 2, rate = 30, light = 1, accel = V(0, 3, 0) })
	model.PrimaryPart = core
	model.Parent = parent
	local t0 = Util.clock
	local unbind
	unbind = Util.bindUpdate(function()
		if not model.Parent then
			unbind()
			return
		end
		if model:GetAttribute("Bob") ~= false then
			local t = Util.clock - t0
			local base = model:GetAttribute("Base") or pos
			model:PivotTo(CFrame.new(base + V(0, math.sin(t * 2) * 0.5, 0)) * CFrame.Angles(0, t, 0))
		end
	end)
	model:SetAttribute("Base", pos)
	return model
end

---------------------------------------------------------------------
-- خطوات
---------------------------------------------------------------------
function Kit.monsterSteps(ctx, rig)
	rig.onStep = function(r, side)
		local leg = side == "R" and r.parts.rl or r.parts.ll
		local p = leg.Position
		local s = r:scale()
		VFX.stomp(V(p.X, ctx.gy, p.Z), s)
		ctx.Cam.shake(0.2 * s, 5)
		Util.sound("MonsterStep", { pitchJitter = true, speed = 0.4 / s })
	end
end

function Kit.humanSteps(rig)
	rig.onStep = function(r)
		Util.sound("Footstep", { volume = 0.25 * r:scale(), pitchJitter = true, speed = 1.2 / math.sqrt(r:scale()) })
	end
end

---------------------------------------------------------------------
-- ضربة أرضية كاملة
---------------------------------------------------------------------
function Kit.impact(ctx, pos, o)
	o = o or {}
	local s = o.scale or 1
	local color = o.color or Config.Colors.GoldGlow
	local g = V(pos.X, ctx.gy, pos.Z)
	VFX.shockwave(g, { radius = 28 * s, color = color, dur = 0.9, sphereAt = pos })
	VFX.dust(g, { size = 6 * s, count = 35, speed = 20 * s })
	VFX.debris(g, { count = math.floor(18 * math.min(s, 1.6)), force = 30 * s, maxSize = 2.2 * s })
	VFX.groundCracks(g, { count = 9, length = 15 * s, width = 0.7 * s, glow = o.glowCracks, color = o.glowCracks and color or nil })
	VFX.crater(g, { radius = 5 * s })
	VFX.burst(g + V(0, 1, 0), { c0 = color, s0 = 1.6 * s, s1 = 0, life = 0.8, speed = 35 * s, count = 50, light = 1 })
	VFX.explosion(g, 4)
	Util.sound("BigImpact")
	ctx.Cam.shake(o.shake or 1.4, 2.2)
	ctx.Cam.fovKick(o.kick or 6, 0.5)
	if o.flash ~= false then
		ctx.UI.flash(Color3.new(1, 1, 1), 0.25, 0.3)
	end
end

---------------------------------------------------------------------
-- أشواك جليد + جذور تطلع من الأرض بخط
---------------------------------------------------------------------
function Kit.spikeLine(ctx, from, to, n)
	local C = Config.Colors
	local dir = Util.dirFlat(from, to)
	for i = 1, n do
		local p = from:Lerp(to, i / n)
		Util.delay(i * 0.06, function()
			local len = 5 + i * 0.7
			local at = V(p.X, ctx.gy, p.Z) + V(Util.rand(-1.5, 1.5), 0, Util.rand(-1.5, 1.5))
			local up = (V(0, 1, 0) + dir * 0.6).Unit
			local isRoot = i % 2 == 0
			local part = Util.part({
				Size = isRoot and V(len * 0.22, len * 0.22, len) or V(len * 0.3, len * 0.3, len),
				Color = isRoot and C.Bark or C.Ice,
				Material = isRoot and Enum.Material.Wood or Enum.Material.Glass,
				Transparency = isRoot and 0 or 0.15,
				Reflectance = isRoot and 0 or 0.3,
			}, VFX.folder)
			local cf = CFrame.lookAt(at, at + up) * CFrame.Angles(0, 0, rad(45))
			part.CFrame = cf * CFrame.new(0, 0, len * 0.7)
			Util.tween(part, { CFrame = cf * CFrame.new(0, 0, -len * 0.35) }, 0.14, Enum.EasingStyle.Back)
			VFX.burst(at + V(0, 1, 0), { c0 = Color3.new(1, 1, 1), c1 = C.Ice, s0 = 0.8, s1 = 0, life = 0.8, speed = 12, count = 12, light = 0.8 })
			VFX.dust(at, { size = 2.5, count = 6, speed = 6, life = 1.2, color = Color3.fromRGB(220, 230, 240) })
			ctx.Cam.shake(0.25, 6)
			Util.delay(3.5, function()
				Util.tween(part, { CFrame = cf * CFrame.new(0, 0, len * 0.7), Transparency = 1 }, 0.8)
				task.delay(1.5, function()
					part:Destroy()
				end)
			end)
		end)
	end
end

---------------------------------------------------------------------
-- تكسير أغصان الشجرة وطيرانها
---------------------------------------------------------------------
function Kit.breakBranches(ctx, tree, fraction, push, gentle, extras)
	local function detach(list, count)
		local items = {}
		local i = 0
		while i < count and #list > 0 do
			i += 1
			local b = table.remove(list, Util.randInt(1, #list))
			if b and b.Parent then
				for _, w in ipairs(b:GetChildren()) do
					if w:IsA("Weld") or w:IsA("WeldConstraint") then
						w:Destroy()
					end
				end
				b.Anchored = true
				b.Parent = VFX.folder
				local v = (push or Vector3.zero) * Util.rand(10, 26)
					+ V(Util.rand(-8, 8), gentle and Util.rand(0, 6) or Util.rand(12, 26), Util.rand(-8, 8))
				table.insert(items, { part = b, v = v, spin = V(Util.rand(-6, 6), Util.rand(-6, 6), Util.rand(-6, 6)) })
			end
		end
		return items
	end
	local refs = tree.refs
	local items = detach(refs.branches, math.ceil(#refs.branches * fraction))
	if extras then
		for _, it in ipairs(detach(refs.leaves, #refs.leaves)) do
			table.insert(items, it)
		end
		for _, it in ipairs(detach(refs.snow, math.ceil(#refs.snow * 0.7))) do
			table.insert(items, it)
		end
	end
	for _, it in ipairs(items) do
		VFX.burst(it.part.Position, { c0 = Color3.new(1, 1, 1), c1 = Config.Colors.Ice, s0 = 0.6, s1 = 0, life = 0.8, speed = 8, count = 6, light = 0.6 })
	end
	VFX.simulate(items, { life = 4, groundY = ctx.gy })
end

---------------------------------------------------------------------
-- مساعدات
---------------------------------------------------------------------
-- زاوية التفات الرقبة نحو نقطة (موجب = يسار)
function Kit.neckYaw(rig, target, limit)
	local l = rig:getCF():PointToObjectSpace(target)
	local a = math.deg(math.atan2(-l.X, -l.Z))
	return math.clamp(a, -(limit or 70), limit or 70)
end

function Kit.side(dir)
	return V(-dir.Z, 0, dir.X)
end

return Kit

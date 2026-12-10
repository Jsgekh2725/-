--[[
	Rig (ModuleScript)
	المكان: ReplicatedStorage > CinematicModules > Rig

	نظام تحريك إجرائي (Procedural Animation) لكل الشخصيات والوحوش:
	- Poses بزوايا لكل مفصل مع انتقال ناعم (anticipation / follow-through)
	- Loops: idle / walk / run / heavy ... مع مزج بين الحلقات
	- يدعم Model:ScaleTo (تكبير/تصغير) بدون ما تخرب المفاصل

	نظام الزوايا (بالدرجات) في فضاء الجذع:
	  الذراع/الرجل: X موجب = للأمام ، Z موجب = لجهة اليمين
	  Root: X سالب = انحناء للأمام ، Y موجب = التفاف لليسار
	  Neck: X موجب = يرفع راسه ، Y موجب = يلتفت لليسار
]]

local Util = require(script.Parent.Util)

local Rig = {}
Rig.__index = Rig

local rad = math.rad
local ZERO = Vector3.zero
local V = Vector3.new

---------------------------------------------------------------------
-- حلقات الحركة
---------------------------------------------------------------------
Rig.Loops = {
	idle = {
		freq = 0,
		fn = function(t, a)
			local s = math.sin(t * 2.2)
			return {
				Root = V(s * 1.5 * a, 0, 0),
				RootPos = V(0, s * 0.05 * a, 0),
				RS = V(s * 2 * a, 0, (3 + s * 2) * a),
				LS = V(s * 2 * a, 0, -(3 + s * 2) * a),
				Neck = V(-s * 2 * a, 0, 0),
			}
		end,
	},
	walk = {
		freq = 7,
		fn = function(t, a)
			local s = math.sin(t * 7)
			local b = math.abs(math.cos(t * 7))
			return {
				RH = V(s * 38 * a, 0, 0),
				LH = V(-s * 38 * a, 0, 0),
				RS = V(-s * 32 * a, 0, 0),
				LS = V(s * 32 * a, 0, 0),
				Root = V(-4 * a, s * 5 * a, 0),
				RootPos = V(0, b * 0.18 * a, 0),
				Neck = V(2 * a, -s * 4 * a, 0),
			}
		end,
	},
	run = {
		freq = 11,
		fn = function(t, a)
			local s = math.sin(t * 11)
			local b = math.abs(math.cos(t * 11))
			return {
				RH = V(s * 60 * a + 12 * a, 0, 0),
				LH = V(-s * 60 * a + 12 * a, 0, 0),
				RS = V(-s * 70 * a, 0, 8 * a),
				LS = V(s * 70 * a, 0, -8 * a),
				Root = V(-14 * a, s * 8 * a, 0),
				RootPos = V(0, b * 0.35 * a, 0),
				Neck = V(8 * a, 0, 0),
			}
		end,
	},
	-- مشي الوحوش الثقيل
	heavy = {
		freq = 3,
		fn = function(t, a)
			local s = math.sin(t * 3)
			local b = math.abs(math.cos(t * 3))
			return {
				RH = V(s * 26 * a, 0, 0),
				LH = V(-s * 26 * a, 0, 0),
				RS = V(-s * 22 * a, 0, 4 * a),
				LS = V(s * 22 * a, 0, -4 * a),
				Root = V(-6 * a, s * 8 * a, s * 5 * a),
				RootPos = V(0, -b * 0.6 * a, 0),
				Neck = V(-4 * a, -s * 6 * a, 0),
			}
		end,
	},
	-- تنفس وحش ثقيل
	beast = {
		freq = 0,
		fn = function(t, a)
			local s = math.sin(t * 1.4)
			return {
				Root = V(-3 * a + s * 2.5 * a, 0, 0),
				RootPos = V(0, s * 0.25 * a, 0),
				RS = V(6 * a + s * 3 * a, 0, (6 + s * 3) * a),
				LS = V(6 * a + s * 3 * a, 0, -(6 + s * 3) * a),
				Neck = V(-6 * a - s * 3 * a, 0, 0),
				Jaw = V(-math.max(0, s) * 4 * a, 0, 0),
			}
		end,
	},
	-- ارتجاف (خوف/طاقة)
	shake = {
		freq = 0,
		fn = function(t, a)
			local n1 = math.noise(t * 25, 0.3) * a
			local n2 = math.noise(t * 25, 7.1) * a
			return {
				Root = V(n1 * 6, n2 * 6, n1 * 4),
				RootPos = V(n2 * 0.15, 0, n1 * 0.15),
				Neck = V(n2 * 8, n1 * 8, 0),
				RS = V(n1 * 10, 0, n2 * 8),
				LS = V(n2 * 10, 0, n1 * 8),
			}
		end,
	},
	-- طفو بسيط
	float = {
		freq = 0,
		fn = function(t, a)
			local s = math.sin(t * 2)
			return {
				RootPos = V(0, s * 0.3 * a, 0),
				RS = V(0, 0, (10 + s * 5) * a),
				LS = V(0, 0, -(10 + s * 5) * a),
				RH = V(s * 5 * a, 0, 0),
				LH = V(-s * 5 * a, 0, 0),
			}
		end,
	},
	-- تعب وهو منسدح
	weak = {
		freq = 0,
		fn = function(t, a)
			local s = math.sin(t * 1.3)
			return {
				Neck = V(s * 3 * a, 0, 0),
				RS = V(s * 4 * a, 0, 0),
				RootPos = V(0, 0, s * 0.03 * a),
			}
		end,
	},
}

---------------------------------------------------------------------
-- وضعيات البشر (R6)
---------------------------------------------------------------------
Rig.Poses = {
	stand = {},
	confident = { RS = V(-8, 0, 22), LS = V(-8, 0, -22), Root = V(4, 0, 0), Neck = V(8, 0, 0), RH = V(0, 0, 6), LH = V(0, 0, -6) },
	showCoin = { RS = V(95, 0, -12), Neck = V(-8, 8, 0), LS = V(0, 0, -10), Root = V(0, -8, 0) },
	flipWind = { RS = V(35, 0, -5), Root = V(-6, -6, 0), Neck = V(-4, 0, 0), RH = V(6, 0, 0), RootPos = V(0, -0.25, 0) },
	flipRelease = { RS = V(175, 0, 0), Neck = V(32, 0, 0), Root = V(6, 0, 0), LS = V(-15, 0, -20) },
	lookUp = { Neck = V(30, 0, 0), RS = V(20, 0, 15), LS = V(20, 0, -15), Root = V(5, 0, 0) },
	shocked = { RS = V(45, 0, 35), LS = V(45, 0, -35), Root = V(10, 0, 0), Neck = V(10, 0, 0), RH = V(-8, 0, 8), LH = V(8, 0, -8) },
	dodge = { Root = V(-20, 0, 32), RH = V(20, 0, 30), LH = V(20, 0, -10), RS = V(10, 0, 95), LS = V(30, 0, -70), Neck = V(0, 0, -20) },
	crouchLand = { RootPos = V(0, -0.7, 0), Root = V(-25, 0, 0), RH = V(45, 0, 12), LH = V(5, 0, -14), RS = V(35, 0, 45), LS = V(20, 0, -50), Neck = V(18, 0, 0) },
	relieved = { RS = V(150, 0, -40), LS = V(-5, 0, -10), Neck = V(-10, 0, 0), Root = V(4, 0, 0) },
	holdItem = { RS = V(75, 0, -18), Neck = V(-15, 10, 0), LS = V(0, 0, -8), Root = V(0, -6, 0) },
	throwWind = { RS = V(200, 0, 10), LS = V(80, 0, -10), Root = V(10, -28, 0), RH = V(-18, 0, 4), LH = V(24, 0, -4), Neck = V(0, 20, 0) },
	throwRelease = { RS = V(60, 0, -10), LS = V(-25, 0, -25), Root = V(-18, 28, 0), RH = V(22, 0, 0), LH = V(-28, 0, 0), Neck = V(-6, -18, 0) },
	cheer = { RS = V(165, 0, 25), LS = V(165, 0, -25), Neck = V(18, 0, 0), Root = V(6, 0, 0) },
	laugh = { RS = V(30, 0, -38), LS = V(30, 0, 38), Root = V(14, 0, 0), Neck = V(24, 0, 0) },
	point = { RS = V(90, 0, 0), Neck = V(0, 0, 0), Root = V(0, 12, 0) },
	scared = { RS = V(70, 0, -30), LS = V(70, 0, 30), Root = V(12, 0, 0), Neck = V(-10, 0, 0), RH = V(-6, 0, 6), LH = V(6, 0, -6), RootPos = V(0, -0.2, 0) },
	-- منسدح على ظهره (يستخدم مع Rig:lieDown)
	lying = { RS = V(0, 0, 45), LS = V(0, 0, -40), RH = V(0, 0, 12), LH = V(0, 0, -8) },
	reachUp = { RS = V(95, 0, 10), LS = V(0, 0, -40), RH = V(0, 0, 12), LH = V(0, 0, -8) },
	dead = { RS = V(0, 0, 80), LS = V(0, 0, -75), RH = V(0, 0, 18), LH = V(0, 0, -14), Neck = V(0, 0, 0) },
	sitDazed = { RH = V(90, 0, 10), LH = V(90, 0, -10), RootPos = V(0, -1.5, 0), RS = V(10, 0, 25), LS = V(10, 0, -25), Neck = V(0, 0, 8) },
	-- poxacot
	twoHands = { RS = V(80, 0, -22), LS = V(80, 0, 22), Neck = V(-12, 0, 0) },
	toMouth = { RS = V(125, 0, -22), LS = V(125, 0, 22), Neck = V(6, 0, 0), Root = V(6, 0, 0) },
	bendGrab = { Root = V(-42, 0, 0), RH = V(42, 0, 0), LH = V(42, 0, 0), RootPos = V(0, -0.55, 0.2), RS = V(10, 0, -16), LS = V(10, 0, 16), Neck = V(-15, 0, 0) },
	bigBelly = { RS = V(25, 0, -30), LS = V(25, 0, 30), Root = V(12, 0, 0), Neck = V(18, 0, 0) },
	powerUp = { RS = V(-15, 0, 45), LS = V(-15, 0, -45), Root = V(10, 0, 0), Neck = V(30, 0, 0), RH = V(0, 0, 12), LH = V(0, 0, -12) },
	victory = { RS = V(-10, 0, 20), LS = V(170, 0, -15), Root = V(6, 0, 0), Neck = V(12, 0, 0), RH = V(0, 0, 8), LH = V(0, 0, -8) },
}

---------------------------------------------------------------------
-- إنشاء
---------------------------------------------------------------------
-- joints: { Neck = Motor6D, RS = ..., LS = ..., RH = ..., LH = ..., Root = ..., Jaw = ... }
function Rig.new(model, joints, info)
	local self = setmetatable({}, Rig)
	self.model = model
	self.info = info or {}
	self.refScale = model:GetScale()
	self.joints = {}
	for name, m in pairs(joints) do
		if m then
			self.joints[name] = {
				m = m,
				p = m.C0.Position,
				r = m.C0 - m.C0.Position,
				rot = ZERO,
				pos = ZERO,
			}
		end
	end
	self.cur = nil -- الحلقة الحالية
	self.prev = nil
	self.onStep = nil
	self.unbind = Util.bindUpdate(function(dt, sdt)
		self:_update(dt, sdt)
	end)
	return self
end

local function evalLoop(L, sdt, self)
	if not L then
		return nil
	end
	local def = Rig.Loops[L.name]
	if not def then
		return nil
	end
	local lastPhase = L.t * def.freq
	L.t += sdt * L.speed
	if def.freq > 0 and self.onStep then
		local p0 = math.floor(lastPhase / math.pi)
		local p1 = math.floor((L.t * def.freq) / math.pi)
		if p1 ~= p0 and L.w > 0.5 then
			task.spawn(self.onStep, self, (p1 % 2 == 0) and "R" or "L")
		end
	end
	return def.fn(L.t, L.amp, self)
end

function Rig:_update(_, sdt)
	if not self.model.Parent then
		return
	end
	local a = evalLoop(self.cur, sdt, self)
	local b = evalLoop(self.prev, sdt, self)
	local wa = self.cur and self.cur.w or 0
	local wb = self.prev and self.prev.w or 0
	local k = self.model:GetScale() / self.refScale

	for name, j in pairs(self.joints) do
		local r = j.rot
		local p = j.pos
		if a then
			if a[name] then r += a[name] * wa end
			if a[name .. "Pos"] then p += a[name .. "Pos"] * wa end
		end
		if b then
			if b[name] then r += b[name] * wb end
			if b[name .. "Pos"] then p += b[name .. "Pos"] * wb end
		end
		j.m.C0 = CFrame.new((j.p + p) * k) * CFrame.Angles(rad(r.X), rad(r.Y), rad(r.Z)) * j.r
	end
end

---------------------------------------------------------------------
-- الوضعيات
---------------------------------------------------------------------
-- target: جدول زوايا. المفاصل غير المذكورة ترجع للصفر (إلا keep = true)
function Rig:pose(target, dur, style, dir, keep)
	if type(target) == "string" then
		target = (self.info.poses and self.info.poses[target]) or Rig.Poses[target] or {}
	end
	local from, to = {}, {}
	for name, j in pairs(self.joints) do
		from[name] = { j.rot, j.pos }
		local tr = target[name]
		local tp = target[name .. "Pos"]
		if keep then
			tr = tr or j.rot
			tp = tp or j.pos
		end
		to[name] = { tr or ZERO, tp or ZERO }
	end
	if self.poseTween then
		Util.cancel(self.poseTween)
	end
	if not dur or dur <= 0 then
		for name, j in pairs(self.joints) do
			j.rot, j.pos = to[name][1], to[name][2]
		end
		return nil
	end
	self.poseTween = Util.tweenFn(dur, function(e)
		for name, j in pairs(self.joints) do
			j.rot = from[name][1]:Lerp(to[name][1], e)
			j.pos = from[name][2]:Lerp(to[name][2], e)
		end
	end, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out)
	return self.poseTween
end

function Rig:poseWait(target, dur, style, dir, keep)
	Util.await(self:pose(target, dur, style, dir, keep))
end

-- تشغيل حلقة حركة مع مزج ناعم
function Rig:loop(name, speed, amp, fade)
	fade = fade or 0.3
	if self.cur and self.cur.name == name then
		self.cur.speed = speed or self.cur.speed
		self.cur.amp = amp or self.cur.amp
		return
	end
	if self.prev and self.prevTween then
		Util.cancel(self.prevTween)
	end
	self.prev = self.cur
	self.cur = name and { name = name, t = 0, speed = speed or 1, amp = amp or 1, w = 0 } or nil
	local cur, prev = self.cur, self.prev
	local pw = prev and prev.w or 0
	self.prevTween = Util.tweenFn(fade, function(e)
		if cur then cur.w = e end
		if prev then prev.w = pw * (1 - e) end
	end, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
end

function Rig:stopLoop(fade)
	self:loop(nil, nil, nil, fade)
end

---------------------------------------------------------------------
-- الحركة في العالم
---------------------------------------------------------------------
function Rig:getCF()
	return self.model:GetPivot()
end

function Rig:pos()
	return self.model:GetPivot().Position
end

function Rig:scale()
	return self.model:GetScale()
end

function Rig:setCF(cf)
	self.model:PivotTo(cf)
end

-- نقطة محلية (بوحدات الحجم الأصلي) → عالمية
function Rig:point(localVec)
	return self.model:GetPivot() * (localVec * (self:scale() / self.refScale))
end

function Rig:moveTo(cf, dur, style, dir)
	if self.moveTween then
		Util.cancel(self.moveTween)
	end
	local from = self:getCF()
	self.moveTween = Util.tweenFn(dur, function(e)
		self.model:PivotTo(from:Lerp(cf, e))
	end, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.InOut)
	return self.moveTween
end

function Rig:turnTo(target, dur, style)
	local p = self:pos()
	return self:moveTo(Util.faceCF(p, target), dur or 0.4, style or Enum.EasingStyle.Sine)
end

-- قفزة/طيران بقوس مع دوران إضافي (spin: Vector3 بالدرجات حول محاور الجسم)
function Rig:arcTo(cf, height, dur, spin, style)
	if self.moveTween then
		Util.cancel(self.moveTween)
	end
	local from = self:getCF()
	spin = spin or ZERO
	local c = (self.info.centerY or 3) * (self:scale() / self.refScale)
	self.moveTween = Util.tweenFn(dur, function(e, lin)
		local base = from:Lerp(cf, e)
		local h = math.sin(lin * math.pi) * height
		local s = spin * e -- دوران حول مركز الجسم (spin يفضل يكون من مضاعفات 360)
		self.model:PivotTo(base * CFrame.new(0, h + c, 0) * CFrame.Angles(rad(s.X), rad(s.Y), rad(s.Z)) * CFrame.new(0, -c, 0))
	end, style or Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	return self.moveTween
end

-- يمشي لنقطة (يحجز التنفيذ حتى يوصل)
function Rig:walkTo(target, speed, loopName, loopSpeed)
	local p = self:pos()
	local goal = Vector3.new(target.X, p.Y, target.Z)
	local dist = (goal - p).Magnitude
	if dist < 0.05 then
		return
	end
	local face = Util.faceCF(p, goal)
	self:moveTo(face, 0.25, Enum.EasingStyle.Sine)
	Util.wait(0.15)
	self:loop(loopName or "walk", loopSpeed or 1, 1, 0.2)
	local tw = self:moveTo(face - face.Position + goal, dist / (speed or 12), Enum.EasingStyle.Linear)
	Util.await(tw)
end

-- يطيح على ظهره. lift = نصف سماكة الجسم
function Rig:lieCF(groundCF, lift)
	return groundCF * CFrame.new(0, lift or 0.5, 0) * CFrame.Angles(rad(90), 0, 0)
end

---------------------------------------------------------------------
-- أجزاء
---------------------------------------------------------------------
function Rig:part(name)
	return self.model:FindFirstChild(name, true)
end

-- طرف اليد (نهاية الذراع)
function Rig:hand(side)
	local arm = self.info.arms and self.info.arms[side] or self:part(side == "R" and "Right Arm" or "Left Arm")
	if not arm then
		return self:pos()
	end
	return (arm.CFrame * CFrame.new(0, -arm.Size.Y / 2, 0)).Position
end

function Rig:handCF(side)
	local arm = self.info.arms and self.info.arms[side] or self:part(side == "R" and "Right Arm" or "Left Arm")
	return arm.CFrame * CFrame.new(0, -arm.Size.Y / 2 - 0.1, 0)
end

function Rig:head()
	return self.info.head or self:part("Head")
end

---------------------------------------------------------------------
-- مظهر
---------------------------------------------------------------------
function Rig:expr(name, dur)
	if self.face then
		self.face:set(name, dur)
	end
end

function Rig:highlight(color, fill, dur, outline)
	local h = self._hl
	if not h then
		h = Instance.new("Highlight")
		h.FillTransparency = 1
		h.OutlineTransparency = 1
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Adornee = self.model
		h.Parent = self.model
		self._hl = h
	end
	h.FillColor = color or h.FillColor
	h.OutlineColor = color or h.OutlineColor
	return Util.tween(h, { FillTransparency = fill or 1, OutlineTransparency = outline or 1 }, dur or 0.3)
end

-- وميض ضرر سريع
function Rig:hitFlash(color)
	self:highlight(color or Color3.new(1, 1, 1), 0.15, 0.04, 0.2)
	Util.delay(0.12, function()
		self:highlight(nil, 1, 0.25, 1)
	end)
end

function Rig:setVisible(v)
	for _, d in ipairs(self.model:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then
			pcall(function()
				d.LocalTransparencyModifier = v and 0 or 1
			end)
		elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
			d.Enabled = v
		elseif d:IsA("ParticleEmitter") or d:IsA("PointLight") or d:IsA("SurfaceLight") then
			if not v then
				d:SetAttribute("WasEnabled", d.Enabled)
				d.Enabled = false
			elseif d:GetAttribute("WasEnabled") ~= nil then
				d.Enabled = d:GetAttribute("WasEnabled")
			end
		end
	end
	self.visible = v
end

-- تكبير/تصغير ناعم (Model:ScaleTo)
function Rig:scaleTo(s, dur, style, dir)
	if self.scaleTween then
		Util.cancel(self.scaleTween)
	end
	local from = self:scale()
	if not dur or dur <= 0 then
		self.model:ScaleTo(s)
		return nil
	end
	self.scaleTween = Util.tweenFn(dur, function(e)
		local v = from + (s - from) * e
		if v > 0.01 then
			self.model:ScaleTo(v)
		end
	end, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out)
	return self.scaleTween
end

function Rig:destroy()
	if self.unbind then
		self.unbind()
	end
	if self.model then
		self.model:Destroy()
	end
end

return Rig

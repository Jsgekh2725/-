--[[
	Util (ModuleScript)
	المكان: ReplicatedStorage > CinematicModules > Util

	محرك الوقت للسينمائية:
	- Tween خاص يدعم السلو موشن (timeScale) بدل TweenService العادي
	- wait بزمن مُبطأ
	- أدوات إنشاء القطع واللحام والأصوات
]]

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local Config = require(script.Parent.Config)

local Util = {}

Util.timeScale = 1 -- 1 = طبيعي، 0.2 = سلو موشن
Util.clock = 0     -- الوقت المُبطأ المتراكم
Util.rng = Random.new(20251208)

local tweens = {}
local updaters = {}
local emitters = setmetatable({}, { __mode = "k" })
local sounds = setmetatable({}, { __mode = "k" })
local lastScale = 1

local function setProp(o, k, v)
	o[k] = v
end

local function lerp(a, b, t)
	local ty = typeof(a)
	if ty == "number" then
		return a + (b - a) * t
	elseif ty == "CFrame" or ty == "Vector3" or ty == "Color3" or ty == "UDim2" or ty == "Vector2" then
		return a:Lerp(b, t)
	end
	if t >= 1 then
		return b
	end
	return a
end
Util.lerp = lerp

---------------------------------------------------------------------
-- الحلقة الرئيسية
---------------------------------------------------------------------
local function applyTimeScaleToMedia()
	local ts = Util.timeScale
	local pts = math.clamp(ts, 0, 1)
	for e in pairs(emitters) do
		if e.Parent then
			e.TimeScale = pts
		else
			emitters[e] = nil
		end
	end
	for s in pairs(sounds) do
		if s.Parent then
			local base = s:GetAttribute("BaseSpeed") or 1
			s.PlaybackSpeed = base * (0.55 + 0.45 * pts)
		else
			sounds[s] = nil
		end
	end
	lastScale = ts
end

local function step(dt)
	dt = math.min(dt, 1 / 20)
	local sdt = dt * Util.timeScale
	Util.clock += sdt

	local list = {}
	for tw in pairs(tweens) do
		list[#list + 1] = tw
	end
	for _, tw in ipairs(list) do
		if tw.done then
			tweens[tw] = nil
		else
			tw.t += (tw.real and dt or sdt)
			local a = math.clamp(tw.t / tw.dur, 0, 1)
			local e = TweenService:GetValue(a, tw.style, tw.dir)
			if tw.fn then
				local ok, err = pcall(tw.fn, e, a)
				if not ok then
					warn("[Cinematic] tween error: " .. tostring(err))
					a = 1
				end
			else
				for k, p in pairs(tw.props) do
					pcall(setProp, tw.obj, k, lerp(p.from, p.to, e))
				end
			end
			if a >= 1 then
				tw.done = true
				tweens[tw] = nil
			end
		end
	end

	local i = 1
	while i <= #updaters do
		local u = updaters[i]
		if u.alive then
			local ok, err = pcall(u.fn, dt, sdt)
			if not ok then
				warn("[Cinematic] updater error: " .. tostring(err))
				u.alive = false
			end
			i += 1
		else
			table.remove(updaters, i)
		end
	end

	if math.abs(Util.timeScale - lastScale) > 0.005 then
		applyTimeScaleToMedia()
	end
end

RunService:BindToRenderStep("CinematicUtil", Enum.RenderPriority.Camera.Value - 1, step)

---------------------------------------------------------------------
-- Tween
---------------------------------------------------------------------
-- Util.tween(obj, {Prop = value}, مدة, EasingStyle, EasingDirection, realTime?)
function Util.tween(obj, props, dur, style, dir, real)
	local tw = {
		obj = obj,
		props = {},
		dur = math.max(dur or 0.3, 1e-3),
		t = 0,
		style = style or Enum.EasingStyle.Quad,
		dir = dir or Enum.EasingDirection.Out,
		real = real,
	}
	for other in pairs(tweens) do
		if other.obj == obj and other.props then
			for k in pairs(props) do
				other.props[k] = nil
			end
		end
	end
	for k, v in pairs(props) do
		tw.props[k] = { from = obj[k], to = v }
	end
	tweens[tw] = true
	return tw
end

-- Tween بدالة: fn(alpha مع Easing, alpha خطي)
function Util.tweenFn(dur, fn, style, dir, real)
	local tw = {
		fn = fn,
		dur = math.max(dur or 0.3, 1e-3),
		t = 0,
		style = style or Enum.EasingStyle.Quad,
		dir = dir or Enum.EasingDirection.Out,
		real = real,
	}
	tweens[tw] = true
	return tw
end

function Util.cancel(tw)
	if tw then
		tw.done = true
		tweens[tw] = nil
	end
end

function Util.await(tw)
	while tw and not tw.done do
		RunService.Heartbeat:Wait()
	end
end

function Util.tweenWait(...)
	Util.await(Util.tween(...))
end

---------------------------------------------------------------------
-- الوقت
---------------------------------------------------------------------
-- انتظار بزمن السينمائية (يتأثر بالسلو موشن)
function Util.wait(t)
	local target = Util.clock + (t or 0)
	repeat
		RunService.Heartbeat:Wait()
	until Util.clock >= target
end

-- انتظار حقيقي (ما يتأثر بالسلو موشن)
function Util.realWait(t)
	task.wait(t)
end

function Util.delay(t, fn, ...)
	local args = table.pack(...)
	task.spawn(function()
		Util.wait(t)
		fn(table.unpack(args, 1, args.n))
	end)
end

function Util.spawn(fn, ...)
	task.spawn(fn, ...)
end

-- تغيير سرعة الزمن بنعومة (ramp بالثواني الحقيقية)
function Util.setTimeScale(s, ramp)
	if Util._tsTween then
		Util.cancel(Util._tsTween)
		Util._tsTween = nil
	end
	if not ramp or ramp <= 0 then
		Util.timeScale = s
		return
	end
	local from = Util.timeScale
	Util._tsTween = Util.tweenFn(ramp, function(e)
		Util.timeScale = from + (s - from) * e
	end, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, true)
end

-- سلو موشن مؤقت
function Util.slowmo(scale, holdReal, rampIn, rampOut)
	Util.setTimeScale(scale, rampIn or 0.12)
	task.delay((rampIn or 0.12) + (holdReal or 0.5), function()
		Util.setTimeScale(1, rampOut or 0.25)
	end)
end

---------------------------------------------------------------------
-- تحديث كل فريم
---------------------------------------------------------------------
function Util.bindUpdate(fn)
	local u = { fn = fn, alive = true }
	table.insert(updaters, u)
	return function()
		u.alive = false
	end
end

-- يربط مجسم (Model/Part) بإطار CFrame متغير كل فريم
function Util.attach(target, getCF)
	return Util.bindUpdate(function()
		if not target.Parent then
			return
		end
		local cf = getCF()
		if cf then
			if target:IsA("Model") then
				target:PivotTo(cf)
			else
				target.CFrame = cf
			end
		end
	end)
end

function Util.registerEmitter(e)
	emitters[e] = true
	e.TimeScale = math.clamp(Util.timeScale, 0, 1)
end

---------------------------------------------------------------------
-- إنشاء
---------------------------------------------------------------------
function Util.create(class, props, parent)
	local inst = Instance.new(class)
	if props then
		for k, v in pairs(props) do
			inst[k] = v
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

function Util.part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	if props then
		for k, v in pairs(props) do
			p[k] = v
		end
	end
	if parent then
		p.Parent = parent
	end
	return p
end

-- لحام يحافظ على المكان الحالي
function Util.weld(p0, p1)
	local w = Instance.new("Weld")
	w.Name = "CineWeld"
	w.Part0 = p0
	w.Part1 = p1
	w.C0 = p0.CFrame:Inverse() * p1.CFrame
	w.C1 = CFrame.new()
	w.Parent = p1
	p1.Anchored = false
	p1.Massless = true
	return w
end

-- مفصل Motor6D محوره نقطة عالمية pivot (بدون دوران أساسي)
function Util.motor(name, p0, p1, pivot)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = p0
	m.Part1 = p1
	m.C0 = p0.CFrame:Inverse() * CFrame.new(pivot)
	m.C1 = p1.CFrame:Inverse() * CFrame.new(pivot)
	m.Parent = p0
	p1.Anchored = false
	return m
end

-- اسطوانة بين نقطتين
function Util.cylinder(a, b, thick, props, parent)
	local mid = (a + b) / 2
	local d = b - a
	local up = math.abs(d.Unit.Y) > 0.98 and Vector3.zAxis or Vector3.yAxis
	local p = Util.part(props, nil)
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(d.Magnitude, thick, thick)
	p.CFrame = CFrame.lookAt(mid, b, up) * CFrame.Angles(0, math.pi / 2, 0)
	if parent then
		p.Parent = parent
	end
	return p
end

-- مكعب ممدود بين نقطتين
function Util.beam(a, b, w, h, props, parent)
	local mid = (a + b) / 2
	local d = b - a
	local up = math.abs(d.Unit.Y) > 0.98 and Vector3.zAxis or Vector3.yAxis
	local p = Util.part(props, nil)
	p.Size = Vector3.new(w, h, d.Magnitude)
	p.CFrame = CFrame.lookAt(mid, b, up)
	if parent then
		p.Parent = parent
	end
	return p
end

---------------------------------------------------------------------
-- رياضيات
---------------------------------------------------------------------
function Util.rand(a, b)
	return Util.rng:NextNumber(a, b)
end

function Util.randInt(a, b)
	return Util.rng:NextInteger(a, b)
end

function Util.flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

function Util.dirFlat(from, to)
	local d = Util.flat(to - from)
	if d.Magnitude < 1e-3 then
		return Vector3.new(0, 0, -1)
	end
	return d.Unit
end

-- CFrame في pos ينظر أفقياً نحو target
function Util.faceCF(pos, target)
	local t = Vector3.new(target.X, pos.Y, target.Z)
	if (t - pos).Magnitude < 1e-3 then
		return CFrame.new(pos)
	end
	return CFrame.lookAt(pos, t)
end

---------------------------------------------------------------------
-- الأصوات
---------------------------------------------------------------------
function Util.sound(key, opts)
	local def = Config.Sounds[key]
	if not def or not def.Id or def.Id == "" then
		return nil
	end
	opts = opts or {}
	local s = Instance.new("Sound")
	s.Name = "Cine_" .. key
	s.SoundId = def.Id
	s.Volume = (opts.volume or def.Volume or 0.6)
	s.Looped = opts.looped == true
	local base = (opts.speed or def.Speed or 1) * (opts.pitchJitter and Util.rand(0.92, 1.08) or 1)
	s:SetAttribute("BaseSpeed", base)
	s.PlaybackSpeed = base * (0.55 + 0.45 * math.clamp(Util.timeScale, 0, 1))
	s.Parent = SoundService
	sounds[s] = true
	s:Play()
	if not s.Looped then
		s.Ended:Connect(function()
			s:Destroy()
		end)
		task.delay(opts.maxTime or 20, function()
			if s.Parent then
				s:Destroy()
			end
		end)
	end
	return s
end

---------------------------------------------------------------------
-- تنظيف
---------------------------------------------------------------------
function Util.reset()
	for tw in pairs(tweens) do
		tw.done = true
	end
	table.clear(tweens)
	for _, u in ipairs(updaters) do
		u.alive = false
	end
	Util.timeScale = 1
	applyTimeScaleToMedia()
end

return Util

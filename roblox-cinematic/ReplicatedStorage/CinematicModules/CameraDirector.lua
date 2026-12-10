--[[
	CameraDirector (ModuleScript)
	المكان: ReplicatedStorage > CinematicModules > CameraDirector

	مخرج الكاميرا السينمائية:
	cut / move / track / orbit / shake / fovKick / focus (Depth of Field)
	+ إطارات جاهزة: rel (بالنسبة لشخصية) و around (حول نقطة)
]]

local RunService = game:GetService("RunService")

local Util = require(script.Parent.Util)

local Cam = {}
local V = Vector3.new

Cam.cf = CFrame.new()
Cam.fov = 60
Cam.follow = nil
Cam.shakeAmp = 0
Cam.shakeDecay = 4
Cam.shakeFreq = 18
Cam.fovOffset = 0
Cam.handheld = 0.06 -- اهتزاز يد خفيف دائم (واقعية)
Cam.env = nil

local t = 0
local running = false

local function update(dt)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	t += dt
	local cf = Cam.cf
	if Cam.follow then
		local ok, res = pcall(Cam.follow, dt)
		if ok and res then
			cf = res
			Cam.cf = res
		end
	end
	-- اهتزاز
	local amp = Cam.shakeAmp
	local hh = Cam.handheld
	local nx = math.noise(t * Cam.shakeFreq, 1.7)
	local ny = math.noise(t * Cam.shakeFreq, 5.3)
	local nz = math.noise(t * Cam.shakeFreq, 9.1)
	local hx = math.noise(t * 0.6, 11.2) * hh
	local hy = math.noise(t * 0.6, 23.9) * hh
	local shake = CFrame.new(nx * amp * 0.6, ny * amp * 0.6, 0)
		* CFrame.Angles(math.rad(ny * amp * 2 + hx * 3), math.rad(nx * amp * 2 + hy * 3), math.rad(nz * amp * 1.5))
	Cam.shakeAmp = amp * math.exp(-Cam.shakeDecay * dt)
	if Cam.shakeAmp < 0.002 then
		Cam.shakeAmp = 0
	end
	camera.CFrame = cf * shake
	camera.FieldOfView = math.clamp(Cam.fov + Cam.fovOffset, 5, 110)
end

function Cam.start(env)
	Cam.env = env
	if running then
		return
	end
	running = true
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	RunService:BindToRenderStep("CinematicCamera", Enum.RenderPriority.Camera.Value + 1, update)
end

function Cam.stop()
	if not running then
		return
	end
	running = false
	RunService:UnbindFromRenderStep("CinematicCamera")
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
	Cam.follow = nil
	Cam.focus(false)
end

---------------------------------------------------------------------
-- لقطات
---------------------------------------------------------------------
function Cam.cut(cf, fov)
	Cam.follow = nil
	if Cam.moveTween then
		Util.cancel(Cam.moveTween)
	end
	Cam.cf = cf
	if fov then
		if Cam.fovTween then
			Util.cancel(Cam.fovTween)
		end
		Cam.fov = fov
	end
end

function Cam.move(cf, dur, style, dir, fov)
	Cam.follow = nil
	if Cam.moveTween then
		Util.cancel(Cam.moveTween)
	end
	local from = Cam.cf
	Cam.moveTween = Util.tweenFn(dur, function(e)
		Cam.cf = from:Lerp(cf, e)
	end, style or Enum.EasingStyle.Sine, dir or Enum.EasingDirection.InOut)
	if fov then
		Cam.zoom(fov, dur, style, dir)
	end
	return Cam.moveTween
end

function Cam.zoom(fov, dur, style, dir)
	if Cam.fovTween then
		Util.cancel(Cam.fovTween)
	end
	local from = Cam.fov
	Cam.fovTween = Util.tweenFn(dur or 0.5, function(e)
		Cam.fov = from + (fov - from) * e
	end, style or Enum.EasingStyle.Sine, dir or Enum.EasingDirection.InOut)
	return Cam.fovTween
end

-- تتبع ديناميكي: fn(dt) ترجع CFrame (مع تنعيم اختياري)
function Cam.track(fn, smooth)
	if Cam.moveTween then
		Util.cancel(Cam.moveTween)
	end
	if smooth then
		local cur = nil
		Cam.follow = function(dt)
			local target = fn(dt)
			if not cur then
				cur = target
			end
			cur = cur:Lerp(target, 1 - math.exp(-smooth * dt))
			return cur
		end
	else
		Cam.follow = fn
	end
end

function Cam.stopTrack()
	Cam.follow = nil
end

-- دوران حول نقطة/دالة مركز
function Cam.orbit(center, radius, height, a0, a1, dur, style, lookHeight)
	if Cam.moveTween then
		Util.cancel(Cam.moveTween)
	end
	Cam.follow = nil
	Cam.moveTween = Util.tweenFn(dur, function(e)
		local c = type(center) == "function" and center() or center
		local a = math.rad(a0 + (a1 - a0) * e)
		local pos = c + V(math.sin(a) * radius, height, math.cos(a) * radius)
		Cam.cf = CFrame.lookAt(pos, c + V(0, lookHeight or 0, 0))
	end, style or Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	return Cam.moveTween
end

---------------------------------------------------------------------
-- تأثيرات
---------------------------------------------------------------------
function Cam.shake(amp, decay, freq)
	Cam.shakeAmp = math.max(Cam.shakeAmp, amp)
	Cam.shakeDecay = decay or 4
	Cam.shakeFreq = freq or 18
end

-- اهتزاز مستمر لمدة (هدير/شحن)
function Cam.rumble(amp, dur)
	local stop = false
	task.spawn(function()
		local t0 = os.clock()
		while not stop and os.clock() - t0 < dur do
			Cam.shake(amp, 6, 22)
			task.wait(0.05)
		end
	end)
	return function()
		stop = true
	end
end

function Cam.fovKick(amount, dur)
	Cam.fovOffset = amount
	Util.tweenFn(dur or 0.4, function(e)
		Cam.fovOffset = amount * (1 - e)
	end, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, true)
end

-- عمق ميدان (تركيز سينمائي)
function Cam.focus(on, dist, radius)
	local dof = Cam.env and Cam.env.fx and Cam.env.fx.dof
	if not dof then
		return
	end
	dof.Enabled = on and true or false
	if on then
		dof.FocusDistance = dist or 10
		dof.InFocusRadius = radius or 6
	end
end

---------------------------------------------------------------------
-- مساعدات إطارات
---------------------------------------------------------------------
-- إطار بالنسبة لشخصية: offset و look محلية (الأمام = -Z) بوحدات حجمها الأصلي
function Cam.rel(rig, offset, look)
	local p = rig:point(offset)
	local l = rig:point(look or V(0, offset.Y, 0))
	return CFrame.lookAt(p, l)
end

-- إطار حول نقطة: زاوية yaw بالدرجات
function Cam.around(target, yaw, dist, height, lookHeight)
	local a = math.rad(yaw)
	local pos = target + V(math.sin(a) * dist, height, math.cos(a) * dist)
	return CFrame.lookAt(pos, target + V(0, lookHeight or 0, 0))
end

function Cam.from(pos, look)
	return CFrame.lookAt(pos, look)
end

return Cam

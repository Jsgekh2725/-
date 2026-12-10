--[[
	ScenesA (ModuleScript) — المشاهد 1 إلى 4
	المكان: ReplicatedStorage > CinematicModules > ScenesA

	1) تحول عملة الروبوكس   2) الهجمة الأولى
	3) استدعاء شجرة الثلج   4) هزيمة وحش الروبوكس
]]

local Kit = require(script.Parent.SceneKit)

local A = {}
local V = Vector3.new
local ES = Enum.EasingStyle
local ED = Enum.EasingDirection

local function at(ctx, x, z)
	return ctx.O + V(x, 0, z)
end

---------------------------------------------------------------------
-- المشهد 1: عملة الروبوكس تتحول لوحش
---------------------------------------------------------------------
function A.scene1(ctx)
	local U, Cam, UI, VFX, Env, C = ctx.U, ctx.Cam, ctx.UI, ctx.VFX, ctx.Env, ctx.Config.Colors
	local P, M, s, O = ctx.P, ctx.M, ctx.s, ctx.O

	s.Ppos, s.Mpos, s.MS1 = at(ctx, 0, 18), at(ctx, 0, -18), at(ctx, 11, 3)
	P:setCF(U.faceCF(s.Ppos, s.Mpos))
	M:setCF(U.faceCF(s.Mpos, s.Ppos))
	P:pose("confident", 0)
	M:pose("stand", 0)
	P:loop("idle")
	M:loop("idle")
	P:expr("smirk", 0)
	M:expr("neutral", 0)
	Kit.humanSteps(P)
	Kit.humanSteps(M)
	Env.mood("golden", 0)

	-- لقطة افتتاحية واسعة تنزل على الساحة
	Cam.cut(Cam.around(O, 150, 110, 55, 2), 42)
	UI.fade(false, 1.6)
	UI.letterbox(true, 1.2)
	Cam.move(Cam.around(O, 72, 36, 6, 3), 5.5, ES.Sine, ED.InOut)
	U.wait(1.4)
	UI.versus(P.def.Display, M.def.Display, P.theme, M.theme, 2.2)
	U.wait(3.6)
	UI.sceneTitle("SCENE 1", "THE ROBUX COIN")

	-- قريبة: mohmmedda مستغرب
	Cam.cut(Cam.rel(M, V(1.3, 4.6, -5), V(0, 4.4, 0)), 36)
	Cam.focus(true, 5, 3)
	M:expr("confused")
	M:pose({ Neck = V(0, 0, 10) }, 0.4, ES.Back, nil, true)
	Cam.move(Cam.rel(M, V(0.7, 4.5, -4), V(0, 4.4, 0)), 1.6)
	U.wait(1.5)

	-- قريبة: poxacot يبتسم بثقة ويطلع العملة
	Cam.cut(Cam.rel(P, V(-1.5, 4.7, -5.5), V(0, 4.5, 0)), 36)
	Cam.focus(true, 5.5, 3)
	Cam.move(Cam.rel(P, V(-0.9, 4.6, -4.3), V(0, 4.5, 0)), 1.4)
	U.wait(0.7)
	P:pose("showCoin", 0.45, ES.Back)
	U.wait(0.25)
	local coin, cref = Kit.makeCoin(ctx.world, 0.6)
	local coinMode = "hand"
	local spinA = 0
	local unbindCoin = U.bindUpdate(function(_, sdt)
		if coinMode == "hand" and coin.Parent then
			spinA += sdt * 1.6
			local base = P:getCF()
			local hp = P:hand("R")
			coin:PivotTo(CFrame.new(hp + base.LookVector * 0.35 + V(0, 0.1, 0)) * (base - base.Position) * CFrame.Angles(0, math.pi / 2 + math.sin(spinA) * 0.4, 0))
		end
	end)
	VFX.burst(P:hand("R"), { c0 = C.GoldGlow, s0 = 0.6, s1 = 0, life = 0.6, speed = 4, count = 12, light = 1 })
	U.sound("CoinFlip")
	U.wait(0.5)

	-- لقطة قريبة جداً على العملة
	Cam.track(function()
		local c = coin:GetPivot().Position
		local f = P:getCF().LookVector
		return CFrame.lookAt(c + f * 2.3 + V(0.5, 0.2, 0), c)
	end)
	Cam.zoom(30, 0.2)
	Cam.focus(true, 2.3, 0.8)
	Kit.coinGlow(cref, 0.2, 0.5)
	VFX.burst(coin:GetPivot().Position, { c0 = Color3.new(1, 1, 1), s0 = 0.5, s1 = 0, life = 0.4, speed = 2, count = 6, light = 1 })
	U.wait(1.6)

	-- قلب العملة بالهواء + سلو موشن
	Cam.focus(false)
	Cam.cut(Cam.rel(P, V(4.5, 1.2, -4), V(0, 5, 0)), 55)
	P:pose("flipWind", 0.25, ES.Quad, ED.InOut)
	U.wait(0.28)
	P:pose("flipRelease", 0.14)
	U.sound("Whoosh")
	coinMode = "free"
	local start = coin:GetPivot().Position
	local look = P:getCF().LookVector
	local rotBase = (P:getCF() - P:getCF().Position) * CFrame.Angles(0, math.pi / 2, 0)
	local apex = start + V(0, 13, 0) + look * 2
	U.setTimeScale(0.35, 0.15)
	P:expr("excited")
	local flight = U.tweenFn(1.0, function(e)
		coin:PivotTo(CFrame.new(start:Lerp(apex, e)) * rotBase * CFrame.Angles(0, 0, e * math.pi * 14))
	end, ES.Quad, ED.Out)
	Cam.track(function()
		local c = coin:GetPivot().Position
		local r = P:getCF().RightVector
		return CFrame.lookAt(c + r * 6 - look * 3 + V(0, -3.5, 0), c)
	end, 8)
	Cam.zoom(42, 0.5)
	U.await(flight)

	-- قمة الرمية: العملة تتوهج
	U.setTimeScale(0.12, 0.2)
	Kit.coinGlow(cref, 1, 0.25)
	local stopArcs = VFX.arcs(function()
		return coin:GetPivot().Position
	end, { radius = 4, count = 3, dur = 2.2 })
	VFX.burst(apex, { c0 = C.GoldGlow, s0 = 1, s1 = 0, life = 1, speed = 8, count = 40, light = 1 })
	UI.flash(C.GoldGlow, 0.35, 0.5)
	U.sound("CoinGlow")
	Cam.track(function()
		local c = coin:GetPivot().Position
		return CFrame.lookAt(c + look * 3.2 + V(1.2, -0.4, 0), c)
	end, 4)
	Cam.zoom(34, 1.5)
	U.tweenFn(0.3, function(e)
		coin:PivotTo(CFrame.new(apex) * rotBase * CFrame.Angles(0, 0, e * math.pi * 2))
	end, ES.Linear)
	U.wait(0.3)

	-- العملة تطير لمكان التحول وتكبر
	U.setTimeScale(1, 0.3)
	local target = s.MS1 + V(0, 5, 0)
	local from = coin:GetPivot().Position
	Cam.cut(Cam.from(at(ctx, -20, -34) + V(0, 7, 0), at(ctx, 6, 2) + V(0, 6, 0)), 55)
	local fly = U.tweenFn(0.75, function(e, lin)
		coin:PivotTo(CFrame.new(from:Lerp(target, e) + V(0, math.sin(lin * math.pi) * 3, 0)) * CFrame.Angles(0, lin * math.pi * 6, 0))
	end, ES.Sine, ED.InOut)
	U.await(fly)
	M:expr("shocked")
	M:pose("shocked", 0.3, ES.Back)
	P:pose("confident", 0.5)
	P:expr("smirk")
	U.sound("Transform")
	local stopR = Cam.rumble(0.22, 1.8)
	VFX.groundCracks(s.MS1, { glow = true, color = C.GoldGlow, count = 10, length = 16, stay = 10 })
	task.spawn(function()
		for i = 1, 5 do
			VFX.shockwave(s.MS1, { radius = 8 + i * 4, dur = 0.6, color = C.GoldGlow, sphereAt = coin:GetPivot().Position })
			task.wait(0.33)
		end
	end)
	Cam.move(Cam.from(at(ctx, -12, -24) + V(0, 4, 0), target + V(0, 2, 0)), 1.8, ES.Quad, ED.In)
	local grow = U.tweenFn(1.8, function(e, lin)
		coin:ScaleTo(1 + 8 * e)
		coin:PivotTo(CFrame.new(target + V(0, e * 2.5, 0)) * CFrame.Angles(0, lin * lin * math.pi * 18, 0))
	end, ES.Quad, ED.In)
	U.await(grow)
	stopR()
	stopArcs()

	-- انفجار التحول
	UI.flash(Color3.fromRGB(255, 244, 190), 1, 1)
	local cpos = coin:GetPivot().Position
	unbindCoin()
	coin:Destroy()
	VFX.explosion(cpos, 8)
	VFX.shockwave(s.MS1, { radius = 48, dur = 1.1, color = C.GoldGlow, sphereAt = cpos })
	VFX.dust(s.MS1, { size = 8, count = 40, speed = 26 })
	VFX.debris(s.MS1, { count = 24, force = 40 })
	VFX.burst(cpos, { c0 = C.GoldGlow, c1 = C.Gold, s0 = 2, s1 = 0, life = 1.2, speed = 45, count = 90, light = 1 })
	Cam.shake(1.4, 2.5)

	local K = ctx.Config.MonsterScale
	local mon = ctx.MR.build(ctx.world, U.faceCF(s.MS1, s.Mpos))
	ctx.mon = mon
	mon:scaleTo(0.3 * K, 0)
	mon:pose("crouch", 0)
	ctx.MR.setGlow(mon, 0, 0)
	local toM = U.dirFlat(s.MS1, s.Mpos)
	local side = Kit.side(toM)
	Cam.cut(Cam.from(s.MS1 + toM * 22 + side * 6 + V(0, 1.2, 0), s.MS1 + V(0, 9, 0)), 62)
	U.wait(0.4)
	-- نمو ميكانيكي على مراحل
	for _, sc in ipairs({ 0.55, 0.8, 1.0 }) do
		mon:scaleTo(sc * K, 0.3, ES.Back, ED.Out)
		U.sound("Mechanical", { pitchJitter = true })
		Cam.shake(0.55, 5)
		VFX.burst(mon:point(V(0, 14, 0)), { c0 = C.GoldGlow, s0 = 1.2, s1 = 0, life = 0.6, speed = 22, count = 30, light = 1 })
		VFX.shockwave(s.MS1, { radius = 12 + sc * 12, dur = 0.5, sphere = false })
		VFX.dust(s.MS1, { size = 4, count = 12, speed = 12 })
		U.wait(0.55)
	end
	mon:pose("rise", 0.9, ES.Quad, ED.InOut)
	U.wait(0.9)

	-- العيون تشتعل
	Cam.cut(Cam.rel(mon, V(3, 19.5, -9), V(0, 21.5, 0)), 40)
	Cam.move(Cam.rel(mon, V(1.6, 20, -7.5), V(0, 21.5, 0)), 1.4)
	U.wait(0.5)
	ctx.MR.setGlow(mon, 1, 0.08)
	U.wait(0.1)
	ctx.MR.setGlow(mon, 0.2, 0.05)
	U.wait(0.1)
	ctx.MR.setGlow(mon, 1, 0.1)
	U.sound("CoinGlow")
	UI.flash(C.GoldGlow, 0.25, 0.3)
	U.wait(0.9)

	-- زئير من زاوية منخفضة
	Cam.cut(Cam.rel(mon, V(-7, 1.5, -24), V(0, 17, 0)), 66)
	mon:pose("roar", 0.5, ES.Back)
	U.sound("Roar")
	U.wait(0.25)
	Cam.shake(1.1, 2)
	Cam.fovKick(8, 0.6)
	UI.speedLines(1.3, C.GoldGlow)
	VFX.shockwave(s.MS1, { radius = 36, color = C.GoldGlow, sphereAt = mon:head().Position })
	VFX.dust(s.MS1, { size = 7, count = 30 })
	U.wait(1.7)
	mon:pose("rest", 0.8)
	mon:loop("beast")

	-- ردة فعل mohmmedda
	Cam.cut(Cam.rel(M, V(1, 4.4, -4.5), V(0, 4.4, 0)), 38)
	Cam.focus(true, 4.5, 2)
	M:expr("scared")
	M:pose("scared", 0.3)
	M:loop("shake", 1, 0.25)
	U.wait(1.3)
	Cam.focus(false)
	M:loop("idle")
end

---------------------------------------------------------------------
-- المشهد 2: الهجمة الأولى + المراوغة
---------------------------------------------------------------------
function A.scene2(ctx)
	local U, Cam, UI, VFX, C = ctx.U, ctx.Cam, ctx.UI, ctx.VFX, ctx.Config.Colors
	local M, s, mon = ctx.M, ctx.s, ctx.mon
	UI.sceneTitle("SCENE 2", "THE FIRST ATTACK")

	local toMon = U.dirFlat(s.Mpos, s.MS1)
	local side = Kit.side(toMon)
	s.MS2 = s.Mpos + toMon * 10
	Kit.monsterSteps(ctx, mon)

	-- الوحش يلتفت ويمشي نحو mohmmedda (لقطة من فوق كتف mohmmedda)
	Cam.cut(Cam.from(s.Mpos - toMon * 6 + side * 2.5 + V(0, 5, 0), mon:pos() + V(0, 15, 0)), 58)
	mon:walkTo(s.MS2, 6, "heavy", 1)
	mon:loop("beast")
	M:expr("shocked")

	-- يرفع ذراعه ويشحن ضربة ذهبية
	local monRight = mon:getCF().RightVector
	mon:pose("raise", 0.9, ES.Quad, ED.InOut)
	U.sound("Charge")
	local orb = VFX.chargeOrb(mon.refs.fists.R, { size = 7, dur = 1.4 })
	local stopR = Cam.rumble(0.15, 1.6)
	Cam.cut(Cam.from(s.Mpos + side * 12 - toMon * 5 + V(0, 2, 0), mon:pos() + V(0, 18, 0)), 62)
	Cam.move(Cam.from(s.Mpos + side * 9 - toMon * 3 + V(0, 1.5, 0), mon:pos() + V(0, 20, 0)), 1.0)
	U.wait(0.6)
	Cam.track(function()
		local f = mon.refs.fists.R.Position
		return CFrame.lookAt(f + monRight * 12 + toMon * 6 + V(0, -5, 0), f)
	end)
	Cam.zoom(48, 0.3)
	UI.speedLines(0.9, C.GoldGlow)
	U.wait(0.9)
	stopR()

	-- الضربة + المراوغة بالسلو موشن
	local dodgeDir = side
	s.M2 = s.Mpos + dodgeDir * 8
	local slam = mon:pose("slam", 0.24, ES.Quad, ED.In)
	U.sound("Whoosh", { speed = 0.6 })
	U.wait(0.09)
	U.setTimeScale(0.15, 0.06)
	Cam.track(function()
		local p = M:pos()
		return CFrame.lookAt(p - toMon * 9 + dodgeDir * 2 + V(0, 3, 0), p + V(0, 2.6, 0))
	end, 7)
	Cam.zoom(50, 0.1)
	M:pose("dodge", 0.22)
	M:expr("determined")
	U.sound("Jump")
	local dodge = M:arcTo(U.faceCF(s.M2, s.MS2), 2.4, 0.5, V(0, 360, 0), ES.Quad)
	U.await(slam)
	local releasePos = orb.release()
	local fist = mon.refs.fists.R
	local ip = V(fist.Position.X, ctx.gy, fist.Position.Z)
	Kit.impact(ctx, ip, { scale = 1.1, color = C.GoldGlow, glowCracks = true })
	VFX.burst(releasePos, { c0 = C.GoldGlow, s0 = 3, s1 = 0, life = 0.6, speed = 20, count = 30, light = 1 })
	U.wait(0.1)
	U.setTimeScale(1, 0.6)
	U.await(dodge)
	M:pose("crouchLand", 0.12)
	U.sound("Land")
	VFX.dust(M:pos(), { size = 2, count = 10, speed = 6 })
	M:moveTo(M:getCF() + dodgeDir * 1.4, 0.35, ES.Quad, ED.Out)

	-- لقطة واسعة للدمار
	Cam.cut(Cam.around(ip, math.deg(math.atan2(side.X, side.Z)) + 30, 30, 9, 4), 55)
	U.wait(1.1)
	M:pose("relieved", 0.4)
	M:expr("smile")

	-- الوحش مستغرب
	Cam.cut(Cam.rel(mon, V(-9, 19, -15), V(0, 18, 0)), 46)
	mon:pose("lookDown", 0.6)
	U.wait(0.9)
	local yaw = Kit.neckYaw(mon, s.M2, 65)
	mon:pose({ Neck = V(4, yaw, 0), Root = V(6, 0, 0), RS = V(30, 0, 26), LS = V(22, 0, -22), Jaw = V(-16, 0, 0) }, 0.35, ES.Back)
	ctx.MR.setGlow(mon, 0.3, 0.05)
	U.wait(0.1)
	ctx.MR.setGlow(mon, 1, 0.1)
	U.wait(1.0)

	-- mohmmedda يبتسم بثقة
	Cam.cut(Cam.rel(M, V(-1.1, 4.5, -4.2), V(0, 4.4, 0)), 38)
	Cam.focus(true, 4.2, 2)
	M:pose("confident", 0.4)
	M:expr("smirk")
	U.wait(1.3)
	Cam.focus(false)
	mon:turnTo(s.M2, 0.9)
	mon:pose("rest", 0.6)
	U.wait(0.6)
end

---------------------------------------------------------------------
-- المشهد 3: كرة الثلج → شجرة الثلج العملاقة
---------------------------------------------------------------------
function A.scene3(ctx)
	local U, Cam, UI, VFX, Env, C = ctx.U, ctx.Cam, ctx.UI, ctx.VFX, ctx.Env, ctx.Config.Colors
	local M, s, mon = ctx.M, ctx.s, ctx.mon
	UI.sceneTitle("SCENE 3", "THE SNOW TREE SUMMON")

	local toMon = U.dirFlat(s.M2, s.MS2)
	local side = Kit.side(toMon)
	s.TS = s.MS2 + U.dirFlat(s.MS2, s.M2) * 15
	s.M3 = s.TS - toMon * 9 + side * 8

	-- شقلبة للخلف لمسافة آمنة
	Cam.cut(Cam.from(s.M2 + side * 16 + toMon * 2 + V(0, 4, 0), (s.M2 + s.M3) / 2 + V(0, 3, 0)), 50)
	M:pose("crouchLand", 0.15)
	U.wait(0.18)
	M:pose("lookUp", 0.2)
	U.sound("Jump")
	local flip = M:arcTo(U.faceCF(s.M3, s.MS2), 4.5, 0.8, V(360, 0, 0), ES.Sine)
	U.await(flip)
	M:pose("crouchLand", 0.12)
	U.sound("Land")
	VFX.dust(s.M3, { size = 2, count = 8, speed = 5 })
	U.wait(0.3)
	M:pose("stand", 0.3)

	-- يطلع كرة ثلج
	M:pose("holdItem", 0.4, ES.Back)
	U.wait(0.25)
	local ball = U.part({ Name = "Snowball", Shape = Enum.PartType.Ball, Size = V(0.9, 0.9, 0.9), Color = C.Snow, Material = Enum.Material.Snow }, ctx.world)
	local bl = Instance.new("PointLight")
	bl.Color, bl.Range, bl.Brightness = C.IceGlow, 6, 1.5
	bl.Parent = ball
	local trail = VFX.emitter(ball, { c0 = Color3.new(1, 1, 1), c1 = C.Ice, s0 = 0.4, s1 = 0, life = 0.7, speed = 1, rate = 20, light = 1 })
	local unbindBall = U.attach(ball, function()
		return CFrame.new(M:hand("R") + M:getCF().LookVector * 0.3)
	end)
	U.wait(0.05)
	Cam.cut(Cam.from(M:hand("R") + M:getCF().LookVector * 2.5 + V(0.7, 0.4, 0), M:hand("R")), 32)
	Cam.focus(true, 2.5, 1)
	VFX.burst(ball.Position, { c0 = C.Ice, s0 = 0.5, s1 = 0, life = 0.8, speed = 3, count = 16, light = 1 })
	U.sound("Freeze", { volume = 0.4 })
	U.wait(1.1)
	Cam.cut(Cam.rel(M, V(-1.4, 4.6, -4.6), V(0, 4.4, 0)), 38)
	Cam.focus(true, 4.6, 2)
	M:expr("smirk")
	UI.say(M.def.Display, ctx.Config.Dialogue.Snowball, M.theme, 0.7)
	UI.clearSay()
	Cam.focus(false)

	-- الرمية
	Cam.cut(Cam.from(s.M3 + side * 14 - toMon * 6 + V(0, 4, 0), s.TS + V(0, 3, 0)), 55)
	M:pose("throwWind", 0.35, ES.Quad, ED.InOut)
	U.wait(0.38)
	M:pose("throwRelease", 0.12)
	U.sound("Whoosh")
	U.wait(0.05)
	unbindBall()
	local from = ball.Position
	local to = V(s.TS.X, ctx.gy + 0.45, s.TS.Z)
	U.setTimeScale(0.4, 0.1)
	Cam.track(function()
		local b = ball.Position
		return CFrame.lookAt(b + side * 7 + V(0, 2, 0), b)
	end, 10)
	local bf = U.tweenFn(0.8, function(_, lin)
		ball.CFrame = CFrame.new(from:Lerp(to, lin) + V(0, math.sin(lin * math.pi) * 5, 0)) * CFrame.Angles(lin * 12, 0, lin * 8)
	end, ES.Linear)
	U.await(bf)
	U.setTimeScale(1, 0.25)

	-- الثلج ينتشر
	ball.Material = Enum.Material.Neon
	U.tween(ball, { Color = C.IceGlow, Size = V(2, 2, 2) }, 0.2)
	trail.Enabled = false
	U.sound("Freeze")
	Cam.cut(Cam.around(s.TS, math.deg(math.atan2(-toMon.X, -toMon.Z)) + 35, 30, 11, 0), 55)
	ctx.ice = VFX.iceSpread(s.TS, { radius = 24, dur = 1.4 })
	Env.mood("frozen", 2.5)
	local stopR = Cam.rumble(0.2, 1.8)
	U.wait(0.6)
	ball:Destroy()
	mon:pose({ Neck = V(-25, 0, 0), Root = V(-6, 0, 0), RH = V(6, 0, 0), LH = V(6, 0, 0) }, 0.5)
	U.wait(1.0)
	stopR()

	-- الشجرة تنمو من الأرض
	local KT = ctx.Config.TreeScale
	local treeCF = U.faceCF(s.TS, s.MS2)
	local tree = ctx.MT.build(ctx.world, treeCF * CFrame.new(0, -8, 0))
	ctx.tree = tree
	tree:scaleTo(0.08, 0)
	tree:pose("treeRise", 0)
	ctx.MT.setGlow(tree, 0.2, 0)
	U.sound("TreeGrow")
	local away = U.dirFlat(s.MS2, s.TS)
	Cam.cut(Cam.from(s.TS + away * 32 + side * 9 + V(0, 2, 0), s.TS + V(0, 12, 0)), 62)
	Cam.move(Cam.from(s.TS + away * 26 + side * 7 + V(0, 1.4, 0), s.TS + V(0, 22, 0)), 2.8)
	tree:scaleTo(KT, 2.5, ES.Quart, ED.Out)
	tree:moveTo(treeCF, 2.0, ES.Quart, ED.Out)
	VFX.debris(s.TS, { count = 22, force = 26, colors = { C.Snow, C.Ice }, material = Enum.Material.Ice })
	VFX.burst(s.TS + V(0, 2, 0), { c0 = Color3.new(1, 1, 1), c1 = C.Ice, s0 = 1, s1 = 0, life = 2, speed = 25, count = 80, light = 1 })
	VFX.dust(s.TS, { size = 7, count = 30, color = Color3.fromRGB(225, 235, 245) })
	local stopR2 = Cam.rumble(0.35, 2.5)
	U.wait(1.2)
	ctx.MT.setGlow(tree, 1, 1.2)
	U.wait(1.4)
	stopR2()

	-- زئير الشجرة
	tree:pose("treeRoar", 0.5, ES.Back)
	U.sound("Roar", { speed = 0.8 })
	U.wait(0.2)
	VFX.shockwave(s.TS, { color = C.IceGlow, radius = 32, sphereAt = tree:head().Position })
	Cam.shake(0.9, 2.5)
	UI.speedLines(1.0, Color3.fromRGB(190, 230, 255))
	U.wait(1.3)
	tree:pose("rest", 0.6)
	tree:loop("beast", 0.8, 1)
	Cam.cut(Cam.rel(M, V(1.6, 3.8, -6), V(0, 3.8, 0)), 45)
	M:pose("cheer", 0.3, ES.Back)
	M:expr("excited")
	U.wait(1.0)
	M:pose("stand", 0.4)

	-- ضربة الغصن
	local mid = (s.TS + s.MS2) / 2
	Cam.cut(Cam.from(mid + side * 58 + V(0, 14, 0), mid + V(0, 13, 0)), 48)
	tree:pose("swingWind", 0.7, ES.Quad, ED.InOut)
	U.sound("Whoosh", { speed = 0.5 })
	U.wait(0.72)
	mon:pose("surprised", 0.3)
	tree:pose("swingHit", 0.28, ES.Quad, ED.In)
	U.wait(0.2)
	U.setTimeScale(0.12, 0.05)
	Cam.cut(Cam.rel(mon, V(15, 17, -15), V(0, 18, 0)), 50)
	local hp = mon:head().Position
	UI.flash(Color3.new(1, 1, 1), 0.6, 0.3)
	mon:hitFlash()
	VFX.burst(hp, { c0 = C.Ice, c1 = Color3.new(1, 1, 1), s0 = 1.5, s1 = 0, life = 0.8, speed = 30, count = 60, light = 1 })
	VFX.burst(hp, { c0 = C.GoldGlow, s0 = 1, s1 = 0, life = 0.8, speed = 25, count = 40, light = 1 })
	VFX.shockwave(hp, { color = C.IceGlow, radius = 14, dur = 0.5, sphereAt = hp, groundY = ctx.gy })
	VFX.explosion(hp, 6)
	U.sound("BranchHit")
	Cam.shake(1.5, 2)
	U.wait(0.12)
	U.setTimeScale(1, 0.3)

	-- الوحش يطير للخلف
	local back = U.dirFlat(s.TS, s.MS2)
	s.MS3 = s.MS2 + back * 22
	mon:stopLoop(0.1)
	mon:pose("hurt", 0.2)
	local K = mon:scale()
	local land = mon:lieCF(U.faceCF(s.MS3, s.MS3 - back), 3.2 * K)
	local fly = mon:arcTo(land, 9, 0.95, Vector3.zero, ES.Quad)
	Cam.track(function()
		local p = mon:pos()
		return CFrame.lookAt(p + side * 42 + V(0, 10, 0), p + V(0, 6, 0))
	end, 5)
	U.await(fly)
	mon:pose("lying", 0.2)
	Kit.impact(ctx, s.MS3, { scale = 1.4, color = C.GoldGlow, shake = 1.8 })
	tree:pose("rest", 0.8)
	U.wait(1.2)
end

---------------------------------------------------------------------
-- المشهد 4: هزيمة وحش الروبوكس
---------------------------------------------------------------------
function A.scene4(ctx)
	local U, Cam, UI, VFX, C = ctx.U, ctx.Cam, ctx.UI, ctx.VFX, ctx.Config.Colors
	local M, s, mon, tree, MR = ctx.M, ctx.s, ctx.mon, ctx.tree, ctx.MR
	UI.sceneTitle("SCENE 4", "THE BEAST FALLS")

	local back = U.dirFlat(s.TS, s.MS2)
	local side = Kit.side(back)
	local standCF = U.faceCF(s.MS3, s.MS3 - back)
	local K = mon:scale()

	-- يحاول يقوم
	Cam.cut(Cam.from(s.MS3 + side * 30 - back * 6 + V(0, 5, 0), s.MS3 + V(0, 5, 0)), 50)
	U.wait(0.5)
	mon:pose("pushUp", 0.9)
	mon:moveTo(standCF * CFrame.new(0, 2 * K, 0) * CFrame.Angles(math.rad(45), 0, 0), 1.1, ES.Sine, ED.InOut)
	MR.revealCracks(mon, 0.35, 0.6)
	U.sound("Crack")
	Cam.shake(0.3, 4)
	U.wait(1.2)

	-- الشقوق تنتشر والطاقة تتسرب
	Cam.cut(Cam.rel(mon, V(7, 15, -13), V(0, 13, 0)), 45)
	Cam.move(Cam.rel(mon, V(5, 14, -11), V(0, 13, 0)), 1.6)
	MR.revealCracks(mon, 0.7, 0.8)
	U.sound("Crack")
	for i, c in ipairs(mon.refs.cracks) do
		if i % 4 == 0 then
			VFX.emitter(c, { c0 = C.GoldGlow, s0 = 0.6, s1 = 0, life = 0.9, speed = 4, rate = 18, light = 1, accel = V(0, 6, 0) })
		end
	end
	task.spawn(function()
		for _ = 1, 7 do
			MR.setGlow(mon, U.rand(0.1, 0.4), 0.04)
			task.wait(U.rand(0.06, 0.15))
			MR.setGlow(mon, 1, 0.05)
			task.wait(U.rand(0.1, 0.25))
		end
	end)
	U.wait(1.4)

	-- يسقط على ركبه
	mon:pose("kneel", 0.8, ES.Quad, ED.In)
	mon:moveTo(standCF, 0.8, ES.Quad, ED.In)
	U.wait(0.8)
	Cam.shake(0.9, 3)
	VFX.dust(s.MS3, { size = 7, count = 25 })
	U.sound("BigImpact")
	MR.revealCracks(mon, 1, 0.4)
	MR.setGlow(mon, 0.35, 0.5)
	Cam.cut(Cam.rel(mon, V(-9, 6, -22), V(0, 10, 0)), 56)
	mon:pose("kneelWeak", 1.3)
	U.wait(1.3)

	-- يتفكك لعملات روبوكس ذهبية تطير للأعلى
	U.sound("Disintegrate")
	UI.flash(C.GoldGlow, 0.4, 0.6)
	VFX.disintegrate(mon.model, { dur = 2.6, coinSize = 1.1 * K, coins = 160 })
	Cam.move(Cam.rel(mon, V(-15, 12, -34), V(0, 20, 0)), 3.6)
	U.wait(3.3)
	ctx.orb = Kit.makeOrb(ctx.world, s.MS3 + V(0, 5, 0))
	VFX.burst(s.MS3 + V(0, 5, 0), { c0 = C.GoldGlow, s0 = 1, s1 = 0, life = 1, speed = 10, count = 30, light = 1 })
	mon:destroy()
	ctx.mon = nil

	-- الشجرة منتصرة
	local toTree = U.dirFlat(s.MS3, s.TS)
	Cam.cut(Cam.from(s.TS - toTree * 22 + Kit.side(toTree) * 6 + V(0, 1, 0), s.TS + V(0, 22, 0)), 62)
	tree:pose("victory", 0.6, ES.Back)
	U.sound("Roar", { speed = 0.85 })
	Cam.shake(0.5, 3)
	VFX.burst(tree:head().Position, { c0 = Color3.new(1, 1, 1), c1 = C.Ice, s0 = 1, s1 = 0, life = 2, speed = 18, count = 60, light = 1 })
	U.wait(1.7)
	tree:pose("rest", 0.8)

	-- mohmmedda يحتفل
	Cam.cut(Cam.rel(M, V(1.5, 3.8, -6), V(0, 3.6, 0)), 45)
	M:pose("cheer", 0.3, ES.Back)
	M:expr("laugh")
	local jump = M:arcTo(M:getCF(), 1.6, 0.45)
	U.await(jump)
	UI.say(M.def.Display, ctx.Config.Dialogue.Laugh, M.theme, 0.6)
	UI.clearSay()
	M:pose("confident", 0.4)
	M:expr("smile")
end

return A

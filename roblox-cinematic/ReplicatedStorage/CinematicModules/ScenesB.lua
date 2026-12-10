--[[
	ScenesB (ModuleScript) — المشاهد 5 إلى 8
	المكان: ReplicatedStorage > CinematicModules > ScenesB

	5) التحول الثاني (poxacot ياكل العملة)   6) المعركة النهائية
	7) اللحظة الأخيرة لـ mohmmedda            8) النهاية الكوميدية
]]

local Kit = require(script.Parent.SceneKit)

local B = {}
local V = Vector3.new
local ES = Enum.EasingStyle
local ED = Enum.EasingDirection

---------------------------------------------------------------------
-- المشهد 5: poxacot ياكل عملة عملاقة ويتحول
---------------------------------------------------------------------
function B.scene5(ctx)
	local U, Cam, UI, VFX, Env, C = ctx.U, ctx.Cam, ctx.UI, ctx.VFX, ctx.Env, ctx.Config.Colors
	local P, M, s = ctx.P, ctx.M, ctx.s
	UI.sceneTitle("SCENE 5", "THE SECOND TRANSFORMATION")
	Env.mood("golden", 2.5)
	local orb = ctx.orb
	local orbPos = orb:GetPivot().Position

	-- poxacot يشوف بقايا الطاقة
	P:turnTo(orbPos, 0.6)
	Cam.cut(Cam.rel(P, V(1.3, 4.6, -5), V(0, 4.5, 0)), 38)
	Cam.focus(true, 5, 2.5)
	P:pose("stand", 0.4)
	P:expr("angry")
	U.wait(1.1)
	Cam.cut(Cam.from(P:point(V(1.6, 5, 2.5)), orbPos), 32)
	Cam.focus(true, (orbPos - P:point(V(1.6, 5, 2.5))).Magnitude, 4)
	U.wait(1.0)
	Cam.cut(Cam.rel(P, V(-1, 4.6, -4.2), V(0, 4.5, 0)), 36)
	Cam.focus(true, 4.2, 2)
	P:expr("smirk")
	P:pose({ Neck = V(-6, 0, 8) }, 0.3, ES.Back, nil, true)
	U.wait(1.0)
	Cam.focus(false)

	-- الطاقة تطير ليده وتصير عملة عملاقة
	P:pose("twoHands", 0.5, ES.Back)
	local look = P:getCF().LookVector
	Cam.cut(Cam.from(P:pos() + Kit.side(look) * 12 + look * 4 + V(0, 4, 0), (P:pos() + orbPos) / 2 + V(0, 4, 0)), 50)
	orb:SetAttribute("Bob", false)
	local from = orb:GetPivot().Position
	local fly = U.tweenFn(1.1, function(e, lin)
		local to = (P:hand("R") + P:hand("L")) / 2 + look * 0.8
		orb:PivotTo(CFrame.new(from:Lerp(to, e) + V(0, math.sin(lin * math.pi) * 4, 0)))
	end, ES.Sine, ED.InOut)
	U.await(fly)
	local hands = (P:hand("R") + P:hand("L")) / 2 + look * 0.8
	orb:Destroy()
	UI.flash(C.GoldGlow, 0.5, 0.4)
	VFX.burst(hands, { c0 = C.GoldGlow, s0 = 1, s1 = 0, life = 0.7, speed = 15, count = 40, light = 1 })
	U.sound("CoinGlow")
	local coin, cref = Kit.makeCoin(ctx.world, 1.6)
	Kit.coinGlow(cref, 0.5, 0.1)
	local coinScale = 0.2
	local coinBlend = 0
	local unbindCoin = U.bindUpdate(function()
		if not coin.Parent then
			return
		end
		local pc = P:getCF()
		local h = (P:hand("R") + P:hand("L")) / 2 + pc.LookVector * 0.9
		local head = P:head()
		local mouth = (head.CFrame * CFrame.new(0, -0.15 * P:scale(), -0.7 * P:scale())).Position
		coin:ScaleTo(math.max(coinScale, 0.05))
		coin:PivotTo(CFrame.new(h:Lerp(mouth, coinBlend)) * (pc - pc.Position) * CFrame.Angles(0, math.pi / 2, 0))
	end)
	U.tweenFn(0.4, function(e)
		coinScale = 0.2 + 0.8 * e
	end, ES.Back, ED.Out)
	P:expr("excited")
	U.wait(0.8)

	-- mohmmedda مستغرب
	Cam.cut(Cam.rel(M, V(1, 4.4, -4.5), V(0, 4.4, 0)), 38)
	M:turnTo(P:pos(), 0.3)
	M:expr("confused")
	M:pose({ Neck = V(0, 0, 12) }, 0.3, ES.Back, nil, true)
	U.wait(1.0)

	-- ياكل العملة (كوميدي)
	Cam.cut(Cam.rel(P, V(0.9, 4.5, -4.6), V(0, 4.4, 0)), 40)
	P:pose("toMouth", 0.45)
	U.tweenFn(0.45, function(e)
		coinBlend = e * 0.75
	end)
	U.wait(0.3)
	P:expr("chomp")
	U.wait(0.3)
	for i = 1, 3 do
		coinScale = 1 - i * 0.3
		P:expr("chew", 0.05)
		U.sound("Chomp", { pitchJitter = true })
		VFX.popText(P:head().Position + V(U.rand(-1, 1), 1.6, 0), "CHOMP!", { size = 4, color = C.GoldLight })
		VFX.burst(P:head().Position + look * 0.8, { c0 = C.GoldLight, s0 = 0.4, s1 = 0, life = 0.6, speed = 6, count = 12, light = 1, accel = V(0, -20, 0) })
		Cam.shake(0.15, 8)
		U.wait(0.2)
		if i < 3 then
			P:expr("chomp", 0.05)
			U.wait(0.22)
		end
	end
	unbindCoin()
	coin:Destroy()
	P:expr("chew")
	U.wait(0.35)
	P:pose("bigBelly", 0.3, ES.Back)
	P:expr("gulp")
	U.sound("Gulp")
	VFX.popText(P:head().Position + V(0, 2, 0), "GULP!", { size = 5 })
	U.wait(0.9)

	-- التحول
	P:expr("shocked")
	P:highlight(C.GoldGlow, 0.45, 0.6, 0)
	P:loop("shake", 1, 1)
	local torso = P:part("Torso")
	local aura = VFX.aura(torso, { color = C.GoldGlow, size = 1.5, rate = 50 })
	U.sound("Transform")
	local stopArcs = VFX.arcs(function()
		return P:point(V(0, 3, 0))
	end, { radius = 5, count = 4, dur = 3.4 })
	local a0 = math.deg(math.atan2(look.X, look.Z))
	Cam.orbit(P:pos(), 17, 2, a0 - 40, a0 + 70, 3.6, ES.Sine, 6)
	P:pose("powerUp", 0.8)
	P:moveTo(P:getCF() + V(0, 1.2, 0), 2.2, ES.Sine, ED.InOut)
	U.wait(0.5)
	P:expr("angry")
	for i, sc in ipairs({ 1.35, 1.8, 2.5 }) do
		P:scaleTo(sc, 0.35, ES.Back)
		Cam.shake(0.35 + i * 0.25, 4)
		VFX.shockwave(P:pos(), { radius = 10 + i * 7, dur = 0.6, color = C.GoldGlow, sphere = false, groundY = ctx.gy })
		VFX.burst(P:point(V(0, 3, 0)), { c0 = C.GoldGlow, s0 = 1.5, s1 = 0, life = 0.6, speed = 25, count = 40, light = 1 })
		U.sound("Mechanical", { pitchJitter = true })
		U.wait(0.65)
	end
	UI.speedLines(1.2, C.GoldGlow)
	U.wait(0.4)

	-- انفجار → الوحش العملاق
	s.PP = V(P:pos().X, ctx.gy, P:pos().Z)
	UI.flash(Color3.fromRGB(255, 244, 205), 1, 1.3)
	VFX.explosion(P:point(V(0, 3, 0)), 10)
	U.sound("BigImpact")
	stopArcs()
	aura.Enabled = false
	P:setVisible(false)
	P:stopLoop(0)
	P:highlight(nil, 1, 0.01, 1)
	local KM = ctx.Config.MegaScale
	local toTree = U.dirFlat(s.PP, s.TS)
	local side = Kit.side(toTree)
	local mega = ctx.MR.build(ctx.world, U.faceCF(s.PP, s.TS), { mega = true })
	ctx.mega = mega
	mega:scaleTo(0.6, 0)
	mega:pose("crouch", 0)
	VFX.shockwave(s.PP, { radius = 62, dur = 1.3, color = C.MegaGlow })
	VFX.dust(s.PP, { size = 10, count = 50, speed = 36 })
	VFX.debris(s.PP, { count = 30, force = 50, maxSize = 3 })
	VFX.groundCracks(s.PP, { glow = true, color = C.MegaGlow, count = 12, length = 28, width = 1.2, stay = 25 })
	VFX.burst(s.PP + V(0, 8, 0), { c0 = C.GoldGlow, c1 = C.MegaGlow, s0 = 3, s1 = 0, life = 1.4, speed = 60, count = 120, light = 1 })
	Env.mood("doom", 2)
	Cam.cut(Cam.from(s.PP + toTree * 34 + side * 12 + V(0, 1.5, 0), s.PP + V(0, 22, 0)), 66)
	mega:scaleTo(KM, 1.7, ES.Quart, ED.Out)
	mega:pose("rise", 1.5, ES.Quad, ED.InOut)
	local stopR = Cam.rumble(0.5, 1.8)
	U.wait(1.8)
	stopR()

	-- خطوات ثقيلة
	Kit.monsterSteps(ctx, mega)
	Cam.cut(Cam.from(s.PP + toTree * 26 - side * 14 + V(0, 0.8, 0), s.PP + V(0, 26, 0)), 62)
	mega:walkTo(s.PP + toTree * 7, 5, "heavy", 0.9)
	mega:stopLoop(0.3)
	s.PP2 = mega:pos()

	-- استعراض + زئير مرعب
	Cam.cut(Cam.rel(mega, V(-10, 3, -30), V(0, 20, 0)), 64)
	mega:pose("flex", 0.6, ES.Back)
	U.sound("Roar", { speed = 0.7 })
	U.wait(0.3)
	Cam.shake(1.7, 1.8)
	Cam.fovKick(10, 0.8)
	UI.speedLines(1.5, C.MegaGlow)
	UI.flash(C.MegaGlow, 0.35, 0.5)
	VFX.shockwave(s.PP2, { radius = 72, dur = 1.4, color = C.MegaGlow, sphereAt = mega:head().Position })
	VFX.dust(s.PP2, { size = 10, count = 40, speed = 30 })
	U.wait(1.8)
	mega:pose("rest", 0.6)
	mega:loop("beast", 0.8, 1)

	-- ردود الفعل
	Cam.cut(Cam.rel(M, V(1, 4.4, -4.5), V(0, 4.3, 0)), 38)
	M:turnTo(mega:pos(), 0.3)
	M:expr("scared")
	M:pose("scared", 0.3)
	M:loop("shake", 1, 0.3)
	U.wait(1.1)
	M:loop("idle")
	ctx.tree:turnTo(mega:pos(), 0.8)
	ctx.tree:pose("block", 0.5)
end

---------------------------------------------------------------------
-- المشهد 6: المعركة النهائية
---------------------------------------------------------------------
function B.scene6(ctx)
	local U, Cam, UI, VFX, Env, C = ctx.U, ctx.Cam, ctx.UI, ctx.VFX, ctx.Env, ctx.Config.Colors
	local M, s, mega, tree, MT = ctx.M, ctx.s, ctx.mega, ctx.tree, ctx.MT
	UI.sceneTitle("SCENE 6", "THE FINAL BATTLE")
	local dir = U.dirFlat(mega:pos(), s.TS)
	local side = Kit.side(dir)

	-- الهجوم نحو الشجرة
	Cam.track(function()
		local p = mega:pos()
		return CFrame.lookAt(p - dir * 34 + side * 18 + V(0, 9, 0), p + dir * 20 + V(0, 16, 0))
	end, 4)
	Cam.zoom(60, 0.3)
	mega:walkTo(s.TS - dir * 21, 9, "heavy", 1.3)
	mega:stopLoop(0.2)

	-- 1) ضربة أرضية — الشجرة تصد
	tree:pose("block", 0.4, ES.Back)
	mega:pose("raise", 0.6, ES.Quad, ED.InOut)
	U.sound("Charge")
	local orb = VFX.chargeOrb(mega.refs.fists.R, { size = 10, dur = 0.6, color = C.MegaGlow })
	Cam.cut(Cam.from(s.TS + side * 34 - dir * 6 + V(0, 6, 0), (mega:pos() + s.TS) / 2 + V(0, 18, 0)), 56)
	U.wait(0.65)
	local slam = mega:pose("slam", 0.22, ES.Quad, ED.In)
	U.await(slam)
	orb.release()
	local f = mega.refs.fists.R.Position
	Kit.impact(ctx, V(f.X, ctx.gy, f.Z), { scale = 1.9, color = C.MegaGlow, glowCracks = true, shake = 1.9 })
	U.slowmo(0.25, 0.35, 0.05, 0.3)
	tree:hitFlash(C.GoldGlow)
	tree:pose("hurt", 0.25)
	tree:moveTo(tree:getCF() + dir * 3, 0.35, ES.Quad, ED.Out)
	MT.setGlow(tree, 0.75, 0.3)
	M:expr("scared")
	U.wait(0.9)

	-- رد الشجرة: هجوم الجذور
	Cam.cut(Cam.from(s.TS - dir * 8 + side * 26 + V(0, 3, 0), (mega:pos() + s.TS) / 2 + V(0, 10, 0)), 58)
	tree:pose("rootUp", 0.45, ES.Back)
	U.wait(0.5)
	tree:pose("rootSlam", 0.2, ES.Quad, ED.In)
	U.wait(0.2)
	U.sound("Freeze")
	Kit.spikeLine(ctx, tree:pos() - dir * 4, mega:pos(), 10)
	Cam.shake(0.6, 3)
	U.wait(0.7)
	mega:hitFlash(C.Ice)
	mega:pose("hurt", 0.15)
	U.wait(0.35)
	mega:pose("roar", 0.4, ES.Back)
	U.sound("Roar", { speed = 0.7 })
	Cam.shake(0.8, 2.5)
	U.wait(0.9)

	-- 2) ضربة جانبية كاسحة — تكسير الأغصان
	Cam.cut(Cam.from(s.TS - side * 40 - dir * 4 + V(0, 11, 0), (mega:pos() + s.TS) / 2 + V(0, 20, 0)), 55)
	mega:pose("sweepWind", 0.55, ES.Quad, ED.InOut)
	tree:pose("block", 0.3)
	U.wait(0.6)
	mega:pose("sweepHit", 0.25, ES.Quad, ED.In)
	U.sound("Whoosh", { speed = 0.45 })
	U.wait(0.14)
	U.setTimeScale(0.2, 0.05)
	Kit.breakBranches(ctx, tree, 0.45, -side, false, false)
	tree:hitFlash()
	MT.setGlow(tree, 0.5, 0.3)
	tree:pose("hurt", 0.2)
	VFX.burst(tree:head().Position, { c0 = C.Ice, c1 = Color3.new(1, 1, 1), s0 = 1.4, s1 = 0, life = 1, speed = 30, count = 70, light = 1 })
	U.sound("BranchHit")
	Cam.shake(1.3, 2.5)
	UI.flash(Color3.new(1, 1, 1), 0.3, 0.3)
	U.wait(0.15)
	U.setTimeScale(1, 0.35)
	tree:moveTo(tree:getCF() - side * 3 + dir * 2, 0.5, ES.Quad, ED.Out)
	U.wait(0.6)

	-- mohmmedda يحاول يهرب
	Cam.cut(Cam.rel(M, V(2.5, 3.5, -7), V(0, 3, 0)), 50)
	M:expr("scared")
	local runDir = (U.dirFlat(mega:pos(), M:pos()) + side * 0.4).Unit
	s.Mrun = M:pos() + runDir * 34
	task.spawn(function()
		M:walkTo(s.Mrun, 15, "run", 1)
	end)
	U.wait(0.9)

	-- 3) اندفاع ضخم للأمام
	mega:pose("chargeRun", 0.3)
	Cam.cut(Cam.from(s.TS + dir * 16 + side * 12 + V(0, 3, 0), mega:pos() + V(0, 20, 0)), 72)
	U.sound("Roar", { speed = 0.75 })
	UI.speedLines(1.3, C.MegaGlow)
	mega:loop("run", 0.55, 1)
	local chargeEnd = s.TS - dir * 4
	mega:moveTo(U.faceCF(chargeEnd, chargeEnd + dir), 0.9, ES.Quad, ED.In)
	U.wait(0.6)
	mega:pose("tackle", 0.2)
	U.wait(0.3)

	-- الاصطدام
	U.setTimeScale(0.15, 0.05)
	UI.flash(Color3.new(1, 1, 1), 0.8, 0.6)
	local ip = tree:point(V(0, 15, 0))
	Kit.impact(ctx, ip, { scale = 2.2, color = C.MegaGlow, shake = 2.3, kick = 12, flash = false })
	VFX.shockwave(ip, { radius = 60, dur = 1.2, color = C.IceGlow, sphereAt = ip })
	tree:hitFlash()
	U.sound("Shatter")
	tree:moveTo(tree:getCF() + dir * 7, 0.4, ES.Quad, ED.Out)
	-- الموجة تمسك mohmmedda وتطيّره
	local flingDir = U.dirFlat(ip, M:pos())
	s.M4 = V(M:pos().X, ctx.gy, M:pos().Z) + flingDir * 12
	M:stopLoop(0.05)
	M:pose("shocked", 0.1)
	M:expr("scared")
	U.sound("Oof", { volume = 0.5, speed = 1.3 })
	local fling = M:arcTo(M:lieCF(U.faceCF(s.M4, ip), 0.5), 6, 1.1, V(720, 0, 0), ES.Quad)
	U.wait(0.25)
	U.setTimeScale(1, 0.6)
	mega:stopLoop(0.2)
	mega:pose("rest", 0.6)
	task.spawn(function()
		U.await(fling)
		M:pose("lying", 0.15)
		U.sound("Land")
		VFX.dust(M:pos(), { size = 2.5, count = 12, speed = 7 })
	end)

	-- الشجرة تفقد توهجها وتنهار
	tree:stopLoop()
	tree:pose("weakened", 0.6)
	MT.setGlow(tree, 0.08, 2.2)
	Cam.cut(Cam.from(s.TS + side * 48 + V(0, 12, 0), tree:pos() + V(0, 15, 0)), 50)
	U.wait(0.9)
	Kit.breakBranches(ctx, tree, 1, Vector3.zero, true, true)
	U.sound("Crack")
	Cam.shake(0.4, 3)
	U.wait(0.8)
	local fallCF = tree:getCF() * CFrame.new(0, -1.5, 0) * CFrame.Angles(math.rad(82), 0, 0)
	tree:moveTo(fallCF, 1.7, ES.Quad, ED.In)
	U.wait(1.7)
	local base = tree:point(V(0, 15, 0))
	Kit.impact(ctx, base, { scale = 1.8, color = C.IceGlow, shake = 1.8 })
	U.wait(0.6)

	-- انفجار جليدي واختفاء الشجرة
	local center = tree:point(V(0, 15, 0))
	VFX.iceExplosion(center, { radius = 26, groundY = ctx.gy })
	U.sound("Shatter")
	UI.flash(Color3.fromRGB(205, 232, 255), 0.75, 0.9)
	tree:destroy()
	ctx.tree = nil
	if ctx.ice then
		ctx.ice.melt(2)
	end
	Env.mood("doom", 1.5)
	U.wait(2.2)
end

---------------------------------------------------------------------
-- المشهد 7: اللحظة الأخيرة لـ mohmmedda
---------------------------------------------------------------------
function B.scene7(ctx)
	local U, Cam, UI, VFX, C = ctx.U, ctx.Cam, ctx.UI, ctx.VFX, ctx.Config.Colors
	local M, s, mega = ctx.M, ctx.s, ctx.mega
	local lines = ctx.Config.Dialogue.Dying
	UI.sceneTitle("SCENE 7", "LAST WORDS")

	M:pose("lying", 0.2)
	M:expr("tired")
	M:loop("weak")
	local toM = U.dirFlat(mega:pos(), s.M4)

	-- الوحش يقترب ببطء (لقطة من مستوى mohmmedda)
	task.spawn(function()
		mega:walkTo(s.M4 - toM * 16, 4.5, "heavy", 0.7)
		mega:stopLoop(0.4)
		mega:pose("loom", 0.9)
	end)
	Cam.cut(Cam.from(s.M4 + Kit.side(toM) * 3 + V(0, 1.2, 0), mega:pos() + V(0, 24, 0)), 60)
	U.wait(2.2)

	-- يرفع راسه نحو poxacot
	M:pose({ RS = V(0, 0, 45), LS = V(0, 0, -40), RH = V(0, 0, 12), LH = V(0, 0, -8), Neck = V(-48, 0, 0) }, 1.0, ES.Sine)
	Cam.cut(Cam.rel(M, V(0.9, 2.3, -4.6), V(0, 4.3, 0)), 40)
	Cam.focus(true, 4.6, 2)
	U.wait(0.9)
	M:expr("crying")
	UI.say(M.def.Display, lines[1], M.theme, 0.6)
	M:expr("scared")
	M:loop("shake", 1, 0.15)
	UI.say(M.def.Display, lines[2], M.theme, 0.6)
	UI.clearSay()

	-- الوحش يطل عليه من فوق
	Cam.focus(false)
	Cam.cut(Cam.from(M:point(V(0, 4.5, -1.2)), mega:head().Position), 58)
	mega:pose({ Root = V(-22, 0, 0), Neck = V(-25, 0, 0), RS = V(25, 0, 22), LS = V(25, 0, -22), RH = V(22, 0, 0), LH = V(22, 0, 0), Jaw = V(-18, 0, 0) }, 0.8)
	U.sound("Roar", { speed = 0.55, volume = 0.5 })
	Cam.shake(0.4, 3)
	U.wait(1.4)

	Cam.cut(Cam.rel(M, V(-0.7, 2.2, -4.3), V(0, 4.3, 0)), 40)
	Cam.focus(true, 4.3, 2)
	M:expr("crying")
	UI.say(M.def.Display, lines[3], M.theme, 0.8)
	UI.clearSay()

	-- موت روبلوكسي مبالغ فيه
	M:loop("shake", 1, 0.5)
	M:pose("reachUp", 0.7, ES.Sine)
	U.wait(1.0)
	M:stopLoop(0.05)
	M:pose("dead", 0.2, ES.Bounce)
	M:expr("dead")
	U.sound("Oof")
	VFX.popText(M:point(V(0, 5, 0)) + V(0, 1.5, 0), "OOF!", { color = Color3.new(1, 1, 1), size = 4 })
	Cam.shake(0.2, 6)
	U.wait(0.8)
	Cam.focus(false)
	Cam.cut(Cam.from(M:pos() + Kit.side(toM) * 9 + V(0, 5, 0), M:point(V(0, 3, 0))), 50)
	U.wait(0.3)
	VFX.poof(M:point(V(0, 3, 0)), { scale = 1.3 })
	U.sound("Poof")
	M:setVisible(false)
	U.wait(1.2)

	-- رسبون كوميدي
	s.M5 = s.M4 + Kit.side(toM) * 3
	M:setCF(U.faceCF(s.M5, mega:pos()))
	M:pose("stand", 0)
	M:expr("dizzy", 0)
	M:loop("idle")
	Cam.cut(Cam.rel(M, V(0.9, 4.4, -6), V(0, 3.8, 0)), 42)
	U.wait(0.3)
	M:setVisible(true)
	ctx.Chars.showTags(M, false)
	VFX.forceField(M.model, 3)
	VFX.burst(M:point(V(0, 3, 0)), { c0 = Color3.new(1, 1, 1), s0 = 0.8, s1 = 0, life = 1, speed = 6, count = 30, light = 1 })
	U.wait(1.0)
	M:expr("confused")
	M:pose({ Neck = V(0, 25, 10) }, 0.3, ES.Back, nil, true)
	U.wait(0.3)
	M:pose({ Neck = V(0, -25, -10) }, 0.4, ES.Back, nil, true)
	U.wait(0.4)
	UI.say(M.def.Display, ctx.Config.Dialogue.Respawn, M.theme, 0.7)
	UI.clearSay()
	M:pose("stand", 0.3)
end

---------------------------------------------------------------------
-- المشهد 8: النهاية الكوميدية
---------------------------------------------------------------------
function B.scene8(ctx)
	local U, Cam, UI, VFX, Env, C = ctx.U, ctx.Cam, ctx.UI, ctx.VFX, ctx.Env, ctx.Config.Colors
	local P, M, s, mega = ctx.P, ctx.M, ctx.s, ctx.mega
	UI.sceneTitle("SCENE 8", "THE ULTIMATE SNACK")
	Env.mood("victory", 2.5)

	-- الوحش يصغر ويرجع poxacot (عملاق شوي)
	local mpos = V(mega:pos().X, ctx.gy, mega:pos().Z)
	local toM = U.dirFlat(mpos, s.M5)
	Cam.cut(Cam.from(mpos + Kit.side(toM) * 50 - toM * 10 + V(0, 14, 0), mpos + V(0, 18, 0)), 50)
	mega:stopLoop(0.2)
	mega:pose("rest", 0.4)
	mega:highlight(C.GoldGlow, 0.3, 0.5)
	U.wait(0.5)
	mega:scaleTo(mega:scale() * 0.55, 0.6, ES.Back, ED.In)
	U.wait(0.6)
	UI.flash(C.GoldGlow, 0.8, 0.6)
	VFX.burst(mpos + V(0, 12, 0), { c0 = C.GoldGlow, s0 = 2, s1 = 0, life = 1, speed = 30, count = 70, light = 1 })
	U.sound("Poof")
	mega:destroy()
	ctx.mega = nil

	local G = ctx.Config.GiantPoxacotScale
	P:setCF(U.faceCF(mpos, s.M5))
	P:scaleTo(G, 0)
	P:pose("confident", 0)
	P:loop("idle")
	P:expr("smirk", 0)
	P:setVisible(true)
	ctx.Chars.showTags(P, false)
	Kit.humanSteps(P)
	VFX.shockwave(mpos, { radius = 22, color = C.GoldGlow, sphere = false })
	Cam.cut(Cam.rel(P, V(4, 2, -12), V(0, 4, 0)), 50)
	U.wait(1.0)

	-- يمشي لـ mohmmedda وينظر له من فوق
	local stopAt = s.M5 - toM * 6.6
	local walking = true
	task.spawn(function()
		P:walkTo(stopAt, 9, "walk", 0.55)
		walking = false
	end)
	Cam.cut(Cam.from(s.M5 - toM * -6 + Kit.side(toM) * 5 + V(0, 1.5, 0), P:pos() + V(0, 9, 0)), 58)
	M:turnTo(mpos, 0.3)
	M:expr("scared")
	M:pose("scared", 0.3)
	while walking do
		U.wait(0.05)
	end
	P:loop("idle")
	P:pose({ Neck = V(-32, 0, 0), Root = V(-8, 0, 0), RH = V(8, 0, 0), LH = V(8, 0, 0) }, 0.6)
	Cam.cut(Cam.from(M:point(V(1.5, 3.5, 2.5)), P:head().Position), 55)
	U.wait(1.2)

	-- يرفعه بيديه الثنتين
	P:pose("bendGrab", 0.7, ES.Quad, ED.InOut)
	Cam.cut(Cam.from((P:pos() + M:pos()) / 2 + Kit.side(toM) * 22 + V(0, 6, 0), (P:pos() + M:pos()) / 2 + V(0, 5, 0)), 50)
	U.wait(0.7)
	local startCF = M:getCF()
	local grab, toMouth = 0, 0
	local unbindHold = U.bindUpdate(function()
		if not M.model.Parent then
			return
		end
		local pc = P:getCF()
		local ms = M:scale()
		local mid = (P:hand("R") + P:hand("L")) / 2 + pc.LookVector * 0.4 * P:scale()
		local mouth = (P:head().CFrame * CFrame.new(0, -0.2 * P:scale(), -0.65 * P:scale())).Position
		local target = mid:Lerp(mouth, toMouth) - V(0, 3 * ms, 0)
		local cf = CFrame.lookAt(target, target - pc.LookVector)
		M:setCF(startCF:Lerp(cf, grab))
	end)
	U.tweenFn(0.25, function(e)
		grab = e
	end, ES.Quad, ED.Out)
	M:loop("shake", 1, 0.5)
	M:pose({ RS = V(40, 0, 35), LS = V(40, 0, -35), RH = V(15, 0, 6), LH = V(-15, 0, -6) }, 0.3)
	U.sound("Jump")
	P:pose("twoHands", 0.7, ES.Sine)
	U.wait(0.8)

	-- قريبة على الوجهين
	Cam.cut(Cam.rel(P, V(2.6, 5.4, -8), V(0, 4.4, 0)), 45)
	P:expr("happy")
	M:expr("crying")
	U.wait(1.1)

	-- يرفعه لفمه
	P:pose("toMouth", 0.6, ES.Sine)
	U.wait(0.6)
	P:expr("chomp")
	U.sound("Whoosh")
	Cam.cut(Cam.rel(P, V(1.5, 4.8, -5.5), V(0, 4.5, 0)), 42)
	U.tweenFn(0.45, function(e)
		toMouth = e
		if M.model.Parent then
			M.model:ScaleTo(math.max(1 - 0.85 * e, 0.1))
		end
	end, ES.Quad, ED.In)
	U.wait(0.45)

	-- تشومب!
	unbindHold()
	M:setVisible(false)
	local mouthPos = (P:head().CFrame * CFrame.new(0, -0.2 * P:scale(), -0.7 * P:scale())).Position
	P:expr("chew", 0.05)
	U.sound("Chomp")
	VFX.popText(mouthPos + V(0, 3, 0), "CHOMP!", { size = 9 })
	VFX.burst(mouthPos, { c0 = C.Ice, c1 = Color3.new(1, 1, 1), s0 = 0.8, s1 = 0, life = 0.8, speed = 10, count = 25, light = 1 })
	VFX.dust(V(P:pos().X, ctx.gy, P:pos().Z), { size = 4, count = 12, speed = 8 })
	Cam.shake(0.4, 5)
	P:pose("bigBelly", 0.4, ES.Back)
	U.wait(0.35)
	for _ = 1, 2 do
		P:expr("chomp", 0.05)
		U.wait(0.14)
		P:expr("chew", 0.05)
		U.sound("Chomp", { pitchJitter = true, volume = 0.5 })
		U.wait(0.22)
	end
	P:expr("gulp")
	U.sound("Gulp")
	VFX.popText(mouthPos + V(0, 3, 0), "GULP!", { size = 7 })
	U.wait(0.9)

	-- تكريعة!
	Cam.cut(Cam.rel(P, V(0, 4.6, -7), V(0, 4.5, 0)), 40)
	P:expr("burp")
	P:pose("laugh", 0.2)
	U.sound("Burp")
	VFX.popText(mouthPos + V(0, 3.5, 0), "BURRRP!", { size = 11, color = Color3.fromRGB(160, 255, 150) })
	VFX.burst(mouthPos, { tex = "smoke", c0 = Color3.fromRGB(200, 240, 200), s0 = 2, s1 = 6, t0 = 0.4, life = 1.4, speed = 10, count = 12, spread = 25 })
	VFX.burst(mouthPos, { c0 = C.Ice, s0 = 0.5, s1 = 0, life = 1, speed = 12, count = 15, light = 1 })
	Cam.shake(0.5, 4)
	U.wait(1.1)
	P:expr("satisfied")
	P:pose("bigBelly", 0.4)
	U.wait(0.8)

	-- يرجع لحجمه الطبيعي
	P:scaleTo(1, 0.5, ES.Back, ED.In)
	U.wait(0.5)
	VFX.poof(P:point(V(0, 3, 0)), { color = C.GoldLight, scale = 1.4 })
	U.sound("Poof")

	-- لقطة النصر النهائية
	ctx.Chars.showTags(P, true)
	P:pose("victory", 0.5, ES.Back)
	P:expr("smirk")
	VFX.emitter(P:part("Torso"), { c0 = C.GoldGlow, c1 = C.Gold, s0 = 0.5, s1 = 0, life = 2.5, speed = 1.5, rate = 25, light = 1, accel = V(0, 2, 0), surface = true })
	local area = U.part({ Size = V(14, 8, 14), Transparency = 1, CFrame = CFrame.new(P:pos() + V(0, 4, 0)) }, ctx.world)
	VFX.emitter(area, { c0 = C.GoldGlow, s0 = 0.4, s1 = 0, life = 3, speed = 0.8, rate = 40, light = 1, volume = true, accel = V(0, 1.5, 0) })
	local look = P:getCF().LookVector
	local a0 = math.deg(math.atan2(look.X, look.Z))
	Cam.orbit(P:pos(), 9, 1.6, a0 - 35, a0 + 15, 7, ES.Sine, 3.2)
	U.sound("Victory")
	Env.mood("victory", 1)
	U.wait(1.0)
	UI.finalText()
	U.wait(5.5)
end

return B

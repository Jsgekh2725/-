--[[
	Characters (ModuleScript)
	المكان: ReplicatedStorage > CinematicModules > Characters

	يبني poxacot و mohmmedda كشخصيات R6:
	1) يحاول يستخدم الأفاتار الحقيقي (من AvatarLoader بالسيرفر)
	2) لو فشل → يبني شخصية R6 كلاسيكية بألوان مميزة
	+ وجه متحرك بتعابير (Expressive Face) + اسم فوق الراس
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Rig = require(script.Parent.Rig)

local Characters = {}

local V = Vector3.new
local U2 = UDim2.fromScale

-- مفاصل R6 القياسية
local R6 = {
	Root = CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0),
	NeckC0 = CFrame.new(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0),
	NeckC1 = CFrame.new(0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0),
	RSC0 = CFrame.new(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0),
	RSC1 = CFrame.new(-0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0),
	LSC0 = CFrame.new(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0),
	LSC1 = CFrame.new(0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0),
	RHC0 = CFrame.new(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0),
	RHC1 = CFrame.new(0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0),
	LHC0 = CFrame.new(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0),
	LHC1 = CFrame.new(-0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0),
}

---------------------------------------------------------------------
-- الوجه المتحرك
---------------------------------------------------------------------
local EXPR = {
	neutral = { eyes = { 0.12, 0.2, 0.4 }, brows = { 0, 0.2 }, mouth = { 0.26, 0.05, 0.72 }, corners = { 18, 18 } },
	smile = { eyes = { 0.12, 0.2, 0.4 }, brows = { -5, 0.19 }, mouth = { 0.36, 0.06, 0.71 }, corners = { 38, 38 } },
	smirk = { eyes = { 0.12, 0.15, 0.42 }, brows = { 10, 0.23 }, mouth = { 0.24, 0.05, 0.72, 0, 0.53 }, corners = { 5, 45 } },
	determined = { eyes = { 0.13, 0.16, 0.41 }, brows = { 16, 0.24 }, mouth = { 0.24, 0.05, 0.72 }, corners = { 20, 20 } },
	angry = { eyes = { 0.13, 0.14, 0.42 }, brows = { 24, 0.25 }, mouth = { 0.28, 0.05, 0.74 }, corners = { -32, -32 } },
	shocked = { eyes = { 0.15, 0.27, 0.4 }, brows = { -16, 0.14 }, mouth = { 0.16, 0.2, 0.74, open = true } },
	scared = { eyes = { 0.13, 0.24, 0.4 }, brows = { -26, 0.17 }, mouth = { 0.24, 0.1, 0.76, open = true }, sweat = true },
	excited = { eyes = { 0.15, 0.25, 0.39 }, brows = { -10, 0.15 }, mouth = { 0.34, 0.2, 0.72, open = true, tongue = true } },
	happy = { glyph = { "^", "^" }, mouth = { 0.36, 0.18, 0.71, open = true, tongue = true }, blush = true },
	laugh = { glyph = { ">", "<" }, mouth = { 0.42, 0.26, 0.72, open = true, tongue = true, teeth = true }, blush = true },
	chomp = { eyes = { 0.14, 0.12, 0.3 }, brows = { -12, 0.14 }, mouth = { 0.74, 0.52, 0.7, open = true, tongue = true, teeth = true } },
	chew = { glyph = { "^", "^" }, mouth = { 0.3, 0.05, 0.74 }, corners = { 25, 25 }, blush = true },
	gulp = { eyes = { 0.17, 0.3, 0.4 }, brows = { -22, 0.13 }, mouth = { 0.1, 0.04, 0.77 } },
	satisfied = { glyph = { "^", "^" }, mouth = { 0.36, 0.06, 0.72 }, corners = { 42, 42 }, blush = true },
	burp = { eyes = { 0.13, 0.07, 0.42 }, brows = { 6, 0.27 }, mouth = { 0.4, 0.3, 0.73, open = true, tongue = true } },
	crying = { glyph = { "T", "T" }, mouth = { 0.26, 0.13, 0.76, open = true }, tears = true },
	tired = { eyes = { 0.13, 0.06, 0.43 }, brows = { -8, 0.3 }, mouth = { 0.2, 0.04, 0.74 }, corners = { -22, -22 } },
	dead = { glyph = { "X", "X" }, mouth = { 0.22, 0.12, 0.75, open = true, tongue = true } },
	confused = { eyes = { 0.12, 0.2, 0.4 }, brows = { -14, 0.18 }, mouth = { 0.2, 0.05, 0.74, -14 } },
	dizzy = { glyph = { "@", "@" }, mouth = { 0.22, 0.08, 0.75, 10, open = true } },
}
Characters.Expressions = EXPR

local function gFrame(parent, name, color, round, z)
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.ZIndex = z or 2
	f.Visible = false
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(round, 0)
		c.Parent = f
	end
	f.Parent = parent
	return f
end

local function gText(parent, name)
	local t = Instance.new("TextLabel")
	t.Name = name
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(0, 0, 0)
	t.Size = U2(0.24, 0.3)
	t.Visible = false
	t.ZIndex = 3
	t.Parent = parent
	return t
end

local Face = {}
Face.__index = Face

local function newFace(head, model)
	local isMeshHead = head:FindFirstChildOfClass("SpecialMesh") ~= nil
	local s = isMeshHead and 1.15 or math.min(head.Size.X, head.Size.Y) * 0.92
	local depth = isMeshHead and 0.6 or head.Size.Z / 2 + 0.03

	local plate = Util.part({
		Name = "FacePlate",
		Size = V(s, s, 0.05),
		Transparency = 1,
		Anchored = false,
		CastShadow = false,
		Massless = true,
	}, model)
	plate.CFrame = head.CFrame * CFrame.new(0, 0, -depth)
	Util.weld(head, plate)

	local gui = Instance.new("SurfaceGui")
	gui.Name = "ExpressiveFace"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 120
	gui.LightInfluence = 0.5
	gui.Brightness = 1.2
	gui.Parent = plate

	local black = Color3.fromRGB(20, 20, 24)
	local self = setmetatable({ gui = gui, plate = plate, el = {}, current = nil }, Face)
	local el = self.el
	for _, side in ipairs({ "L", "R" }) do
		local eye = gFrame(gui, "Eye" .. side, black, 0.5, 2)
		local shine = gFrame(eye, "Shine", Color3.new(1, 1, 1), 0.5, 3)
		shine.Visible = true
		shine.Position = U2(0.62, 0.3)
		shine.Size = U2(0.38, 0.3)
		el["Eye" .. side] = eye
		el["Glyph" .. side] = gText(gui, "Glyph" .. side)
		el["Brow" .. side] = gFrame(gui, "Brow" .. side, black, 0.5, 2)
		el["Corner" .. side] = gFrame(gui, "Corner" .. side, black, 0.5, 2)
		el["Tear" .. side] = gFrame(gui, "Tear" .. side, Color3.fromRGB(120, 200, 255), 0.5, 4)
		local blush = gFrame(gui, "Blush" .. side, Color3.fromRGB(255, 120, 140), 0.5, 1)
		blush.BackgroundTransparency = 0.45
		el["Blush" .. side] = blush
	end
	local mouth = gFrame(gui, "Mouth", black, 0.5, 2)
	mouth.ClipsDescendants = true
	el.Mouth = mouth
	el.Tongue = gFrame(mouth, "Tongue", Color3.fromRGB(235, 80, 100), 0.5, 3)
	el.Tongue.Position = U2(0.5, 0.92)
	el.Tongue.Size = U2(0.6, 0.55)
	el.Teeth = gFrame(mouth, "Teeth", Color3.new(1, 1, 1), 0.2, 3)
	el.Teeth.Position = U2(0.5, 0.06)
	el.Teeth.Size = U2(0.75, 0.16)
	el.Sweat = gFrame(gui, "Sweat", Color3.fromRGB(150, 215, 255), 0.5, 4)
	el.Sweat.Position = U2(0.86, 0.2)
	el.Sweat.Size = U2(0.08, 0.14)
	self:set("neutral", 0)
	return self
end

function Face:set(name, dur)
	local spec = EXPR[name]
	if not spec then
		return
	end
	self.current = name
	dur = dur or 0.12
	local el = self.el
	local function go(obj, props)
		obj.Visible = true
		if dur <= 0 then
			for k, v in pairs(props) do
				obj[k] = v
			end
		else
			Util.tween(obj, props, dur, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end
	end
	local function hide(...)
		for _, n in ipairs({ ... }) do
			el[n].Visible = false
		end
	end

	-- العيون
	if spec.eyes then
		local w, h, y = spec.eyes[1], spec.eyes[2], spec.eyes[3]
		go(el.EyeL, { Position = U2(0.32, y), Size = U2(w, h) })
		go(el.EyeR, { Position = U2(0.68, y), Size = U2(w, h) })
	else
		hide("EyeL", "EyeR")
	end
	if spec.glyph then
		el.GlyphL.Text = spec.glyph[1]
		el.GlyphR.Text = spec.glyph[2] or spec.glyph[1]
		go(el.GlyphL, { Position = U2(0.32, 0.4) })
		go(el.GlyphR, { Position = U2(0.68, 0.4) })
	else
		hide("GlyphL", "GlyphR")
	end
	-- الحواجب
	if spec.brows then
		local a, y = spec.brows[1], spec.brows[2]
		go(el.BrowL, { Position = U2(0.31, y), Size = U2(0.22, 0.055), Rotation = a })
		go(el.BrowR, { Position = U2(0.69, y), Size = U2(0.22, 0.055), Rotation = -a })
	else
		hide("BrowL", "BrowR")
	end
	-- الفم
	if spec.mouth then
		local m = spec.mouth
		local w, h, y, r, x = m[1], m[2], m[3], m[4] or 0, m[5] or 0.5
		el.Mouth.BackgroundColor3 = m.open and Color3.fromRGB(80, 12, 24) or Color3.fromRGB(20, 20, 24)
		go(el.Mouth, { Position = U2(x, y), Size = U2(w, h), Rotation = r })
		el.Tongue.Visible = m.tongue == true
		el.Teeth.Visible = m.teeth == true
		if spec.corners and not m.open then
			local cl, cr = spec.corners[1], spec.corners[2]
			go(el.CornerL, {
				Position = U2(x - w / 2 + 0.01, y - math.sin(math.rad(cl)) * 0.035),
				Size = U2(0.09, 0.045),
				Rotation = cl,
			})
			go(el.CornerR, {
				Position = U2(x + w / 2 - 0.01, y - math.sin(math.rad(cr)) * 0.035),
				Size = U2(0.09, 0.045),
				Rotation = -cr,
			})
		else
			hide("CornerL", "CornerR")
		end
	else
		hide("Mouth", "CornerL", "CornerR")
	end
	-- إضافات
	if spec.tears then
		go(el.TearL, { Position = U2(0.3, 0.58), Size = U2(0.07, 0.16) })
		go(el.TearR, { Position = U2(0.7, 0.58), Size = U2(0.07, 0.16) })
	else
		hide("TearL", "TearR")
	end
	if spec.blush then
		go(el.BlushL, { Position = U2(0.2, 0.58), Size = U2(0.16, 0.08) })
		go(el.BlushR, { Position = U2(0.8, 0.58), Size = U2(0.16, 0.08) })
	else
		hide("BlushL", "BlushR")
	end
	el.Sweat.Visible = spec.sweat == true
end

-- رمش سريع
function Face:blink()
	if not (self.el.EyeL.Visible) then
		return
	end
	local h = self.el.EyeL.Size
	local closed = U2(h.X.Scale, 0.02)
	Util.tween(self.el.EyeL, { Size = closed }, 0.05)
	Util.tween(self.el.EyeR, { Size = closed }, 0.05)
	task.delay(0.1, function()
		Util.tween(self.el.EyeL, { Size = h }, 0.06)
		Util.tween(self.el.EyeR, { Size = h }, 0.06)
	end)
end

---------------------------------------------------------------------
-- اسم فوق الراس
---------------------------------------------------------------------
local function nameTag(head, text, color)
	local bb = Instance.new("BillboardGui")
	bb.Name = "CineNameTag"
	bb.Size = UDim2.new(0, 220, 0, 44)
	bb.StudsOffsetWorldSpace = V(0, 2.4, 0)
	bb.MaxDistance = 140
	bb.LightInfluence = 0
	bb.Adornee = head
	local t = Instance.new("TextLabel")
	t.Size = U2(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.LuckiestGuy
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color
	t.Parent = bb
	local st = Instance.new("UIStroke")
	st.Thickness = 2.5
	st.Color = Color3.fromRGB(15, 15, 20)
	st.Parent = t
	bb.Parent = head
	bb.Enabled = Config.ShowNameTags
	return bb
end

---------------------------------------------------------------------
-- بناء R6 إجرائي
---------------------------------------------------------------------
local function buildProcedural(def)
	local model = Instance.new("Model")
	model.Name = def.Username
	local function bp(name, size, color)
		return Util.part({ Name = name, Size = size, Color = color, Anchored = false, CastShadow = true }, model)
	end
	local hrp = bp("HumanoidRootPart", V(2, 2, 1), Color3.new())
	hrp.Transparency = 1
	hrp.Anchored = true
	hrp.CFrame = CFrame.new(0, 3, 0)
	local torso = bp("Torso", V(2, 2, 1), def.Body.Torso)
	local head = bp("Head", V(2, 1, 1), def.Body.Head)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = V(1.25, 1.25, 1.25)
	mesh.Parent = head
	local ra = bp("Right Arm", V(1, 2, 1), def.Body.RightArm)
	local la = bp("Left Arm", V(1, 2, 1), def.Body.LeftArm)
	local rl = bp("Right Leg", V(1, 2, 1), def.Body.RightLeg)
	local ll = bp("Left Leg", V(1, 2, 1), def.Body.LeftLeg)

	local function motor(name, p0, p1, c0, c1)
		local m = Instance.new("Motor6D")
		m.Name = name
		m.Part0, m.Part1, m.C0, m.C1 = p0, p1, c0, c1
		m.Parent = p0
		p1.CFrame = p0.CFrame * c0 * c1:Inverse()
		return m
	end
	motor("RootJoint", hrp, torso, R6.Root, R6.Root)
	motor("Neck", torso, head, R6.NeckC0, R6.NeckC1)
	motor("Right Shoulder", torso, ra, R6.RSC0, R6.RSC1)
	motor("Left Shoulder", torso, la, R6.LSC0, R6.LSC1)
	motor("Right Hip", torso, rl, R6.RHC0, R6.RHC1)
	motor("Left Hip", torso, ll, R6.LHC0, R6.LHC1)

	-- قبعة مميزة
	if def.Hat == "Cap" then
		local cap = bp("CapTop", V(1.32, 0.42, 1.32), Color3.fromRGB(22, 22, 26))
		cap.CFrame = head.CFrame * CFrame.new(0, 0.62, 0.02)
		Util.weld(head, cap)
		local brim = bp("CapBrim", V(1.1, 0.1, 0.75), Color3.fromRGB(255, 196, 40))
		brim.Material = Enum.Material.Metal
		brim.CFrame = head.CFrame * CFrame.new(0, 0.45, -0.8)
		Util.weld(head, brim)
		local badge = bp("CapBadge", V(0.32, 0.32, 0.05), Color3.fromRGB(255, 220, 90))
		badge.Material = Enum.Material.Neon
		badge.CFrame = head.CFrame * CFrame.new(0, 0.66, -0.68) * CFrame.Angles(0, 0, math.rad(45))
		Util.weld(head, badge)
	elseif def.Hat == "Beanie" then
		local b = bp("Beanie", V(1.34, 0.55, 1.34), Color3.fromRGB(40, 110, 210))
		b.Material = Enum.Material.Fabric
		b.CFrame = head.CFrame * CFrame.new(0, 0.62, 0)
		Util.weld(head, b)
		local rim = bp("BeanieRim", V(1.4, 0.2, 1.4), Color3.fromRGB(240, 246, 255))
		rim.Material = Enum.Material.Fabric
		rim.CFrame = head.CFrame * CFrame.new(0, 0.4, 0)
		Util.weld(head, rim)
		local pom = bp("PomPom", V(0.5, 0.5, 0.5), Color3.fromRGB(245, 250, 255))
		pom.Shape = Enum.PartType.Ball
		pom.Material = Enum.Material.Fabric
		pom.CFrame = head.CFrame * CFrame.new(0, 1.0, 0)
		Util.weld(head, pom)
	end

	-- شعار على الصدر
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 60
	sg.Parent = torso
	local tl = Instance.new("TextLabel")
	tl.Size = U2(0.6, 0.6)
	tl.Position = U2(0.2, 0.15)
	tl.BackgroundTransparency = 1
	tl.Font = Enum.Font.LuckiestGuy
	tl.TextScaled = true
	tl.Text = def.Emblem or ""
	tl.TextColor3 = def.EmblemColor or Color3.new(1, 1, 1)
	tl.Parent = sg
	local st = Instance.new("UIStroke")
	st.Thickness = 2
	st.Parent = tl

	local face = Instance.new("Decal")
	face.Name = "face"
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head

	local hum = Instance.new("Humanoid")
	hum.Parent = model
	model.PrimaryPart = hrp
	return model
end

---------------------------------------------------------------------
-- الأفاتار الحقيقي
---------------------------------------------------------------------
local function getAvatarTemplate(username)
	if not Config.UseRealAvatars then
		return nil
	end
	local folder = ReplicatedStorage:WaitForChild("CinematicAvatars", Config.AvatarWaitTime)
	if not folder then
		return nil
	end
	local t0 = os.clock()
	while folder:GetAttribute("Done") ~= true and os.clock() - t0 < Config.AvatarWaitTime do
		task.wait(0.2)
	end
	local m = folder:FindFirstChild(username)
	if m and m:FindFirstChild("Torso") and m:FindFirstChild("HumanoidRootPart") then
		return m
	end
	return nil
end

local function prepare(model)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Massless = true
		elseif d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Animator") then
			d:Destroy()
		end
	end
	local hrp = model:FindFirstChild("HumanoidRootPart")
	hrp.Anchored = true
	hrp.Transparency = 1
	hrp.PivotOffset = CFrame.new(0, -3, 0)
	model.PrimaryPart = hrp
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.BreakJointsOnDeath = false
		hum.RequiresNeck = false
		pcall(function()
			hum.EvaluateStateMachine = false
		end)
		local animator = hum:FindFirstChildOfClass("Animator")
		if animator then
			animator:Destroy()
		end
	end
	-- مكان مستقيم مبدئي
	model:PivotTo(CFrame.new(0, 0, 0))
end

---------------------------------------------------------------------
-- API
---------------------------------------------------------------------
function Characters.create(key, parent)
	local def = Config.Players[key]
	local template = getAvatarTemplate(def.Username)
	local model, isReal
	if template then
		model = template:Clone()
		isReal = true
	else
		model = buildProcedural(def)
		isReal = false
	end
	model.Name = "Cine_" .. def.Username
	prepare(model)

	local torso = model:FindFirstChild("Torso")
	local hrp = model:FindFirstChild("HumanoidRootPart")
	local head = model:FindFirstChild("Head")
	local joints = {
		Root = hrp:FindFirstChild("RootJoint") or torso:FindFirstChild("RootJoint"),
		Neck = torso:FindFirstChild("Neck"),
		RS = torso:FindFirstChild("Right Shoulder"),
		LS = torso:FindFirstChild("Left Shoulder"),
		RH = torso:FindFirstChild("Right Hip"),
		LH = torso:FindFirstChild("Left Hip"),
	}

	local face
	if Config.UseExpressiveFaces and head then
		local decal = head:FindFirstChild("face")
		if decal and decal:IsA("Decal") then
			decal.Transparency = 1
		end
		face = newFace(head, model)
	end
	local tag = head and nameTag(head, def.Display, def.Theme)

	model.Parent = parent
	local rig = Rig.new(model, joints, {
		head = head,
		arms = { R = model:FindFirstChild("Right Arm"), L = model:FindFirstChild("Left Arm") },
		lift = 0.5,
	})
	rig.face = face
	rig.tag = tag
	rig.def = def
	rig.isRealAvatar = isReal
	rig.theme = def.Theme

	-- رمش تلقائي
	task.spawn(function()
		while model.Parent do
			task.wait(Util.rand(2.2, 4.5))
			if face and rig.visible ~= false then
				local c = face.current
				if c == "neutral" or c == "smile" or c == "smirk" or c == "determined" or c == "confused" then
					face:blink()
				end
			end
		end
	end)
	return rig
end

function Characters.showTags(rig, v)
	if rig.tag then
		rig.tag.Enabled = v and Config.ShowNameTags
	end
end

return Characters

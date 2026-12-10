--[[
	UI (ModuleScript)
	المكان: ReplicatedStorage > CinematicModules > UI

	واجهة سينمائية: أشرطة Letterbox، فينييت، عناوين المشاهد، بطاقة VS،
	ترجمة حوار (تدعم العربي)، فلاش الشاشة، خطوط السرعة، النص النهائي.
]]

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)

local UI = {}
local U2 = UDim2.fromScale
local Udim2 = UDim2.new

local function new(class, props, parent)
	return Util.create(class, props, parent)
end

local function stroke(parent, thick, color)
	return new("UIStroke", { Thickness = thick or 2, Color = color or Color3.fromRGB(10, 10, 14) }, parent)
end

function UI.init()
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = new("ScreenGui", {
		Name = "CinematicUI", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 50,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, pg)
	UI.gui = gui
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	end)

	-- فينييت (حواف داكنة)
	local vig = new("Frame", { Name = "Vignette", Size = U2(1, 1), BackgroundTransparency = 1, ZIndex = 1 }, gui)
	for i, rot in ipairs({ 0, 90, 180, 270 }) do
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = U2(0.5, 0.5),
			Size = (i % 2 == 1) and U2(1, 1) or U2(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 1,
		}, vig)
		new("UIGradient", {
			Rotation = rot,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.22, 1), NumberSequenceKeypoint.new(1, 1),
			}),
		}, f)
	end

	-- فلاش
	UI.flashFrame = new("Frame", { Size = U2(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 40 }, gui)
	-- تعتيم
	UI.fadeFrame = new("Frame", { Size = U2(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 45 }, gui)

	-- Letterbox
	UI.barTop = new("Frame", { Size = Udim2(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 30 }, gui)
	UI.barBottom = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = U2(0, 1), Size = Udim2(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 30 }, gui)

	-- عنوان المشهد
	local title = new("Frame", { Name = "SceneTitle", Position = U2(0.05, 0.16), Size = U2(0.5, 0.12), BackgroundTransparency = 1, ZIndex = 35 }, gui)
	UI.titleSmall = new("TextLabel", {
		Size = U2(1, 0.35), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 210, 90), TextTransparency = 1, ZIndex = 35,
	}, title)
	UI.titleBig = new("TextLabel", {
		Position = U2(0, 0.35), Size = U2(1, 0.65), BackgroundTransparency = 1, Font = Enum.Font.LuckiestGuy, TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1, ZIndex = 35,
	}, title)
	UI.titleStroke = stroke(UI.titleBig, 3)
	UI.titleStroke.Transparency = 1
	UI.titleLine = new("Frame", { Position = U2(0, 1.05), Size = U2(0, 0.04), BackgroundColor3 = Color3.fromRGB(255, 200, 60), BorderSizePixel = 0, ZIndex = 35 }, title)

	-- ترجمة الحوار
	local sub = new("Frame", { Name = "Subtitle", AnchorPoint = Vector2.new(0.5, 1), Position = U2(0.5, 0.86), Size = U2(0.7, 0.12), BackgroundTransparency = 1, ZIndex = 36 }, gui)
	UI.subName = new("TextLabel", {
		Size = U2(1, 0.32), BackgroundTransparency = 1, Font = Enum.Font.LuckiestGuy, TextScaled = true,
		TextColor3 = Color3.fromRGB(120, 200, 255), TextTransparency = 1, ZIndex = 36,
	}, sub)
	UI.subNameStroke = stroke(UI.subName, 2)
	UI.subNameStroke.Transparency = 1
	UI.subText = new("TextLabel", {
		Position = U2(0, 0.34), Size = U2(1, 0.66), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1, ZIndex = 36, Text = "",
	}, sub)
	UI.subStroke = stroke(UI.subText, 3)
	UI.subStroke.Transparency = 1

	-- خطوط السرعة
	UI.speed = new("Frame", { Size = U2(1, 1), BackgroundTransparency = 1, ZIndex = 20, Visible = false }, gui)
	for i = 1, 36 do
		local ang = (i / 36) * 360 + Util.rand(-4, 4)
		local holder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = U2(0.5, 0.5), Size = U2(1.6, 0.004), BackgroundTransparency = 1, Rotation = ang, ZIndex = 20 }, UI.speed)
		new("Frame", {
			AnchorPoint = Vector2.new(1, 0.5), Position = U2(1, 0.5), Size = U2(Util.rand(0.12, 0.3), 1),
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 20,
		}, holder)
	end

	-- النص النهائي
	UI.final = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = U2(0.5, 0.42), Size = U2(0.8, 0.2), BackgroundTransparency = 1,
		Font = Enum.Font.LuckiestGuy, TextScaled = true, Text = Config.FinalText, TextColor3 = Color3.new(1, 1, 1),
		Visible = false, ZIndex = 38,
	}, gui)
	UI.finalGrad = new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 160)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 190, 30)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 120, 10)),
		}),
		Rotation = 90,
	}, UI.final)
	UI.finalStroke = stroke(UI.final, 6, Color3.fromRGB(40, 20, 0))
	UI.finalScale = new("UIScale", { Scale = 0 }, UI.final)
	UI.finalShine = new("Frame", { Size = U2(0.12, 1.4), Position = U2(-0.2, -0.2), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.6, BorderSizePixel = 0, Rotation = 20, ZIndex = 39 }, UI.final)
	UI.final.ClipsDescendants = false
	UI.replayHint = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0), Position = U2(0.5, 0.56), Size = U2(0.4, 0.04), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold, TextScaled = true, Text = "اضغط R لإعادة المشهد", TextColor3 = Color3.new(1, 1, 1),
		TextTransparency = 1, ZIndex = 38,
	}, gui)
	return gui
end

---------------------------------------------------------------------
function UI.letterbox(on, dur)
	if not Config.Letterbox then
		return
	end
	local h = on and 0.11 or 0
	Util.tween(UI.barTop, { Size = UDim2.new(1, 0, h, 0) }, dur or 0.8, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, true)
	Util.tween(UI.barBottom, { Size = UDim2.new(1, 0, h, 0) }, dur or 0.8, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, true)
end

function UI.fade(toBlack, dur)
	return Util.tween(UI.fadeFrame, { BackgroundTransparency = toBlack and 0 or 1 }, dur or 1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, true)
end

function UI.flash(color, strength, dur)
	UI.flashFrame.BackgroundColor3 = color or Color3.new(1, 1, 1)
	UI.flashFrame.BackgroundTransparency = 1 - (strength or 0.8)
	Util.tween(UI.flashFrame, { BackgroundTransparency = 1 }, dur or 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, true)
end

function UI.speedLines(dur, color)
	UI.speed.Visible = true
	for _, h in ipairs(UI.speed:GetChildren()) do
		local line = h:FindFirstChildOfClass("Frame")
		if line then
			line.BackgroundColor3 = color or Color3.new(1, 1, 1)
		end
	end
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (dur or 1) do
			for _, h in ipairs(UI.speed:GetChildren()) do
				h.Rotation += Util.rand(-3, 3)
				local line = h:FindFirstChildOfClass("Frame")
				if line then
					line.BackgroundTransparency = Util.rand(0.2, 0.9)
				end
			end
			task.wait(0.04)
		end
		UI.speed.Visible = false
	end)
end

function UI.sceneTitle(small, big, hold)
	if not Config.ShowSceneTitles then
		return
	end
	task.spawn(function()
		UI.titleSmall.Text = small
		UI.titleBig.Text = big
		UI.titleLine.Size = U2(0, 0.04)
		UI.titleSmall.Position = U2(-0.05, 0)
		UI.titleBig.Position = U2(-0.05, 0.35)
		Util.tween(UI.titleSmall, { TextTransparency = 0, Position = U2(0, 0) }, 0.5, Enum.EasingStyle.Quart, nil, true)
		task.wait(0.12)
		Util.tween(UI.titleBig, { TextTransparency = 0, Position = U2(0, 0.35) }, 0.5, Enum.EasingStyle.Quart, nil, true)
		Util.tween(UI.titleStroke, { Transparency = 0 }, 0.5, nil, nil, true)
		Util.tween(UI.titleLine, { Size = U2(0.6, 0.04) }, 0.6, Enum.EasingStyle.Quart, nil, true)
		task.wait(hold or 2.4)
		Util.tween(UI.titleSmall, { TextTransparency = 1 }, 0.5, nil, nil, true)
		Util.tween(UI.titleBig, { TextTransparency = 1 }, 0.5, nil, nil, true)
		Util.tween(UI.titleStroke, { Transparency = 1 }, 0.5, nil, nil, true)
		Util.tween(UI.titleLine, { Size = U2(0, 0.04) }, 0.5, nil, nil, true)
	end)
end

-- بطاقة VS على طريقة ألعاب القتال
function UI.versus(n1, n2, c1, c2, dur)
	task.spawn(function()
		local root = new("Frame", { Size = U2(1, 1), BackgroundTransparency = 1, ZIndex = 37 }, UI.gui)
		local left = new("Frame", { Position = U2(-0.6, 0.38), Size = U2(0.55, 0.13), BackgroundColor3 = c1, BorderSizePixel = 0, ZIndex = 37, Rotation = -4 }, root)
		local right = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = U2(1.6, 0.52), Size = U2(0.55, 0.13), BackgroundColor3 = c2, BorderSizePixel = 0, ZIndex = 37, Rotation = -4 }, root)
		for _, f in ipairs({ left, right }) do
			new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 0.6) }) }, f)
		end
		local t1 = new("TextLabel", { Size = U2(0.9, 0.8), Position = U2(0.08, 0.1), BackgroundTransparency = 1, Font = Enum.Font.LuckiestGuy, TextScaled = true, Text = n1, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 38 }, left)
		stroke(t1, 3)
		local t2 = new("TextLabel", { Size = U2(0.9, 0.8), Position = U2(0.02, 0.1), BackgroundTransparency = 1, Font = Enum.Font.LuckiestGuy, TextScaled = true, Text = n2, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 38 }, right)
		stroke(t2, 3)
		local vs = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = U2(0.5, 0.5), Size = U2(0.22, 0.2), BackgroundTransparency = 1, Font = Enum.Font.LuckiestGuy, TextScaled = true, Text = "VS", TextColor3 = Color3.fromRGB(255, 70, 60), ZIndex = 39 }, root)
		stroke(vs, 5)
		local sc = new("UIScale", { Scale = 0 }, vs)
		Util.tween(left, { Position = U2(0.02, 0.38) }, 0.45, Enum.EasingStyle.Back, nil, true)
		Util.tween(right, { Position = U2(0.98, 0.52) }, 0.45, Enum.EasingStyle.Back, nil, true)
		task.wait(0.35)
		Util.tween(sc, { Scale = 1 }, 0.35, Enum.EasingStyle.Back, nil, true)
		UI.flash(Color3.new(1, 1, 1), 0.4, 0.3)
		task.wait(dur or 2.2)
		Util.tween(left, { Position = U2(-0.6, 0.38) }, 0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.In, true)
		Util.tween(right, { Position = U2(1.6, 0.52) }, 0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.In, true)
		Util.tween(sc, { Scale = 0 }, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In, true)
		task.wait(0.5)
		root:Destroy()
	end)
end

-- حوار مع تأثير الكتابة (يدعم العربي عبر MaxVisibleGraphemes)
function UI.say(name, text, color, hold)
	UI.subName.Text = name
	UI.subName.TextColor3 = color or Color3.new(1, 1, 1)
	UI.subText.Text = text
	UI.subText.MaxVisibleGraphemes = 0
	for _, o in ipairs({ UI.subName, UI.subText }) do
		Util.tween(o, { TextTransparency = 0 }, 0.2, nil, nil, true)
	end
	Util.tween(UI.subStroke, { Transparency = 0 }, 0.2, nil, nil, true)
	Util.tween(UI.subNameStroke, { Transparency = 0 }, 0.2, nil, nil, true)
	local n = utf8.len(text) or #text
	for i = 1, n do
		UI.subText.MaxVisibleGraphemes = i
		task.wait(0.035)
	end
	UI.subText.MaxVisibleGraphemes = -1
	task.wait(hold or 1.4)
end

function UI.clearSay()
	for _, o in ipairs({ UI.subName, UI.subText }) do
		Util.tween(o, { TextTransparency = 1 }, 0.25, nil, nil, true)
	end
	Util.tween(UI.subStroke, { Transparency = 1 }, 0.25, nil, nil, true)
	Util.tween(UI.subNameStroke, { Transparency = 1 }, 0.25, nil, nil, true)
end

function UI.finalText()
	UI.final.Visible = true
	UI.finalScale.Scale = 0
	UI.final.Rotation = -8
	Util.tween(UI.finalScale, { Scale = 1 }, 0.6, Enum.EasingStyle.Back, nil, true)
	Util.tween(UI.final, { Rotation = 0 }, 0.6, Enum.EasingStyle.Back, nil, true)
	UI.flash(Color3.fromRGB(255, 230, 140), 0.7, 0.8)
	task.spawn(function()
		task.wait(0.7)
		for _ = 1, 3 do
			UI.finalShine.Position = U2(-0.2, -0.2)
			Util.tween(UI.finalShine, { Position = U2(1.1, -0.2) }, 0.7, Enum.EasingStyle.Sine, nil, true)
			task.wait(1.4)
		end
	end)
	-- نبض خفيف مستمر
	task.spawn(function()
		while UI.gui and UI.final and UI.final.Visible do
			Util.tween(UI.finalScale, { Scale = 1.05 }, 0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, true)
			task.wait(0.6)
			Util.tween(UI.finalScale, { Scale = 1 }, 0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, true)
			task.wait(0.6)
		end
	end)
end

function UI.showReplay(on)
	Util.tween(UI.replayHint, { TextTransparency = on and 0.15 or 1 }, 0.5, nil, nil, true)
end

function UI.destroy()
	if UI.gui then
		UI.gui:Destroy()
		UI.gui = nil
	end
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true)
	end)
end

return UI

--[[
	SpeechBubble  (ModuleScript)  ← جديد (التحديث الثامن)
	المكان: ReplicatedStorage > SharedModules > SpeechBubble

	فقاعة كلام بشكل فقاعات Roblox فوق رأس أي شخصية (للعميل فقط):
		• BillboardGui داخل PlayerGui (Adornee = الرأس)، فلا تُضاف أي عناصر داخل موديل الشخصية.
		• تظهر بنعومة، النص يُكتب حرفاً حرفاً، تبقى قليلاً ثم تختفي تدريجياً وتُحذف.
		• say() تنتظر حتى تنتهي الفقاعة (تُستدعى من خيط منفصل).
		• isCurrent() تُلغي الفقاعة فوراً (اختفاء سريع) عند انتهاء المهمة أو الابتعاد.
		• clearAll() يحذف كل الفقاعات (تنظيف شامل).
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local FanSceneData = require(script.Parent:WaitForChild("FanSceneData"))
local UiAnim = require(script.Parent:WaitForChild("UiAnim"))

local Style = FanSceneData.Bubble
local Dialogue = FanSceneData.Dialogue

local SpeechBubble = {}

local GUI_NAME = "PF_SpeechBubble"
local active = {} -- [BillboardGui] = true

local function getContainer()
	local player = Players.LocalPlayer
	return player and player:FindFirstChildOfClass("PlayerGui")
end

local function build(adornee, text)
	local gui = Instance.new("BillboardGui")
	gui.Name = GUI_NAME
	gui.Adornee = adornee
	gui.Size = UDim2.fromOffset(Style.MaxWidth + 24, 110)
	gui.StudsOffsetWorldSpace = Vector3.new(0, Style.HeadOffset, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = Style.MaxDistance
	gui.ResetOnSpawn = false
	gui.ClipsDescendants = false

	local bubble = Instance.new("Frame")
	bubble.Name = "Bubble"
	bubble.AnchorPoint = Vector2.new(0.5, 1)
	bubble.Position = UDim2.new(0.5, 0, 1, -8)
	bubble.Size = UDim2.fromOffset(0, 0)
	bubble.AutomaticSize = Enum.AutomaticSize.XY
	bubble.BackgroundColor3 = Style.Background
	bubble.BorderSizePixel = 0
	bubble.ZIndex = 2
	bubble.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = bubble

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 7)
	padding.PaddingBottom = UDim.new(0, 7)
	padding.PaddingLeft = UDim.new(0, 12)
	padding.PaddingRight = UDim.new(0, 12)
	padding.Parent = bubble

	local stroke = Instance.new("UIStroke")
	stroke.Color = Style.Stroke
	stroke.Thickness = 1.5
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = bubble

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Size = UDim2.fromOffset(0, 0)
	label.Font = Style.Font
	label.TextSize = Style.TextSize
	label.TextColor3 = Style.TextColor
	label.TextWrapped = true
	label.Text = text
	label.MaxVisibleGraphemes = 0
	label.ZIndex = 3
	label.Parent = bubble

	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(Style.MaxWidth - 24, 200)
	limit.Parent = label

	-- ذيل الفقاعة (مربع مائل نصفه ظاهر تحت الفقاعة)
	local tail = Instance.new("Frame")
	tail.Name = "Tail"
	tail.AnchorPoint = Vector2.new(0.5, 0.5)
	tail.Position = UDim2.new(0.5, 0, 1, -8)
	tail.Size = UDim2.fromOffset(12, 12)
	tail.Rotation = 45
	tail.BackgroundColor3 = Style.Background
	tail.BorderSizePixel = 0
	tail.ZIndex = 1
	tail.Parent = gui

	return gui, bubble, label, stroke, tail
end

local function setVisibility(parts, alpha, duration)
	local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(parts.bubble, info, { BackgroundTransparency = alpha }):Play()
	TweenService:Create(parts.tail, info, { BackgroundTransparency = alpha }):Play()
	TweenService:Create(parts.label, info, { TextTransparency = alpha }):Play()
	TweenService:Create(parts.stroke, info, { Transparency = alpha }):Play()
end

-- يعيد true إذا اكتملت الفقاعة، false إذا أُلغيت
function SpeechBubble.say(adornee, text, opts)
	opts = opts or {}
	local isCurrent = opts.isCurrent or function() return true end
	local container = getContainer()
	if not adornee or not adornee.Parent or not container or type(text) ~= "string" or text == "" then
		return false
	end

	local gui, bubble, label, stroke, tail = build(adornee, text)
	local parts = { bubble = bubble, label = label, stroke = stroke, tail = tail }
	bubble.BackgroundTransparency = 1
	tail.BackgroundTransparency = 1
	label.TextTransparency = 1
	stroke.Transparency = 1
	gui.Parent = container
	active[gui] = true
	setVisibility(parts, 0, 0.18)

	local function alive()
		return gui.Parent ~= nil and adornee.Parent ~= nil and isCurrent()
	end

	local total = UiAnim.countGraphemes(text)
	local charDelay = opts.charDelay or Dialogue.CharDelay
	local completed = true
	local started = os.clock()
	local shown = 0
	while shown < total do
		task.wait(charDelay)
		if not alive() then
			completed = false
			break
		end
		shown = math.min(total, math.floor((os.clock() - started) / charDelay) + 1)
		label.MaxVisibleGraphemes = shown
	end

	if completed then
		label.MaxVisibleGraphemes = -1
		local holdUntil = os.clock() + (opts.hold or Dialogue.HoldTime)
		while os.clock() < holdUntil do
			task.wait(0.1)
			if not alive() then
				completed = false
				break
			end
		end
	end

	local fade = completed and (opts.fade or Dialogue.FadeTime) or 0.2
	if gui.Parent then
		setVisibility(parts, 1, fade)
		task.wait(fade)
	end
	active[gui] = nil
	gui:Destroy()
	return completed
end

-- حذف كل الفقاعات فوراً
function SpeechBubble.clearAll()
	for gui in pairs(active) do
		active[gui] = nil
		gui:Destroy()
	end
end

return SpeechBubble

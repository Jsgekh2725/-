--[[
	SellClient  (LocalScript)  ← جديد
	المكان: StarterGui > SellItemTm > SellClient

	واجهة بيع التمر (عرض فقط، البيع والأسعار في السيرفر):
		• تُفتح عندما يطلب السيرفر ذلك بعد ضغط ProximityPrompt "SellGui2"
		  (RemoteEvent: OpenGui) → SellFrame.Visible = true.
		• SellZr1 → بيع كل التمور    (يرسل "all" فقط)
		• SellZr2 → بيع التمر الممسوك (يرسل "held" فقط)
		• SellZr3 → إغلاق SellFrame
		• نتيجة البيع (العدد والمبلغ) تصل كرسالة من السيرفر.

	أنميشن الفتح (بسيط وناعم):
		1) يظهر النص SellNs أولاً كلمة بكلمة.
		2) بعد انتهاء النص تظهر الأزرار الثلاثة واحداً تلو الآخر بصعود وظهور تدريجي.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))

local remotesFolder = ReplicatedStorage:WaitForChild(RemoteNames.Folder)
local openGuiRemote = remotesFolder:WaitForChild(RemoteNames.OpenGui)
local sellRemote = remotesFolder:WaitForChild(RemoteNames.SellDates)

local GuiNames = SharedConfig.SellGui
local Anim = SharedConfig.SellAnimation

local player = Players.LocalPlayer
local gui = script.Parent

local frame = gui:WaitForChild(GuiNames.Frame)
local textLabel = frame:FindFirstChild(GuiNames.Text, true) or frame:WaitForChild(GuiNames.Text, 10)

local buttons = {}
for _, name in ipairs({ GuiNames.SellAll, GuiNames.SellHeld, GuiNames.Close }) do
	local button = frame:FindFirstChild(name, true) or frame:WaitForChild(name, 10)
	if button and button:IsA("GuiButton") then
		table.insert(buttons, button)
	else
		warn(("[SellClient] الزر %s غير موجود داخل %s"):format(name, GuiNames.Frame))
	end
end

local animToken = 0
local lastSell = 0

------------------------------------------------------------------
-- حفظ القيم الأصلية للعناصر (حتى يعود الأنميشن لنفس التصميم دائماً)
------------------------------------------------------------------
local originals = {}

local function remember(instance)
	local data = { position = nil, props = {}, strokes = {} }
	if instance:IsA("GuiObject") then
		data.position = instance.Position
		data.props.BackgroundTransparency = instance.BackgroundTransparency
	end
	if instance:IsA("TextLabel") or instance:IsA("TextButton") then
		data.props.TextTransparency = instance.TextTransparency
		data.props.TextStrokeTransparency = instance.TextStrokeTransparency
	end
	if instance:IsA("ImageButton") or instance:IsA("ImageLabel") then
		data.props.ImageTransparency = instance.ImageTransparency
	end
	for _, child in ipairs(instance:GetChildren()) do
		if child:IsA("UIStroke") then
			data.strokes[child] = child.Transparency
		end
	end
	originals[instance] = data
end

if textLabel then
	remember(textLabel)
end
for _, button in ipairs(buttons) do
	remember(button)
end

local fullText = textLabel and textLabel.Text or ""

local function setHidden(instance)
	local data = originals[instance]
	if not data then return end
	for prop in pairs(data.props) do
		instance[prop] = 1
	end
	for stroke in pairs(data.strokes) do
		if stroke.Parent then stroke.Transparency = 1 end
	end
end

local function restore(instance)
	local data = originals[instance]
	if not data then return end
	for prop, value in pairs(data.props) do
		instance[prop] = value
	end
	for stroke, value in pairs(data.strokes) do
		if stroke.Parent then stroke.Transparency = value end
	end
	if data.position then
		instance.Position = data.position
	end
end

local function tweenIn(instance, duration)
	local data = originals[instance]
	if not data then return end
	local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local goal = {}
	for prop, value in pairs(data.props) do
		goal[prop] = value
	end
	if data.position then
		goal.Position = data.position
	end
	TweenService:Create(instance, info, goal):Play()
	for stroke, value in pairs(data.strokes) do
		if stroke.Parent then
			TweenService:Create(stroke, info, { Transparency = value }):Play()
		end
	end
end

------------------------------------------------------------------
-- حدود الكلمات للنص (عدد الحروف المرئية بعد كل كلمة)
------------------------------------------------------------------
local function computeWordStops(text)
	local stops = {}
	local ok = pcall(function()
		local count = 0
		local previousSpace = true
		for first, last in utf8.graphemes(text) do
			local grapheme = string.sub(text, first, last)
			local isSpace = string.match(grapheme, "^%s+$") ~= nil
			if isSpace and not previousSpace then
				table.insert(stops, count)
			end
			count += 1
			previousSpace = isSpace
		end
		table.insert(stops, count)
	end)
	if not ok then
		return nil
	end
	return stops
end

------------------------------------------------------------------
-- الأنميشن
------------------------------------------------------------------
local function resetVisuals()
	if textLabel then
		textLabel.MaxVisibleGraphemes = -1
		textLabel.Text = fullText
		restore(textLabel)
	end
	for _, button in ipairs(buttons) do
		restore(button)
		button.Visible = true
	end
end

local function playOpenAnimation()
	animToken += 1
	local token = animToken

	-- الأزرار مخفية حتى ينتهي النص
	for _, button in ipairs(buttons) do
		restore(button)
		setHidden(button)
		local data = originals[button]
		if data and data.position then
			button.Position = data.position + UDim2.fromOffset(0, Anim.ButtonOffsetY)
		end
		button.Visible = false
	end

	-- 1) النص كلمة بكلمة
	if textLabel then
		restore(textLabel)
		textLabel.Text = fullText
		local stops = (not textLabel.RichText) and computeWordStops(fullText) or nil

		setHidden(textLabel)
		tweenIn(textLabel, Anim.TextFadeTime)

		if stops and #stops > 0 then
			textLabel.MaxVisibleGraphemes = 0
			for _, stop in ipairs(stops) do
				task.wait(Anim.WordDelay)
				if token ~= animToken then return end
				textLabel.MaxVisibleGraphemes = stop
			end
			textLabel.MaxVisibleGraphemes = -1
		else
			task.wait(Anim.TextFadeTime)
			if token ~= animToken then return end
		end
	end

	-- 2) الأزرار واحداً تلو الآخر
	for _, button in ipairs(buttons) do
		task.wait(Anim.ButtonDelay)
		if token ~= animToken then return end
		button.Visible = true
		tweenIn(button, Anim.ButtonTime)
	end
end

local function open()
	frame.Visible = true
	task.spawn(playOpenAnimation)
end

local function close()
	-- إيقاف أي أنميشن جارٍ
	animToken += 1
	frame.Visible = false
	resetVisuals()
end

openGuiRemote.OnClientEvent:Connect(function(kind)
	if kind == RemoteNames.GuiKinds.Sell then
		open()
	end
end)

------------------------------------------------------------------
-- الأزرار
------------------------------------------------------------------
local function requestSell(mode)
	if not frame.Visible then return end
	local now = os.clock()
	if now - lastSell < SharedConfig.ClientSellCooldown then
		return
	end
	lastSell = now
	sellRemote:FireServer(mode)
end

for _, button in ipairs(buttons) do
	button.Activated:Connect(function()
		if button.Name == GuiNames.SellAll then
			requestSell(RemoteNames.SellModes.All)
		elseif button.Name == GuiNames.SellHeld then
			requestSell(RemoteNames.SellModes.Held)
		elseif button.Name == GuiNames.Close then
			close()
		end
	end)
end

------------------------------------------------------------------
-- الإغلاق التلقائي عند الابتعاد عن مكان البيع
------------------------------------------------------------------
local sellPrompts = {} -- [prompt] = true

local function trackPrompt(descendant)
	if descendant:IsA("ProximityPrompt") and descendant.Name == GuiNames.PromptName then
		sellPrompts[descendant] = true
		descendant.Destroying:Connect(function()
			sellPrompts[descendant] = nil
		end)
	end
end

for _, descendant in ipairs(Workspace:GetDescendants()) do
	trackPrompt(descendant)
end
Workspace.DescendantAdded:Connect(trackPrompt)

local function isNearSellPoint(root)
	local found = false
	for prompt in pairs(sellPrompts) do
		if prompt.Parent then
			found = true
			local parent = prompt.Parent
			local position = (parent:IsA("BasePart") and parent.Position)
				or (parent:IsA("Attachment") and parent.WorldPosition)
				or nil
			if not position or (position - root.Position).Magnitude <= SharedConfig.AutoCloseDistance then
				return true
			end
		end
	end
	-- إذا لم يكن مكان البيع محمّلاً عند العميل لا نغلق الواجهة
	return not found
end

task.spawn(function()
	while gui.Parent do
		task.wait(1)
		local limit = SharedConfig.AutoCloseDistance
		if frame.Visible and limit and limit > 0 then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and not isNearSellPoint(root) then
				close()
			end
		end
	end
end)

--[[
	SecretMissionClient  (LocalScript)  ← جديد
	المكان: StarterGui > SecrQw > SecretMissionClient

	واجهة المهمة السرية (عرض فقط، كل القرارات في السيرفر):
		• تُفتح SecrFrame عندما يطلب السيرفر ذلك بعد ضغط ProximityPrompt "MhmtZr11"
		  (RemoteEvent: OpenGui، النوع "Mission").
		• النص SecrNs يُكتب حرفاً حرفاً، وبعد اكتماله يظهر SecrZr1 و SecrZr2 تدريجياً.
		• SecrZr2 → إغلاق فقط.
		• SecrZr1 → يرسل طلب "StartMission" بدون أي بيانات؛ السيرفر يتحقق من الفلوس
		  (150,000) ويخصمها ويبدأ المهمة. إذا لم تكفِ الفلوس تصل رسالة واضحة ولا تبدأ المهمة.
		• عند نجاح البدء فقط (OpenGui: "MissionStarted"):
			تُغلق SecrFrame ويظهر SecrNsQw حرفاً حرفاً، يبقى 7 ثوانٍ ثم يختفي تدريجياً.
		• عوود اللاعبين الآخرين في Workspace تُخفى محلياً (كل لاعب يرى عوده فقط).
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
local startMissionRemote = remotesFolder:WaitForChild(RemoteNames.StartMission)

local GuiNames = SharedConfig.MissionGui
local Anim = SharedConfig.MissionAnimation

local player = Players.LocalPlayer
local gui = script.Parent

local frame = gui:WaitForChild(GuiNames.Frame)
local textLabel = frame:FindFirstChild(GuiNames.Text, true) or frame:WaitForChild(GuiNames.Text, 10)
local notifyLabel = gui:FindFirstChild(GuiNames.StartedLabel, true) or gui:WaitForChild(GuiNames.StartedLabel, 10)

local startButton = frame:FindFirstChild(GuiNames.StartButton, true) or frame:WaitForChild(GuiNames.StartButton, 10)
local closeButton = frame:FindFirstChild(GuiNames.CloseButton, true) or frame:WaitForChild(GuiNames.CloseButton, 10)

local buttons = {}
for _, button in ipairs({ startButton, closeButton }) do
	if button and button:IsA("GuiButton") then
		table.insert(buttons, button)
	end
end
if not (startButton and startButton:IsA("GuiButton")) or not (closeButton and closeButton:IsA("GuiButton")) then
	warn("[SecretMissionClient] لم يتم العثور على SecrZr1 أو SecrZr2 داخل SecrFrame")
end
if not textLabel then
	warn("[SecretMissionClient] لم يتم العثور على SecrNs داخل SecrFrame")
end
if not notifyLabel then
	warn("[SecretMissionClient] لم يتم العثور على SecrNsQw داخل SecrQw")
end

local animToken = 0
local notifyToken = 0
local lastStart = 0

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

for _, instance in ipairs({ textLabel, notifyLabel }) do
	if instance then remember(instance) end
end
for _, button in ipairs(buttons) do
	remember(button)
end

local fullText = textLabel and textLabel.Text or ""
local notifyText = notifyLabel and notifyLabel.Text or ""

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

-- toHidden = true: اختفاء تدريجي، وإلا ظهور تدريجي للقيم الأصلية
local function tween(instance, duration, toHidden)
	local data = originals[instance]
	if not data then return end
	local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local goal = {}
	for prop, value in pairs(data.props) do
		goal[prop] = toHidden and 1 or value
	end
	if data.position and not toHidden then
		goal.Position = data.position
	end
	TweenService:Create(instance, info, goal):Play()
	for stroke, value in pairs(data.strokes) do
		if stroke.Parent then
			TweenService:Create(stroke, info, { Transparency = toHidden and 1 or value }):Play()
		end
	end
end

------------------------------------------------------------------
-- كتابة النص حرفاً حرفاً (يدعم العربية: utf8.graphemes)
-- يعيد false إذا أُلغي الأنميشن قبل اكتماله
------------------------------------------------------------------
local function countGraphemes(text)
	local count = 0
	local ok = pcall(function()
		for _ in utf8.graphemes(text) do
			count += 1
		end
	end)
	if not ok then
		return utf8.len(text) or #text
	end
	return count
end

local function typeText(label, text, charDelay, isCurrent)
	label.Text = text
	label.MaxVisibleGraphemes = 0
	local total = countGraphemes(text)
	-- حد أعلى لمدة الكتابة حتى لا يطول النص الطويل جداً (أقصى 6 ثوانٍ)
	local step = 1
	if total * charDelay > 6 then
		step = math.ceil(total * charDelay / 6)
	end
	local shown = 0
	while shown < total do
		task.wait(charDelay)
		if not isCurrent() then
			return false
		end
		shown = math.min(total, shown + step)
		label.MaxVisibleGraphemes = shown
	end
	label.MaxVisibleGraphemes = -1
	return true
end

------------------------------------------------------------------
-- واجهة المهمة (SecrFrame)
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
		button.Active = true
	end
end

local function playOpenAnimation()
	animToken += 1
	local token = animToken
	local function isCurrent()
		return token == animToken and frame.Visible
	end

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

	-- 1) النص حرفاً حرفاً
	if textLabel then
		restore(textLabel)
		if not typeText(textLabel, fullText, Anim.CharDelay, isCurrent) then
			return
		end
	end

	-- 2) الأزرار تظهر تدريجياً واحداً تلو الآخر
	for _, button in ipairs(buttons) do
		task.wait(Anim.ButtonDelay)
		if not isCurrent() then return end
		button.Visible = true
		button.Active = true
		tween(button, Anim.ButtonTime, false)
	end
end

local function open()
	-- نافذة واحدة: إذا كانت مفتوحة لا نعيد تشغيل الأنميشن
	if frame.Visible then
		return
	end
	gui.Enabled = true
	frame.Visible = true
	task.spawn(playOpenAnimation)
end

local function close()
	animToken += 1
	frame.Visible = false
	resetVisuals()
end

------------------------------------------------------------------
-- إشعار بدء المهمة (SecrNsQw)
------------------------------------------------------------------
local function hideNotify()
	if notifyLabel then
		notifyLabel.Visible = false
		notifyLabel.MaxVisibleGraphemes = -1
		notifyLabel.Text = notifyText
		restore(notifyLabel)
	end
end

local function showStartedNotify()
	if not notifyLabel then return end
	notifyToken += 1
	local token = notifyToken
	local function isCurrent()
		return token == notifyToken and notifyLabel.Parent ~= nil
	end

	restore(notifyLabel)
	gui.Enabled = true
	notifyLabel.Visible = true
	if not typeText(notifyLabel, notifyText, Anim.NotifyCharDelay, isCurrent) then
		return
	end

	task.wait(Anim.NotifyHold)
	if not isCurrent() then return end

	tween(notifyLabel, Anim.NotifyFadeTime, true)
	task.wait(Anim.NotifyFadeTime)
	if not isCurrent() then return end
	hideNotify()
end

------------------------------------------------------------------
-- أوامر السيرفر
------------------------------------------------------------------
openGuiRemote.OnClientEvent:Connect(function(kind)
	if kind == RemoteNames.GuiKinds.Mission then
		open()
	elseif kind == RemoteNames.GuiKinds.MissionStarted then
		-- يُرسل فقط بعد خصم الفلوس وبدء المهمة فعلياً في السيرفر
		close()
		task.spawn(showStartedNotify)
	end
end)

------------------------------------------------------------------
-- الأزرار
------------------------------------------------------------------
if startButton and startButton:IsA("GuiButton") then
	startButton.Activated:Connect(function()
		if not frame.Visible or not startButton.Visible then return end
		local now = os.clock()
		if now - lastStart < SharedConfig.ClientMissionCooldown then
			return
		end
		lastStart = now
		-- بدون أي بيانات: السعر والتحقق في السيرفر
		startMissionRemote:FireServer()
	end)
end

if closeButton and closeButton:IsA("GuiButton") then
	closeButton.Activated:Connect(close)
end

------------------------------------------------------------------
-- إخفاء عوود اللاعبين الآخرين محلياً (كل لاعب يرى عوده فقط)
------------------------------------------------------------------
local function applyOudVisibility(model)
	if not model:IsA("Model") then return end
	local owner = model:GetAttribute("OwnerUserId")
	if owner == nil then return end
	local hide = owner ~= player.UserId
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") or descendant:IsA("Decal") then
			descendant.LocalTransparencyModifier = hide and 1 or 0
		elseif hide and (descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") or descendant:IsA("Trail")
			or descendant:IsA("PointLight") or descendant:IsA("SpotLight") or descendant:IsA("SurfaceLight")) then
			descendant.Enabled = false
		end
	end
end

local function watchMissionFolder(folder)
	for _, child in ipairs(folder:GetChildren()) do
		applyOudVisibility(child)
	end
	folder.ChildAdded:Connect(function(child)
		-- ننتظر وصول بقية أجزاء الموديل
		task.wait()
		applyOudVisibility(child)
		if child:IsA("Model") then
			child.DescendantAdded:Connect(function()
				applyOudVisibility(child)
			end)
		end
	end)
	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("Model") then
			child.DescendantAdded:Connect(function()
				applyOudVisibility(child)
			end)
		end
	end
end

task.spawn(function()
	local folder = Workspace:FindFirstChild(SharedConfig.MissionRuntimeFolderName)
		or Workspace:WaitForChild(SharedConfig.MissionRuntimeFolderName, math.huge)
	if folder then
		watchMissionFolder(folder)
	end
end)

------------------------------------------------------------------
-- الحالة الابتدائية + الإغلاق التلقائي عند الابتعاد
------------------------------------------------------------------
frame.Visible = false
resetVisuals()
hideNotify()

local missionPart
local function getMissionPosition()
	if not missionPart or not missionPart.Parent then
		missionPart = Workspace:FindFirstChild(GuiNames.PromptPart, true)
	end
	if missionPart and missionPart:IsA("BasePart") then
		return missionPart.Position
	elseif missionPart and missionPart:IsA("Model") then
		return missionPart:GetPivot().Position
	end
	return nil
end

task.spawn(function()
	while gui.Parent do
		task.wait(1)
		local limit = SharedConfig.AutoCloseDistance
		if frame.Visible and limit and limit > 0 then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local position = getMissionPosition()
			if root and position and (position - root.Position).Magnitude > limit then
				close()
			end
		end
	end
end)

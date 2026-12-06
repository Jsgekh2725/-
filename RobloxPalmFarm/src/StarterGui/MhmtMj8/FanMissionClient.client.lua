--[[
	FanMissionClient  (LocalScript)  ← جديد
	المكان: StarterGui > MhmtMj8 > FanMissionClient

	واجهة مهمة MhmtMj8 (عرض فقط؛ كل القرارات والمكافأة في السيرفر):
		• OpenGui "FanOffer"  → تظهر MhmtMjFrame، يُكتب MhmtMjNs1 حرفاً حرفاً،
		  وبعد اكتمال النص فقط يظهر MhmtMjZr1 و MhmtMjZr2 تدريجياً.
		• MhmtMjZr2 → إغلاق تدريجي + إبلاغ السيرفر بالرفض (لا بدء ولا مكافأة).
		• MhmtMjZr1 → إغلاق تدريجي + إبلاغ السيرفر بالقبول (السيرفر يتحقق ويبدأ الملاحقة).
		• OpenGui "FanClose"  → إغلاق تدريجي.
		• OpenGui "FanReward" → MhmtMjNs2 يُكتب حرفاً حرفاً، يبقى 7 ثوانٍ، ثم يختفي تدريجياً
		  (البذرة يعطيها السيرفر بعد انتهاء هذا الوقت، وليس هذا السكربت).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))
local UiAnim = require(SharedModules:WaitForChild("UiAnim"))

local remotesFolder = ReplicatedStorage:WaitForChild(RemoteNames.Folder)
local openGuiRemote = remotesFolder:WaitForChild(RemoteNames.OpenGui)
local respondRemote = remotesFolder:WaitForChild(RemoteNames.FanMissionRespond)

local Names = SharedConfig.FanMissionGui
local player = Players.LocalPlayer
local gui = script.Parent

local frame = gui:WaitForChild(Names.Frame)
local textLabel = frame:FindFirstChild(Names.Text, true) or frame:WaitForChild(Names.Text, 10)
local acceptButton = frame:FindFirstChild(Names.Accept, true) or frame:WaitForChild(Names.Accept, 10)
local declineButton = frame:FindFirstChild(Names.Decline, true) or frame:WaitForChild(Names.Decline, 10)
local rewardLabel = gui:FindFirstChild(Names.RewardText) or gui:WaitForChild(Names.RewardText, 10)

local buttons = {}
for _, b in ipairs({ acceptButton, declineButton }) do
	if b and b:IsA("GuiButton") then
		table.insert(buttons, b)
		UiAnim.remember(b)
	end
end
if #buttons < 2 then
	warn("[FanMissionClient] لم يتم العثور على MhmtMjZr1 أو MhmtMjZr2 داخل MhmtMjFrame")
end
if textLabel then
	UiAnim.remember(textLabel)
else
	warn("[FanMissionClient] لم يتم العثور على MhmtMjNs1 داخل MhmtMjFrame")
end
if rewardLabel then
	UiAnim.remember(rewardLabel)
else
	warn("[FanMissionClient] لم يتم العثور على MhmtMjNs2 داخل MhmtMj8")
end

local fullText = textLabel and textLabel.Text or ""
local rewardText = rewardLabel and rewardLabel.Text or ""
local animToken = 0
local rewardToken = 0
local closing = false
local lastSend = 0

------------------------------------------------------------------
-- واجهة العرض
------------------------------------------------------------------
local function resetVisuals()
	if textLabel then
		textLabel.MaxVisibleGraphemes = -1
		textLabel.Text = fullText
		UiAnim.restore(textLabel)
	end
	for _, b in ipairs(buttons) do
		UiAnim.restore(b)
		b.Visible = true
	end
end

local function playOpenAnimation()
	animToken += 1
	local token = animToken
	local function isCurrent()
		return token == animToken and frame.Visible and not closing
	end

	-- الأزرار مخفية تماماً حتى تكتمل كتابة النص
	for _, b in ipairs(buttons) do
		UiAnim.restore(b)
		UiAnim.setHidden(b)
		local position = UiAnim.getOriginalPosition(b)
		if position then
			b.Position = position + UDim2.fromOffset(0, Names.ButtonOffsetY)
		end
		b.Visible = false
	end

	if textLabel then
		UiAnim.restore(textLabel)
		if not UiAnim.typewrite(textLabel, fullText, { charDelay = Names.CharDelay, isCurrent = isCurrent }) then
			return
		end
	end

	for _, b in ipairs(buttons) do
		task.wait(Names.ButtonDelay)
		if not isCurrent() then return end
		b.Visible = true
		UiAnim.tween(b, Names.ButtonTime, false)
	end
end

local function open()
	if frame.Visible and not closing then
		return -- نافذة واحدة فقط
	end
	closing = false
	gui.Enabled = true
	frame.Visible = true
	task.spawn(playOpenAnimation)
end

local function close()
	if not frame.Visible or closing then return end
	closing = true
	animToken += 1
	UiAnim.fadeOutTree(frame, Names.CloseTime, function()
		closing = false
		resetVisuals()
	end)
end

-- الأزرار تعمل فقط بعد ظهورها (بعد اكتمال النص)
local function canPress(button)
	if not frame.Visible or closing or not button.Visible then return false end
	local now = os.clock()
	if now - lastSend < Names.ClientCooldown then return false end
	lastSend = now
	return true
end

if acceptButton and acceptButton:IsA("GuiButton") then
	acceptButton.Activated:Connect(function()
		if not canPress(acceptButton) then return end
		respondRemote:FireServer(RemoteNames.FanResponses.Accept)
		close()
	end)
end

if declineButton and declineButton:IsA("GuiButton") then
	declineButton.Activated:Connect(function()
		if not canPress(declineButton) then return end
		respondRemote:FireServer(RemoteNames.FanResponses.Decline)
		close()
	end)
end

------------------------------------------------------------------
-- نص المكافأة MhmtMjNs2
------------------------------------------------------------------
local function showReward()
	if not rewardLabel then return end
	rewardToken += 1
	local token = rewardToken
	local function isCurrent()
		return token == rewardToken and rewardLabel.Parent ~= nil
	end
	close()
	gui.Enabled = true
	UiAnim.restore(rewardLabel)
	rewardLabel.Visible = true
	if not UiAnim.typewrite(rewardLabel, rewardText, {
		totalTime = Names.RewardTypeTime, maxTime = Names.RewardTypeTime, isCurrent = isCurrent,
	}) then
		return
	end
	task.wait(Names.RewardHold)
	if not isCurrent() then return end
	UiAnim.fadeOutTree(rewardLabel, Names.RewardFade, function()
		if token == rewardToken then
			rewardLabel.MaxVisibleGraphemes = -1
			rewardLabel.Text = rewardText
			rewardLabel.Visible = false
		end
	end)
end

openGuiRemote.OnClientEvent:Connect(function(kind)
	if kind == RemoteNames.GuiKinds.FanOffer then
		open()
	elseif kind == RemoteNames.GuiKinds.FanClose then
		close()
	elseif kind == RemoteNames.GuiKinds.FanReward then
		task.spawn(showReward)
	end
end)

frame.Visible = false
resetVisuals()
if rewardLabel then
	rewardLabel.Visible = false
end

-- إغلاق تلقائي إذا ابتعد اللاعب كثيراً عن Mj8Part
task.spawn(function()
	local part
	while gui.Parent do
		task.wait(1)
		if frame.Visible and not closing then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not part or not part.Parent then
				part = Workspace:FindFirstChild(Names.PromptPart, true)
			end
			if root and part and part:IsA("BasePart") and (part.Position - root.Position).Magnitude > SharedConfig.AutoCloseDistance then
				close()
			end
		end
	end
end)

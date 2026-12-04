--[[
	JzrClient  (LocalScript)  ← جديد
	المكان: StarterGui > JzrGui > JzrClient

	واجهة شراء ميزة الانتقال (عرض فقط، الدفع والتحقق في السيرفر):
		• تُفتح JzrFrame عندما يطلب السيرفر ذلك بعد ضغط TlePro1 واللاعب لم يشترِ الميزة
		  (RemoteEvent: OpenGui، النوع "TeleportBuy" + معرّف الانتقال).
		• JzrText يُكتب حرفاً حرفاً، وبعد اكتماله يظهر JzrButt1 و JzrButt2 تدريجياً.
		• JzrButt2 → إغلاق تدريجي فقط (بدون أي خصم).
		• JzrButt1 → يرسل "BuyTeleport" مع معرّف الانتقال فقط؛ السيرفر يتحقق من 15,000
		  ويخصمها مرة واحدة، ثم يرسل "TeleportBought" فتُغلق الواجهة تدريجياً.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))
local UiAnim = require(SharedModules:WaitForChild("UiAnim"))

local remotesFolder = ReplicatedStorage:WaitForChild(RemoteNames.Folder)
local openGuiRemote = remotesFolder:WaitForChild(RemoteNames.OpenGui)
local buyRemote = remotesFolder:WaitForChild(RemoteNames.BuyTeleport)

local Names = SharedConfig.TeleportGui
local player = Players.LocalPlayer
local gui = script.Parent

local frame = gui:WaitForChild(Names.Frame)
local textLabel = frame:FindFirstChild(Names.Text, true) or frame:WaitForChild(Names.Text, 10)
local buyButton = frame:FindFirstChild(Names.Buy, true) or frame:WaitForChild(Names.Buy, 10)
local closeButton = frame:FindFirstChild(Names.Close, true) or frame:WaitForChild(Names.Close, 10)

local buttons = {}
for _, b in ipairs({ buyButton, closeButton }) do
	if b and b:IsA("GuiButton") then
		table.insert(buttons, b)
		UiAnim.remember(b)
	end
end
if #buttons < 2 then
	warn("[JzrClient] لم يتم العثور على JzrButt1 أو JzrButt2 داخل JzrFrame")
end
if textLabel then
	UiAnim.remember(textLabel)
else
	warn("[JzrClient] لم يتم العثور على JzrText داخل JzrFrame")
end

local fullText = textLabel and textLabel.Text or ""
local animToken = 0
local closing = false
local currentId = nil
local lastBuy = 0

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

local function open(id)
	currentId = id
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

openGuiRemote.OnClientEvent:Connect(function(kind, id)
	if kind == RemoteNames.GuiKinds.TeleportBuy then
		if type(id) == "string" then
			open(id)
		end
	elseif kind == RemoteNames.GuiKinds.TeleportBought then
		close()
	end
end)

if buyButton and buyButton:IsA("GuiButton") then
	buyButton.Activated:Connect(function()
		if not frame.Visible or closing or not buyButton.Visible or not currentId then return end
		local now = os.clock()
		if now - lastBuy < Names.ClientCooldown then return end
		lastBuy = now
		-- المعرّف فقط: السعر والتحقق والخصم في السيرفر
		buyRemote:FireServer(currentId)
	end)
end

if closeButton and closeButton:IsA("GuiButton") then
	closeButton.Activated:Connect(close)
end

frame.Visible = false
resetVisuals()

-- إغلاق تلقائي إذا ابتعد اللاعب كثيراً عن الزر
task.spawn(function()
	while gui.Parent do
		task.wait(1)
		if frame.Visible and not closing then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local part = workspace:FindFirstChild(Names.PromptPart, true)
			if root and part and part:IsA("BasePart") and (part.Position - root.Position).Magnitude > SharedConfig.AutoCloseDistance then
				close()
			end
		end
	end
end)

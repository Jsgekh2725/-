--[[
	TleButtonsClient  (LocalScript)
	المكان: StarterGui > TleGui > TleFrame > TleButtonsClient

	يربط الأزرار الثلاثة الموجودة داخل TleFrame بطلب الانتقال في السيرفر:
		MzrTle  -> مزرعة اللاعب
		BayTle  -> ShopPart
		SellTle -> SellPart

	العميل لا ينقل اللاعب بنفسه، بل يرسل اسم الوجهة فقط، والسيرفر هو من
	يحدد البارت وينقل اللاعب بعد التحقق. التهدئة هنا لتحسين الإحساس فقط.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))

local remotesFolder = ReplicatedStorage:WaitForChild(RemoteNames.Folder)
local requestTeleport = remotesFolder:WaitForChild(RemoteNames.RequestTeleport)

local player = Players.LocalPlayer
local frame = script.Parent

local buttons = {
	[SharedConfig.Gui.FarmButton] = RemoteNames.TeleportTargets.Farm,
	[SharedConfig.Gui.ShopButton] = RemoteNames.TeleportTargets.Shop,
	[SharedConfig.Gui.SellButton] = RemoteNames.TeleportTargets.Sell,
}

local lastRequest = 0
local pending = false

local function request(target, button)
	if pending then
		return
	end
	local now = os.clock()
	if now - lastRequest < SharedConfig.ClientTeleportCooldown then
		return
	end
	lastRequest = now
	pending = true

	if button then
		button.Active = false
	end

	requestTeleport:FireServer(target)

	task.delay(SharedConfig.ClientTeleportCooldown, function()
		pending = false
		if button and button.Parent then
			button.Active = true
		end
	end)
end

for buttonName, target in pairs(buttons) do
	local button = frame:WaitForChild(buttonName, 10)
	if button and (button:IsA("ImageButton") or button:IsA("TextButton")) then
		button.MouseButton1Click:Connect(function()
			request(target, button)
		end)
	else
		warn(("[TleButtonsClient] الزر %s غير موجود داخل %s"):format(buttonName, frame.Name))
	end
end

-- إعادة تمكين الأزرار عند ظهور شخصية جديدة
player.CharacterAdded:Connect(function()
	pending = false
	for buttonName in pairs(buttons) do
		local button = frame:FindFirstChild(buttonName)
		if button then
			button.Active = true
		end
	end
end)

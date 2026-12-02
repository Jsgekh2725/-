--[[
	PalmInteractionClient  (LocalScript)
	المكان: StarterPlayer > StarterPlayerScripts > PalmInteractionClient

	يخفي أزرار التفاعل (ProximityPrompt) الخاصة بنخلات اللاعبين الآخرين،
	فلا يرى اللاعب إلا أزرار مزرعته هو.

	هذا للواجهة فقط؛ الحماية الحقيقية في HarvestService الذي يرفض أي جمع
	من غير صاحب المزرعة حتى لو تلاعب اللاعب بالعميل.
	كما يستقبل رسائل Notify القادمة من السيرفر ويعرضها للاعب.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local StarterGui = game:GetService("StarterGui")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))

local remotesFolder = ReplicatedStorage:WaitForChild(RemoteNames.Folder)
local notifyRemote = remotesFolder:WaitForChild(RemoteNames.Notify)

local player = Players.LocalPlayer

------------------------------------------------------------------
-- إخفاء أزرار الآخرين
------------------------------------------------------------------
local function applyOwnership(prompt)
	if not prompt:IsA("ProximityPrompt") then
		return
	end
	local ownerUserId = prompt:GetAttribute("OwnerUserId")
	if ownerUserId == nil then
		-- قد تُضبط الخاصية بعد لحظة من الإنشاء
		prompt:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
			applyOwnership(prompt)
		end)
		return
	end
	prompt.Enabled = (ownerUserId == player.UserId)
end

for _, descendant in ipairs(Workspace:GetDescendants()) do
	applyOwnership(descendant)
end

Workspace.DescendantAdded:Connect(function(descendant)
	if descendant:IsA("ProximityPrompt") then
		applyOwnership(descendant)
	end
end)

------------------------------------------------------------------
-- رسائل السيرفر
------------------------------------------------------------------
notifyRemote.OnClientEvent:Connect(function(message)
	if type(message) ~= "string" then
		return
	end
	local ok = pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title = "مزرعة النخيل",
			Text = message,
			Duration = 3,
		})
	end)
	if not ok then
		print("[PalmFarm] " .. message)
	end
end)

--[[
	MoneyClient  (LocalScript)  ← جديد
	المكان: StarterGui > MonyGui > MoneyClient

	يعرض رصيد "فلوس" في MonyGui > MonyFrame > MonyText ويتحدث تلقائياً
	عند أي تغيير (شراء، بيع، إضافة، خصم).

	الرصيد الحقيقي في السيرفر فقط (MoneyService). هذا السكربت يقرأ خاصية
	Money التي يضبطها السيرفر على اللاعب للعرض فقط.

	التنسيق: 500 / 1k / 28k / 1.5m / 37m (NumberFormat).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))
local NumberFormat = require(SharedModules:WaitForChild("NumberFormat"))

local GuiNames = SharedConfig.MoneyGui

local player = Players.LocalPlayer
local gui = script.Parent

local frame = gui:WaitForChild(GuiNames.Frame)
local moneyText = frame:FindFirstChild(GuiNames.Text, true) or frame:WaitForChild(GuiNames.Text)

local function refresh()
	local balance = tonumber(player:GetAttribute(SharedConfig.MoneyAttribute)) or 0
	moneyText.Text = NumberFormat.abbreviate(balance)
end

refresh()
player:GetAttributeChangedSignal(SharedConfig.MoneyAttribute):Connect(refresh)

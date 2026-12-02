--[[
	PlantingClient  (LocalScript)
	المكان: StarterPlayer > StarterPlayerScripts > PlantingClient

	مهمته الوحيدة: معرفة النقطة التي ضغط عليها اللاعب وهو يمسك أي بذرة نخلة
	(كل الأنواع)، وإرسالها للسيرفر.
	البذور تُعرف بخاصية PF_Kind = "Seed" التي يضعها السيرفر على الأداة.
	العميل لا يرسل نوع البذرة؛ السيرفر يعرفه من الأداة الممسوكة فعلياً.
	كل التحقق (الملكية، الحدود، المسافة، التهدئة) يتم في السيرفر.
	يدعم الكمبيوتر والجوال لأن Tool.Activated يعمل على جميع الأجهزة.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))

local remotesFolder = ReplicatedStorage:WaitForChild(RemoteNames.Folder)
local plantRemote = remotesFolder:WaitForChild(RemoteNames.PlantSapling)

local player = Players.LocalPlayer
local mouse = player:GetMouse()

local lastSend = 0
local connections = {}

local function sendPlantRequest()
	local now = os.clock()
	if now - lastSend < SharedConfig.ClientPlantCooldown then
		return
	end

	local target = mouse.Target
	local hitPosition = mouse.Hit and mouse.Hit.Position
	if not hitPosition then
		return
	end

	lastSend = now
	plantRemote:FireServer(target, hitPosition)
end

local function isSeedTool(tool)
	return tool:GetAttribute(SharedConfig.ToolKindAttribute) == "Seed"
		or tool.Name == SharedConfig.SaplingToolName
end

local function watchTool(tool)
	if not tool:IsA("Tool") or not isSeedTool(tool) then
		return
	end
	if connections[tool] then
		return
	end
	connections[tool] = tool.Activated:Connect(sendPlantRequest)
	tool.Destroying:Connect(function()
		if connections[tool] then
			connections[tool]:Disconnect()
			connections[tool] = nil
		end
	end)
end

local function watchContainer(container)
	if not container then return end
	for _, child in ipairs(container:GetChildren()) do
		watchTool(child)
	end
	container.ChildAdded:Connect(watchTool)
end

local function onCharacter(character)
	watchContainer(character)
	watchContainer(player:FindFirstChildOfClass("Backpack"))
end

player.ChildAdded:Connect(function(child)
	if child:IsA("Backpack") then
		watchContainer(child)
	end
end)

if player.Character then
	onCharacter(player.Character)
end
player.CharacterAdded:Connect(onCharacter)

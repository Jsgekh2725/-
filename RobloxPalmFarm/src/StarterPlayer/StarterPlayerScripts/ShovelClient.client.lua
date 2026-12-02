--[[
	ShovelClient  (LocalScript)  ← جديد
	المكان: StarterPlayer > StarterPlayerScripts > ShovelClient

	واجهة المجرفة من جهة العميل:
		• يعمل فقط أثناء إمساك أداة "المجرفة".
		• عند توجيه المؤشر نحو نخلة مزروعة يملكها اللاعب يظهر Hitbox أحمر
		  يغطي النخلة كاملة من الأعلى إلى الأسفل، ويتحرك مع النخلة المستهدفة.
		• إذا لم يكن المؤشر على نخلة يختفي الـ Hitbox.
		• الـ Hitbox محلي (داخل الكاميرا) ولا يتصادم ولا يؤثر على الحركة.
		• لا يظهر على الأشجار أو أي موديلات أخرى: البحث يتم فقط داخل مجلد
		  النخلات المزروعة PalmFarmRuntime.
		• عند الضغط يرسل رقم النخلة فقط للسيرفر، والسيرفر هو من يتحقق ويحذف.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))

local remotesFolder = ReplicatedStorage:WaitForChild(RemoteNames.Folder)
local removePalmRemote = remotesFolder:WaitForChild(RemoteNames.RemovePalm)

local player = Players.LocalPlayer
local mouse = player:GetMouse()

local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Include

local hitbox            -- الصندوق الأحمر
local selectionBox      -- إطار حول الصندوق لوضوح أكبر
local currentPlantId    -- النخلة المستهدفة حالياً
local currentModel
local renderConnection
local equippedCount = 0 -- عدد المجارف الممسوكة (عادة 0 أو 1)
local lastSend = 0
local toolConnections = {}
local boundsCache = setmetatable({}, { __mode = "k" }) -- [model] = { cframe, size }

------------------------------------------------------------------
-- الـ Hitbox الأحمر
------------------------------------------------------------------
local function ensureHitbox()
	if hitbox then return end

	hitbox = Instance.new("Part")
	hitbox.Name = "PalmShovelHitbox"
	hitbox.Anchored = true
	hitbox.CanCollide = false
	hitbox.CanTouch = false
	hitbox.CanQuery = false
	hitbox.CastShadow = false
	hitbox.Material = Enum.Material.Neon
	hitbox.Color = SharedConfig.ShovelHitboxColor
	hitbox.Transparency = 0.6

	selectionBox = Instance.new("SelectionBox")
	selectionBox.Adornee = hitbox
	selectionBox.Color3 = SharedConfig.ShovelHitboxColor
	selectionBox.LineThickness = 0.08
	selectionBox.SurfaceTransparency = 1
	selectionBox.Parent = hitbox
end

local function hideHitbox()
	currentPlantId = nil
	currentModel = nil
	if hitbox then
		hitbox.Parent = nil
	end
end

local function getBounds(model)
	local cached = boundsCache[model]
	if cached then
		return cached.cframe, cached.size
	end
	local cframe, size = model:GetBoundingBox()
	boundsCache[model] = { cframe = cframe, size = size }
	return cframe, size
end

local function showHitbox(model, plantId)
	ensureHitbox()
	if currentModel ~= model then
		local cframe, size = getBounds(model)
		hitbox.CFrame = cframe
		hitbox.Size = size + Vector3.new(0.3, 0.3, 0.3)
	end
	currentModel = model
	currentPlantId = plantId
	hitbox.Parent = Workspace.CurrentCamera
end

------------------------------------------------------------------
-- إيجاد النخلة من البارت الذي يشير إليه المؤشر
------------------------------------------------------------------
local function findPalmFromPart(part, runtimeFolder)
	local node = part
	while node and node ~= runtimeFolder and node ~= Workspace do
		-- مجلد النخلة (Plant_<id>) يحمل PlantId و OwnerUserId
		if node:IsA("Folder") and node:GetAttribute("PlantId") ~= nil then
			if node:GetAttribute("OwnerUserId") ~= player.UserId then
				return nil -- نخلة لاعب آخر: لا Hitbox
			end
			for _, child in ipairs(node:GetChildren()) do
				-- موديل النخلة (وليس موديل تمر)
				if child:IsA("Model") and child:GetAttribute("PlantId") ~= nil and child:GetAttribute("DateSlot") == nil then
					return child, node:GetAttribute("PlantId")
				end
			end
			return nil
		end
		node = node.Parent
	end
	return nil
end

local function updateTarget()
	local runtimeFolder = Workspace:FindFirstChild(SharedConfig.RuntimeFolderName)
	if not runtimeFolder then
		hideHitbox()
		return
	end

	raycastParams.FilterDescendantsInstances = { runtimeFolder }
	local ray = mouse.UnitRay
	local result = Workspace:Raycast(ray.Origin, ray.Direction * SharedConfig.ShovelRayDistance, raycastParams)

	if result and result.Instance then
		local model, plantId = findPalmFromPart(result.Instance, runtimeFolder)
		if model and model.Parent and type(plantId) == "number" then
			showHitbox(model, plantId)
			return
		end
	end

	hideHitbox()
end

------------------------------------------------------------------
-- تشغيل/إيقاف التحديد (يعمل فقط أثناء إمساك المجرفة)
------------------------------------------------------------------
local function startTargeting()
	equippedCount += 1
	if renderConnection then return end
	renderConnection = RunService.RenderStepped:Connect(updateTarget)
end

local function stopTargeting()
	equippedCount = math.max(0, equippedCount - 1)
	if equippedCount > 0 then return end
	if renderConnection then
		renderConnection:Disconnect()
		renderConnection = nil
	end
	hideHitbox()
end

local function onActivated()
	-- تحديث فوري (مهم للجوال: المكان الذي تم الضغط عليه)
	updateTarget()
	if not currentPlantId then
		return
	end
	local now = os.clock()
	if now - lastSend < SharedConfig.ShovelClientCooldown then
		return
	end
	lastSend = now
	removePalmRemote:FireServer(currentPlantId)
end

------------------------------------------------------------------
-- مراقبة أداة المجرفة
------------------------------------------------------------------
local function watchTool(tool)
	if not tool:IsA("Tool") or tool.Name ~= SharedConfig.ShovelToolName then
		return
	end
	if toolConnections[tool] then
		return
	end

	local isEquipped = false
	local connections = {}

	table.insert(connections, tool.Equipped:Connect(function()
		if isEquipped then return end
		isEquipped = true
		startTargeting()
	end))
	table.insert(connections, tool.Unequipped:Connect(function()
		if not isEquipped then return end
		isEquipped = false
		stopTargeting()
	end))
	table.insert(connections, tool.Activated:Connect(onActivated))
	table.insert(connections, tool.Destroying:Connect(function()
		if isEquipped then
			isEquipped = false
			stopTargeting()
		end
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		toolConnections[tool] = nil
	end))

	toolConnections[tool] = connections
end

local function watchContainer(container)
	if not container then return end
	for _, child in ipairs(container:GetChildren()) do
		watchTool(child)
	end
	container.ChildAdded:Connect(watchTool)
end

local function onCharacter(character)
	-- شخصية جديدة: إيقاف أي تحديد سابق
	equippedCount = 0
	if renderConnection then
		renderConnection:Disconnect()
		renderConnection = nil
	end
	hideHitbox()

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

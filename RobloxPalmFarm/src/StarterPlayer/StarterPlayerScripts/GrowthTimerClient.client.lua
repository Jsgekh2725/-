--[[
	GrowthTimerClient  (LocalScript)  ← جديد
	المكان: StarterPlayer > StarterPlayerScripts > GrowthTimerClient

	عداد تنازلي للنخلة والتمر أثناء النمو:
		• الكمبيوتر   : يظهر عند تمرير الماوس فوق النخلة أو حبة التمر.
		• الجوال/التابلت: يظهر عند الضغط على النخلة أو حبة التمر، ويبقى لحظات ثم يختفي.
		• النخلة : الوقت المتبقي حتى اكتمال نموها (خاصية GrowthEndAt من السيرفر).
		• التمر  : المرحلة الحالية والوقت المتبقي للمرحلة التالية (خاصية StageDueAt من السيرفر).
		• يتحدث كل ثانية، ويختفي تلقائياً عند اكتمال النمو أو نضج التمر.

	الأوقات يكتبها السيرفر بساعة Workspace:GetServerTimeNow() (نفس الساعة عند كل
	اللاعبين)، فالعداد لا يعتمد على ساعة جهاز اللاعب.
	للعرض فقط: لا يرسل أي شيء للسيرفر.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))

local settings = SharedConfig.GrowthTimer
local hideAttribute = SharedConfig.HideOthersToggle.Attribute

local player = Players.LocalPlayer

local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Exclude
raycastParams.IgnoreWater = true

------------------------------------------------------------------
-- BillboardGui واحد فقط يُنقل للهدف الحالي
------------------------------------------------------------------
local billboard = Instance.new("BillboardGui")
billboard.Name = "PalmGrowthTimer"
billboard.AlwaysOnTop = true
billboard.LightInfluence = 0
billboard.Size = UDim2.fromOffset(190, 34)
billboard.StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0)
billboard.MaxDistance = settings.MaxDistance
billboard.ResetOnSpawn = false
billboard.Enabled = false

local background = Instance.new("Frame")
background.Name = "Background"
background.Size = UDim2.fromScale(1, 1)
background.BackgroundColor3 = settings.BackColor
background.BackgroundTransparency = settings.BackTransparency
background.BorderSizePixel = 0
background.Parent = billboard

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = background

local label = Instance.new("TextLabel")
label.Name = "TimerText"
label.BackgroundTransparency = 1
label.Size = UDim2.new(1, -10, 1, -4)
label.Position = UDim2.fromOffset(5, 2)
label.Font = Enum.Font.GothamBold
label.TextScaled = true
label.TextColor3 = settings.TextColor
label.TextStrokeColor3 = settings.StrokeColor
label.TextStrokeTransparency = 0.4
label.Text = ""
label.Parent = background

local sizeLimit = Instance.new("UITextSizeConstraint")
sizeLimit.MaxTextSize = 18
sizeLimit.MinTextSize = 8
sizeLimit.Parent = label

billboard.Parent = player:WaitForChild("PlayerGui")

------------------------------------------------------------------
-- الحالة
------------------------------------------------------------------
local hoverTarget        -- الهدف تحت الماوس (كمبيوتر)
local tapTarget          -- الهدف الذي ضُغط عليه (جوال)
local tapExpiresAt = 0
local tapFolder          -- مجلد النخلة ومكان الحبة (لمتابعة نفس الحبة بعد تغيّر مرحلتها)
local tapSlot
local shownTarget
local lastTextUpdate = 0
local lastHoverCheck = 0
local HOVER_CHECK_INTERVAL = 0.1 -- فحص الماوس 10 مرات في الثانية (خفيف)

local function formatTime(seconds)
	seconds = math.max(0, math.ceil(seconds))
	local hours = math.floor(seconds / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	local secs = seconds % 60
	if hours > 0 then
		return string.format("%d:%02d:%02d", hours, minutes, secs)
	end
	return string.format("%d:%02d", minutes, secs)
end

------------------------------------------------------------------
-- إيجاد النخلة أو حبة التمر من البارت
------------------------------------------------------------------
local function getRuntimeFolder()
	return Workspace:FindFirstChild(SharedConfig.RuntimeFolderName)
end

-- يعيد موديل النخلة أو موديل التمر (أو nil)
local function findTarget(part)
	local runtimeFolder = getRuntimeFolder()
	if not runtimeFolder or not part or not part:IsDescendantOf(runtimeFolder) then
		return nil
	end

	local node = part
	local found
	while node and node ~= runtimeFolder do
		if node:IsA("Model") and node:GetAttribute("PlantId") ~= nil then
			found = node
		end
		if node:IsA("Folder") and node:GetAttribute("PlantId") ~= nil then
			-- نخلات الآخرين المخفية بزر الإخفاء لا يظهر لها عداد
			if player:GetAttribute(hideAttribute) == true and node:GetAttribute("OwnerUserId") ~= player.UserId then
				return nil
			end
			break
		end
		node = node.Parent
	end
	return found
end

-- النص والوقت المتبقي، أو nil إذا كان الهدف مكتمل النمو
local function getTimerText(model)
	if not model or not model.Parent then
		return nil
	end
	local now = Workspace:GetServerTimeNow()

	if model:GetAttribute("DateSlot") ~= nil then
		local stage = model:GetAttribute("DateStage")
		local stages = model:GetAttribute("DateStages")
		local dueAt = model:GetAttribute("StageDueAt")
		if type(stage) ~= "number" or type(stages) ~= "number" or type(dueAt) ~= "number" then
			return nil
		end
		if stage >= stages then
			return nil -- ناضجة
		end
		return string.format(settings.DateFormat, stage, stages, formatTime(dueAt - now))
	end

	if model:GetAttribute("Complete") == true then
		return nil
	end
	local endAt = model:GetAttribute("GrowthEndAt")
	if type(endAt) ~= "number" then
		return nil
	end
	if endAt - now <= 0 then
		-- انتهى الوقت: ننتظر السيرفر يعلن الاكتمال ونخفي العداد
		return nil
	end
	return string.format(settings.PalmFormat, formatTime(endAt - now))
end

local function findDateInSlot(folder, slot)
	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("Model") and child:GetAttribute("DateSlot") == slot then
			return child
		end
	end
	return nil
end

local function raycastFromScreen(screenPosition)
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local ray = camera:ViewportPointToRay(screenPosition.X, screenPosition.Y)
	local exclude = { billboard }
	if player.Character then
		table.insert(exclude, player.Character)
	end
	raycastParams.FilterDescendantsInstances = exclude
	local result = Workspace:Raycast(ray.Origin, ray.Direction * settings.MaxDistance, raycastParams)
	return result and result.Instance
end

------------------------------------------------------------------
-- العرض
------------------------------------------------------------------
local function hide()
	shownTarget = nil
	billboard.Enabled = false
	billboard.Adornee = nil
end

local function show(model, text)
	if shownTarget ~= model then
		shownTarget = model
		billboard.Adornee = model
		-- فوق أعلى نقطة في الموديل
		local ok, size = pcall(function()
			local _, boundsSize = model:GetBoundingBox()
			return boundsSize
		end)
		local height = (ok and size) and (size.Y * 0.5 + 1) or 1.5
		billboard.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	end
	label.Text = text
	billboard.Enabled = true
end

local function refresh(force)
	local now = os.clock()
	-- الجوال: الضغط له الأولوية لمدة محددة
	local target = hoverTarget
	if tapTarget and now < tapExpiresAt then
		target = tapTarget
	elseif tapTarget then
		tapTarget = nil
	end

	if not target then
		hide()
		return
	end

	if not force and target == shownTarget and now - lastTextUpdate < settings.UpdateInterval then
		return
	end

	local text = getTimerText(target)
	if not text then
		hide()
		if target == tapTarget then
			tapTarget = nil
		end
		return
	end
	lastTextUpdate = now
	show(target, text)
end

------------------------------------------------------------------
-- الكمبيوتر: تمرير الماوس
------------------------------------------------------------------
local function updateHover()
	if not UserInputService.MouseEnabled then
		hoverTarget = nil
		return
	end
	local mousePosition = UserInputService:GetMouseLocation()
	-- GetMouseLocation يشمل شريط Roblox العلوي، ViewportPointToRay يتوقعه كذلك
	local part = raycastFromScreen(mousePosition)
	local target = findTarget(part)
	if target ~= hoverTarget then
		hoverTarget = target
		refresh(true)
	end
end

------------------------------------------------------------------
-- الجوال والتابلت: الضغط على النخلة
------------------------------------------------------------------
UserInputService.TouchTapInWorld:Connect(function(position, processedByUI)
	if processedByUI then
		return
	end
	local camera = Workspace.CurrentCamera
	if not camera then return end
	local ray = camera:ViewportPointToRay(position.X, position.Y)
	local exclude = { billboard }
	if player.Character then
		table.insert(exclude, player.Character)
	end
	raycastParams.FilterDescendantsInstances = exclude
	local result = Workspace:Raycast(ray.Origin, ray.Direction * settings.MaxDistance, raycastParams)
	local target = findTarget(result and result.Instance)
	if target and getTimerText(target) then
		tapTarget = target
		tapExpiresAt = os.clock() + settings.TapShowTime
		tapFolder = target.Parent
		tapSlot = target:GetAttribute("DateSlot")
	else
		tapTarget = nil
	end
	refresh(true)
end)

------------------------------------------------------------------
-- حلقة خفيفة: فحص الماوس 10 مرات/ثانية وتحديث النص كل ثانية
------------------------------------------------------------------
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if now - lastHoverCheck >= HOVER_CHECK_INTERVAL then
		lastHoverCheck = now
		updateHover()
	end
	if shownTarget and not shownTarget.Parent then
		-- الهدف حُذف (انتقال التمر لمرحلة جديدة أو حذف النخلة)
		local old = shownTarget
		if hoverTarget == old then hoverTarget = nil end
		if tapTarget == old then
			-- الجوال: نكمل العرض على المرحلة الجديدة لنفس الحبة إن وجدت
			tapTarget = (tapFolder and tapFolder.Parent and tapSlot) and findDateInSlot(tapFolder, tapSlot) or nil
		end
		hide()
	end
	refresh(false)
end)

-- عند تفعيل زر الإخفاء نخفي العداد فوراً إذا كان على نخلة لاعب آخر
player:GetAttributeChangedSignal(hideAttribute):Connect(function()
	hoverTarget = nil
	tapTarget = nil
	hide()
end)

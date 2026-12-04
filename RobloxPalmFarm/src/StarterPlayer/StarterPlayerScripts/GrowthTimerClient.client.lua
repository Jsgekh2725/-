--[[
	GrowthTimerClient  (LocalScript)  ← معدّل (التحديث السادس)
	المكان: StarterPlayer > StarterPlayerScripts > GrowthTimerClient

	عداد الوقت المتبقي للنمو، يظهر في نفس المكان الذي يشير إليه اللاعب:
		• الكمبيوتر    : يتبع مؤشر الماوس ويظهر بجانبه مباشرة.
		• الجوال/التابلت: يتبع إصبع اللاعب أثناء اللمس (فوق الإصبع حتى لا يغطيه)،
		  ويختفي بعد لحظة من رفع الإصبع.
		• ينتقل فوراً للعنصر الجديد إذا تحرك المؤشر/الإصبع لنخلة أو تمرة أخرى،
		  ويختفي إذا لم يعد يشير لعنصر ينمو.
		• النخلة : الوقت المتبقي حتى اكتمالها (GrowthEndAt من السيرفر).
		• التمر  : الوقت المتبقي للمرحلة التالية، وفي المرحلة قبل الأخيرة الوقت المتبقي
		  حتى يصبح قابلاً للجمع (StageDueAt / DateStage / DateStages من السيرفر).
		• يختفي عند اكتمال النمو، ويتحدث النص كل ثانية.
	الأوقات بساعة Workspace:GetServerTimeNow() التي يكتبها السيرفر (لا تعتمد على ساعة الجهاز).
	خفيف: Raycast واحد 10 مرات في الثانية، ونص واحد فقط يتحرك مع المؤشر.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))

local settings = SharedConfig.GrowthTimer
local hideAttribute = SharedConfig.HideOthersToggle.Attribute
local mutationAttribute = SharedConfig.Mutations.Attribute
local mutationLabels = SharedConfig.Mutations.Labels

local player = Players.LocalPlayer

local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Exclude
raycastParams.IgnoreWater = true

------------------------------------------------------------------
-- نص واحد فقط يتبع المؤشر
------------------------------------------------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PalmGrowthTimerGui"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true -- نفس إحداثيات الشاشة التي يستخدمها المؤشر
screenGui.DisplayOrder = 20
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local box = Instance.new("Frame")
box.Name = "Timer"
box.AnchorPoint = Vector2.new(0, 0.5)
box.AutomaticSize = Enum.AutomaticSize.X
box.Size = UDim2.fromOffset(0, 28)
box.BackgroundColor3 = settings.BackColor
box.BackgroundTransparency = settings.BackTransparency
box.BorderSizePixel = 0
box.Visible = false
box.Active = false
box.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = box

local boxPadding = Instance.new("UIPadding")
boxPadding.PaddingLeft = UDim.new(0, 8)
boxPadding.PaddingRight = UDim.new(0, 8)
boxPadding.Parent = box

local label = Instance.new("TextLabel")
label.Name = "TimerText"
label.BackgroundTransparency = 1
label.AutomaticSize = Enum.AutomaticSize.X
label.Size = UDim2.fromScale(0, 1)
label.Font = Enum.Font.GothamBold
label.TextSize = 15
label.TextColor3 = settings.TextColor
label.TextStrokeColor3 = settings.StrokeColor
label.TextStrokeTransparency = 0.4
label.Text = ""
label.Parent = box

screenGui.Parent = player:WaitForChild("PlayerGui")

------------------------------------------------------------------
-- الحالة
------------------------------------------------------------------
local target              -- الموديل الذي يشير إليه اللاعب الآن
local pointerPosition     -- مكان المؤشر/الإصبع على الشاشة (بدون إزاحة شريط Roblox)
local pointerIsTouch = false
local touchActive = false
local touchReleasedAt = 0
local lastRaycast = 0
local lastTextUpdate = 0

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
-- إيجاد النخلة أو التمرة من البارت
------------------------------------------------------------------
local function findTarget(part)
	local runtimeFolder = Workspace:FindFirstChild(SharedConfig.RuntimeFolderName)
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

-- النص، أو nil إذا كان العنصر مكتمل النمو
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
		if stage >= stages or dueAt - now <= 0 then
			return nil -- ناضجة (أو تنتقل الآن)
		end
		local mutation = model:GetAttribute(mutationAttribute)
		local suffix = (type(mutation) == "string" and mutationLabels[mutation]) or ""
		-- المرحلة قبل الأخيرة: الانتقال القادم = جاهزة للجمع
		local format = (stage + 1 >= stages) and settings.DateRipeFormat or settings.DateNextFormat
		return string.format(format, stage, stages, suffix, formatTime(dueAt - now))
	end

	if model:GetAttribute("Complete") == true then
		return nil
	end
	local endAt = model:GetAttribute("GrowthEndAt")
	if type(endAt) ~= "number" or endAt - now <= 0 then
		return nil
	end
	return string.format(settings.PalmFormat, formatTime(endAt - now))
end

------------------------------------------------------------------
-- Raycast من مكان المؤشر
------------------------------------------------------------------
local function raycastAt(screenPosition)
	local camera = Workspace.CurrentCamera
	if not camera or not screenPosition then
		return nil
	end
	-- ViewportPointToRay يستخدم إحداثيات الشاشة كاملة (مع شريط Roblox العلوي)
	local ray = camera:ViewportPointToRay(screenPosition.X, screenPosition.Y)
	local exclude = {}
	if player.Character then
		table.insert(exclude, player.Character)
	end
	raycastParams.FilterDescendantsInstances = exclude
	local result = Workspace:Raycast(ray.Origin, ray.Direction * settings.MaxDistance, raycastParams)
	return result and result.Instance
end

local function hide()
	target = nil
	box.Visible = false
end

local function refreshText(force)
	local now = os.clock()
	if not target then
		hide()
		return
	end
	if not force and now - lastTextUpdate < settings.UpdateInterval then
		return
	end
	lastTextUpdate = now
	local text = getTimerText(target)
	if not text then
		hide()
		return
	end
	label.Text = text
	box.Visible = true
end

local function updateTarget()
	local newTarget = findTarget(raycastAt(pointerPosition))
	if newTarget ~= target then
		target = newTarget
		refreshText(true)
	end
end

local function placeBox()
	if not pointerPosition then return end
	local offset = pointerIsTouch and settings.TouchOffset or settings.CursorOffset
	local camera = Workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize or Vector2.new(1920, 1080)
	local width = box.AbsoluteSize.X
	local x = pointerPosition.X + offset.X
	if pointerIsTouch then
		-- فوق الإصبع في المنتصف
		x -= width * 0.5
	end
	-- لا يخرج خارج الشاشة
	x = math.clamp(x, 4, math.max(4, viewport.X - width - 4))
	local y = math.clamp(pointerPosition.Y + offset.Y, 18, math.max(18, viewport.Y - 18))
	box.Position = UDim2.fromOffset(x, y)
end

------------------------------------------------------------------
-- الإدخال
------------------------------------------------------------------
local function touchToScreen(position)
	-- InputObject.Position بدون شريط Roblox العلوي؛ نضيفه ليطابق ViewportPointToRay
	local inset = GuiService:GetGuiInset()
	return Vector2.new(position.X, position.Y) + inset
end

UserInputService.InputBegan:Connect(function(input, processed)
	if input.UserInputType == Enum.UserInputType.Touch then
		if processed then return end
		touchActive = true
		pointerIsTouch = true
		pointerPosition = touchToScreen(input.Position)
		updateTarget()
		placeBox()
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch and touchActive then
		pointerPosition = touchToScreen(input.Position)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch and touchActive then
		touchActive = false
		touchReleasedAt = os.clock()
	end
end)

------------------------------------------------------------------
-- حلقة خفيفة
------------------------------------------------------------------
RunService.RenderStepped:Connect(function()
	local now = os.clock()

	if pointerIsTouch then
		-- الجوال: يختفي بعد لحظة من رفع الإصبع
		if not touchActive and now - touchReleasedAt > settings.TouchHoldTime then
			if target then hide() end
			-- إذا استُخدم الماوس بعدها (تابلت بماوس) نرجع لوضع الماوس
			if UserInputService.MouseEnabled then
				pointerIsTouch = false
			end
			return
		end
	elseif UserInputService.MouseEnabled then
		pointerPosition = UserInputService:GetMouseLocation()
	else
		return
	end

	if now - lastRaycast >= settings.RaycastInterval and (touchActive or not pointerIsTouch) then
		lastRaycast = now
		updateTarget()
	end

	if target and not target.Parent then
		-- التمرة انتقلت لمرحلة جديدة (موديل جديد) أو حُذفت: نعيد الفحص فوراً
		target = nil
		updateTarget()
	end

	refreshText(false)
	if box.Visible then
		placeBox()
	end
end)

-- عند تفعيل زر الإخفاء نخفي العداد فوراً إذا كان على نخلة لاعب آخر
player:GetAttributeChangedSignal(hideAttribute):Connect(function()
	hide()
end)

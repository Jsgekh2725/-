--[[
	PalmVisibilityClient  (LocalScript)  ← جديد
	المكان: StarterPlayer > StarterPlayerScripts > PalmVisibilityClient

	زر إخفاء/إظهار نخلات اللاعبين الآخرين:  StarterGui > TleGui > AfaAln11 (TextButton)
		• محلي للاعب فقط: يستخدم LocalTransparencyModifier (لا يتغير أي شيء في السيرفر
		  ولا عند باقي اللاعبين، ولا يُحذف أي شيء من Workspace، ولا يُحفظ في DataStore).
		• نخلات اللاعب نفسه تبقى ظاهرة دائماً.
		• يشمل النخلات والتمر الجديد، واللاعبين الذين يدخلون بعد التفعيل.
		• نص ولون الزر يوضحان الحالة الحالية.
		• يعمل على الكمبيوتر والجوال والتابلت (Activated).
		• الحالة لا تُحفظ: تبدأ "ظاهرة" في كل دخول.
	ملاحظة: الإخفاء بصري فقط، فالتصادم يبقى كما هو (لا يتغير شيء في العالم).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))

local toggleNames = SharedConfig.HideOthersToggle
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local hidden = false
local runtimeFolder
local folderConnections = {}
local boundButtons = setmetatable({}, { __mode = "k" })
local currentButton

-- أنواع العناصر المرئية التي تدعم LocalTransparencyModifier
local function setLocalHidden(instance, state)
	if instance:IsA("BasePart") or instance:IsA("Decal") then
		-- Texture يرث من Decal
		instance.LocalTransparencyModifier = state and 1 or 0
	elseif instance:IsA("ParticleEmitter") or instance:IsA("Beam") or instance:IsA("Trail")
		or instance:IsA("BillboardGui") or instance:IsA("SurfaceGui") or instance:IsA("Highlight")
		or instance:IsA("Light") then
		-- Light يشمل PointLight (ضوء تمر القولد)
		-- عناصر بدون LocalTransparencyModifier: نخفيها محلياً بخاصية Enabled ونرجعها كما كانت
		if state then
			if instance:GetAttribute("PF_LocalEnabled") == nil then
				instance:SetAttribute("PF_LocalEnabled", instance.Enabled)
			end
			instance.Enabled = false
		else
			local original = instance:GetAttribute("PF_LocalEnabled")
			if original ~= nil then
				instance.Enabled = original
				instance:SetAttribute("PF_LocalEnabled", nil)
			end
		end
	end
end

-- مجلد لاعب آخر؟ (Player_<UserId> يحمل OwnerUserId)
local function isOtherPlayerFolder(folder)
	local owner = folder:GetAttribute("OwnerUserId")
	return owner ~= nil and owner ~= player.UserId
end

local function applyToFolder(folder, state)
	for _, descendant in ipairs(folder:GetDescendants()) do
		setLocalHidden(descendant, state)
	end
end

local function watchPlayerFolder(folder)
	if folderConnections[folder] then
		return
	end
	local connections = {}

	-- نخلة أو تمر جديد داخل مزرعة لاعب آخر
	table.insert(connections, folder.DescendantAdded:Connect(function(descendant)
		if hidden and isOtherPlayerFolder(folder) then
			setLocalHidden(descendant, true)
		end
	end))
	-- إذا ضُبطت خاصية المالك بعد إنشاء المجلد
	table.insert(connections, folder:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
		applyToFolder(folder, hidden and isOtherPlayerFolder(folder))
	end))
	table.insert(connections, folder.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			for _, connection in ipairs(connections) do
				connection:Disconnect()
			end
			folderConnections[folder] = nil
		end
	end))

	folderConnections[folder] = connections
	if hidden and isOtherPlayerFolder(folder) then
		applyToFolder(folder, true)
	end
end

local function applyAll()
	if not runtimeFolder then return end
	for _, child in ipairs(runtimeFolder:GetChildren()) do
		if child:IsA("Folder") or child:IsA("Model") then
			-- مجلد اللاعب نفسه يُعاد دائماً للوضع الطبيعي
			applyToFolder(child, hidden and isOtherPlayerFolder(child))
		end
	end
end

local function watchRuntimeFolder(folder)
	runtimeFolder = folder
	for _, child in ipairs(folder:GetChildren()) do
		watchPlayerFolder(child)
	end
	-- لاعب دخل بعد تفعيل الزر
	folder.ChildAdded:Connect(watchPlayerFolder)
end

------------------------------------------------------------------
-- الزر
------------------------------------------------------------------
local function updateButton()
	local button = currentButton
	if not button or not button.Parent then return end
	if button:IsA("TextButton") then
		button.Text = hidden and toggleNames.TextHidden or toggleNames.TextShown
	end
	button.BackgroundColor3 = hidden and toggleNames.ColorHidden or toggleNames.ColorShown
end

local function setHidden(state)
	hidden = state
	-- خاصية محلية (من العميل لا تنتقل للسيرفر) يقرؤها عداد النمو
	player:SetAttribute(toggleNames.Attribute, state)
	applyAll()
	updateButton()
end

local function bindButton(button)
	if not button or not button:IsA("GuiButton") or boundButtons[button] then
		return
	end
	boundButtons[button] = true
	currentButton = button
	button.Activated:Connect(function()
		setHidden(not hidden)
	end)
	updateButton()
end

local function findButton(screenGui)
	local button = screenGui:FindFirstChild(toggleNames.Button, true)
	if button then
		bindButton(button)
		return true
	end
	return false
end

local function watchScreenGui(screenGui)
	if screenGui.Name ~= toggleNames.ScreenGui then return end
	if not findButton(screenGui) then
		task.spawn(function()
			local button = screenGui:WaitForChild(toggleNames.Button, 10)
				or screenGui:FindFirstChild(toggleNames.Button, true)
			if button then
				bindButton(button)
			else
				warn("[PalmVisibilityClient] لم يتم العثور على TleGui > AfaAln11")
			end
		end)
	end
end

-- الواجهة قد تُعاد عند كل ظهور (ResetOnSpawn) فنعيد ربط الزر ونعرض الحالة الحالية
playerGui.ChildAdded:Connect(watchScreenGui)
for _, child in ipairs(playerGui:GetChildren()) do
	watchScreenGui(child)
end

------------------------------------------------------------------
-- التشغيل
------------------------------------------------------------------
player:SetAttribute(toggleNames.Attribute, false)

task.spawn(function()
	local folder = Workspace:WaitForChild(SharedConfig.RuntimeFolderName, 60)
	if folder then
		watchRuntimeFolder(folder)
	end
end)

--[[
	ShopClient  (LocalScript)
	المكان: StarterGui > ShopGui > ShopClient

	واجهة المتجر (عرض فقط، كل العمليات في السيرفر):
		• تُفتح عندما يطلب السيرفر ذلك بعد ضغط ProximityPrompt "ShopGuiPr"
		  (RemoteEvent: OpenGui) → ImageFrame.Visible = true.
		• CloseShop → ImageFrame.Visible = false.
		• أزرار الشراء BayTle1..5 من نوع ImageButton:
			- الضغط على الزر (أو على أي نص/صورة داخله) يرسل رقم الزر فقط (BuySeed).
			  السعر والبذرة والمخزون يحددها السيرفر، والرصيد يُخصم في السيرفر.
			- تأثير ضغط بسيط (تصغير ثم رجوع) عبر UIScale.
			- يتحول لون صورة الزر للرمادي إذا كانت البذرة غير متوفرة أو نفد مخزونها.
		• Stock1..5 تعرض المخزون الموحّد من ReplicatedStorage > PalmShopState.
		• GtReShop يعرض الوقت المتبقي للتحديث القادم (5:00 ثم 4:59 ...) بتوقيت
		  السيرفر، فيرى كل اللاعبين نفس الوقت ونفس المخزون.
		• فتح وإغلاق الواجهة لا يغيّر المخزون.
		• تُغلق تلقائياً إذا ابتعد اللاعب عن BayPat (SharedConfig.AutoCloseDistance).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))

local remotesFolder = ReplicatedStorage:WaitForChild(RemoteNames.Folder)
local openGuiRemote = remotesFolder:WaitForChild(RemoteNames.OpenGui)
local buySeedRemote = remotesFolder:WaitForChild(RemoteNames.BuySeed)
local shopState = ReplicatedStorage:WaitForChild(SharedConfig.ShopStateFolder)

local GuiNames = SharedConfig.ShopGui
local Texts = SharedConfig.ShopText

local player = Players.LocalPlayer
local gui = script.Parent

local frame = gui:WaitForChild(GuiNames.Frame)
local closeButton = frame:FindFirstChild(GuiNames.CloseButton, true) or frame:WaitForChild(GuiNames.CloseButton, 10)
local list = frame:FindFirstChild(GuiNames.List, true) or frame:WaitForChild(GuiNames.List, 10)
local timerLabel = frame:FindFirstChild(GuiNames.Timer, true) or frame:WaitForChild(GuiNames.Timer, 10)

-- لون صورة الزر عندما تكون البذرة غير متاحة للشراء
local DISABLED_TINT = Color3.fromRGB(120, 120, 120)

local lastBuy = 0
local buyButtons = {}       -- [index] = ImageButton
local originalColors = {}   -- [ImageButton] = ImageColor3 الأصلي

------------------------------------------------------------------
-- فتح / إغلاق
------------------------------------------------------------------
local function isOpen()
	return frame.Visible
end

local function setOpen(open)
	frame.Visible = open
end

openGuiRemote.OnClientEvent:Connect(function(kind)
	if kind == RemoteNames.GuiKinds.Shop then
		setOpen(true)
	end
end)

if closeButton and closeButton:IsA("GuiButton") then
	closeButton.Activated:Connect(function()
		setOpen(false)
	end)
else
	warn("[ShopClient] الزر " .. GuiNames.CloseButton .. " غير موجود")
end

------------------------------------------------------------------
-- أزرار الشراء (ImageButton)
------------------------------------------------------------------
local function findBuyButton(index)
	if not list then return nil end
	local name = GuiNames.ButtonPrefix .. index
	local found = list:FindFirstChild(name, true)
	if not found then
		found = list:WaitForChild(name, 5)
	end
	if found and found:IsA("ImageButton") then
		return found
	end
	if found then
		warn(("[ShopClient] %s ليس ImageButton (نوعه %s)"):format(name, found.ClassName))
		-- نقبل أي زر آخر حتى لا يتوقف الشراء
		if found:IsA("GuiButton") then
			return found
		end
	end
	return nil
end

-- تأثير ضغط بسيط: تصغير خفيف ثم رجوع للحجم الأصلي
local function playPressEffect(button)
	local scale = button:FindFirstChild("PF_PressScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "PF_PressScale"
		scale.Scale = 1
		scale.Parent = button
	end
	scale.Scale = 0.92
	TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function requestBuy(index, button)
	if not isOpen() then return end
	local now = os.clock()
	if now - lastBuy < SharedConfig.ClientBuyCooldown then
		return
	end
	lastBuy = now
	playPressEffect(button)
	buySeedRemote:FireServer(index)
end

-- النصوص والصور داخل الزر لا تمنع الضغط عليه
local function makeChildrenClickThrough(button, index)
	for _, descendant in ipairs(button:GetDescendants()) do
		if descendant:IsA("GuiButton") then
			-- زر داخل الزر: يُعامل كجزء منه
			descendant.Activated:Connect(function()
				requestBuy(index, button)
			end)
		elseif descendant:IsA("GuiObject") then
			descendant.Active = false
		end
	end
end

for index = 1, GuiNames.ItemCount do
	local button = findBuyButton(index)
	if button then
		buyButtons[index] = button
		if button:IsA("ImageButton") then
			originalColors[button] = button.ImageColor3
		end
		button.Active = true
		makeChildrenClickThrough(button, index)
		button.Activated:Connect(function()
			requestBuy(index, button)
		end)
	else
		warn(("[ShopClient] الزر %s%d غير موجود داخل %s"):format(GuiNames.ButtonPrefix, index, GuiNames.List))
	end
end

------------------------------------------------------------------
-- عرض المخزون
------------------------------------------------------------------
local function getStockLabel(index)
	if not list then return nil end
	local label = list:FindFirstChild(GuiNames.StockPrefix .. index, true)
	if label and (label:IsA("TextLabel") or label:IsA("TextButton")) then
		return label
	end
	return nil
end

local function updateStock(index)
	local available = shopState:GetAttribute("Available" .. index) == true
	local stock = tonumber(shopState:GetAttribute("Stock" .. index)) or 0
	local canBuy = available and stock > 0

	local label = getStockLabel(index)
	if label then
		if not available then
			label.Text = Texts.Unavailable
		elseif stock <= 0 then
			label.Text = Texts.OutOfStock
		else
			label.Text = Texts.StockFormat:format(stock)
		end
	end

	-- تلوين صورة الزر (للعرض فقط؛ السيرفر يرفض الشراء في كل الأحوال)
	local button = buyButtons[index]
	if button and originalColors[button] then
		button.ImageColor3 = canBuy and originalColors[button] or DISABLED_TINT
	end
end

for index = 1, GuiNames.ItemCount do
	updateStock(index)
	shopState:GetAttributeChangedSignal("Stock" .. index):Connect(function()
		updateStock(index)
	end)
	shopState:GetAttributeChangedSignal("Available" .. index):Connect(function()
		updateStock(index)
	end)
end

------------------------------------------------------------------
-- مؤقت التحديث + الإغلاق التلقائي عند الابتعاد
------------------------------------------------------------------
local function formatTime(seconds)
	seconds = math.max(0, math.ceil(seconds))
	return Texts.TimerFormat:format(math.floor(seconds / 60), seconds % 60)
end

local function updateTimer()
	if not timerLabel then return end
	local nextRestock = tonumber(shopState:GetAttribute("NextRestock")) or 0
	local interval = tonumber(shopState:GetAttribute("RestockInterval")) or 300
	local remaining = math.clamp(nextRestock - Workspace:GetServerTimeNow(), 0, interval)
	timerLabel.Text = formatTime(remaining)
end

local shopPartCache

local function getShopPosition()
	if not shopPartCache or not shopPartCache.Parent then
		shopPartCache = Workspace:FindFirstChild(GuiNames.PromptPart, true)
	end
	local part = shopPartCache
	if part and part:IsA("BasePart") then
		return part.Position
	elseif part and part:IsA("Model") then
		return part:GetPivot().Position
	end
	return nil
end

local function checkDistance()
	local distanceLimit = SharedConfig.AutoCloseDistance
	if not distanceLimit or distanceLimit <= 0 then return end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local shopPosition = getShopPosition()
	if root and shopPosition and (root.Position - shopPosition).Magnitude > distanceLimit then
		setOpen(false)
	end
end

updateTimer()
task.spawn(function()
	local elapsed = 0
	while gui.Parent do
		if isOpen() then
			updateTimer()
			elapsed += 1
			if elapsed >= 4 then
				elapsed = 0
				checkDistance()
			end
		end
		task.wait(0.25)
	end
end)

frame:GetPropertyChangedSignal("Visible"):Connect(function()
	if frame.Visible then
		updateTimer()
		for index = 1, GuiNames.ItemCount do
			updateStock(index)
		end
	end
end)

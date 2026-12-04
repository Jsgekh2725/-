--[[
	OwnerPanelClient  (LocalScript)  ← جديد
	المكان: ServerStorage > OwnerPanelClient   (داخل ServerStorage وليس StarterGui!)

	السيرفر (OwnerPanelService) ينسخ هذا السكربت داخل ScreenGui في PlayerGui الخاص
	بالأونر فقط، فلا يصل لأي لاعب آخر ولا يظهر له زر الفتح أو الواجهة.
	هذا السكربت للواجهة فقط: كل أمر يُرسل للسيرفر الذي يتحقق من UserId في كل طلب.

	الواجهة تُبنى بالكامل من الكود (ألوان داكنة ولمسات تركوازية):
		• زر "لوحة الأونر" صغير على يسار الشاشة.
		• أقسام (تبويبات) + قائمة أوامر قابلة للتمرير + صندوق نتائج.
		• الأوامر والحقول تأتي من السيرفر (OwnerConfig)، فأي صلاحية جديدة تظهر تلقائياً.
		• تأكيد قبل الأوامر الحساسة، وتعطيل الزر أثناء التنفيذ (منع التكرار).
		• تتكيف مع الكمبيوتر والجوال والتابلت (UIScale حسب حجم الشاشة).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))

local remotesFolder = ReplicatedStorage:WaitForChild(RemoteNames.Folder)
local ownerRequest = remotesFolder:WaitForChild(RemoteNames.OwnerRequest)

local player = Players.LocalPlayer
local gui = script.Parent

------------------------------------------------------------------
-- الألوان
------------------------------------------------------------------
local Theme = {
	Background = Color3.fromRGB(18, 22, 28),
	Panel      = Color3.fromRGB(26, 32, 40),
	Card       = Color3.fromRGB(34, 42, 52),
	Input      = Color3.fromRGB(22, 27, 34),
	Accent     = Color3.fromRGB(0, 200, 190),
	AccentDark = Color3.fromRGB(0, 140, 135),
	Danger     = Color3.fromRGB(205, 70, 70),
	Text       = Color3.fromRGB(235, 242, 245),
	SubText    = Color3.fromRGB(150, 165, 175),
	Success    = Color3.fromRGB(80, 210, 130),
}
local FONT = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold

------------------------------------------------------------------
-- أدوات بناء الواجهة
------------------------------------------------------------------
local function create(className, props, children)
	local instance = Instance.new(className)
	for key, value in pairs(props or {}) do
		instance[key] = value
	end
	for _, child in ipairs(children or {}) do
		child.Parent = instance
	end
	return instance
end

local function corner(radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius or 8) })
end

local function stroke(color, thickness)
	return create("UIStroke", { Color = color or Theme.AccentDark, Thickness = thickness or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function padding(px)
	return create("UIPadding", {
		PaddingTop = UDim.new(0, px), PaddingBottom = UDim.new(0, px),
		PaddingLeft = UDim.new(0, px), PaddingRight = UDim.new(0, px),
	})
end

local function label(text, size, color, font)
	return create("TextLabel", {
		BackgroundTransparency = 1,
		Text = text,
		TextSize = size or 14,
		TextColor3 = color or Theme.Text,
		Font = font or FONT,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, (size or 14) + 6),
	})
end

local function button(text, color)
	local b = create("TextButton", {
		BackgroundColor3 = color or Theme.Accent,
		Text = text,
		TextSize = 14,
		TextColor3 = Theme.Background,
		Font = FONT_BOLD,
		AutoButtonColor = true,
		Size = UDim2.new(0, 120, 0, 32),
	}, { corner(6) })
	return b
end

------------------------------------------------------------------
-- زر الفتح
------------------------------------------------------------------
local openButton = create("TextButton", {
	Name = "OwnerOpenButton",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 10, 0.5, 0),
	Size = UDim2.new(0, 110, 0, 38),
	BackgroundColor3 = Theme.Panel,
	Text = "لوحة الأونر",
	TextColor3 = Theme.Accent,
	TextSize = 15,
	Font = FONT_BOLD,
	Parent = gui,
}, { corner(10), stroke(Theme.Accent, 2) })

------------------------------------------------------------------
-- الإطار الرئيسي
------------------------------------------------------------------
local main = create("Frame", {
	Name = "OwnerPanel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(0, 760, 0, 500),
	BackgroundColor3 = Theme.Background,
	Visible = false,
	Parent = gui,
}, { corner(12), stroke(Theme.Accent, 2) })

local uiScale = create("UIScale", { Parent = main })

local function updateScale()
	local camera = Workspace.CurrentCamera
	if not camera then return end
	local viewport = camera.ViewportSize
	-- الحجم يتكيف مع الشاشة (جوال، تابلت، كمبيوتر)
	local scale = math.min(viewport.X / 800, viewport.Y / 540, 1.2)
	uiScale.Scale = math.max(scale, 0.45)
	openButton.Size = viewport.X < 700 and UDim2.new(0, 90, 0, 32) or UDim2.new(0, 110, 0, 38)
end
updateScale()
if Workspace.CurrentCamera then
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

-- العنوان
local header = create("Frame", {
	Size = UDim2.new(1, 0, 0, 48),
	BackgroundColor3 = Theme.Panel,
	Parent = main,
}, { corner(12) })
create("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 60, 0, 0),
	Size = UDim2.new(1, -76, 1, 0),
	Text = "لوحة تحكم الأونر",
	TextColor3 = Theme.Accent,
	TextSize = 20,
	Font = FONT_BOLD,
	TextXAlignment = Enum.TextXAlignment.Right,
	Parent = header,
})
local boostLabel = create("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 60, 0, 0),
	Size = UDim2.new(0.5, -60, 1, 0),
	Text = "",
	TextColor3 = Theme.SubText,
	TextSize = 13,
	Font = FONT,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = header,
})
local closeButton = create("TextButton", {
	Position = UDim2.new(0, 10, 0.5, -16),
	Size = UDim2.new(0, 36, 0, 32),
	BackgroundColor3 = Theme.Danger,
	Text = "X",
	TextColor3 = Theme.Text,
	TextSize = 16,
	Font = FONT_BOLD,
	Parent = header,
}, { corner(6) })

-- التبويبات (يمين)
local tabs = create("ScrollingFrame", {
	Position = UDim2.new(1, -170, 0, 56),
	Size = UDim2.new(0, 162, 1, -64),
	BackgroundColor3 = Theme.Panel,
	ScrollBarThickness = 4,
	ScrollBarImageColor3 = Theme.Accent,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	BorderSizePixel = 0,
	Parent = main,
}, {
	corner(8), padding(6),
	create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
})

-- قائمة الأوامر (وسط)
local content = create("ScrollingFrame", {
	Position = UDim2.new(0, 8, 0, 56),
	Size = UDim2.new(1, -186, 1, -200),
	BackgroundColor3 = Theme.Panel,
	ScrollBarThickness = 6,
	ScrollBarImageColor3 = Theme.Accent,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	BorderSizePixel = 0,
	Parent = main,
}, {
	corner(8), padding(8),
	create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
})

-- صندوق النتائج (أسفل)
local output = create("ScrollingFrame", {
	Position = UDim2.new(0, 8, 1, -138),
	Size = UDim2.new(1, -186, 0, 130),
	BackgroundColor3 = Theme.Input,
	ScrollBarThickness = 6,
	ScrollBarImageColor3 = Theme.Accent,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	BorderSizePixel = 0,
	Parent = main,
}, { corner(8), padding(8), stroke(Theme.AccentDark, 1) })
local outputText = create("TextLabel", {
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Text = "النتائج تظهر هنا",
	TextColor3 = Theme.SubText,
	TextSize = 13,
	Font = Enum.Font.Gotham,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextYAlignment = Enum.TextYAlignment.Top,
	Parent = output,
})

local function showResult(ok, message, text)
	outputText.TextColor3 = ok and Theme.Success or Theme.Danger
	local body = tostring(message or (ok and "تم" or "فشل"))
	if text and text ~= "" then
		body = body .. "\n\n" .. tostring(text)
	end
	outputText.Text = body
	output.CanvasPosition = Vector2.zero
end

------------------------------------------------------------------
-- نافذة التأكيد للأوامر الحساسة
------------------------------------------------------------------
local confirmFrame = create("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(0, 360, 0, 170),
	BackgroundColor3 = Theme.Panel,
	Visible = false,
	ZIndex = 20,
	Parent = main,
}, { corner(10), stroke(Theme.Danger, 2), padding(14) })
local confirmText = create("TextLabel", {
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 1, -46),
	Text = "",
	TextColor3 = Theme.Text,
	TextSize = 15,
	Font = FONT,
	TextWrapped = true,
	ZIndex = 21,
	Parent = confirmFrame,
})
local confirmYes = button("تأكيد", Theme.Danger)
confirmYes.Position = UDim2.new(1, -130, 1, -34)
confirmYes.ZIndex = 21
confirmYes.TextColor3 = Theme.Text
confirmYes.Parent = confirmFrame
local confirmNo = button("إلغاء", Theme.Card)
confirmNo.Position = UDim2.new(0, 10, 1, -34)
confirmNo.ZIndex = 21
confirmNo.TextColor3 = Theme.Text
confirmNo.Parent = confirmFrame

local pendingConfirm
confirmYes.Activated:Connect(function()
	local callback = pendingConfirm
	pendingConfirm = nil
	confirmFrame.Visible = false
	if callback then callback() end
end)
confirmNo.Activated:Connect(function()
	pendingConfirm = nil
	confirmFrame.Visible = false
end)

local function askConfirm(text, callback)
	pendingConfirm = callback
	confirmText.Text = text
	confirmFrame.Visible = true
end

------------------------------------------------------------------
-- إرسال الأوامر
------------------------------------------------------------------
local busy = false

local function send(request)
	local ok, result = pcall(function()
		return ownerRequest:InvokeServer(request)
	end)
	if not ok or type(result) ~= "table" then
		return { ok = false, message = "تعذّر الاتصال بالسيرفر" }
	end
	return result
end

------------------------------------------------------------------
-- حقول الإدخال
------------------------------------------------------------------
-- قائمة اختيار بأسهم (تعمل باللمس والماوس)
local function makeSelector(parent, getOptions, initialValue)
	local holder = create("Frame", {
		BackgroundColor3 = Theme.Input,
		Size = UDim2.new(1, 0, 0, 32),
		Parent = parent,
	}, { corner(6), stroke(Theme.AccentDark, 1) })
	local prev = create("TextButton", {
		Size = UDim2.new(0, 32, 1, 0), BackgroundTransparency = 1,
		Text = "◀", TextColor3 = Theme.Accent, TextSize = 16, Font = FONT_BOLD, Parent = holder,
	})
	local nextButton = create("TextButton", {
		Position = UDim2.new(1, -32, 0, 0), Size = UDim2.new(0, 32, 1, 0), BackgroundTransparency = 1,
		Text = "▶", TextColor3 = Theme.Accent, TextSize = 16, Font = FONT_BOLD, Parent = holder,
	})
	local valueLabel = create("TextLabel", {
		Position = UDim2.new(0, 34, 0, 0), Size = UDim2.new(1, -68, 1, 0), BackgroundTransparency = 1,
		Text = "", TextColor3 = Theme.Text, TextSize = 14, Font = FONT, TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = holder,
	})

	local selector = { index = 1 }
	local function refresh()
		local options = getOptions()
		if #options == 0 then
			valueLabel.Text = "لا توجد خيارات"
			selector.value = nil
			return
		end
		selector.index = math.clamp(selector.index, 1, #options)
		valueLabel.Text = options[selector.index].label
		selector.value = options[selector.index].value
	end
	function selector.setValue(value)
		for index, option in ipairs(getOptions()) do
			if option.value == value then
				selector.index = index
			end
		end
		refresh()
	end
	prev.Activated:Connect(function()
		local count = #getOptions()
		if count > 0 then
			selector.index = (selector.index - 2) % count + 1
		end
		refresh()
	end)
	nextButton.Activated:Connect(function()
		local count = #getOptions()
		if count > 0 then
			selector.index = selector.index % count + 1
		end
		refresh()
	end)
	selector.refresh = refresh
	if initialValue ~= nil then
		selector.setValue(initialValue)
	else
		refresh()
	end
	return selector
end

local playerSelectors = {}

local function playerOptions(includeAll)
	local options = {}
	if includeAll then
		table.insert(options, { value = "all", label = "جميع اللاعبين" })
	end
	local list = Players:GetPlayers()
	table.sort(list, function(a, b) return a.Name:lower() < b.Name:lower() end)
	for _, p in ipairs(list) do
		table.insert(options, { value = p.UserId, label = ("%s (%d)"):format(p.Name, p.UserId) })
	end
	return options
end

local function refreshPlayerSelectors()
	for selector in pairs(playerSelectors) do
		selector.refresh()
	end
end
Players.PlayerAdded:Connect(refreshPlayerSelectors)
Players.PlayerRemoving:Connect(function()
	task.defer(refreshPlayerSelectors)
end)

local function makeTextBox(parent, defaultText, placeholder)
	return create("TextBox", {
		BackgroundColor3 = Theme.Input,
		Size = UDim2.new(1, 0, 0, 32),
		Text = defaultText or "",
		PlaceholderText = placeholder or "",
		PlaceholderColor3 = Theme.SubText,
		TextColor3 = Theme.Text,
		TextSize = 14,
		Font = FONT,
		ClearTextOnFocus = false,
		Parent = parent,
	}, { corner(6), stroke(Theme.AccentDark, 1) })
end

-- يبني حقلاً ويعيد دالة تقرأ قيمته
local function buildField(parent, spec)
	local field = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(0.5, -6, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = parent,
	}, { create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local title = label(spec.label or spec.name, 13, Theme.SubText)
	title.Parent = field

	if spec.type == "players" or spec.type == "player" then
		local includeAll = spec.type == "players"
		local selector = makeSelector(field, function() return playerOptions(includeAll) end, includeAll and "all" or player.UserId)
		playerSelectors[selector] = true
		local manual = makeTextBox(field, "", "أو اكتب UserId")
		return function()
			local typed = tonumber(manual.Text)
			if typed then
				return typed
			end
			return selector.value
		end
	elseif spec.type == "palmType" or spec.type == "shopItem" then
		local options = spec.options or {}
		local selector = makeSelector(field, function() return options end, nil)
		return function()
			return selector.value
		end
	elseif spec.type == "bool" then
		local state = spec.default == true
		local toggle = button("", Theme.Accent)
		toggle.Size = UDim2.new(1, 0, 0, 32)
		toggle.Parent = field
		local function refresh()
			toggle.Text = state and "مفعّل" or "متوقف"
			toggle.BackgroundColor3 = state and Theme.Accent or Theme.Card
			toggle.TextColor3 = state and Theme.Background or Theme.Text
		end
		toggle.Activated:Connect(function()
			state = not state
			refresh()
		end)
		refresh()
		return function()
			return state
		end
	else
		local box = makeTextBox(field, spec.default ~= nil and tostring(spec.default) or "", "")
		return function()
			return tonumber(box.Text)
		end
	end
end

------------------------------------------------------------------
-- بطاقة أمر
------------------------------------------------------------------
local function buildAction(action, order)
	local card = create("Frame", {
		BackgroundColor3 = Theme.Card,
		Size = UDim2.new(1, -4, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		Parent = content,
	}, {
		corner(8), padding(10),
		stroke(action.sensitive and Theme.Danger or Theme.AccentDark, 1),
		create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	local title = label(action.title, 16, action.sensitive and Theme.Danger or Theme.Accent, FONT_BOLD)
	title.LayoutOrder = 1
	title.Parent = card

	local readers = {}
	if #action.params > 0 then
		local grid = create("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 2,
			Parent = card,
		}, {
			create("UIGridLayout", {
				CellSize = UDim2.new(0.5, -6, 0, 96),
				CellPadding = UDim2.new(0, 8, 0, 6),
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		for _, spec in ipairs(action.params) do
			readers[spec.name] = buildField(grid, spec)
		end
	end

	local run = button("تنفيذ", action.sensitive and Theme.Danger or Theme.Accent)
	run.LayoutOrder = 3
	run.Parent = card

	local function execute(confirmed)
		if busy then return end
		busy = true
		run.AutoButtonColor = false
		run.Text = "..."
		local params = {}
		for name, read in pairs(readers) do
			params[name] = read()
		end
		local result = send({ action = action.id, params = params, confirm = confirmed == true })
		showResult(result.ok, result.message, result.text)
		run.Text = "تنفيذ"
		run.AutoButtonColor = true
		-- منع الضغط المتكرر بالخطأ
		task.delay(0.6, function()
			busy = false
		end)
	end

	run.Activated:Connect(function()
		if busy then return end
		if action.sensitive then
			askConfirm(("هل أنت متأكد من تنفيذ: %s؟"):format(action.title), function()
				execute(true)
			end)
		else
			execute(false)
		end
	end)
end

------------------------------------------------------------------
-- الأقسام
------------------------------------------------------------------
local tabButtons = {}

local function showSection(section)
	for _, child in ipairs(content:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for selector in pairs(playerSelectors) do
		playerSelectors[selector] = nil
	end
	for id, tab in pairs(tabButtons) do
		local active = id == section.id
		tab.BackgroundColor3 = active and Theme.Accent or Theme.Card
		tab.TextColor3 = active and Theme.Background or Theme.Text
	end
	for order, action in ipairs(section.actions) do
		buildAction(action, order)
	end
	content.CanvasPosition = Vector2.zero
end

local loaded = false

local function loadDefinitions()
	local result = send({ action = "getDefinitions" })
	if not result.ok or type(result.data) ~= "table" or type(result.data.sections) ~= "table" then
		showResult(false, result.message or "تعذّر تحميل اللوحة")
		return false
	end
	for order, section in ipairs(result.data.sections) do
		local tab = create("TextButton", {
			Size = UDim2.new(1, 0, 0, 38),
			BackgroundColor3 = Theme.Card,
			Text = section.title,
			TextColor3 = Theme.Text,
			TextSize = 14,
			Font = FONT_BOLD,
			TextWrapped = true,
			LayoutOrder = order,
			Parent = tabs,
		}, { corner(6) })
		tabButtons[section.id] = tab
		tab.Activated:Connect(function()
			showSection(section)
		end)
	end
	if result.data.sections[1] then
		showSection(result.data.sections[1])
	end
	return true
end

------------------------------------------------------------------
-- حالة المضاعف في أعلى اللوحة (من خصائص PalmGameState المشتركة)
------------------------------------------------------------------
local gameState = ReplicatedStorage:WaitForChild(SharedConfig.GameStateFolder, 30)

local function updateBoostLabel()
	if not gameState then return end
	local multiplier = gameState:GetAttribute("MoneyBoost") or 1
	local endsAt = gameState:GetAttribute("MoneyBoostEndsAt") or 0
	local remaining = endsAt - Workspace:GetServerTimeNow()
	if multiplier > 1 and remaining > 0 then
		local m = math.floor(remaining / 60)
		local s = math.floor(remaining % 60)
		boostLabel.Text = ("مضاعف ×%s: %d:%02d"):format(tostring(multiplier), m, s)
		boostLabel.TextColor3 = Theme.Success
	else
		boostLabel.Text = "المضاعف متوقف"
		boostLabel.TextColor3 = Theme.SubText
	end
end

task.spawn(function()
	while gui.Parent do
		if main.Visible then
			updateBoostLabel()
		end
		task.wait(1)
	end
end)

------------------------------------------------------------------
-- فتح / إغلاق
------------------------------------------------------------------
local function setOpen(open)
	if open then
		main.Visible = true
		updateScale()
		updateBoostLabel()
		local target = uiScale.Scale
		uiScale.Scale = target * 0.9
		TweenService:Create(uiScale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = target }):Play()
		if not loaded then
			loaded = loadDefinitions()
		end
	else
		main.Visible = false
		confirmFrame.Visible = false
		pendingConfirm = nil
	end
end

openButton.Activated:Connect(function()
	setOpen(not main.Visible)
end)
closeButton.Activated:Connect(function()
	setOpen(false)
end)

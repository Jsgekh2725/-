--[[
	UiAnim  (ModuleScript)  ← جديد
	المكان: ReplicatedStorage > SharedModules > UiAnim

	أنميشن واجهات مشترك للعميل (حتى لا يتكرر نفس الكود في كل واجهة):
		• remember / restore / setHidden : حفظ شفافية العنصر الأصلية وإرجاعها.
		• tween(instance, time, toHidden) : ظهور / اختفاء تدريجي للقيم الأصلية.
		• typewrite(label, text, opts)    : كتابة النص حرفاً حرفاً (يدعم العربية).
		• fadeOutTree(root, time)         : اختفاء تدريجي لعنصر وكل ما بداخله ثم إرجاع التصميم.
]]

local TweenService = game:GetService("TweenService")

local UiAnim = {}

local originals = setmetatable({}, { __mode = "k" })

local function collectProps(instance)
	local data = { position = nil, props = {}, strokes = {} }
	if instance:IsA("GuiObject") then
		data.position = instance.Position
		data.props.BackgroundTransparency = instance.BackgroundTransparency
	end
	if instance:IsA("TextLabel") or instance:IsA("TextButton") or instance:IsA("TextBox") then
		data.props.TextTransparency = instance.TextTransparency
		data.props.TextStrokeTransparency = instance.TextStrokeTransparency
	end
	if instance:IsA("ImageButton") or instance:IsA("ImageLabel") then
		data.props.ImageTransparency = instance.ImageTransparency
	end
	for _, child in ipairs(instance:GetChildren()) do
		if child:IsA("UIStroke") then
			data.strokes[child] = child.Transparency
		end
	end
	return data
end

-- يحفظ القيم الأصلية مرة واحدة (قبل أي أنميشن)
function UiAnim.remember(instance)
	if instance and not originals[instance] then
		originals[instance] = collectProps(instance)
	end
end

function UiAnim.getOriginalPosition(instance)
	local data = originals[instance]
	return data and data.position
end

function UiAnim.setHidden(instance)
	local data = originals[instance]
	if not data then return end
	for prop in pairs(data.props) do
		instance[prop] = 1
	end
	for strokeObject in pairs(data.strokes) do
		if strokeObject.Parent then strokeObject.Transparency = 1 end
	end
end

function UiAnim.restore(instance)
	local data = originals[instance]
	if not data then return end
	for prop, value in pairs(data.props) do
		instance[prop] = value
	end
	for strokeObject, value in pairs(data.strokes) do
		if strokeObject.Parent then strokeObject.Transparency = value end
	end
	if data.position then
		instance.Position = data.position
	end
end

-- toHidden = true: اختفاء تدريجي، وإلا ظهور تدريجي للقيم الأصلية
function UiAnim.tween(instance, duration, toHidden)
	local data = originals[instance]
	if not data then return end
	local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local goal = {}
	for prop, value in pairs(data.props) do
		goal[prop] = toHidden and 1 or value
	end
	if data.position and not toHidden then
		goal.Position = data.position
	end
	TweenService:Create(instance, info, goal):Play()
	for strokeObject, value in pairs(data.strokes) do
		if strokeObject.Parent then
			TweenService:Create(strokeObject, info, { Transparency = toHidden and 1 or value }):Play()
		end
	end
end

------------------------------------------------------------------
-- كتابة النص حرفاً حرفاً
-- opts.totalTime : مدة الكتابة كاملة (مثلاً ثانيتان)  أو  opts.charDelay : زمن كل حرف
-- opts.isCurrent : دالة تعيد false لإلغاء الكتابة (فتح جديد / إغلاق)
-- يعيد false إذا أُلغيت قبل اكتمالها
------------------------------------------------------------------
function UiAnim.countGraphemes(text)
	local count = 0
	local ok = pcall(function()
		for _ in utf8.graphemes(text) do
			count += 1
		end
	end)
	if not ok then
		return utf8.len(text) or #text
	end
	return count
end

function UiAnim.typewrite(label, text, opts)
	opts = opts or {}
	local isCurrent = opts.isCurrent or function() return true end
	label.Text = text
	label.MaxVisibleGraphemes = 0
	local total = UiAnim.countGraphemes(text)
	if total == 0 then
		label.MaxVisibleGraphemes = -1
		return true
	end

	local duration = opts.totalTime or (total * (opts.charDelay or 0.035))
	duration = math.min(duration, opts.maxTime or 6)
	local started = os.clock()
	while true do
		task.wait()
		if not isCurrent() then
			return false
		end
		local progress = math.clamp((os.clock() - started) / math.max(duration, 0.01), 0, 1)
		label.MaxVisibleGraphemes = math.floor(progress * total)
		if progress >= 1 then
			break
		end
	end
	label.MaxVisibleGraphemes = -1
	return true
end

------------------------------------------------------------------
-- اختفاء تدريجي لعنصر وكل ما بداخله، ثم إخفاؤه وإرجاع قيمه الأصلية
------------------------------------------------------------------
function UiAnim.fadeOutTree(root, duration, onDone)
	local items = { root }
	for _, descendant in ipairs(root:GetDescendants()) do
		if descendant:IsA("GuiObject") then
			table.insert(items, descendant)
		end
	end
	local snapshots = {}
	local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, item in ipairs(items) do
		local data = collectProps(item)
		snapshots[item] = data
		local goal = {}
		for prop in pairs(data.props) do
			goal[prop] = 1
		end
		TweenService:Create(item, info, goal):Play()
		for strokeObject in pairs(data.strokes) do
			TweenService:Create(strokeObject, info, { Transparency = 1 }):Play()
		end
	end
	task.delay(duration, function()
		if root.Parent then
			root.Visible = false
		end
		for item, data in pairs(snapshots) do
			if item.Parent then
				for prop, value in pairs(data.props) do
					item[prop] = value
				end
				for strokeObject, value in pairs(data.strokes) do
					if strokeObject.Parent then strokeObject.Transparency = value end
				end
			end
		end
		if onDone then onDone() end
	end)
end

return UiAnim

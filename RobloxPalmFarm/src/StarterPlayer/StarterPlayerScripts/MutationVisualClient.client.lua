--[[
	MutationVisualClient  (LocalScript)  ← جديد
	المكان: StarterPlayer > StarterPlayerScripts > MutationVisualClient

	تلوين تمر "رينبو" بألوان قوس قزح بشكل مستمر وناعم (عرض فقط):
		• السيرفر يضع الوسم PF_Rainbow على موديل التمر والأداة (CollectionService).
		• حلقة واحدة فقط لكل التمور، تُحدَّث 20 مرة في الثانية بانتقال تدريجي للألوان
		  (Hue يتحرك ببطء + تغيّر خفيف في التشبع لألوان متنوعة)، بدون تغييرات مفاجئة.
		• التمور البعيدة عن الكاميرا أو الموجودة داخل الحقيبة لا تُحدَّث (توفير الأداء).
		• كل تمرة تبدأ من لون مختلف عشوائياً حتى لا تتطابق كلها.
	التلوين محلي عند كل لاعب، فلا يرسل السيرفر أي تحديثات ألوان عبر الشبكة.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SharedConfig = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("SharedConfig"))
local Settings = SharedConfig.Mutations

local entries = {} -- [instance] = { parts = {}, offset, speed, connections }
local random = Random.new()

local function collectParts(entry, root)
	entry.parts = {}
	for _, descendant in ipairs(root:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant.Transparency < 1 then
			table.insert(entry.parts, descendant)
		end
	end
end

local function track(instance)
	if entries[instance] then return end
	local entry = {
		parts = {},
		offset = random:NextNumber(),
		speed = random:NextNumber(0.85, 1.15),
		connections = {},
	}
	collectParts(entry, instance)
	-- أجزاء الأداة قد تصل بعد الوسم
	table.insert(entry.connections, instance.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("BasePart") then
			collectParts(entry, instance)
		end
	end))
	entries[instance] = entry
end

local function untrack(instance)
	local entry = entries[instance]
	if not entry then return end
	for _, connection in ipairs(entry.connections) do
		connection:Disconnect()
	end
	entries[instance] = nil
end

for _, instance in ipairs(CollectionService:GetTagged(Settings.RainbowTag)) do
	track(instance)
end
CollectionService:GetInstanceAddedSignal(Settings.RainbowTag):Connect(track)
CollectionService:GetInstanceRemovedSignal(Settings.RainbowTag):Connect(untrack)

local interval = 1 / Settings.RainbowUpdateRate
local accumulated = 0

RunService.Heartbeat:Connect(function(deltaTime)
	accumulated += deltaTime
	if accumulated < interval then
		return
	end
	accumulated = 0
	if next(entries) == nil then
		return
	end

	local camera = Workspace.CurrentCamera
	local cameraPosition = camera and camera.CFrame.Position
	local t = os.clock()

	for instance, entry in pairs(entries) do
		if not instance.Parent then
			untrack(instance)
		elseif instance:IsDescendantOf(Workspace) and #entry.parts > 0 then
			local first = entry.parts[1]
			local near = not cameraPosition or (first.Position - cameraPosition).Magnitude <= Settings.RainbowMaxDistance
			if near then
				local hue = (t * entry.speed / Settings.RainbowCycle + entry.offset) % 1
				local saturation = 0.72 + 0.13 * math.sin(t * 0.7 + entry.offset * 6.28)
				local color = Color3.fromHSV(hue, saturation, 1)
				for _, part in ipairs(entry.parts) do
					part.Color = color
				end
			end
		end
	end
end)

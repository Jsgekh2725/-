# التحديث السادس – كل السكربتات الجديدة والمعدّلة (كود كامل)

انسخ كل سكربت كاملاً واستبدل القديم بنفس الاسم والمكان. السكربتات غير المذكورة هنا لم تتغير.

⚠️ `OwnerPanelClient` هو **LocalScript داخل ServerStorage** (وليس StarterGui) حتى لا يصل إلا للأونر.

---

## 1. DateMutations (جديد)
📍 `ServerScriptService > Modules > DateMutations` **(ModuleScript)**

```lua
--[[
	DateMutations  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > DateMutations

	تطويرات التمر النادرة (إعدادات + منطق، السيرفر فقط):
		• Gold    (قولد) : احتمال 15%  ← سعر التمرة × 1.5  ← لون ذهبي + لمعان + ضوء خفيف.
		• Rainbow (رينبو): احتمال 5%   ← سعر التمرة × 5    ← ألوان قوس قزح تتغير بنعومة
		  (التلوين المستمر يتم عند العميل في MutationVisualClient حتى لا يضغط على السيرفر).
		• الباقي (80%) تمر عادي.

	القواعد:
		• التطوير يُحدَّد عشوائياً في السيرفر مرة واحدة عند إنشاء الحبة (roll)، ولا يتغير.
		• لا يمكن للحبة أن تحصل على تطويرين معاً.
		• يُحفظ مع الحبة في DataStore (الحقل m)، ومع الأداة في inventory بمفتاح خاص.
		• الأداة المطوّرة لها اسم خاص: "<اسم أداة التمر> (قولد)" / "(رينبو)"
		  وتُنسخ من قالب أداة التمر العادية (لا حاجة لأدوات جديدة في ServerStorage).
		• السعر يُحسب في السيرفر فقط: سعر النوع العشوائي × المضاعف.

	لإضافة تطوير جديد مستقبلاً: أضف جدولاً في DateMutations.Types وأضف اسمه في Order.
	لوحة الأونر تستطيع تغيير الاحتمالات أو إيقاف التطويرات مؤقتاً (للسيرفر الحالي فقط).
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PalmTypes = require(script.Parent.PalmTypes)
local SharedConfig = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("SharedConfig"))

local DateMutations = {}

-- اسم الخاصية على موديل التمر والأداة (للعرض عند العميل فقط؛ السيرفر يعتمد على بياناته)
DateMutations.Attribute = SharedConfig.Mutations.Attribute
DateMutations.RainbowTag = SharedConfig.Mutations.RainbowTag

-- ترتيب الفحص عند السحب العشوائي (الأندر أولاً)
DateMutations.Order = { "Rainbow", "Gold" }

DateMutations.Types = {
	Gold = {
		id          = "Gold",
		displayName = "قولد",
		chance      = 15,    -- نسبة مئوية
		multiplier  = 1.5,
		toolSuffix  = " (قولد)",
		saveSuffix  = "_gold",  -- مفتاح الحفظ = مفتاح التمر + هذا (لا تغيّره بعد النشر)
		color       = Color3.fromRGB(255, 196, 40),
		material    = Enum.Material.Foil,
		reflectance = 0.15,
		sparkle     = { color = Color3.fromRGB(255, 225, 120), rate = 4 },
		light       = { color = Color3.fromRGB(255, 200, 80), brightness = 0.8, range = 5 },
	},
	Rainbow = {
		id          = "Rainbow",
		displayName = "رينبو",
		chance      = 5,
		multiplier  = 5,
		toolSuffix  = " (رينبو)",
		saveSuffix  = "_rainbow",
		color       = Color3.fromRGB(255, 80, 80), -- لون البداية فقط (العميل يغيّره باستمرار)
		material    = Enum.Material.SmoothPlastic,
		reflectance = 0.05,
		sparkle     = { rainbow = true, rate = 3 },
		light       = nil,
	},
}

-- حالة التشغيل (تتحكم بها لوحة الأونر للسيرفر الحالي فقط)
DateMutations.Enabled = true

local random = Random.new()

------------------------------------------------------------------
-- السحب العشوائي (السيرفر فقط)
------------------------------------------------------------------
function DateMutations.roll()
	if not DateMutations.Enabled then
		return nil
	end
	local value = random:NextNumber() * 100
	local cumulative = 0
	for _, id in ipairs(DateMutations.Order) do
		local def = DateMutations.Types[id]
		cumulative += math.max(0, def.chance)
		if value < cumulative then
			return id
		end
	end
	return nil
end

-- قيمة محفوظة → تطوير صالح أو nil (تمر عادي)
function DateMutations.sanitize(value)
	if type(value) == "string" and DateMutations.Types[value] then
		return value
	end
	return nil
end

function DateMutations.get(id)
	return id and DateMutations.Types[id] or nil
end

function DateMutations.getMultiplier(id)
	local def = DateMutations.get(id)
	return def and def.multiplier or 1
end

function DateMutations.getDisplayName(id)
	local def = DateMutations.get(id)
	return def and def.displayName or "عادي"
end

------------------------------------------------------------------
-- الاحتمالات (لوحة الأونر). المجموع لا يتجاوز 100%.
------------------------------------------------------------------
function DateMutations.setChance(id, percent)
	local def = DateMutations.Types[id]
	percent = tonumber(percent)
	if not def or not percent or percent ~= percent then
		return false, "قيمة غير صالحة"
	end
	percent = math.clamp(percent, 0, 100)
	local others = 0
	for otherId, other in pairs(DateMutations.Types) do
		if otherId ~= id then
			others += other.chance
		end
	end
	if others + percent > 100 then
		return false, "مجموع الاحتمالات لا يمكن أن يتجاوز 100%"
	end
	def.chance = percent
	return true
end

function DateMutations.setEnabled(enabled)
	DateMutations.Enabled = enabled == true
end

------------------------------------------------------------------
-- أسماء الأدوات ومفاتيح الحفظ
------------------------------------------------------------------
function DateMutations.getToolName(typeDef, id)
	local def = DateMutations.get(id)
	if not typeDef or type(typeDef.dateTool) ~= "string" then
		return nil
	end
	if not def then
		return typeDef.dateTool
	end
	return typeDef.dateTool .. def.toolSuffix
end

function DateMutations.getSaveKey(typeDef, id)
	local def = DateMutations.get(id)
	if not def then
		return typeDef.dateKey
	end
	return typeDef.dateKey .. def.saveSuffix
end

-- اسم أداة → نوع النخلة + التطوير (للبيع). يعيد nil إذا لم تكن أداة تمر.
local byToolName = {}
for _, typeDef in ipairs(PalmTypes.getPlantable()) do
	byToolName[typeDef.dateTool] = { def = typeDef, mutation = nil }
	for id in pairs(DateMutations.Types) do
		byToolName[DateMutations.getToolName(typeDef, id)] = { def = typeDef, mutation = id }
	end
end

function DateMutations.parseDateTool(toolName)
	local entry = byToolName[toolName]
	if entry then
		return entry.def, entry.mutation
	end
	return nil, nil
end

------------------------------------------------------------------
-- المظهر (يُطبَّق في السيرفر على موديل التمر في العالم وعلى الأداة)
------------------------------------------------------------------
local function isVisiblePart(part)
	return part:IsA("BasePart") and part.Transparency < 1
end

local function makeSparkle(parent, settings)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "PF_MutationSparkle"
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Rate = settings.rate or 3
	emitter.Lifetime = NumberRange.new(0.6, 1)
	emitter.Speed = NumberRange.new(0.3, 0.8)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	if settings.rainbow then
		emitter.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
			ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 80)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 255, 120)),
			ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 160, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 90, 255)),
		})
	else
		emitter.Color = ColorSequence.new(settings.color)
	end
	emitter.Parent = parent
	return emitter
end

-- root: موديل التمر أو الأداة. يغيّر النسخة فقط (وليس القالب في ServerStorage).
function DateMutations.applyVisual(root, id)
	local def = DateMutations.get(id)
	if not root or not def then
		return
	end
	root:SetAttribute(DateMutations.Attribute, def.id)

	local largest, largestSize = nil, -1
	for _, descendant in ipairs(root:GetDescendants()) do
		if isVisiblePart(descendant) then
			descendant.Color = def.color
			descendant.Material = def.material
			descendant.Reflectance = def.reflectance
			if descendant:IsA("MeshPart") then
				-- النسيج يغطي اللون، فنزيله حتى يظهر لون التطوير
				descendant.TextureID = ""
			end
			local size = descendant.Size.X * descendant.Size.Y * descendant.Size.Z
			if size > largestSize then
				largest, largestSize = descendant, size
			end
		elseif descendant:IsA("SpecialMesh") then
			descendant.TextureId = ""
		elseif descendant:IsA("SurfaceAppearance") then
			descendant:Destroy()
		end
	end

	if largest then
		if def.sparkle then
			makeSparkle(largest, def.sparkle)
		end
		if def.light then
			local light = Instance.new("PointLight")
			light.Name = "PF_MutationLight"
			light.Color = def.light.color
			light.Brightness = def.light.brightness
			light.Range = def.light.range
			light.Shadows = false
			light.Parent = largest
		end
	end

	if def.id == "Rainbow" then
		CollectionService:AddTag(root, DateMutations.RainbowTag)
	end

	if root:IsA("Tool") then
		root.ToolTip = ("%s ×%s"):format(def.displayName, tostring(def.multiplier))
	end
end

return DateMutations
```

---

## 2. LiveSettings (جديد)
📍 `ServerScriptService > Modules > LiveSettings` **(ModuleScript)**

```lua
--[[
	LiveSettings  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > LiveSettings

	إعدادات تتغير أثناء اللعب (تتحكم بها لوحة الأونر، للسيرفر الحالي فقط ولا تُحفظ):
		• GrowthSpeed : سرعة نمو النخيل والتمر (1 = طبيعي، 2 = أسرع مرتين).
		  تُطبَّق على المؤقتات الجديدة فقط (النمو الجاري يكمل بمدته المحفوظة).
		• مضاعف الأموال (×2 افتراضياً) لمدة بالدقائق، ويتوقف تلقائياً عند انتهاء المدة.
		  يُطبَّق على أرباح بيع التمر فقط، ولا يضاعف أوامر الإدارة أو المكافآت.

	المزامنة مع كل اللاعبين: خصائص على ReplicatedStorage > PalmGameState
		MoneyBoost        المضاعف الحالي (1 = متوقف)
		MoneyBoostEndsAt  وقت الانتهاء بساعة Workspace:GetServerTimeNow()
		GrowthSpeed       سرعة النمو الحالية
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SharedConfig = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("SharedConfig"))

local LiveSettings = {}

LiveSettings.GrowthSpeedLimits = { min = 0.25, max = 20 }
LiveSettings.BoostMultiplier = 2
LiveSettings.BoostMaxMinutes = 1440 -- 24 ساعة

local growthSpeed = 1
local boost = { multiplier = 1, endsAt = 0, token = 0 }
local stateFolder
local listeners = {}

local function publish()
	if not stateFolder then return end
	stateFolder:SetAttribute("MoneyBoost", boost.multiplier)
	stateFolder:SetAttribute("MoneyBoostEndsAt", boost.endsAt)
	stateFolder:SetAttribute("GrowthSpeed", growthSpeed)
end

local function fire(event)
	for _, callback in ipairs(listeners) do
		task.spawn(callback, event)
	end
end

-- callback(event) حيث event = "boostStarted" / "boostEnded"
function LiveSettings.onChanged(callback)
	table.insert(listeners, callback)
end

------------------------------------------------------------------
-- سرعة النمو
------------------------------------------------------------------
function LiveSettings.getGrowthSpeed()
	return growthSpeed
end

function LiveSettings.setGrowthSpeed(value)
	value = tonumber(value)
	if not value or value ~= value then
		return false
	end
	growthSpeed = math.clamp(value, LiveSettings.GrowthSpeedLimits.min, LiveSettings.GrowthSpeedLimits.max)
	publish()
	return true, growthSpeed
end

-- مدة بعد تطبيق السرعة
function LiveSettings.scaleDuration(seconds)
	return seconds / growthSpeed
end

------------------------------------------------------------------
-- مضاعف الأموال
------------------------------------------------------------------
local function now()
	return Workspace:GetServerTimeNow()
end

function LiveSettings.getMoneyMultiplier()
	if boost.multiplier > 1 and now() < boost.endsAt then
		return boost.multiplier
	end
	return 1
end

function LiveSettings.getBoostInfo()
	local active = LiveSettings.getMoneyMultiplier() > 1
	return {
		active     = active,
		multiplier = active and boost.multiplier or 1,
		remaining  = active and math.max(0, boost.endsAt - now()) or 0,
	}
end

function LiveSettings.stopMoneyBoost()
	local wasActive = LiveSettings.getMoneyMultiplier() > 1
	boost.token += 1
	boost.multiplier = 1
	boost.endsAt = 0
	publish()
	if wasActive then
		fire("boostEnded")
	end
	return wasActive
end

function LiveSettings.startMoneyBoost(minutes, multiplier)
	minutes = tonumber(minutes)
	if not minutes or minutes ~= minutes or minutes <= 0 then
		return false
	end
	minutes = math.min(minutes, LiveSettings.BoostMaxMinutes)
	boost.token += 1
	local token = boost.token
	boost.multiplier = math.max(1, tonumber(multiplier) or LiveSettings.BoostMultiplier)
	boost.endsAt = now() + minutes * 60
	publish()
	fire("boostStarted")

	-- إيقاف تلقائي عند انتهاء المدة
	task.delay(minutes * 60, function()
		if boost.token == token then
			LiveSettings.stopMoneyBoost()
		end
	end)
	return true
end

function LiveSettings.init()
	stateFolder = ReplicatedStorage:FindFirstChild(SharedConfig.GameStateFolder)
	if not stateFolder then
		stateFolder = Instance.new("Folder")
		stateFolder.Name = SharedConfig.GameStateFolder
		stateFolder.Parent = ReplicatedStorage
	end
	publish()
end

return LiveSettings
```

---

## 3. PromptTeleportConfig (جديد)
📍 `ServerScriptService > Modules > PromptTeleportConfig` **(ModuleScript)**

```lua
--[[
	PromptTeleportConfig  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > PromptTeleportConfig

	أزرار الانتقال عبر ProximityPrompt (السيرفر فقط). كل عنصر في List:
		id          معرّف ثابت يُحفظ في DataStore (لا تغيّره بعد النشر)
		partName    البارت في Workspace الذي يحتوي الزر
		promptName  اسم ProximityPrompt داخل البارت
		targetName  البارت الذي يُنقل اللاعب فوقه
		cost        سعر فتح الميزة مرة واحدة (0 = مجاني بدون واجهة)
		gui         "TeleportBuy" = تفتح واجهة الدفع JzrGui قبل الشراء (للأزرار المدفوعة)

	لإضافة زر انتقال جديد: أضف جدولاً في List فقط.
]]

local PromptTeleportConfig = {}

PromptTeleportConfig.List = {
	{
		id         = "tp1",
		partName   = "TleProPart1",
		promptName = "TlePro1",
		targetName = "JzrPartTle1",
		cost       = 15000,
		gui        = "TeleportBuy",
	},
	{
		id         = "tp2",
		partName   = "TleProPart2",
		promptName = "TlePro2",
		targetName = "JzrPartTle2",
		cost       = 0,
		gui        = nil,
	},
}

PromptTeleportConfig.Cooldown       = 2    -- ثوانٍ بين كل انتقال (منع الضغط المتكرر)
PromptTeleportConfig.BuyCooldown    = 1    -- تهدئة طلب الشراء
PromptTeleportConfig.MaxDistance    = 25   -- أقصى مسافة بين اللاعب وبارت الزر لقبول الطلب
PromptTeleportConfig.ExtraHeight    = 0.5  -- ارتفاع بسيط فوق سطح بارت الوصول
PromptTeleportConfig.SaveSection    = "promptTeleports" -- اسم قسم الحفظ (لا تغيّره بعد النشر)

return PromptTeleportConfig
```

---

## 4. PromptTeleportService (جديد)
📍 `ServerScriptService > Modules > PromptTeleportService` **(ModuleScript)**

```lua
--[[
	PromptTeleportService  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > PromptTeleportService

	الانتقال عبر ProximityPrompt (الإعدادات في PromptTeleportConfig):
		• TlePro1 (داخل TleProPart1) : ميزة مدفوعة 15,000 فلوس مرة واحدة.
			- لم يشترِ بعد → يطلب السيرفر فتح واجهة JzrGui (OpenGui: "TeleportBuy").
			- JzrButt1 → RemoteEvent "BuyTeleport" (يرسل المعرّف فقط) → السيرفر يتحقق من
			  القرب والرصيد ويخصم مرة واحدة، يحفظ الشراء، ثم يغلق الواجهة (OpenGui: "TeleportBought").
			- اشترى → ينتقل مباشرة فوق JzrPartTle1 بدون واجهة.
		• TlePro2 (داخل TleProPart2) : انتقال مجاني مباشرة فوق JzrPartTle2.

	الحماية:
		• الحدث يأتي من ProximityPrompt.Triggered (حدث سيرفر)، مع فحص المسافة من بارت الزر.
		• تهدئة لكل لاعب لمنع الضغط المتكرر أو النقل السريع.
		• الشراء: معرّف صالح ومدفوع، غير مملوك مسبقاً، الفحص والخصم في خطوة واحدة.
		• النقل المدفوع لا يتم إلا إذا كانت الميزة محفوظة كمملوكة في بيانات اللاعب.
		• موضع الوصول يُحسب من حجم الشخصية الفعلي (R6 و R15) فوق سطح البارت.
	الحفظ: قسم "promptTeleports" = { owned = { tp1 = true } }
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local RateLimiter = require(script.Parent.RateLimiter)
local PromptTeleportConfig = require(script.Parent.PromptTeleportConfig)
local DataService = require(script.Parent.DataService)
local MoneyService = require(script.Parent.MoneyService)
local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local NumberFormat = require(SharedModules:WaitForChild("NumberFormat"))

local PromptTeleportService = {}

local teleportLimiter = RateLimiter.new(PromptTeleportConfig.Cooldown)
local buyLimiter = RateLimiter.new(PromptTeleportConfig.BuyCooldown)

local entriesById = {}
for _, entry in ipairs(PromptTeleportConfig.List) do
	entriesById[entry.id] = entry
end

local owned = {}     -- [userId] = { [id] = true }
local partCache = {} -- [name] = BasePart

------------------------------------------------------------------
-- أدوات مساعدة
------------------------------------------------------------------
local function findPart(name)
	local cached = partCache[name]
	if cached and cached.Parent and cached:IsDescendantOf(Workspace) then
		return cached
	end
	local found = Util.findWorkspaceDescendant(name, "BasePart")
	partCache[name] = found
	return found
end

local function isNear(player, entry)
	local _, _, root = Util.getCharacterParts(player)
	local part = findPart(entry.partName)
	if not root or not part then
		return false
	end
	return (part.Position - root.Position).Magnitude <= PromptTeleportConfig.MaxDistance
end

local function ownsEntry(player, entry)
	if entry.cost <= 0 then
		return true
	end
	local list = owned[player.UserId]
	return list ~= nil and list[entry.id] == true
end

------------------------------------------------------------------
-- النقل فوق سطح البارت (R6 و R15)
------------------------------------------------------------------
local function teleportAbove(player, target)
	local character, humanoid, root = Util.getCharacterParts(player)
	if not character or humanoid.Health <= 0 then
		return false, "شخصيتك غير جاهزة"
	end

	-- النزول من أي مقعد قبل النقل
	if humanoid.Sit then
		humanoid.Sit = false
	end
	if humanoid.SeatPart then
		local weld = humanoid.SeatPart:FindFirstChild("SeatWeld")
		if weld then weld:Destroy() end
	end

	-- getStandCFrame: أعلى سطح البارت + المسافة الحقيقية بين مركز الشخصية وقدميها
	local destination = Util.getStandCFrame(target, character, humanoid, root, PromptTeleportConfig.ExtraHeight)
	local _, yaw = root.CFrame:ToOrientation()

	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	character:PivotTo(CFrame.new(destination.Position) * CFrame.Angles(0, yaw, 0))
	return true
end

local function doTeleport(player, entry)
	local target = findPart(entry.targetName)
	if not target then
		warn(("[PromptTeleportService] البارت %s غير موجود في Workspace"):format(entry.targetName))
		return false, "نقطة الانتقال غير متاحة حالياً"
	end
	return teleportAbove(player, target)
end

------------------------------------------------------------------
-- الضغط على ProximityPrompt
------------------------------------------------------------------
local function onPromptTriggered(player, entry)
	if not DataService.isReady(player) then
		Remotes.notify(player, "جاري تحميل بياناتك، انتظر لحظة")
		return
	end
	if not isNear(player, entry) then
		return
	end

	-- لم يشترِ الميزة بعد: واجهة الدفع
	if not ownsEntry(player, entry) then
		if entry.gui then
			Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds[entry.gui], entry.id)
		end
		return
	end

	local allowed = teleportLimiter:tryUse(player)
	if not allowed then
		return
	end
	local ok, message = doTeleport(player, entry)
	if not ok and message then
		Remotes.notify(player, message)
	end
end

------------------------------------------------------------------
-- شراء الميزة (JzrButt1)
------------------------------------------------------------------
function PromptTeleportService.buy(player, id)
	if type(id) ~= "string" or #id > 32 then
		return false, "طلب غير صالح"
	end
	local entry = entriesById[id]
	if not entry or entry.cost <= 0 then
		return false, "طلب غير صالح"
	end

	local allowed = buyLimiter:tryUse(player)
	if not allowed then
		return false, nil
	end
	if not DataService.isReady(player) or not MoneyService.isTracking(player) or not owned[player.UserId] then
		return false, "جاري تحميل بياناتك، انتظر لحظة"
	end
	if ownsEntry(player, entry) then
		-- مشتراة مسبقاً: لا دفع مرة ثانية
		Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.TeleportBought, entry.id)
		return false, "تملك هذه الميزة بالفعل"
	end
	if not isNear(player, entry) then
		return false, "يجب أن تكون عند زر الانتقال"
	end

	-- الفحص والخصم في خطوة واحدة (بدون أي انتظار قبلها)
	local spent = MoneyService.trySpend(player, entry.cost)
	if not spent then
		return false, ("فلوسك غير كافية! تحتاج %s فلوس"):format(NumberFormat.abbreviate(entry.cost))
	end

	owned[player.UserId][entry.id] = true
	DataService.requestSave(player)
	Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.TeleportBought, entry.id)
	return true, "تم فتح ميزة الانتقال! اضغط الزر مرة أخرى للانتقال"
end

------------------------------------------------------------------
-- ربط الأزرار (ولو أُضيفت للماب لاحقاً)
------------------------------------------------------------------
local function tryBind(entry)
	local part = findPart(entry.partName)
	local prompt = part and part:FindFirstChild(entry.promptName, true)
	if not prompt or not prompt:IsA("ProximityPrompt") then
		return false
	end
	if prompt:GetAttribute("PF_TeleportBound") then
		return true
	end
	prompt:SetAttribute("PF_TeleportBound", true)
	prompt.Triggered:Connect(function(player)
		local ok, err = pcall(onPromptTriggered, player, entry)
		if not ok then
			warn("[PromptTeleportService] خطأ: " .. tostring(err))
		end
	end)
	return true
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function PromptTeleportService.init()
	DataService.registerSection(PromptTeleportConfig.SaveSection, {
		setup = function(player, saved)
			local list = {}
			if type(saved) == "table" and type(saved.owned) == "table" then
				for id, value in pairs(saved.owned) do
					if value == true and entriesById[id] then
						list[id] = true
					end
				end
			end
			owned[player.UserId] = list
		end,
		getForSave = function(player)
			local list = owned[player.UserId]
			if not list then return nil end
			local copy = {}
			for id in pairs(list) do
				copy[id] = true
			end
			return { owned = copy }
		end,
		cleanup = function(player)
			owned[player.UserId] = nil
		end,
	})

	local pending = {}
	for _, entry in ipairs(PromptTeleportConfig.List) do
		if not tryBind(entry) then
			pending[entry] = true
			warn(("[PromptTeleportService] لم يتم العثور على %s > %s، سيتم الربط عند إضافته"):format(entry.partName, entry.promptName))
		end
		if not findPart(entry.targetName) then
			warn(("[PromptTeleportService] البارت %s غير موجود في Workspace"):format(entry.targetName))
		end
	end
	if next(pending) then
		Workspace.DescendantAdded:Connect(function(descendant)
			if not next(pending) then return end
			for entry in pairs(pending) do
				if descendant.Name == entry.promptName or descendant.Name == entry.partName then
					task.defer(function()
						if pending[entry] and tryBind(entry) then
							pending[entry] = nil
						end
					end)
				end
			end
		end)
	end

	-- buy لا تحتوي أي انتظار، فلا يمكن لطلبين متزامنين الخصم مرتين
	Remotes.get(RemoteNames.BuyTeleport).OnServerEvent:Connect(function(player, id)
		local ok, result, message = pcall(PromptTeleportService.buy, player, id)
		if not ok then
			warn("[PromptTeleportService] خطأ: " .. tostring(result))
			Remotes.notify(player, "حدث خطأ أثناء الشراء")
			return
		end
		if message then
			Remotes.notify(player, message)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		teleportLimiter:clear(player)
		buyLimiter:clear(player)
	end)
end

-- للوحة الأونر مستقبلاً: هل يملك اللاعب الميزة؟
function PromptTeleportService.owns(player, id)
	local entry = entriesById[id]
	return entry ~= nil and ownsEntry(player, entry)
end

return PromptTeleportService
```

---

## 5. OwnerConfig (جديد)
📍 `ServerScriptService > Modules > OwnerConfig` **(ModuleScript)**

```lua
--[[
	OwnerConfig  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > OwnerConfig

	إعدادات لوحة تحكم الأونر وصلاحياتها (السيرفر فقط، لا يصل للاعبين):
		• OwnerUsernames : اسم حساب الأونر. السيرفر يحوّله إلى UserId الحقيقي من Roblox
		  (Players:GetUserIdFromNameAsync) عند التشغيل، والتحقق في كل طلب يتم بالـ UserId فقط.
		• OwnerUserIds   : UserId ثابت (اختياري). إذا كتبته هنا يُعتمد مباشرة بدون أي بحث،
		  وهو الأفضل لأنه لا يتأثر بتغيير اسم الحساب.
		• Sections : أقسام اللوحة والأوامر. الواجهة تُبنى تلقائياً من هذا الجدول،
		  وكل أمر له دالة تنفيذ بنفس الاسم في OwnerPanelService (Handlers).

	لإضافة صلاحية جديدة مستقبلاً:
		1) أضف عنصراً في القسم المناسب هنا (id, title, params ...).
		2) أضف دالة بنفس الـ id في Handlers داخل OwnerPanelService.
	لا حاجة لتعديل الواجهة.

	أنواع الحقول (params.type):
		"players"  لاعب من القائمة أو "جميع اللاعبين" (أو UserId مكتوب يدوياً)
		"player"   لاعب واحد من القائمة (أو UserId مكتوب يدوياً)
		"palmType" نوع نخلة/بذرة       "shopItem" بذرة من المتجر
		"number"   رقم (min / max / integer)      "bool" تشغيل / إيقاف
	sensitive = true : تأكيد قبل التنفيذ (في الواجهة، والسيرفر يرفض الطلب بدون تأكيد).
]]

local OwnerConfig = {}

OwnerConfig.OwnerUsernames = { "poxacot" }
OwnerConfig.OwnerUserIds = {}

-- الحماية
OwnerConfig.RateLimit = { maxRequests = 10, window = 5 } -- أقصى 10 طلبات كل 5 ثوانٍ
OwnerConfig.DefaultActionCooldown = 0.75                 -- منع تنفيذ نفس الأمر مرتين بالخطأ
OwnerConfig.ResolveRetryDelay = 30                       -- إعادة محاولة معرفة UserId إذا فشلت

-- السجل
OwnerConfig.Log = {
	StoreName   = "PalmFarmAdminLog_v1", -- DataStore خاص بسجل العمليات
	Key         = "log",
	MaxEntries  = 300,  -- آخر 300 عملية محفوظة
	FlushInterval = 30, -- حفظ السجل كل 30 ثانية (إذا كانت هناك عمليات جديدة)
}

-- واجهة اللوحة (يُنسخ LocalScript من ServerStorage للأونر فقط)
OwnerConfig.ClientScriptName = "OwnerPanelClient" -- LocalScript داخل ServerStorage
OwnerConfig.ScreenGuiName    = "OwnerPanelGui"

OwnerConfig.Sections = {
	{
		id = "players", title = "إدارة اللاعبين",
		actions = {
			{ id = "listPlayers", title = "عرض اللاعبين في السيرفر", params = {} },
			{ id = "giveSeed", title = "إعطاء بذور", params = {
				{ name = "target", type = "players", label = "اللاعب" },
				{ name = "palmType", type = "palmType", label = "نوع البذرة" },
				{ name = "amount", type = "number", label = "الكمية", min = 1, max = 100, integer = true, default = 1 },
			} },
			{ id = "giveMoney", title = "إعطاء فلوس", params = {
				{ name = "target", type = "players", label = "اللاعب" },
				{ name = "amount", type = "number", label = "المبلغ", min = 1, max = 1e12, integer = true, default = 1000 },
			} },
			{ id = "takeMoney", title = "خصم فلوس", sensitive = true, params = {
				{ name = "target", type = "player", label = "اللاعب" },
				{ name = "amount", type = "number", label = "المبلغ", min = 1, max = 1e15, integer = true, default = 1000 },
			} },
			{ id = "multiplyMoney", title = "مضاعفة أموال لاعب / الجميع", sensitive = true, params = {
				{ name = "target", type = "players", label = "اللاعب" },
				{ name = "factor", type = "number", label = "المضاعف", min = 2, max = 10, integer = true, default = 2 },
			} },
		},
	},
	{
		id = "shop", title = "إدارة المتجر",
		actions = {
			{ id = "shopState", title = "عرض المخزون الحالي", params = {} },
			{ id = "shopRestock", title = "تجديد المخزون فوراً", params = {} },
			{ id = "shopReset", title = "إعادة تعيين المخزون (تصفير)", sensitive = true, params = {} },
			{ id = "shopFillAll", title = "جعل كل البذور متوفرة", params = {} },
			{ id = "shopSetStock", title = "تحديد مخزون بذرة", params = {
				{ name = "item", type = "shopItem", label = "البذرة" },
				{ name = "amount", type = "number", label = "الكمية", min = 0, max = 9999, integer = true, default = 5 },
			} },
			{ id = "shopAddStock", title = "إضافة كمية للمخزون", params = {
				{ name = "item", type = "shopItem", label = "البذرة" },
				{ name = "amount", type = "number", label = "الكمية", min = 1, max = 9999, integer = true, default = 5 },
			} },
			{ id = "shopSetChance", title = "احتمال ظهور بذرة (%)", params = {
				{ name = "item", type = "shopItem", label = "البذرة" },
				{ name = "chance", type = "number", label = "الاحتمال %", min = 0, max = 100, default = 50 },
			} },
			{ id = "shopSetNextRestock", title = "وقت التجديد القادم", params = {
				{ name = "seconds", type = "number", label = "بعد (ثانية)", min = 1, max = 86400, integer = true, default = 60 },
			} },
		},
	},
	{
		id = "boost", title = "مضاعفة الأموال",
		actions = {
			{ id = "boostStatus", title = "حالة المضاعف", params = {} },
			{ id = "boostStart", title = "تشغيل مضاعف ×2 للأموال", params = {
				{ name = "minutes", type = "number", label = "المدة (دقيقة)", min = 1, max = 1440, integer = true, default = 30 },
			} },
			{ id = "boostStop", title = "إيقاف المضاعف", params = {} },
		},
	},
	{
		id = "palms", title = "النخيل والبذور",
		actions = {
			{ id = "giveOudSeeds", title = "إعطاء بذور العود", params = {
				{ name = "target", type = "players", label = "اللاعب" },
				{ name = "amount", type = "number", label = "الكمية", min = 1, max = 100, integer = true, default = 1 },
			} },
			{ id = "listPalms", title = "عرض نخلات لاعب", params = {
				{ name = "target", type = "player", label = "اللاعب" },
			} },
			{ id = "removePalm", title = "حذف نخلة لاعب", sensitive = true, params = {
				{ name = "target", type = "player", label = "اللاعب" },
				{ name = "plantId", type = "number", label = "رقم النخلة", min = 1, max = 1e9, integer = true, default = 1 },
			} },
			{ id = "setGrowthSpeed", title = "سرعة نمو النخيل والتمر", params = {
				{ name = "speed", type = "number", label = "السرعة (1 = طبيعي)", min = 0.25, max = 20, default = 1 },
			} },
			{ id = "mutationStatus", title = "حالة تطويرات التمر", params = {} },
			{ id = "setMutationChances", title = "احتمالات قولد ورينبو (%)", params = {
				{ name = "gold", type = "number", label = "قولد %", min = 0, max = 100, default = 15 },
				{ name = "rainbow", type = "number", label = "رينبو %", min = 0, max = 100, default = 5 },
			} },
			{ id = "setMutationsEnabled", title = "تشغيل / إيقاف التطويرات", params = {
				{ name = "enabled", type = "bool", label = "مفعّلة", default = true },
			} },
		},
	},
	{
		id = "missions", title = "إدارة المهام",
		actions = {
			{ id = "missionStatus", title = "حالة المهمة السرية", params = {
				{ name = "target", type = "player", label = "اللاعب" },
			} },
			{ id = "missionReset", title = "إعادة تعيين المهمة", sensitive = true, params = {
				{ name = "target", type = "player", label = "اللاعب" },
			} },
			{ id = "missionComplete", title = "إكمال المهمة", sensitive = true, params = {
				{ name = "target", type = "player", label = "اللاعب" },
				{ name = "giveReward", type = "bool", label = "إعطاء المكافأة", default = true },
			} },
			{ id = "missionGiveReward", title = "إعطاء مكافأة المهمة", params = {
				{ name = "target", type = "player", label = "اللاعب" },
				{ name = "amount", type = "number", label = "عدد البذور", min = 1, max = 100, integer = true, default = 1 },
			} },
		},
	},
	{
		id = "general", title = "الإدارة العامة",
		actions = {
			{ id = "viewLogs", title = "سجل العمليات الإدارية", params = {
				{ name = "count", type = "number", label = "عدد العمليات", min = 5, max = 100, integer = true, default = 25 },
			} },
		},
	},
}

return OwnerConfig
```

---

## 6. OwnerPanelService (جديد)
📍 `ServerScriptService > Modules > OwnerPanelService` **(ModuleScript)**

```lua
--[[
	OwnerPanelService  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > OwnerPanelService

	لوحة تحكم الأونر (الصلاحيات والإعدادات في OwnerConfig):
		• الأونر = UserId الحقيقي لحساب poxacot (يُحسب من Roblox عند التشغيل، أو من
		  OwnerConfig.OwnerUserIds إن كُتب). لا يُعتمد على الاسم في التحقق.
		• واجهة اللوحة (LocalScript "OwnerPanelClient" داخل ServerStorage) تُنسخ إلى
		  PlayerGui الخاص بالأونر فقط، فلا تصل لأي لاعب آخر ولا يرى زر فتحها.
		• كل الأوامر عبر RemoteFunction "OwnerRequest"، والسيرفر في كل طلب:
			1) يتحقق أن UserId هو الأونر، ويرفض أي لاعب آخر (ويسجّل المحاولة).
			2) Rate Limiting عام + تهدئة لكل أمر (منع التكرار بالخطأ).
			3) يتحقق من كل قيمة (النوع، الحدود، اللاعب موجود وبياناته محمّلة).
			4) الأوامر الحساسة تُرفض بدون تأكيد صريح.
			5) ينفّذ عبر أنظمة اللعبة الحالية (MoneyService, InventoryService, ShopService ...)
			6) يسجّل العملية في سجل خاص (DataStore) مع اسم الأونر واللاعب والوقت.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local OwnerConfig = require(script.Parent.OwnerConfig)
local Remotes = require(script.Parent.Remotes)
local PalmTypes = require(script.Parent.PalmTypes)
local DateMutations = require(script.Parent.DateMutations)
local LiveSettings = require(script.Parent.LiveSettings)
local MissionConfig = require(script.Parent.MissionConfig)
local PlantRegistry = require(script.Parent.PlantRegistry)
local DataService = require(script.Parent.DataService)
local MoneyService = require(script.Parent.MoneyService)
local InventoryService = require(script.Parent.InventoryService)
local ShopService = require(script.Parent.ShopService)
local ShovelService = require(script.Parent.ShovelService)
local SecretMissionService = require(script.Parent.SecretMissionService)
local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local NumberFormat = require(SharedModules:WaitForChild("NumberFormat"))

local OwnerPanelService = {}

local ownerIds = {}         -- [userId] = true
local unresolved = {}       -- أسماء لم يُعرف UserId لها بعد
local requestTimes = {}     -- [userId] = { os.clock() ... } (Rate Limiting)
local actionTimes = {}      -- [userId] = { [actionId] = os.clock() }
local deniedLogged = {}     -- [userId] = آخر وقت تسجيل محاولة مرفوضة

local actionsById = {}
for _, section in ipairs(OwnerConfig.Sections) do
	for _, action in ipairs(section.actions) do
		actionsById[action.id] = action
	end
end

------------------------------------------------------------------
-- معرفة الأونر (UserId فقط)
------------------------------------------------------------------
for _, id in ipairs(OwnerConfig.OwnerUserIds) do
	if type(id) == "number" and id > 0 then
		ownerIds[id] = true
	end
end
for _, name in ipairs(OwnerConfig.OwnerUsernames) do
	table.insert(unresolved, name)
end

function OwnerPanelService.isOwner(player)
	return player ~= nil and ownerIds[player.UserId] == true
end

------------------------------------------------------------------
-- سجل العمليات
------------------------------------------------------------------
local logEntries = {}   -- الأحدث في النهاية
local pendingLog = {}   -- عمليات لم تُحفظ في DataStore بعد
local logStore

local function addLog(owner, actionId, targetText, details)
	local entry = {
		t       = os.time(),
		owner   = owner and owner.Name or "?",
		ownerId = owner and owner.UserId or 0,
		action  = actionId,
		target  = targetText or "-",
		details = details or "",
	}
	table.insert(logEntries, entry)
	while #logEntries > OwnerConfig.Log.MaxEntries do
		table.remove(logEntries, 1)
	end
	table.insert(pendingLog, entry)
	print(("[OwnerPanel] %s → %s | %s | %s"):format(entry.owner, actionId, entry.target, entry.details))
end

local function flushLog()
	if not logStore or #pendingLog == 0 then
		return
	end
	local batch = pendingLog
	pendingLog = {}
	local ok, err = pcall(function()
		logStore:UpdateAsync(OwnerConfig.Log.Key, function(old)
			local list = type(old) == "table" and old or {}
			for _, entry in ipairs(batch) do
				table.insert(list, entry)
			end
			while #list > OwnerConfig.Log.MaxEntries do
				table.remove(list, 1)
			end
			return list
		end)
	end)
	if not ok then
		warn("[OwnerPanel] فشل حفظ السجل: " .. tostring(err))
		-- نعيدها للمحاولة القادمة
		for index = #batch, 1, -1 do
			table.insert(pendingLog, 1, batch[index])
		end
	end
end

local function loadLog()
	local ok, result = pcall(function()
		return logStore:GetAsync(OwnerConfig.Log.Key)
	end)
	if ok and type(result) == "table" then
		local merged = {}
		for _, entry in ipairs(result) do
			if type(entry) == "table" then
				table.insert(merged, entry)
			end
		end
		for _, entry in ipairs(logEntries) do
			table.insert(merged, entry)
		end
		logEntries = merged
		while #logEntries > OwnerConfig.Log.MaxEntries do
			table.remove(logEntries, 1)
		end
	elseif not ok then
		warn("[OwnerPanel] تعذّر تحميل السجل: " .. tostring(result))
	end
end

------------------------------------------------------------------
-- أدوات مساعدة
------------------------------------------------------------------
local function fmt(n)
	return NumberFormat.abbreviate(n)
end

local function formatDuration(seconds)
	seconds = math.max(0, math.floor(seconds))
	local h = math.floor(seconds / 3600)
	local m = math.floor((seconds % 3600) / 60)
	local s = seconds % 60
	if h > 0 then
		return ("%d:%02d:%02d"):format(h, m, s)
	end
	return ("%d:%02d"):format(m, s)
end

local function playerLabel(player)
	return ("%s (%d)"):format(player.Name, player.UserId)
end

local function targetsLabel(list, isAll)
	if isAll then
		return ("جميع اللاعبين (%d)"):format(#list)
	end
	local names = {}
	for _, player in ipairs(list) do
		table.insert(names, playerLabel(player))
	end
	return table.concat(names, ", ")
end

local function readyPlayer(userId)
	local player = Players:GetPlayerByUserId(userId)
	if player and DataService.isReady(player) then
		return player
	end
	return nil
end

local missionStatusNames = { none = "لم تبدأ", active = "نشطة", completed = "مكتملة" }

------------------------------------------------------------------
-- التحقق من القيم القادمة من الواجهة (لا نثق بأي قيمة)
------------------------------------------------------------------
local function validateParam(spec, value)
	local kind = spec.type
	if kind == "players" or kind == "player" then
		if kind == "players" and value == "all" then
			local list = {}
			for _, player in ipairs(Players:GetPlayers()) do
				if DataService.isReady(player) then
					table.insert(list, player)
				end
			end
			if #list == 0 then
				return nil, "لا يوجد لاعبون جاهزون"
			end
			return { list = list, all = true }
		end
		local userId = tonumber(value)
		if not userId or userId ~= userId or userId % 1 ~= 0 or userId <= 0 then
			return nil, "اختر لاعباً صحيحاً (" .. spec.label .. ")"
		end
		local player = readyPlayer(userId)
		if not player then
			return nil, "اللاعب غير موجود في السيرفر أو بياناته غير محمّلة"
		end
		if kind == "player" then
			return player
		end
		return { list = { player }, all = false }

	elseif kind == "palmType" then
		local def = type(value) == "string" and PalmTypes.get(value) or nil
		if not def then
			return nil, "نوع البذرة غير صالح"
		end
		return def

	elseif kind == "shopItem" then
		local index = tonumber(value)
		local valid = false
		for _, option in ipairs(ShopService.getItemOptions()) do
			if option.value == index then valid = true end
		end
		if not valid then
			return nil, "البذرة غير صالحة"
		end
		return index

	elseif kind == "number" then
		local number = tonumber(value)
		if not number or number ~= number or number == math.huge or number == -math.huge then
			return nil, spec.label .. ": أدخل رقماً صحيحاً"
		end
		if spec.integer and number % 1 ~= 0 then
			return nil, spec.label .. ": يجب أن يكون عدداً صحيحاً"
		end
		if (spec.min and number < spec.min) or (spec.max and number > spec.max) then
			return nil, ("%s: يجب أن يكون بين %s و %s"):format(spec.label, tostring(spec.min), tostring(spec.max))
		end
		return number

	elseif kind == "bool" then
		if type(value) ~= "boolean" then
			return nil, spec.label .. ": قيمة غير صالحة"
		end
		return value
	end
	return nil, "نوع حقل غير معروف"
end

------------------------------------------------------------------
-- تنفيذ الأوامر
-- كل دالة: (owner, p) → ok, message, text(اختياري), logTarget, logDetails
-- readOnly = true: أوامر عرض فقط (لا تُسجَّل)
------------------------------------------------------------------
local Handlers = {}
local ReadOnly = {
	listPlayers = true, shopState = true, boostStatus = true, mutationStatus = true,
	listPalms = true, missionStatus = true, viewLogs = true,
}

-- إدارة اللاعبين ---------------------------------------------------
Handlers.listPlayers = function()
	local lines = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local status = SecretMissionService.getStatus(player)
		table.insert(lines, ("• %s — UserId %d — فلوس %s — نخلات %d — المهمة: %s%s"):format(
			player.Name, player.UserId, fmt(MoneyService.get(player)),
			PlantRegistry.countPlayerPlants(player.UserId),
			status and (missionStatusNames[status.status] or status.status) or "-",
			DataService.isReady(player) and "" or " (يتم التحميل)"))
	end
	return true, ("اللاعبون في السيرفر: %d"):format(#lines), table.concat(lines, "\n")
end

Handlers.giveSeed = function(_, p)
	local def = p.palmType
	if not InventoryService.hasTemplate(def.seedTool) then
		return false, ("البذرة %s غير موجودة في ServerStorage"):format(def.seedTool)
	end
	local given = 0
	for _, player in ipairs(p.target.list) do
		if InventoryService.giveTool(player, def.seedTool, p.amount) then
			given += 1
			DataService.requestSave(player)
		end
	end
	return given > 0, ("تم إعطاء %d × %s إلى %d لاعب"):format(p.amount, def.seedTool, given), nil,
		targetsLabel(p.target.list, p.target.all), ("%s × %d"):format(def.seedTool, p.amount)
end

Handlers.giveMoney = function(_, p)
	local given = 0
	for _, player in ipairs(p.target.list) do
		-- إضافة مباشرة: أوامر الإدارة لا يطبَّق عليها مضاعف الأموال
		if MoneyService.add(player, p.amount) then
			given += 1
			DataService.requestSave(player)
		end
	end
	return given > 0, ("تم إعطاء %s فلوس إلى %d لاعب"):format(fmt(p.amount), given), nil,
		targetsLabel(p.target.list, p.target.all), fmt(p.amount)
end

Handlers.takeMoney = function(_, p)
	local ok, balance, taken = MoneyService.remove(p.target, p.amount)
	if not ok then
		return false, "تعذّر الخصم"
	end
	DataService.requestSave(p.target)
	return true, ("تم خصم %s من %s (الرصيد الآن %s)"):format(fmt(taken), p.target.Name, fmt(balance)), nil,
		playerLabel(p.target), fmt(taken)
end

Handlers.multiplyMoney = function(_, p)
	local count = 0
	for _, player in ipairs(p.target.list) do
		local balance = MoneyService.get(player)
		local extra = math.min(balance * (p.factor - 1), 1e15)
		if extra >= 1 and MoneyService.add(player, math.floor(extra)) then
			count += 1
			DataService.requestSave(player)
		end
	end
	return true, ("تمت مضاعفة أموال %d لاعب ×%d"):format(count, p.factor), nil,
		targetsLabel(p.target.list, p.target.all), "×" .. p.factor
end

-- المتجر ----------------------------------------------------------
local function shopText()
	local state = ShopService.getState()
	local lines = { ("التجديد القادم بعد: %s"):format(formatDuration(state.nextRestock)) }
	for _, item in ipairs(state.items) do
		table.insert(lines, ("%d) %s — المخزون %d %s — السعر %s — الاحتمال %s%%"):format(
			item.index, item.name, item.stock, item.available and "" or "(غير متوفر)",
			fmt(item.price), tostring(item.chance)))
	end
	return table.concat(lines, "\n")
end

Handlers.shopState = function()
	return true, "المخزون الحالي", shopText()
end

Handlers.shopRestock = function()
	ShopService.restock()
	return true, "تم تجديد المخزون (يظهر الإشعار لكل اللاعبين)", shopText(), "المتجر", "تجديد فوري"
end

Handlers.shopReset = function()
	ShopService.resetStock()
	return true, "تم تصفير مخزون المتجر", shopText(), "المتجر", "تصفير المخزون"
end

Handlers.shopFillAll = function()
	ShopService.fillAll()
	return true, "كل البذور متوفرة الآن", shopText(), "المتجر", "كل البذور متوفرة"
end

Handlers.shopSetStock = function(_, p)
	ShopService.setStock(p.item, p.amount)
	return true, "تم تحديد المخزون", shopText(), "المتجر", ("بذرة %d = %d"):format(p.item, p.amount)
end

Handlers.shopAddStock = function(_, p)
	ShopService.addStock(p.item, p.amount)
	return true, "تمت إضافة الكمية", shopText(), "المتجر", ("بذرة %d + %d"):format(p.item, p.amount)
end

Handlers.shopSetChance = function(_, p)
	ShopService.setChance(p.item, p.chance)
	return true, "تم تغيير الاحتمال (يُطبَّق من التجديد القادم)", shopText(), "المتجر", ("احتمال بذرة %d = %s%%"):format(p.item, tostring(p.chance))
end

Handlers.shopSetNextRestock = function(_, p)
	ShopService.setNextRestockIn(p.seconds)
	return true, ("التجديد القادم بعد %s"):format(formatDuration(p.seconds)), shopText(), "المتجر", ("التجديد بعد %d ث"):format(p.seconds)
end

-- مضاعف الأموال ---------------------------------------------------
local function boostText()
	local info = LiveSettings.getBoostInfo()
	if info.active then
		return ("المضاعف مفعّل ×%s — المتبقي %s"):format(tostring(info.multiplier), formatDuration(info.remaining))
	end
	return "المضاعف متوقف"
end

Handlers.boostStatus = function()
	return true, boostText()
end

Handlers.boostStart = function(_, p)
	LiveSettings.startMoneyBoost(p.minutes, LiveSettings.BoostMultiplier)
	return true, boostText(), nil, "كل السيرفر", ("×%d لمدة %d دقيقة"):format(LiveSettings.BoostMultiplier, p.minutes)
end

Handlers.boostStop = function()
	local wasActive = LiveSettings.stopMoneyBoost()
	return true, wasActive and "تم إيقاف المضاعف" or "المضاعف متوقف بالفعل", nil, "كل السيرفر", "إيقاف المضاعف"
end

-- النخيل والبذور --------------------------------------------------
Handlers.giveOudSeeds = function(owner, p)
	p.palmType = PalmTypes.get(MissionConfig.RewardPalmType)
	if not p.palmType then
		return false, "نوع نخلة العود غير موجود"
	end
	return Handlers.giveSeed(owner, p)
end

local stateNames = { soil = "تربة", growing = "تنمو", complete = "مكتملة" }

Handlers.listPalms = function(_, p)
	local plants = {}
	for _, plant in pairs(PlantRegistry.getPlayerPlants(p.target.UserId)) do
		if plant.alive and not plant.removing then
			table.insert(plants, plant)
		end
	end
	table.sort(plants, function(a, b) return a.id < b.id end)
	local lines = {}
	for _, plant in ipairs(plants) do
		local def = plant.typeDef or PalmTypes.getDefault()
		local mutated = 0
		for _, date in pairs(plant.dates or {}) do
			if date.mutation and not date.collected then mutated += 1 end
		end
		table.insert(lines, ("رقم %d — %s — %s — التمر %d (مطوّر %d)"):format(
			plant.id, def.displayName, stateNames[plant.state] or tostring(plant.state), plant.dateCount or 0, mutated))
	end
	return true, ("نخلات %s: %d"):format(p.target.Name, #plants), #lines > 0 and table.concat(lines, "\n") or "لا توجد نخلات"
end

Handlers.removePalm = function(_, p)
	local ok, message = ShovelService.adminRemovePalm(p.target.UserId, p.plantId)
	return ok, message, nil, playerLabel(p.target), ("نخلة رقم %d"):format(p.plantId)
end

Handlers.setGrowthSpeed = function(_, p)
	local _, speed = LiveSettings.setGrowthSpeed(p.speed)
	return true, ("سرعة النمو الآن ×%s (تُطبَّق على المؤقتات الجديدة)"):format(tostring(speed)), nil, "كل السيرفر", "سرعة ×" .. tostring(speed)
end

local function mutationText()
	local gold, rainbow = DateMutations.Types.Gold, DateMutations.Types.Rainbow
	return table.concat({
		("التطويرات: %s"):format(DateMutations.Enabled and "مفعّلة" or "متوقفة"),
		("قولد: %s%% — السعر ×%s"):format(tostring(gold.chance), tostring(gold.multiplier)),
		("رينبو: %s%% — السعر ×%s"):format(tostring(rainbow.chance), tostring(rainbow.multiplier)),
		("سرعة النمو: ×%s"):format(tostring(LiveSettings.getGrowthSpeed())),
	}, "\n")
end

Handlers.mutationStatus = function()
	return true, "حالة التطويرات", mutationText()
end

Handlers.setMutationChances = function(_, p)
	if p.gold + p.rainbow > 100 then
		return false, "مجموع الاحتمالين لا يمكن أن يتجاوز 100%"
	end
	-- نصفّر أولاً حتى لا يرفض فحص المجموع الترتيب الجديد
	DateMutations.setChance("Gold", 0)
	DateMutations.setChance("Rainbow", 0)
	DateMutations.setChance("Gold", p.gold)
	DateMutations.setChance("Rainbow", p.rainbow)
	return true, "تم تغيير الاحتمالات", mutationText(), "كل السيرفر", ("قولد %s%% / رينبو %s%%"):format(tostring(p.gold), tostring(p.rainbow))
end

Handlers.setMutationsEnabled = function(_, p)
	DateMutations.setEnabled(p.enabled)
	return true, p.enabled and "تم تشغيل التطويرات" or "تم إيقاف التطويرات مؤقتاً", mutationText(), "كل السيرفر", p.enabled and "تشغيل" or "إيقاف"
end

-- المهام ----------------------------------------------------------
local function missionText(player)
	local status = SecretMissionService.getStatus(player)
	if not status then
		return "بيانات المهمة غير محمّلة"
	end
	local function yes(v) return v and "نعم" or "لا" end
	return table.concat({
		("الحالة: %s"):format(missionStatusNames[status.status] or status.status),
		("دفع المبلغ: %s"):format(yes(status.paid)),
		("التقط العود: %s"):format(yes(status.oudPickedUp)),
		("يملك العود الآن: %s"):format(yes(status.ownsOud)),
		("استلم المكافأة: %s"):format(yes(status.rewardGiven)),
	}, "\n")
end

Handlers.missionStatus = function(_, p)
	return true, "المهمة السرية: " .. p.target.Name, missionText(p.target)
end

Handlers.missionReset = function(_, p)
	local ok = SecretMissionService.adminReset(p.target)
	return ok, ok and "تمت إعادة تعيين المهمة" or "تعذّرت إعادة التعيين", ok and missionText(p.target) or nil,
		playerLabel(p.target), "إعادة تعيين المهمة"
end

Handlers.missionComplete = function(_, p)
	local ok, rewarded = SecretMissionService.adminComplete(p.target, p.giveReward)
	if not ok then
		return false, tostring(rewarded)
	end
	return true, rewarded and "تم إكمال المهمة وإعطاء المكافأة" or "تم إكمال المهمة", missionText(p.target),
		playerLabel(p.target), rewarded and "إكمال + مكافأة" or "إكمال"
end

Handlers.missionGiveReward = function(_, p)
	local ok = SecretMissionService.adminGiveReward(p.target, p.amount)
	return ok, ok and ("تم إعطاء %d بذرة مكافأة"):format(p.amount) or "بذرة المكافأة غير موجودة في ServerStorage", nil,
		playerLabel(p.target), ("مكافأة × %d"):format(p.amount)
end

-- الإدارة العامة ----------------------------------------------------
Handlers.viewLogs = function(_, p)
	local lines = {}
	local first = math.max(1, #logEntries - p.count + 1)
	for index = #logEntries, first, -1 do
		local e = logEntries[index]
		table.insert(lines, ("[%s] %s → %s | %s | %s"):format(
			os.date("!%Y-%m-%d %H:%M", tonumber(e.t) or 0), tostring(e.owner), tostring(e.action),
			tostring(e.target), tostring(e.details)))
	end
	return true, ("آخر %d عملية (التوقيت UTC)"):format(#lines), #lines > 0 and table.concat(lines, "\n") or "السجل فارغ"
end

------------------------------------------------------------------
-- تعريف الواجهة (تُبنى تلقائياً عند الأونر من OwnerConfig)
------------------------------------------------------------------
local function buildDefinitions()
	local palmOptions = {}
	for _, def in ipairs(PalmTypes.List) do
		table.insert(palmOptions, { value = def.id, label = def.displayName })
	end
	local shopOptions = ShopService.getItemOptions()

	local sections = {}
	for _, section in ipairs(OwnerConfig.Sections) do
		local actions = {}
		for _, action in ipairs(section.actions) do
			if Handlers[action.id] then
				local params = {}
				for _, spec in ipairs(action.params or {}) do
					local copy = {
						name = spec.name, type = spec.type, label = spec.label,
						min = spec.min, max = spec.max, integer = spec.integer, default = spec.default,
					}
					if spec.type == "palmType" then
						copy.options = palmOptions
					elseif spec.type == "shopItem" then
						copy.options = shopOptions
					end
					table.insert(params, copy)
				end
				table.insert(actions, { id = action.id, title = action.title, sensitive = action.sensitive == true, params = params })
			else
				warn(("[OwnerPanel] الأمر %s لا يملك دالة تنفيذ في OwnerPanelService"):format(action.id))
			end
		end
		table.insert(sections, { id = section.id, title = section.title, actions = actions })
	end
	return { sections = sections }
end

------------------------------------------------------------------
-- الحماية: Rate Limiting وتهدئة كل أمر
------------------------------------------------------------------
local function passRateLimit(player)
	local now = os.clock()
	local list = requestTimes[player.UserId] or {}
	local fresh = {}
	for _, t in ipairs(list) do
		if now - t < OwnerConfig.RateLimit.window then
			table.insert(fresh, t)
		end
	end
	if #fresh >= OwnerConfig.RateLimit.maxRequests then
		requestTimes[player.UserId] = fresh
		return false
	end
	table.insert(fresh, now)
	requestTimes[player.UserId] = fresh
	return true
end

local function passActionCooldown(player, actionId)
	local now = os.clock()
	local times = actionTimes[player.UserId]
	if not times then
		times = {}
		actionTimes[player.UserId] = times
	end
	local last = times[actionId]
	local cooldown = (actionsById[actionId] and actionsById[actionId].cooldown) or OwnerConfig.DefaultActionCooldown
	if last and now - last < cooldown then
		return false
	end
	times[actionId] = now
	return true
end

------------------------------------------------------------------
-- استقبال الطلب
------------------------------------------------------------------
local function handleRequest(player, request)
	-- 1) الأونر فقط (UserId)
	if not OwnerPanelService.isOwner(player) then
		local now = os.clock()
		if not deniedLogged[player.UserId] or now - deniedLogged[player.UserId] > 10 then
			deniedLogged[player.UserId] = now
			addLog(player, "DENIED", playerLabel(player), "محاولة استخدام لوحة الأونر من غير الأونر")
		end
		return { ok = false, message = "غير مصرح" }
	end

	-- 2) Rate Limiting
	if not passRateLimit(player) then
		return { ok = false, message = "طلبات كثيرة، انتظر لحظة" }
	end

	-- 3) شكل الطلب
	if type(request) ~= "table" or type(request.action) ~= "string" or #request.action > 40 then
		return { ok = false, message = "طلب غير صالح" }
	end

	if request.action == "getDefinitions" then
		return { ok = true, data = buildDefinitions() }
	end

	local action = actionsById[request.action]
	local handler = Handlers[request.action]
	if not action or not handler then
		return { ok = false, message = "أمر غير معروف" }
	end

	-- 4) الأوامر الحساسة تحتاج تأكيداً صريحاً
	if action.sensitive and request.confirm ~= true then
		return { ok = false, message = "هذا الأمر يحتاج تأكيداً" }
	end

	-- 5) منع تكرار نفس الأمر بالخطأ
	if not passActionCooldown(player, action.id) then
		return { ok = false, message = "تم تنفيذ هذا الأمر للتو، انتظر لحظة" }
	end

	-- 6) التحقق من كل القيم
	local rawParams = type(request.params) == "table" and request.params or {}
	local params = {}
	for _, spec in ipairs(action.params or {}) do
		local value, err = validateParam(spec, rawParams[spec.name])
		if value == nil then
			return { ok = false, message = err or "قيمة غير صالحة" }
		end
		params[spec.name] = value
	end

	-- 7) التنفيذ
	local ok, success, message, text, logTarget, logDetails = pcall(handler, player, params)
	if not ok then
		warn("[OwnerPanel] خطأ في " .. action.id .. ": " .. tostring(success))
		return { ok = false, message = "حدث خطأ أثناء التنفيذ" }
	end

	-- 8) السجل (الأوامر التي تغيّر شيئاً فقط)
	if success and not ReadOnly[action.id] then
		addLog(player, action.id, logTarget, logDetails)
	end

	return { ok = success == true, message = message, text = text }
end

------------------------------------------------------------------
-- إعطاء الواجهة للأونر فقط
------------------------------------------------------------------
local function givePanel(player)
	if not OwnerPanelService.isOwner(player) then
		return
	end
	local playerGui = player:WaitForChild("PlayerGui", 30)
	if not playerGui or playerGui:FindFirstChild(OwnerConfig.ScreenGuiName) then
		return
	end
	local template = ServerStorage:FindFirstChild(OwnerConfig.ClientScriptName)
	if not template or not template:IsA("LocalScript") then
		warn(("[OwnerPanel] LocalScript %s غير موجود في ServerStorage"):format(OwnerConfig.ClientScriptName))
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = OwnerConfig.ScreenGuiName
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 50
	local clientScript = template:Clone()
	clientScript.Disabled = false
	clientScript.Parent = gui
	gui.Parent = playerGui
end

local function resolveOwners()
	while #unresolved > 0 do
		local remaining = {}
		for _, name in ipairs(unresolved) do
			local ok, userId = pcall(function()
				return Players:GetUserIdFromNameAsync(name)
			end)
			if ok and type(userId) == "number" and userId > 0 then
				ownerIds[userId] = true
				print(("[OwnerPanel] الأونر %s = UserId %d"):format(name, userId))
				local online = Players:GetPlayerByUserId(userId)
				if online then
					task.spawn(givePanel, online)
				end
			else
				warn(("[OwnerPanel] تعذّر معرفة UserId للحساب %s: %s"):format(name, tostring(userId)))
				table.insert(remaining, name)
			end
		end
		unresolved = remaining
		if #unresolved > 0 then
			task.wait(OwnerConfig.ResolveRetryDelay)
		end
	end
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function OwnerPanelService.init()
	Remotes.get(RemoteNames.OwnerRequest).OnServerInvoke = function(player, request)
		local ok, result = pcall(handleRequest, player, request)
		if not ok then
			warn("[OwnerPanel] خطأ: " .. tostring(result))
			return { ok = false, message = "حدث خطأ" }
		end
		return result
	end

	Players.PlayerAdded:Connect(givePanel)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(givePanel, player)
	end
	task.spawn(resolveOwners)

	-- مزامنة حالة المضاعف: إشعار لكل اللاعبين
	LiveSettings.onChanged(function(event)
		local message
		if event == "boostStarted" then
			local info = LiveSettings.getBoostInfo()
			message = ("🔥 مضاعف الأموال ×%s مفعّل لمدة %s!"):format(tostring(info.multiplier), formatDuration(info.remaining))
		elseif event == "boostEnded" then
			message = "انتهى مضاعف الأموال"
		end
		if message then
			for _, player in ipairs(Players:GetPlayers()) do
				Remotes.notify(player, message)
			end
		end
	end)

	-- سجل العمليات في DataStore
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore(OwnerConfig.Log.StoreName)
	end)
	if ok then
		logStore = store
		task.spawn(loadLog)
		task.spawn(function()
			while true do
				task.wait(OwnerConfig.Log.FlushInterval)
				flushLog()
			end
		end)
		game:BindToClose(function()
			flushLog()
		end)
	else
		warn("[OwnerPanel] DataStore غير متاح، السجل سيبقى في الذاكرة فقط: " .. tostring(store))
	end

	Players.PlayerRemoving:Connect(function(player)
		requestTimes[player.UserId] = nil
		actionTimes[player.UserId] = nil
		deniedLogged[player.UserId] = nil
	end)
end

return OwnerPanelService
```

---

## 7. OwnerPanelClient (جديد)
📍 `ServerStorage > OwnerPanelClient` **(LocalScript)**

```lua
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
```

---

## 8. UiAnim (جديد)
📍 `ReplicatedStorage > SharedModules > UiAnim` **(ModuleScript)**

```lua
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
```

---

## 9. JzrClient (جديد)
📍 `StarterGui > JzrGui > JzrClient` **(LocalScript)**

```lua
--[[
	JzrClient  (LocalScript)  ← جديد
	المكان: StarterGui > JzrGui > JzrClient

	واجهة شراء ميزة الانتقال (عرض فقط، الدفع والتحقق في السيرفر):
		• تُفتح JzrFrame عندما يطلب السيرفر ذلك بعد ضغط TlePro1 واللاعب لم يشترِ الميزة
		  (RemoteEvent: OpenGui، النوع "TeleportBuy" + معرّف الانتقال).
		• JzrText يُكتب حرفاً حرفاً، وبعد اكتماله يظهر JzrButt1 و JzrButt2 تدريجياً.
		• JzrButt2 → إغلاق تدريجي فقط (بدون أي خصم).
		• JzrButt1 → يرسل "BuyTeleport" مع معرّف الانتقال فقط؛ السيرفر يتحقق من 15,000
		  ويخصمها مرة واحدة، ثم يرسل "TeleportBought" فتُغلق الواجهة تدريجياً.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))
local UiAnim = require(SharedModules:WaitForChild("UiAnim"))

local remotesFolder = ReplicatedStorage:WaitForChild(RemoteNames.Folder)
local openGuiRemote = remotesFolder:WaitForChild(RemoteNames.OpenGui)
local buyRemote = remotesFolder:WaitForChild(RemoteNames.BuyTeleport)

local Names = SharedConfig.TeleportGui
local player = Players.LocalPlayer
local gui = script.Parent

local frame = gui:WaitForChild(Names.Frame)
local textLabel = frame:FindFirstChild(Names.Text, true) or frame:WaitForChild(Names.Text, 10)
local buyButton = frame:FindFirstChild(Names.Buy, true) or frame:WaitForChild(Names.Buy, 10)
local closeButton = frame:FindFirstChild(Names.Close, true) or frame:WaitForChild(Names.Close, 10)

local buttons = {}
for _, b in ipairs({ buyButton, closeButton }) do
	if b and b:IsA("GuiButton") then
		table.insert(buttons, b)
		UiAnim.remember(b)
	end
end
if #buttons < 2 then
	warn("[JzrClient] لم يتم العثور على JzrButt1 أو JzrButt2 داخل JzrFrame")
end
if textLabel then
	UiAnim.remember(textLabel)
else
	warn("[JzrClient] لم يتم العثور على JzrText داخل JzrFrame")
end

local fullText = textLabel and textLabel.Text or ""
local animToken = 0
local closing = false
local currentId = nil
local lastBuy = 0

local function resetVisuals()
	if textLabel then
		textLabel.MaxVisibleGraphemes = -1
		textLabel.Text = fullText
		UiAnim.restore(textLabel)
	end
	for _, b in ipairs(buttons) do
		UiAnim.restore(b)
		b.Visible = true
	end
end

local function playOpenAnimation()
	animToken += 1
	local token = animToken
	local function isCurrent()
		return token == animToken and frame.Visible and not closing
	end

	-- الأزرار مخفية تماماً حتى تكتمل كتابة النص
	for _, b in ipairs(buttons) do
		UiAnim.restore(b)
		UiAnim.setHidden(b)
		local position = UiAnim.getOriginalPosition(b)
		if position then
			b.Position = position + UDim2.fromOffset(0, Names.ButtonOffsetY)
		end
		b.Visible = false
	end

	if textLabel then
		UiAnim.restore(textLabel)
		if not UiAnim.typewrite(textLabel, fullText, { charDelay = Names.CharDelay, isCurrent = isCurrent }) then
			return
		end
	end

	for _, b in ipairs(buttons) do
		task.wait(Names.ButtonDelay)
		if not isCurrent() then return end
		b.Visible = true
		UiAnim.tween(b, Names.ButtonTime, false)
	end
end

local function open(id)
	currentId = id
	if frame.Visible and not closing then
		return -- نافذة واحدة فقط
	end
	closing = false
	gui.Enabled = true
	frame.Visible = true
	task.spawn(playOpenAnimation)
end

local function close()
	if not frame.Visible or closing then return end
	closing = true
	animToken += 1
	UiAnim.fadeOutTree(frame, Names.CloseTime, function()
		closing = false
		resetVisuals()
	end)
end

openGuiRemote.OnClientEvent:Connect(function(kind, id)
	if kind == RemoteNames.GuiKinds.TeleportBuy then
		if type(id) == "string" then
			open(id)
		end
	elseif kind == RemoteNames.GuiKinds.TeleportBought then
		close()
	end
end)

if buyButton and buyButton:IsA("GuiButton") then
	buyButton.Activated:Connect(function()
		if not frame.Visible or closing or not buyButton.Visible or not currentId then return end
		local now = os.clock()
		if now - lastBuy < Names.ClientCooldown then return end
		lastBuy = now
		-- المعرّف فقط: السعر والتحقق والخصم في السيرفر
		buyRemote:FireServer(currentId)
	end)
end

if closeButton and closeButton:IsA("GuiButton") then
	closeButton.Activated:Connect(close)
end

frame.Visible = false
resetVisuals()

-- إغلاق تلقائي إذا ابتعد اللاعب كثيراً عن الزر
task.spawn(function()
	while gui.Parent do
		task.wait(1)
		if frame.Visible and not closing then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local part = workspace:FindFirstChild(Names.PromptPart, true)
			if root and part and part:IsA("BasePart") and (part.Position - root.Position).Magnitude > SharedConfig.AutoCloseDistance then
				close()
			end
		end
	end
end)
```

---

## 10. ShopRestockClient (جديد)
📍 `StarterGui > ShopGui > ShopRestockClient` **(LocalScript)**

```lua
--[[
	ShopRestockClient  (LocalScript)  ← جديد
	المكان: StarterGui > ShopGui > ShopRestockClient

	إشعار تجديد المتجر (StarterGui > ShopGui > ShopRes):
		• السيرفر يزيد الخاصية RestockId على ReplicatedStorage > PalmShopState مع كل تجديد
		  حقيقي للمخزون المشترك (لكل لاعبي السيرفر في نفس اللحظة).
		• عند تغيّرها: ShopRes.Visible = true، يعمل الصوت مرة واحدة، يُكتب النص حرفاً حرفاً
		  خلال ثانيتين، يبقى 5 ثوانٍ، ثم يختفي تدريجياً.
		• لا يظهر عند فتح المتجر أو إغلاقه، ولا عند دخول اللاعب (الرقم الحالي يُحفظ كمعروض).
		• كل رقم تجديد يُعرض مرة واحدة فقط. إذا حدث تجديد جديد أثناء الإشعار يبدأ الإشعار
		  من جديد بدون تداخل (أنميشن واحد فقط في كل وقت).
	ملاحظة: يجب أن يكون ShopRes داخل ShopGui مباشرة (وليس داخل ImageFrame) حتى يظهر
	والمتجر مغلق.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))
local UiAnim = require(SharedModules:WaitForChild("UiAnim"))

local Settings = SharedConfig.ShopRestockNotice
local gui = script.Parent

local label = gui:FindFirstChild(Settings.Label, true) or gui:WaitForChild(Settings.Label, 10)
if not label or not label:IsA("TextLabel") then
	warn("[ShopRestockClient] لم يتم العثور على TextLabel باسم ShopRes داخل ShopGui")
	return
end

local stateFolder = ReplicatedStorage:WaitForChild(SharedConfig.ShopStateFolder)

UiAnim.remember(label)
local fullText = label.Text
label.Visible = false

-- صوت واحد يُعاد استخدامه (محلي للاعب فقط)
local sound = Instance.new("Sound")
sound.Name = "ShopRestockSound"
sound.SoundId = Settings.SoundId
sound.Volume = 0.8
sound.Parent = SoundService

local lastShownId = stateFolder:GetAttribute("RestockId") or 0
local token = 0

local function playNotice()
	token += 1
	local myToken = token
	local function isCurrent()
		return myToken == token and label.Parent ~= nil
	end

	gui.Enabled = true
	UiAnim.restore(label)
	label.Visible = true

	-- مرة واحدة لكل تجديد
	sound.TimePosition = 0
	sound:Play()

	if not UiAnim.typewrite(label, fullText, { totalTime = Settings.TypeTime, isCurrent = isCurrent }) then
		return
	end

	task.wait(Settings.HoldTime)
	if not isCurrent() then return end

	UiAnim.tween(label, Settings.FadeTime, true)
	task.wait(Settings.FadeTime)
	if not isCurrent() then return end
	label.Visible = false
	label.MaxVisibleGraphemes = -1
	UiAnim.restore(label)
end

stateFolder:GetAttributeChangedSignal("RestockId"):Connect(function()
	local id = stateFolder:GetAttribute("RestockId")
	if type(id) ~= "number" or id <= lastShownId then
		return -- نفس التجديد أو أقدم: لا تكرار
	end
	lastShownId = id
	task.spawn(playNotice)
end)
```

---

## 11. MutationVisualClient (جديد)
📍 `StarterPlayer > StarterPlayerScripts > MutationVisualClient` **(LocalScript)**

```lua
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
```

---

## 12. GrowthTimerClient (معدّل)
📍 `StarterPlayer > StarterPlayerScripts > GrowthTimerClient` **(LocalScript)**

```lua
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
```

---

## 13. PalmVisibilityClient (معدّل)
📍 `StarterPlayer > StarterPlayerScripts > PalmVisibilityClient` **(LocalScript)**

```lua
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
```

---

## 14. PalmTypes (معدّل)
📍 `ServerScriptService > Modules > PalmTypes` **(ModuleScript)**

```lua
--[[
	PalmTypes  (ModuleScript)
	المكان: ServerScriptService > Modules > PalmTypes

	المصدر الوحيد لأنواع النخيل. كل نوع يحدد:
		id               معرّف ثابت يُحفظ في DataStore (لا تغيّره بعد النشر)
		displayName      الاسم الظاهر
		seedTool         اسم أداة البذرة في ServerStorage
		dateTool         اسم أداة التمر في ServerStorage
		palmModel        موديل النخلة في ServerStorage
		dateStages       موديلات مراحل التمر الثلاث بالترتيب
		growthTime       مدة نمو النخلة بالكامل (min / max بالثواني)
		dateStageTime    مدة الانتقال بين كل مرحلة تمر وأخرى (min / max)
		newDateTime      الانتظار بعد نضج حبة (أو جمعها) قبل ظهور حبة جديدة بالمرحلة الأولى
		firstDateDelay   الانتظار بعد اكتمال النخلة قبل أول حبة
		maxDates         الحد الأقصى لحبات التمر في نفس الوقت
		dateAttachParts  أسماء البارتات التي يظهر عليها التمر (nil = القائمة الافتراضية)
		sellPrice        سعر بيع حبة التمر (min / max، عدد صحيح عشوائي لكل حبة)
		seedKey/dateKey  مفاتيح الحفظ داخل inventory (لا تغيّرها بعد النشر)

	نوع "غير مكتمل": إذا لم تُحدَّد palmModel أو dateStages أو dateTool يبقى النوع
	موجوداً (بذرته تُعطى وتُحفظ)، لكن لا يمكن زراعته حتى تُكتب أسماء عناصره.

	لإضافة نوع جديد مستقبلاً: أضف جدولاً جديداً في PalmTypes.List فقط
	(ثم أضفه للمتجر من ShopConfig إن أردت بيعه). لا حاجة لتعديل أي نظام آخر.

	أوقات التحديث الخامس:
		• الأصيلة: النخلة 60-70 ث، التمر بالكامل 30 ث = 10 ث حتى تظهر الحبة (newDateTime)
		  + 10 ث من المرحلة 1 إلى 2 + 10 ث من المرحلة 2 إلى 3.
		• باقي الأنواع: أوقات النخلة ومراحل التمر = الأوقات السابقة × 0.8 (أقل بـ 20%).
	أسعار البيع = الأسعار السابقة × 1.05 مقرّبة لأقرب عدد صحيح.
]]

local PalmTypes = {}

-- النوع المستخدم للبيانات القديمة التي لا تحتوي نوعاً (قبل التحديث الرابع)
PalmTypes.DefaultTypeId = "Asil"

-- أماكن ظهور التمر الافتراضية (تُستخدم لأي نوع لا يحدد قائمته الخاصة)
PalmTypes.DefaultDateAttachParts = {
	"221", "168", "196", "170", "153", "181", "182", "210",
	"129", "158", "211", "160", "186", "189", "161", "166",
}

PalmTypes.List = {
	{
		id             = "Asil",
		displayName    = "النخلة الأصيلة",
		seedTool       = "النخلة الاصيلة",
		dateTool       = "تمر نخلة الاصيل",
		palmModel      = "Palm1",
		dateStages     = { "Palm11", "Palm12", "Palm13" },
		growthTime     = { min = 60,  max = 70 },   -- كان 90-120
		dateStageTime  = { min = 10,  max = 10 },   -- كان 20-30
		newDateTime    = { min = 10,  max = 10 },   -- كان 30-40 (حتى يكون التمر بالكامل 30 ث)
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 12,  max = 17 },   -- كان 11-16 (+5% التحديث السادس)
		seedKey        = "saplings", -- نفس مفتاح النسخ السابقة (توافق مع البيانات القديمة)
		dateKey        = "dates",    -- نفس مفتاح النسخ السابقة
	},
	{
		id             = "Nafud",
		displayName    = "نخلة النفود",
		seedTool       = "نخلة النفود",
		dateTool       = "تمر نخلة النفود",
		palmModel      = "Palm2",
		dateStages     = { "Palm21", "Palm22", "Palm23" },
		growthTime     = { min = 128, max = 144 },  -- كان 160-180 (-20%)
		dateStageTime  = { min = 36,  max = 40 },   -- كان 45-50 (-20%)
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 34,  max = 56 },   -- كان 32-53 (+5% التحديث السادس)
		seedKey        = "seed_Nafud",
		dateKey        = "dates_Nafud",
	},
	{
		id             = "Shamikha",
		displayName    = "النخلة الشامخة",
		seedTool       = "النخلة الشامخة",
		dateTool       = "تمر النخلة الشامخة",
		palmModel      = "Palm3",
		dateStages     = { "Palm31", "Palm32", "Palm33" },
		growthTime     = { min = 200, max = 240 },  -- كان 250-300 (-20%)
		dateStageTime  = { min = 48,  max = 56 },   -- كان 60-70 (-20%)
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 166, max = 221 },  -- كان 158-210 (+5% التحديث السادس)
		seedKey        = "seed_Shamikha",
		dateKey        = "dates_Shamikha",
	},
	{
		id             = "Wadiah",
		displayName    = "نخلة الوديعة",
		seedTool       = "نخلة الوديعة",
		dateTool       = "تمر نخلة الوديعة",
		palmModel      = "Palm4",
		dateStages     = { "Palm41", "Palm42", "Palm43" },
		growthTime     = { min = 520, max = 640 },  -- كان 650-800 (-20%)
		dateStageTime  = { min = 64,  max = 80 },   -- كان 80-100 (-20%)
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 772, max = 1379 }, -- كان 735-1313 (+5% التحديث السادس)
		seedKey        = "seed_Wadiah",
		dateKey        = "dates_Wadiah",
	},
	{
		id             = "Tibr",
		displayName    = "نخلة التبر",
		seedTool       = "نخلة التبر",
		dateTool       = "تمر نخلة التبر",
		palmModel      = "Palm5",
		dateStages     = { "Palm51", "Palm52", "Palm53" },
		growthTime     = { min = 1200, max = 1600 }, -- كان 1500-2000 (-20%)
		dateStageTime  = { min = 96,  max = 104 },   -- كان 120-130 (-20%)
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 3859, max = 8269 }, -- كان 3675-7875 (+5% التحديث السادس)
		seedKey        = "seed_Tibr",
		dateKey        = "dates_Tibr",
	},
	{
		-- النوع السادس: نخلة العود (مكافأة المهمة السرية، لا تُباع في المتجر).
		-- أداة التمر "تمر نخلة العود": إذا لم تكن موجودة في ServerStorage تُستخدم أداة
		-- "تمر نخلة التبر" كقالب وتُعطى باسم "تمر نخلة العود" (Config.ToolTemplateAliases).
		-- أماكن التمر: إذا لم توجد بارتات بالأسماء الافتراضية داخل Palm6 يختار
		-- DateService تلقائياً البارتات المرقمة في أعلى النخلة (رأس النخلة).
		id             = "Oud",
		displayName    = "نخلة العود",
		seedTool       = "نخلة العود",
		dateTool       = "تمر نخلة العود",
		palmModel      = "Palm6",
		dateStages     = { "Palm61", "Palm62", "Palm63" },
		growthTime     = { min = 1500, max = 1800 }, -- 25 - 30 دقيقة (أعلى نوع)
		dateStageTime  = { min = 100, max = 120 },
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 9450, max = 15750 }, -- 9000-15000 + 5%
		seedKey        = "seed_Oud",
		dateKey        = "dates_Oud",
	},
}

------------------------------------------------------------------
-- الفهارس (تُبنى مرة واحدة)
------------------------------------------------------------------
local byId, bySeedTool, byDateTool = {}, {}, {}

local function isRange(range)
	return type(range) == "table" and type(range.min) == "number" and type(range.max) == "number"
end

-- هل النوع مكتمل ويمكن زراعته؟
function PalmTypes.isPlantable(def)
	return def ~= nil
		and type(def.palmModel) == "string"
		and type(def.dateStages) == "table" and #def.dateStages >= 1
		and type(def.dateTool) == "string"
		and isRange(def.growthTime)
		and isRange(def.dateStageTime)
		and isRange(def.newDateTime)
		and isRange(def.sellPrice)
end

for order, def in ipairs(PalmTypes.List) do
	def.order = order
	assert(not byId[def.id], "[PalmTypes] معرّف مكرر: " .. tostring(def.id))
	assert(type(def.seedTool) == "string", "[PalmTypes] لا توجد بذرة للنوع " .. tostring(def.id))
	byId[def.id] = def
	bySeedTool[def.seedTool] = def
	if PalmTypes.isPlantable(def) then
		byDateTool[def.dateTool] = def
	end
end

------------------------------------------------------------------
-- واجهة الاستخدام
------------------------------------------------------------------
function PalmTypes.get(typeId)
	return byId[typeId]
end

function PalmTypes.getDefault()
	return byId[PalmTypes.DefaultTypeId] or PalmTypes.List[1]
end

-- النوع من معرّف محفوظ (أي قيمة غير معروفة أو نوع غير مكتمل تعود للنوع الافتراضي)
function PalmTypes.resolve(typeId)
	local def = type(typeId) == "string" and byId[typeId] or nil
	if def and PalmTypes.isPlantable(def) then
		return def
	end
	return PalmTypes.getDefault()
end

function PalmTypes.getBySeedTool(toolName)
	return bySeedTool[toolName]
end

function PalmTypes.getByDateTool(toolName)
	return byDateTool[toolName]
end

-- الأنواع المكتملة فقط (للأنظمة التي تحتاج الموديلات والأوقات)
function PalmTypes.getPlantable()
	local list = {}
	for _, def in ipairs(PalmTypes.List) do
		if PalmTypes.isPlantable(def) then
			table.insert(list, def)
		end
	end
	return list
end

function PalmTypes.getAttachParts(def)
	return def.dateAttachParts or PalmTypes.DefaultDateAttachParts
end

function PalmTypes.getFinalStage(def)
	return #def.dateStages
end

function PalmTypes.randomIn(range)
	return range.min + math.random() * (range.max - range.min)
end

return PalmTypes
```

---

## 15. Config (معدّل)
📍 `ServerScriptService > Modules > Config` **(ModuleScript)**

```lua
--[[
	Config  (ModuleScript)
	المكان: ServerScriptService > Modules > Config

	كل أرقام وأسماء النظام في مكان واحد.
	أي نظام جديد مستقبلاً يضيف قسمه الخاص هنا بدل تكرار الأرقام داخل السكربتات.

	أنواع النخيل (الموديلات، البذور، أدوات التمر، أوقات النمو، أسعار البيع)
	موجودة في ModuleScript مستقل: PalmTypes
	إعدادات المتجر (الأسعار، المخزون، نسب الظهور) موجودة في: ShopConfig
	إعدادات المهمة السرية (السعر، الأماكن، الأداة، المكافأة) موجودة في: MissionConfig
]]

local PalmTypes = require(script.Parent.PalmTypes)
local MissionConfig = require(script.Parent.MissionConfig)
local DateMutations = require(script.Parent.DateMutations)

local Config = {}

------------------------------------------------------------------
-- المزارع
------------------------------------------------------------------
Config.FarmCount       = 6          -- عدد المزارع في الماب
Config.SpawnPartPrefix = "SpaPart"  -- SpaPart1 .. SpaPart6
Config.BasePartPrefix  = "GatPart"  -- GatPart1 .. GatPart6

Config.ShopPartName = "ShopPart"
Config.SellPartName = "SellPart"

------------------------------------------------------------------
-- أسماء النوع الأول (للتوافق مع الأنظمة القديمة؛ القيم الحقيقية في PalmTypes)
------------------------------------------------------------------
local defaultType = PalmTypes.getDefault()

Config.PalmModelName       = defaultType.palmModel
Config.DateStageModels     = defaultType.dateStages
Config.SaplingToolName     = defaultType.seedTool   -- "النخلة الاصيلة" (بذرة الهدية المجانية)
Config.DateToolName        = defaultType.dateTool   -- "تمر نخلة الاصيل"
Config.DateAttachPartNames = PalmTypes.DefaultDateAttachParts

Config.ShovelToolName = "المجرفة"

-- أسماء بديلة لقوالب الأدوات داخل ServerStorage:
-- إذا لم توجد أداة بالاسم الجديد يُستخدم الاسم القديم كقالب، وتُعطى للاعب بالاسم الجديد.
Config.ToolTemplateAliases = {
	["تمر نخلة الاصيل"] = { "التمر" },
	-- إذا لم تُنشأ أداة تمر نخلة العود بعد، تُستخدم أداة تمر التبر كقالب
	["تمر نخلة العود"] = { "تمر نخلة التبر" },
}

------------------------------------------------------------------
-- أداة الزراعة
------------------------------------------------------------------
-- البذرة المجانية تُعطى مرة واحدة فقط في حياة اللاعب (انظر Config.Data.StarterGiftSaplings)
-- ولا يوجد أي إعطاء تلقائي آخر للبذور.

------------------------------------------------------------------
-- المجرفة (حذف النخيل)
------------------------------------------------------------------
Config.Shovel = {
	GiveOnSpawn = true, -- إعطاء المجرفة لكل لاعب عند الظهور إذا لم تكن معه (أداة دائمة)
	MaxDistance = 40,   -- أقصى مسافة أفقية بين اللاعب وقاعدة النخلة
	Cooldown    = 0.3,  -- منع سبام طلبات الحذف
}

------------------------------------------------------------------
-- الانتقال
------------------------------------------------------------------
Config.Teleport = {
	Cooldown              = 0.5,  -- كولداون أزرار الانتقال (ثانية)
	NetworkTolerance      = 0.1,  -- هامش لتأخر الشبكة حتى لا يُرفض ضغط صحيح بعد 0.5 ثانية
	ExtraHeight           = 3,    -- ارتفاع إضافي فوق سطح البارت
	SpawnAtFarmOnJoin     = true, -- نقل اللاعب لسبون مزرعته عند دخوله
	SpawnAtFarmOnRespawn  = false,-- نقله لمزرعته أيضاً بعد كل موت (اختياري)
	CharacterLoadTimeout  = 10,   -- أقصى انتظار لتحميل الشخصية
	FarmWaitTimeout       = 15,   -- أقصى انتظار لتحديد المزرعة
}

------------------------------------------------------------------
-- الزراعة
------------------------------------------------------------------
Config.Planting = {
	Cooldown        = 1.5,  -- منع سبام الزراعة
	MaxDistance     = 60,   -- أقصى مسافة بين اللاعب ومكان الضغط
	BoundsTolerance = 1.5,  -- تسامح بسيط على حدود GatPart
	MinSpacing      = 6,    -- أقل مسافة بين نخلتين في نفس المزرعة
	MaxPalmsPerFarm = 20,   -- حد أعلى لعدد النخلات في المزرعة الواحدة
}

------------------------------------------------------------------
-- تأثير التربة (دائرة واحدة فقط لكل زراعة)
------------------------------------------------------------------
Config.Soil = {
	Color                = Color3.fromRGB(58, 36, 18), -- بني غامق
	Diameter             = 3.2,   -- قطر الدائرة الترابية
	Irregularity         = 0.15,  -- مقدار عدم انتظام الشكل (0 = دائرة كاملة)
	Thickness            = 0.05,  -- سُمك الدائرة
	HeightOffset         = 0.03,  -- رفع بسيط جداً فوق السطح لمنع التداخل البصري
	HoldTime             = 3,     -- تبقى بلونها الكامل 3 ثوانٍ
	FadeTime             = 2,     -- ثم تختفي تدريجياً
	GrowthDelayAfterFade = 5,     -- ثم 5 ثوانٍ إضافية قبل بدء النمو
}

------------------------------------------------------------------
-- نمو النخلة (المدة لكل نوع في PalmTypes.growthTime)
------------------------------------------------------------------
Config.Growth = {
	MinTotalTime        = defaultType.growthTime.min, -- للتوافق فقط
	MaxTotalTime        = defaultType.growthTime.max, -- للتوافق فقط
	HideUnnumberedParts = true, -- إخفاء البارتات غير المرقمة حتى اكتمال النمو
}

------------------------------------------------------------------
-- التمر (أوقات المراحل لكل نوع في PalmTypes)
------------------------------------------------------------------
Config.Dates = {
	MaxPerPalm       = 5,   -- الحد الأقصى العام (كل نوع يحدد maxDates ولا يتجاوز هذا)
	HarvestDistance  = 18,  -- مسافة التفاعل مع التمر
	CollectCooldown  = 0.5, -- منع سبام الجمع

	-- طيران التمر نحو اللاعب عند الجمع (يلاحق الشخصية حتى يلمسها فعلياً)
	FlyStartSpeed    = 10,  -- السرعة عند الانطلاق (ستود/ثانية)
	FlyAcceleration  = 35,  -- التسارع (ستود/ثانية²)
	FlyMaxSpeed      = 60,  -- أقصى سرعة
	FlyArcHeight     = 3,   -- ارتفاع القوس في منتصف المسار (يتلاشى عند الوصول)
	FlyTouchDistance = 1.2, -- المسافة بين التمر وجسم الشخصية التي تُعتبر لمساً
	FlyAbsorbTime    = 0.2, -- بعد اللمس يبقى التمر ملتصقاً بالشخصية لحظة ثم يختفي
	FlyMaxTime       = 15,  -- حد أمان: إذا لم يصل خلال هذه المدة يُسلَّم بأمان
}

------------------------------------------------------------------
-- الفلوس
------------------------------------------------------------------
Config.Money = {
	StartingMoney = 0,     -- رصيد اللاعب الجديد
	MaxMoney      = 1e15,  -- أقصى رصيد (حماية من الأرقام الخاطئة)
	AttributeName = "Money", -- خاصية على اللاعب يقرأها العميل للعرض فقط
}

------------------------------------------------------------------
-- البيع
------------------------------------------------------------------
Config.Sell = {
	PromptName   = "SellGui2", -- ProximityPrompt يفتح واجهة البيع
	MaxDistance  = 30,         -- أقصى مسافة بين اللاعب ومكان البيع لتنفيذ البيع
	Cooldown     = 0.5,        -- منع سبام البيع
	MaxPerSale   = 2000,       -- حد أمان لعدد الأدوات في عملية بيع واحدة
}

------------------------------------------------------------------
-- الحفظ (DataStore)
------------------------------------------------------------------
Config.Data = {
	StoreName          = "PalmFarmData_v1", -- اسم الـ DataStore (لا تغيّره حتى لا تضيع البيانات)
	KeyPrefix          = "Player_",         -- المفتاح = Player_<UserId>
	SchemaVersion      = 2,                 -- 2 = أوقات النمو بتوقيت Unix (يستمر النمو أثناء الغياب)
	AutoSaveInterval   = 60,                -- حفظ دوري كل 60 ثانية
	MaxRetries         = 5,                 -- عدد محاولات القراءة/الحفظ عند الفشل
	RetryDelay         = 2,                 -- ثانية (تتضاعف مع كل محاولة)
	SessionLockTimeout = 180,               -- بعدها يُعتبر قفل سيرفر آخر منتهياً
	LockWaitAttempts   = 6,                 -- مرات انتظار تحرير القفل قبل أخذه
	LockWaitDelay      = 5,                 -- ثانية بين كل انتظار
	StarterGiftSaplings = 1,                -- هدية البداية: مرة واحدة فقط لكل UserId
	SaveDebounce       = 3,                 -- حفظ سريع بعد التغييرات المهمة (حذف/شراء/بيع)
	ShutdownTimeout    = 25,                -- أقصى انتظار للحفظ عند إغلاق السيرفر

	-- الأدوات التي تُحفظ: تُبنى تلقائياً من PalmTypes (بذرة + تمر لكل نوع)
	-- + أدوات المهام (العود الضايع) حتى لا يفقدها اللاعب عند الموت أو الخروج
	SavedTools = {},
}

for _, def in ipairs(PalmTypes.List) do
	table.insert(Config.Data.SavedTools, { key = def.seedKey, tool = def.seedTool, kind = "Seed", palmType = def.id })
	-- النوع غير المكتمل ليس له أداة تمر بعد
	if type(def.dateTool) == "string" then
		table.insert(Config.Data.SavedTools, { key = def.dateKey, tool = def.dateTool, kind = "Date", palmType = def.id })
		-- التمر المطوّر (قولد / رينبو): أداة باسم خاص تُنسخ من قالب التمر العادي
		for _, mutationId in ipairs(DateMutations.Order) do
			table.insert(Config.Data.SavedTools, {
				key      = DateMutations.getSaveKey(def, mutationId),
				tool     = DateMutations.getToolName(def, mutationId),
				template = def.dateTool,
				kind     = "Date",
				palmType = def.id,
				mutation = mutationId,
			})
		end
	end
end

-- أداة المهمة السرية (المفتاح ثابت، لا تغيّره بعد النشر)
table.insert(Config.Data.SavedTools, { key = MissionConfig.OudSaveKey, tool = MissionConfig.OudToolName, kind = "Quest" })

------------------------------------------------------------------
-- أسماء مجلدات التشغيل داخل Workspace (ينشئها السيرفر تلقائياً)
------------------------------------------------------------------
Config.RuntimeFolderName = "PalmFarmRuntime"

return Config
```

---

## 16. InventoryService (معدّل)
📍 `ServerScriptService > Modules > InventoryService` **(ModuleScript)**

```lua
--[[
	InventoryService  (ModuleScript)
	المكان: ServerScriptService > Modules > InventoryService

	حفظ واسترجاع أدوات اللاعب (بذور كل أنواع النخيل وأدوات التمر لكل نوع):
		• يعدّ الأدوات الموجودة في Backpack والممسوكة في اليد (داخل الشخصية).
		• عند دخول اللاعب يعطيه نفس العدد المحفوظ بالضبط (بدون تكرار أو فقدان).
		• عند الموت: يُحفظ العدد قبل حذف الشخصية ويُعاد للشخصية الجديدة،
		  لأن Roblox يمسح الحقيبة عند كل ظهور جديد.
		• الأدوات التي تُحفظ معرّفة في Config.Data.SavedTools (تُبنى تلقائياً من
		  PalmTypes)، فإضافة نوع نخلة جديد يضيف بذرته وتمره للحفظ تلقائياً.
		• كل أداة يعطيها السيرفر تحمل خاصية PF_Kind ("Seed" / "Date") يستخدمها
		  العميل للواجهة فقط، ولا يمكن إسقاطها (CanBeDropped = false) حتى لا تنتقل
		  للاعب آخر.

	البذرة المجانية:
		• تُعطى مرة واحدة فقط في DataService (داخل نفس عملية UpdateAsync التي
		  تسجّل أنها استُلمت)، وتصل هنا كجزء من العدد المحفوظ مثل أي بذرة عادية.
		• لا يوجد هنا أي إعطاء تلقائي آخر للبذور.

	الأدوات قيد التسليم (pending):
		• حبة التمر التي تطير نحو اللاعب تُحسب "قيد التسليم" حتى تصل.
		• إذا خرج اللاعب أثناء الطيران تُحفظ ضمن أدواته فلا تضيع،
		  وعند الوصول تتحول لأداة حقيقية مرة واحدة فقط (بدون تكرار).

	منع التكرار:
		• الأدوات تُعطى مرة واحدة فقط لكل شخصية (givenCharacter).
		• لا يُعاد العدّ من الحقيبة قبل أن تُعطى الأدوات للشخصية الحالية،
		  حتى لا يُحفظ صفر بالخطأ.
]]

local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.Config)
local DateMutations = require(script.Parent.DateMutations)

local InventoryService = {}

local states = {} -- [userId] = { counts, pending, givenCharacter, connections }

------------------------------------------------------------------
-- أدوات مساعدة
------------------------------------------------------------------
local function emptyCounts()
	local counts = {}
	for _, entry in ipairs(Config.Data.SavedTools) do
		counts[entry.key] = 0
	end
	return counts
end

local function sanitizeCounts(saved)
	local counts = emptyCounts()
	if type(saved) == "table" then
		for _, entry in ipairs(Config.Data.SavedTools) do
			local value = tonumber(saved[entry.key])
			if value and value == value and value > 0 then
				counts[entry.key] = math.clamp(math.floor(value), 0, 1000)
			end
		end
	end
	return counts
end

local entryByTool = {}
for _, entry in ipairs(Config.Data.SavedTools) do
	entryByTool[entry.tool] = entry
end

local function getKeyForTool(toolName)
	local entry = entryByTool[toolName]
	return entry and entry.key or nil
end
InventoryService.getKeyForTool = getKeyForTool

-- قالب الأداة في ServerStorage (مع الأسماء البديلة في Config.ToolTemplateAliases)
local function getTemplate(toolName)
	-- أداة التمر المطوّر تُنسخ من قالب التمر العادي
	local savedEntry = entryByTool[toolName]
	if savedEntry and savedEntry.template and savedEntry.template ~= toolName then
		local mutatedTemplate = ServerStorage:FindFirstChild(toolName)
		if mutatedTemplate and mutatedTemplate:IsA("Tool") then
			return mutatedTemplate
		end
		return getTemplate(savedEntry.template)
	end

	local template = ServerStorage:FindFirstChild(toolName)
	if template and template:IsA("Tool") then
		return template
	end
	local aliases = Config.ToolTemplateAliases and Config.ToolTemplateAliases[toolName]
	if aliases then
		for _, alias in ipairs(aliases) do
			local fallback = ServerStorage:FindFirstChild(alias)
			if fallback and fallback:IsA("Tool") then
				return fallback
			end
		end
	end
	return nil
end

function InventoryService.hasTemplate(toolName)
	return getTemplate(toolName) ~= nil
end

local function cloneInto(toolName, backpack)
	local template = getTemplate(toolName)
	if not template or not backpack then
		return false
	end
	local tool = template:Clone()
	tool.Name = toolName
	tool.CanBeDropped = false
	local entry = entryByTool[toolName]
	if entry then
		tool:SetAttribute("PF_Kind", entry.kind)
		tool:SetAttribute("PF_PalmType", entry.palmType)
		if entry.mutation then
			-- مظهر التطوير على الأداة في الحقيبة وفي اليد
			DateMutations.applyVisual(tool, entry.mutation)
		end
	end
	tool.Parent = backpack
	return true
end

------------------------------------------------------------------
-- عدّ الأدوات الحالية (الحقيبة + اليد). يعيد nil إذا لم تكن الحقيبة متاحة.
------------------------------------------------------------------
function InventoryService.countTools(player, character)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return nil
	end

	local counts = emptyCounts()
	local function scan(container)
		if not container then return end
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") then
				local key = getKeyForTool(child.Name)
				if key then
					counts[key] += 1
				end
			end
		end
	end

	scan(backpack)
	scan(character or player.Character)
	return counts
end

------------------------------------------------------------------
-- تحديث العدد المحفوظ من الأدوات الفعلية (إذا كان ذلك آمناً)
------------------------------------------------------------------
local function snapshot(player, character)
	local state = states[player.UserId]
	if not state then return end
	character = character or player.Character

	-- لا نعدّ من شخصية لم تستلم أدواتها بعد (حتى لا يُحفظ صفر بالخطأ)
	if not character or state.givenCharacter ~= character then
		return
	end

	local counts = InventoryService.countTools(player, character)
	if counts then
		state.counts = counts
	end
end

------------------------------------------------------------------
-- إعطاء الأدوات المحفوظة للشخصية الحالية (مرة واحدة لكل شخصية)
------------------------------------------------------------------
local function giveToCharacter(player, character)
	local state = states[player.UserId]
	if not state then return end
	if state.givenCharacter == character then return end

	-- انتظار الحقيبة الجديدة واستقرار الشخصية
	local backpack = player:WaitForChild("Backpack", 10)
	task.wait(0.5)

	state = states[player.UserId]
	if not state or not player.Parent then return end
	if player.Character ~= character or not character.Parent then return end
	if state.givenCharacter == character then return end

	backpack = player:FindFirstChildOfClass("Backpack") or backpack
	if not backpack then return end

	for _, entry in ipairs(Config.Data.SavedTools) do
		local amount = state.counts[entry.key] or 0
		if amount > 0 then
			if getTemplate(entry.tool) then
				for _ = 1, amount do
					cloneInto(entry.tool, backpack)
				end
			else
				warn(("[InventoryService] الأداة %s غير موجودة في ServerStorage"):format(entry.tool))
			end
		end
	end

	state.givenCharacter = character
end

------------------------------------------------------------------
-- تجهيز اللاعب بعد تحميل بياناته
-- savedInventory يحتوي العدد المحفوظ (والبذرة المجانية إن كانت أول مرة)
------------------------------------------------------------------
function InventoryService.setup(player, savedInventory)
	InventoryService.cleanup(player)

	local state = {
		counts         = sanitizeCounts(savedInventory),
		pending        = emptyCounts(),
		givenCharacter = nil,
		connections    = {},
	}
	states[player.UserId] = state

	table.insert(state.connections, player.CharacterAdded:Connect(function(character)
		giveToCharacter(player, character)
	end))

	-- قبل حذف الشخصية (موت أو خروج) نحفظ العدد الحالي
	table.insert(state.connections, player.CharacterRemoving:Connect(function(character)
		snapshot(player, character)
	end))

	if player.Character then
		task.spawn(giveToCharacter, player, player.Character)
	end
end

------------------------------------------------------------------
-- الأدوات قيد التسليم (مثل حبة تمر تطير نحو اللاعب)
------------------------------------------------------------------
-- يعيد true إذا تم تسجيل أداة قيد التسليم
function InventoryService.addPending(player, toolName)
	local state = states[player.UserId]
	local key = getKeyForTool(toolName)
	if not state or not key then
		return false
	end
	state.pending[key] = (state.pending[key] or 0) + 1
	return true
end

-- تسليم أداة كانت قيد التسليم. يعيد true إذا وصلت للاعب (أو حُجزت له بأمان).
-- إذا كان اللاعب يخرج (لا توجد حالة) لا يُعطى شيء، لأن الأداة حُفظت مسبقاً ضمن بياناته.
function InventoryService.deliverPending(player, toolName)
	local key = getKeyForTool(toolName)

	-- أداة غير مسجلة في الحفظ: تُعطى مباشرة
	if not key then
		return cloneInto(toolName, player:FindFirstChildOfClass("Backpack"))
	end

	local state = states[player.UserId]
	if not state or not player.Parent then
		return false
	end
	if (state.pending[key] or 0) <= 0 then
		return false -- لا يوجد شيء قيد التسليم (منع إعطاء أداة إضافية)
	end
	state.pending[key] -= 1

	local character = player.Character
	local backpack = player:FindFirstChildOfClass("Backpack")
	if character and character.Parent and backpack and state.givenCharacter == character then
		if cloneInto(toolName, backpack) then
			return true
		end
	end

	-- الشخصية غير جاهزة (موت/إعادة ظهور): نضيفها للعدد وتُعطى مع الشخصية القادمة
	state.counts[key] = (state.counts[key] or 0) + 1
	return true
end

------------------------------------------------------------------
-- إعطاء أداة مباشرة (الشراء من المتجر مثلاً). يعيد true إذا وصلت أو حُجزت للاعب.
-- إذا كانت الشخصية غير جاهزة (موت/إعادة ظهور) تُضاف للعدد وتُعطى مع الشخصية القادمة.
------------------------------------------------------------------
function InventoryService.giveTool(player, toolName, amount)
	amount = math.clamp(math.floor(tonumber(amount) or 1), 1, 100)
	if not getTemplate(toolName) then
		warn(("[InventoryService] الأداة %s غير موجودة في ServerStorage"):format(toolName))
		return false
	end

	local key = getKeyForTool(toolName)
	local backpack = player:FindFirstChildOfClass("Backpack")

	-- أداة غير مسجلة في الحفظ: تُعطى مباشرة فقط
	if not key then
		if not backpack then return false end
		for _ = 1, amount do
			cloneInto(toolName, backpack)
		end
		return true
	end

	local state = states[player.UserId]
	if not state or not player.Parent then
		return false
	end

	local character = player.Character
	local ready = character and character.Parent and backpack and state.givenCharacter == character
	for _ = 1, amount do
		if not (ready and cloneInto(toolName, backpack)) then
			state.counts[key] = (state.counts[key] or 0) + 1
		end
	end
	return true
end

------------------------------------------------------------------
-- عدد ما يملكه اللاعب فعلاً من أداة معيّنة (يُستخدم في المهام)
-- يشمل: الأدوات في الحقيبة واليد، أو العدد المحفوظ إذا لم تُعطَ للشخصية بعد،
-- والأدوات قيد التسليم.
------------------------------------------------------------------
function InventoryService.countOwned(player, toolName)
	local key = getKeyForTool(toolName)
	local state = states[player.UserId]
	if not key or not state then
		return 0
	end
	local character = player.Character
	local total = state.counts[key] or 0
	if character and state.givenCharacter == character then
		local counts = InventoryService.countTools(player, character)
		if counts then
			total = counts[key] or 0
		end
	end
	return total + (state.pending[key] or 0)
end

------------------------------------------------------------------
-- حذف كل نسخ أداة من اللاعب: الحقيبة، اليد، StarterGear، والعدد المحفوظ.
-- يعيد عدد ما تم حذفه.
------------------------------------------------------------------
function InventoryService.removeAll(player, toolName)
	local removed = 0
	local function scan(container)
		if not container then return end
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") and child.Name == toolName then
				child.Parent = nil
				child:Destroy()
				removed += 1
			end
		end
	end
	scan(player:FindFirstChildOfClass("Backpack"))
	scan(player.Character)
	scan(player:FindFirstChild("StarterGear"))

	local key = getKeyForTool(toolName)
	local state = states[player.UserId]
	if key and state then
		local character = player.Character
		if not (character and state.givenCharacter == character) then
			-- أدوات محفوظة لم تُعطَ للشخصية بعد
			removed += (state.counts[key] or 0)
		end
		state.counts[key] = 0
		removed += (state.pending[key] or 0)
		state.pending[key] = 0
	end
	return removed
end

------------------------------------------------------------------
-- البيانات التي تُحفظ في DataStore (الأدوات الفعلية + قيد التسليم)
------------------------------------------------------------------
function InventoryService.getForSave(player)
	local state = states[player.UserId]
	if not state then
		return nil
	end
	snapshot(player, player.Character)

	local copy = {}
	for key, value in pairs(state.counts) do
		copy[key] = value + (state.pending[key] or 0)
	end
	return copy
end

function InventoryService.isTracking(player)
	return states[player.UserId] ~= nil
end

function InventoryService.cleanup(player)
	local state = states[player.UserId]
	if not state then return end
	for _, connection in ipairs(state.connections) do
		connection:Disconnect()
	end
	states[player.UserId] = nil
end

function InventoryService.init()
	-- التنظيف يتم من DataService بعد أخذ نسخة الحفظ
end

return InventoryService
```

---

## 17. DateService (معدّل)
📍 `ServerScriptService > Modules > DateService` **(ModuleScript)**

```lua
--[[
	DateService  (ModuleScript)
	المكان: ServerScriptService > Modules > DateService

	نظام ظهور التمر ونموه بثلاث مراحل، لكل نوع نخلة مراحله وأوقاته الخاصة
	(من PalmTypes):
		• بعد اكتمال النخلة ينتظر firstDateDelay ثم تبدأ أول حبة.
		• المكان يُختار عشوائياً من أماكن ظهور التمر الخاصة بنوع النخلة
		  (dateAttachParts أو القائمة الافتراضية)، ومن الأماكن الفارغة فقط.
		• المراحل: المرحلة 1 ← (dateStageTime) ← المرحلة 2 ← (dateStageTime) ← المرحلة 3.
		• التغيير فوري بدون أي تدريج، وكل المراحل بنفس نقطة الظهور.
		• التمر معلّق أسفل بارت الظهور: أعلى نقطة في موديل التمر تلامس السطح
		  السفلي للبارت تماماً (حساب دقيق في كل مرحلة، بلا اختراق ولا فراغ).
		• بعد نضج الحبة ينتظر newDateTime ثم تبدأ حبة جديدة.
		• الحد الأقصى maxDates حبات في نفس الوقت لكل نخلة (5).

	الأوقات بتوقيت Unix الحقيقي (Util.now):
		• كل حبة تحفظ وقت انتقالها للمرحلة التالية (stageDueAt).
		• كل نخلة تحفظ وقت ظهور الحبة الجديدة (spawnDueAt) - مؤقت واحد فقط لكل نخلة.
		• عند عودة اللاعب يُحاكى كل ما حدث أثناء غيابه بنفس القواعد (simulate)،
		  فيرى المراحل التي وصلت لها الحبات والحبات الجديدة التي ظهرت.

	التفاعل: ينشئ ProximityPrompt على الحبة الناضجة فقط، وتنفيذ الجمع
	يتم في HarvestService عبر DateService.OnPromptTriggered.

	التحديث السادس:
		• تطويرات التمر (DateMutations): يُحدَّد التطوير عشوائياً في السيرفر مرة واحدة
		  عند إنشاء الحبة (مباشرة أو أثناء محاكاة الغياب)، ويُحفظ مع الحبة (الحقل m)
		  ويظهر على كل مراحلها، ولا يتغير حتى الجمع.
		• سرعة النمو من لوحة الأونر (LiveSettings) تُطبَّق على المؤقتات الجديدة.
		• إذا لم توجد أماكن التمر بالأسماء المحددة داخل موديل النخلة (مثل Palm6)
		  تُختار تلقائياً البارتات المرقمة في أعلى النخلة.
]]

local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local PalmTypes = require(script.Parent.PalmTypes)
local DateMutations = require(script.Parent.DateMutations)
local LiveSettings = require(script.Parent.LiveSettings)

local DateService = {}

-- يضبطها HarvestService عند التهيئة (حقن تبعية لتجنّب التبعية الدائرية)
DateService.OnPromptTriggered = nil

-- حد أمان لعدد الأحداث التي تُحاكى عند العودة (يكفي لأي غياب طويل لأن الحد 5 حبات)
local MAX_SIMULATION_STEPS = 500

------------------------------------------------------------------
-- أدوات مساعدة خاصة بنوع النخلة
------------------------------------------------------------------
local function getDef(plant)
	return plant.typeDef or PalmTypes.getDefault()
end

local function finalStageOf(plant)
	return PalmTypes.getFinalStage(getDef(plant))
end

local function maxDatesOf(plant)
	return math.min(getDef(plant).maxDates or Config.Dates.MaxPerPalm, Config.Dates.MaxPerPalm)
end

local function randomStageDelay(plant)
	return LiveSettings.scaleDuration(PalmTypes.randomIn(getDef(plant).dateStageTime))
end

local function randomNewDateDelay(plant)
	return LiveSettings.scaleDuration(PalmTypes.randomIn(getDef(plant).newDateTime))
end

local function getStageTemplate(plant, stage)
	local modelName = getDef(plant).dateStages[stage]
	if not modelName then
		return nil
	end
	local template = ServerStorage:FindFirstChild(modelName)
	if template and template:IsA("Model") then
		return template
	end
	warn(("[DateService] الموديل %s غير موجود في ServerStorage"):format(modelName))
	return nil
end

------------------------------------------------------------------
-- أماكن التمر المتاحة داخل موديل النخلة (حسب نوعها)
------------------------------------------------------------------
-- عدد الأماكن التي تُختار تلقائياً إذا لم توجد الأسماء المحددة
local AUTO_ATTACH_COUNT = 16

-- بديل تلقائي: البارتات المرقمة في أعلى النخلة (رأسها)، مرتبة بالاسم حتى تبقى
-- نفس الأماكن في كل مرة (مهم لاسترجاع التمر المحفوظ في مكانه).
local function collectAutoAttachParts(model)
	local numbered = Util.getNumberedParts(model)
	if #numbered == 0 then
		return {}
	end
	table.sort(numbered, function(a, b)
		if a.Position.Y == b.Position.Y then
			return a.Name < b.Name
		end
		return a.Position.Y > b.Position.Y
	end)
	local parts = {}
	local count = math.min(AUTO_ATTACH_COUNT, math.max(1, math.floor(#numbered * 0.3)))
	for index = 1, count do
		local part = numbered[index]
		if not parts[part.Name] then
			parts[part.Name] = part
		end
	end
	return parts
end

local function collectAttachParts(plant)
	local parts = {}
	if not plant.model then
		return parts
	end
	local found = false
	for _, name in ipairs(PalmTypes.getAttachParts(getDef(plant))) do
		local part = plant.model:FindFirstChild(name, true)
		if part and part:IsA("BasePart") then
			parts[name] = part
			found = true
		end
	end
	if not found then
		parts = collectAutoAttachParts(plant.model)
	end
	return parts
end

local function ensureAttachParts(plant)
	if not plant.dateAttachParts and plant.model then
		plant.dateAttachParts = collectAttachParts(plant)
	end
	return plant.dateAttachParts
end

local function pickSlot(plant)
	local attachParts = ensureAttachParts(plant)
	if not attachParts then
		return nil
	end

	-- نختار فقط من الأماكن الفارغة حتى لا تظهر حبتان في نفس المكان
	local free = {}
	for name, part in pairs(attachParts) do
		if not plant.dates[name] and part.Parent then
			table.insert(free, name)
		end
	end

	if #free == 0 then
		return nil
	end

	table.sort(free)
	local name = free[math.random(1, #free)]
	return name, attachParts[name]
end

-- نقطة الظهور: منتصف السطح السفلي لبارت الظهور
local function getSpawnPoint(attachPart)
	return Util.getBottomSurfacePoint(attachPart)
end

local function hasGrowingDate(plant)
	for _, date in pairs(plant.dates) do
		if not date.ripe and not date.collected then
			return true
		end
	end
	return false
end

------------------------------------------------------------------
-- إنشاء موديل مرحلة معينة في نفس نقطة الظهور
------------------------------------------------------------------
local function buildStageModel(plant, date, stage)
	local template = getStageTemplate(plant, stage)
	if not template then
		return nil
	end

	local model = template:Clone()
	model.Name = template.Name
	Util.anchorModel(model)

	-- التمر معلّق أسفل البارت: أعلاه يلامس السطح السفلي تماماً (نفس النقطة لكل المراحل)
	Util.placeModelBelowSurface(model, date.basePosition, Util.getVisibleParts(model, false))

	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = false
			descendant.CanTouch = false
		end
	end

	model:SetAttribute("OwnerUserId", plant.userId)
	model:SetAttribute("PlantId", plant.id)
	model:SetAttribute("PalmType", plant.palmType)
	model:SetAttribute("DateSlot", date.slotName)
	model:SetAttribute("DateStage", stage)
	model:SetAttribute("DateStages", finalStageOf(plant))
	if date.mutation then
		-- قولد / رينبو: نفس المظهر في كل المراحل
		DateMutations.applyVisual(model, date.mutation)
	end
	model.Parent = plant.container
	return model
end

------------------------------------------------------------------
-- زر التفاعل على الحبة الناضجة
------------------------------------------------------------------
local function addPrompt(plant, date)
	local model = date.model
	if not model then return end
	if date.prompt and date.prompt.Parent then return end

	local adornee = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not adornee then return end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CollectDatePrompt"
	prompt.ActionText = "جمع التمر"
	prompt.ObjectText = DateMutations.getToolName(getDef(plant), date.mutation) or getDef(plant).dateTool
	prompt.HoldDuration = 0
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = Config.Dates.HarvestDistance
	prompt:SetAttribute("OwnerUserId", plant.userId)
	prompt.Parent = adornee

	date.prompt = prompt

	prompt.Triggered:Connect(function(player)
		if DateService.OnPromptTriggered then
			DateService.OnPromptTriggered(player, plant, date)
		end
	end)
end

------------------------------------------------------------------
-- مؤقت ظهور الحبة الجديدة (واحد فقط لكل نخلة)
------------------------------------------------------------------
-- تشغيل المؤقت الفعلي للوقت المحفوظ في plant.spawnDueAt
local function armSpawnTimer(plant)
	if not plant.spawnDueAt then return end
	plant.spawnToken = (plant.spawnToken or 0) + 1
	local token = plant.spawnToken
	local dueAt = plant.spawnDueAt

	task.delay(math.max(0, dueAt - Util.now()), function()
		if not plant.alive or plant.spawnToken ~= token then
			return
		end
		plant.spawnDueAt = nil
		DateService.trySpawnDate(plant, dueAt)
	end)
end

local function scheduleSpawnAt(plant, dueAt)
	if not plant.alive or plant.state ~= "complete" then return end
	if plant.spawnDueAt then return end -- يوجد مؤقت قائم بالفعل
	if plant.dateCount >= maxDatesOf(plant) then return end

	plant.spawnDueAt = dueAt
	armSpawnTimer(plant)
end

------------------------------------------------------------------
-- مؤقت الانتقال للمرحلة التالية (خاص بكل حبة)
------------------------------------------------------------------
local advanceStage

local function scheduleStageAt(plant, date, dueAt)
	date.token = (date.token or 0) + 1
	local token = date.token
	date.stageDueAt = dueAt
	-- للعرض عند العميل فقط (عداد الوقت المتبقي للمرحلة التالية)
	if date.model then
		date.model:SetAttribute("StageDueAt", Util.toClientTime(dueAt))
	end

	task.delay(math.max(0, dueAt - Util.now()), function()
		if date.token ~= token then return end
		advanceStage(plant, date, dueAt)
	end)
end

local function onDateRipe(plant, date, at)
	date.ripe = true
	date.stageDueAt = nil
	addPrompt(plant, date)

	-- بعد النضج ننتظر newDateTime ثم تبدأ حبة جديدة إذا كان العدد أقل من الحد
	if plant.dateCount < maxDatesOf(plant) then
		scheduleSpawnAt(plant, at + randomNewDateDelay(plant))
	end
end

-- at = الوقت الذي كان يجب أن يحدث فيه الانتقال (للحفاظ على تسلسل الأوقات)
advanceStage = function(plant, date, at)
	if not plant.alive or date.collected then
		return
	end

	local finalStage = finalStageOf(plant)
	local nextStage = date.stage + 1
	if nextStage > finalStage then
		return
	end

	local newModel = buildStageModel(plant, date, nextStage)
	if not newModel then
		return
	end

	-- استبدال فوري: نحذف القديم بعد إنشاء الجديد في نفس المكان
	if date.model then
		date.model:Destroy()
	end
	date.model = newModel
	date.stage = nextStage

	if nextStage < finalStage then
		scheduleStageAt(plant, date, at + randomStageDelay(plant))
	else
		onDateRipe(plant, date, at)
	end
end

------------------------------------------------------------------
-- بيانات حبة (بدون موديل) وحجز مكانها فوراً لمنع تجاوز الحد
------------------------------------------------------------------
-- mutation: تطوير الحبة (يُحدَّد مرة واحدة فقط عند إنشائها، أو من البيانات المحفوظة)
local function createDateData(plant, slotName, attachPart, stage, mutation)
	local date = {
		slotName     = slotName,
		mutation     = mutation,
		stage        = stage,
		ripe         = false,
		collected    = false,
		model        = nil,
		prompt       = nil,
		stageDueAt   = nil,
		token        = 0,
		basePosition = getSpawnPoint(attachPart),
	}
	plant.dates[slotName] = date
	plant.dateCount += 1
	return date
end

local function removeDateData(plant, date)
	if plant.dates[date.slotName] == date then
		plant.dates[date.slotName] = nil
		plant.dateCount = math.max(0, plant.dateCount - 1)
	end
end

------------------------------------------------------------------
-- بدء حبة تمر جديدة
------------------------------------------------------------------
function DateService.trySpawnDate(plant, at)
	if not plant or not plant.alive then return end
	if plant.state ~= "complete" then return end
	if not plant.model or not plant.model.Parent then return end
	if plant.dateCount >= maxDatesOf(plant) then return end

	at = at or Util.now()

	local slotName, attachPart = pickSlot(plant)
	if not slotName or not attachPart then
		-- لا توجد أماكن فارغة الآن؛ عند جمع حبة يُعاد الجدول تلقائياً
		return
	end

	local date = createDateData(plant, slotName, attachPart, 1, DateMutations.roll())
	local model = buildStageModel(plant, date, 1)
	if not model then
		removeDateData(plant, date)
		return
	end
	date.model = model

	scheduleStageAt(plant, date, at + randomStageDelay(plant))
end

------------------------------------------------------------------
-- تحرير مكان حبة بعد جمعها (يستدعيه HarvestService)
-- detachModel = true: لا يُحذف الموديل بل يُعاد (لطيرانه نحو اللاعب)
------------------------------------------------------------------
function DateService.releaseDate(plant, date, detachModel)
	if not plant or not date then return nil end
	if plant.dates[date.slotName] ~= date then
		return nil
	end
	removeDateData(plant, date)
	date.collected = true
	date.token = (date.token or 0) + 1

	local detached = nil
	if date.model then
		if detachModel then
			detached = date.model
		else
			date.model:Destroy()
		end
		date.model = nil
	end

	-- أصبح هناك مكان متاح: إذا لم تكن هناك حبة تنمو ولا مؤقت قائم نبدأ المؤقت
	if not hasGrowingDate(plant) and not plant.spawnDueAt then
		scheduleSpawnAt(plant, Util.now() + randomNewDateDelay(plant))
	end

	return detached
end

------------------------------------------------------------------
-- تُستدعى من PalmGrowthService عند اكتمال نمو النخلة
-- completedAt = وقت الاكتمال الحقيقي (قد يكون في الماضي إذا اكتملت أثناء الغياب)
------------------------------------------------------------------
function DateService.onPalmComplete(plant, completedAt)
	if not plant.alive or not plant.model then return end

	plant.dateAttachParts = collectAttachParts(plant)

	local count = 0
	for _ in pairs(plant.dateAttachParts) do count += 1 end
	if count == 0 then
		warn(("[DateService] لا توجد بارتات صالحة لظهور التمر في النخلة %s"):format(getDef(plant).palmModel))
		return
	end

	scheduleSpawnAt(plant, (completedAt or Util.now()) + (getDef(plant).firstDateDelay or 7))
end

------------------------------------------------------------------
-- محاكاة ما حدث أثناء الغياب (على البيانات فقط، بدون موديلات)
-- نفس قواعد اللعب المباشر بالضبط: انتقال المراحل، النضج، ظهور الحبات الجديدة.
------------------------------------------------------------------
local function simulate(plant, now)
	local finalStage = finalStageOf(plant)
	local maxDates = maxDatesOf(plant)

	for _ = 1, MAX_SIMULATION_STEPS do
		-- أقرب حدث مستحق: انتقال مرحلة حبة، أو ظهور حبة جديدة
		local nextDate, nextTime = nil, nil
		for _, date in pairs(plant.dates) do
			if not date.ripe and date.stageDueAt and date.stageDueAt <= now then
				if not nextTime or date.stageDueAt < nextTime then
					nextDate, nextTime = date, date.stageDueAt
				end
			end
		end

		local spawnDue = plant.spawnDueAt
		local spawnFirst = spawnDue and spawnDue <= now and (not nextTime or spawnDue <= nextTime)

		if spawnFirst then
			plant.spawnDueAt = nil
			if plant.dateCount < maxDates then
				local slotName, attachPart = pickSlot(plant)
				if slotName and attachPart then
					local date = createDateData(plant, slotName, attachPart, 1, DateMutations.roll())
					date.stageDueAt = spawnDue + randomStageDelay(plant)
				end
			end
		elseif nextDate then
			local at = nextDate.stageDueAt
			nextDate.stage = math.min(nextDate.stage + 1, finalStage)
			if nextDate.stage >= finalStage then
				nextDate.ripe = true
				nextDate.stageDueAt = nil
				if plant.dateCount < maxDates and not plant.spawnDueAt then
					plant.spawnDueAt = at + randomNewDateDelay(plant)
				end
			else
				nextDate.stageDueAt = at + randomStageDelay(plant)
			end
		else
			break
		end
	end
end

------------------------------------------------------------------
-- الحفظ: بيانات التمر الحالية لهذه النخلة (أوقات Unix مطلقة)
------------------------------------------------------------------
function DateService.serialize(plant)
	local dates = {}
	for slotName, date in pairs(plant.dates) do
		if not date.collected then
			local entry = {
				slot  = slotName,
				stage = date.stage,
				ripe  = date.ripe == true,
			}
			if not date.ripe and date.stageDueAt then
				entry.dueAt = date.stageDueAt
			end
			if date.mutation then
				entry.m = date.mutation
			end
			table.insert(dates, entry)
		end
	end
	table.sort(dates, function(a, b) return a.slot < b.slot end)

	return dates, plant.spawnDueAt
end

------------------------------------------------------------------
-- الاسترجاع: إعادة التمر ثم استكمال ما حدث أثناء الغياب
-- savedDates : قائمة { slot, stage, ripe, dueAt } (dueAt = وقت Unix للمرحلة التالية)
-- spawnDueAt : وقت Unix لظهور الحبة الجديدة (أو nil)
------------------------------------------------------------------
function DateService.restore(plant, savedDates, spawnDueAt)
	if not plant or not plant.alive or plant.state ~= "complete" or not plant.model then
		return
	end

	local now = Util.now()
	local finalStage = finalStageOf(plant)
	local maxDates = maxDatesOf(plant)
	local def = getDef(plant)

	plant.dateAttachParts = collectAttachParts(plant)
	plant.spawnDueAt = nil

	-- 1) بيانات الحبات المحفوظة (بدون موديلات)
	if type(savedDates) == "table" then
		for _, saved in ipairs(savedDates) do
			if plant.dateCount >= maxDates then
				break
			end
			local slotName = type(saved) == "table" and tostring(saved.slot) or nil
			local attachPart = slotName and plant.dateAttachParts[slotName]

			-- تجاهل أي حبة مكانها غير موجود أو مكرر (منع التكرار)
			if attachPart and not plant.dates[slotName] then
				local stage = math.clamp(math.floor(tonumber(saved.stage) or 1), 1, finalStage)
				local date = createDateData(plant, slotName, attachPart, stage, DateMutations.sanitize(saved.m))
				if stage >= finalStage or saved.ripe == true then
					date.stage = finalStage
					date.ripe = true
				else
					local dueAt = tonumber(saved.dueAt)
					if not dueAt or dueAt ~= dueAt then
						dueAt = now + randomStageDelay(plant)
					end
					-- لا يمكن أن يكون الموعد أبعد من أقصى مدة مرحلة (حماية من بيانات خاطئة)
					date.stageDueAt = math.min(dueAt, now + math.max(def.dateStageTime.max, LiveSettings.scaleDuration(def.dateStageTime.max)))
				end
			end
		end
	end

	-- 2) مؤقت الحبة الجديدة المحفوظ
	local savedSpawn = tonumber(spawnDueAt)
	if savedSpawn and savedSpawn == savedSpawn and plant.dateCount < maxDates then
		local maxDelay = math.max(def.firstDateDelay or 0, def.newDateTime.max)
		plant.spawnDueAt = math.min(savedSpawn, now + maxDelay)
	end

	-- 3) محاكاة الوقت الذي مر أثناء الغياب
	simulate(plant, now)

	-- 4) إنشاء الموديلات بالحالة النهائية وتشغيل المؤقتات للوقت المتبقي
	local dates = {}
	for _, date in pairs(plant.dates) do
		table.insert(dates, date)
	end
	table.sort(dates, function(a, b) return a.slotName < b.slotName end)

	for _, date in ipairs(dates) do
		local model = buildStageModel(plant, date, date.stage)
		if model then
			date.model = model
			if date.ripe then
				addPrompt(plant, date)
			else
				scheduleStageAt(plant, date, date.stageDueAt or (now + randomStageDelay(plant)))
			end
		else
			removeDateData(plant, date)
		end
	end

	if plant.spawnDueAt then
		armSpawnTimer(plant)
	elseif not hasGrowingDate(plant) and plant.dateCount < maxDates then
		-- لا توجد حبة تنمو ولا مؤقت: نستمر بالدورة الطبيعية
		scheduleSpawnAt(plant, now + randomNewDateDelay(plant))
	end
end

------------------------------------------------------------------
-- التحقق من قوالب كل الأنواع عند بدء السيرفر (تحذيرات فقط)
------------------------------------------------------------------
function DateService.init()
	for _, def in ipairs(PalmTypes.getPlantable()) do
		for _, modelName in ipairs(def.dateStages) do
			local template = ServerStorage:FindFirstChild(modelName)
			if not template or not template:IsA("Model") then
				warn(("[DateService] الموديل %s (%s) غير موجود في ServerStorage"):format(modelName, def.displayName))
			end
		end
	end
end

return DateService
```

---

## 18. PalmGrowthService (معدّل)
📍 `ServerScriptService > Modules > PalmGrowthService` **(ModuleScript)**

```lua
--[[
	PalmGrowthService  (ModuleScript)
	المكان: ServerScriptService > Modules > PalmGrowthService

	نظام نمو النخلة (لكل نوع موديله ومدة نموه من PalmTypes):
		• ينسخ موديل النوع (Palm1..Palm5) من ServerStorage ويضعه في مكان الزراعة.
		• قاعدة النخلة تلامس سطح GatPart تماماً (حساب دقيق لأدنى نقطة مرئية).
		• كل البارتات المرقمة مخفية في البداية.
		• يظهر بارت جديد حسب الترتيب الرقمي، والظهور فوري بدون تدريج شفافية.
		• مدة الاكتمال عشوائية ضمن growthTime الخاص بالنوع، وتُقسّم على عدد البارتات.
		• النخلة مثبتة (Anchored) ولا تسقط ولا تتحرك.
		• يدعم نمو عدة نخلات لعدة لاعبين في نفس الوقت (خيط مستقل لكل نخلة).

	الأوقات بتوقيت Unix الحقيقي (Util.now)، لذلك النمو يستمر أثناء غياب اللاعب:
		plant.growthStartAt   وقت بدء النمو (لحالة soil)
		plant.growth = {
			startAt   وقت بدء النمو
			total     المدة الكلية
			interval  الفاصل بين ظهور كل بارت
			revealed  عدد البارتات الظاهرة
			count     عدد البارتات المرقمة
		}
	عند العودة يُحسب عدد البارتات الظاهرة من الوقت الذي مر فعلاً، وإذا انتهى
	النمو أثناء الغياب تظهر النخلة مكتملة مباشرة.
]]

local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local PalmTypes = require(script.Parent.PalmTypes)
local DateService = require(script.Parent.DateService)
local LiveSettings = require(script.Parent.LiveSettings)

local PalmGrowthService = {}

local partCountCache = {} -- [modelName] = عدد البارتات المرقمة

local function getDef(plant)
	return plant.typeDef or PalmTypes.getDefault()
end

local function getTemplate(def)
	local template = ServerStorage:FindFirstChild(def.palmModel)
	if template and template:IsA("Model") then
		return template
	end
	return nil
end

function PalmGrowthService.init()
	for _, def in ipairs(PalmTypes.getPlantable()) do
		if not getTemplate(def) then
			warn(("[PalmGrowthService] الموديل %s (%s) غير موجود في ServerStorage"):format(def.palmModel, def.displayName))
		end
	end
end

-- مدة نمو عشوائية حسب النوع (مع سرعة النمو من لوحة الأونر)
function PalmGrowthService.randomTotalTime(def)
	return LiveSettings.scaleDuration(PalmTypes.randomIn(def.growthTime))
end

-- عدد البارتات المرقمة في موديل النوع (يُستخدم لتحويل بيانات الحفظ القديمة)
function PalmGrowthService.getPartCount(def)
	local cached = partCountCache[def.palmModel]
	if cached then
		return cached
	end
	local template = getTemplate(def)
	if not template then
		return 0
	end
	local numbered = Util.getNumberedParts(template)
	partCountCache[def.palmModel] = #numbered
	return #numbered
end

------------------------------------------------------------------
-- إنشاء نسخة النخلة في مكان الزراعة (مشتركة بين الزراعة الجديدة والاسترجاع)
------------------------------------------------------------------
local function buildPalmModel(plant)
	local def = getDef(plant)
	local template = getTemplate(def)
	if not template then
		warn(("[PalmGrowthService] لا يمكن إنشاء النخلة: الموديل %s غير متوفر"):format(def.palmModel))
		return nil
	end

	local model = template:Clone()
	model.Name = def.palmModel

	local numbered, unnumbered = Util.getNumberedParts(model)
	if #numbered == 0 then
		warn(("[PalmGrowthService] الموديل %s لا يحتوي بارتات مرقمة"):format(def.palmModel))
		model:Destroy()
		return nil
	end

	Util.anchorModel(model)

	-- القاعدة تُحسب من البارتات المرقمة المرئية (أجزاء النخلة الحقيقية)،
	-- فلا تؤثر بارتات مساعدة شفافة أو PrimaryPart مخفي على الارتفاع.
	local shapeParts = Util.getVisibleParts(model, true)
	Util.placeModelOnSurface(model, plant.position, shapeParts, "lowestPart")

	model:SetAttribute("OwnerUserId", plant.userId)
	model:SetAttribute("PlantId", plant.id)
	model:SetAttribute("PalmType", def.id)

	return model, numbered, unnumbered
end

local function finishGrowth(plant, model, unnumbered)
	if Config.Growth.HideUnnumberedParts then
		for _, part in ipairs(unnumbered) do
			-- نُظهر فقط ما أخفيناه نحن (لا نغيّر بارتات شفافة أصلاً)
			if part.Parent and part:GetAttribute("PF_Transparency") ~= nil then
				Util.setPartVisible(part, true)
				part.Anchored = true
			end
		end
	end

	plant.state = "complete"
	plant.growth = nil
	model:SetAttribute("Complete", true)
	model:SetAttribute("GrowthEndAt", nil)
end

------------------------------------------------------------------
-- جدولة بدء النمو بعد مرحلة التربة
------------------------------------------------------------------
-- startAt = وقت Unix لبدء النمو
function PalmGrowthService.scheduleStartAt(plant, startAt)
	if not plant or not plant.alive then return end

	plant.state = "soil"
	plant.growthStartAt = startAt
	plant.startToken = (plant.startToken or 0) + 1
	local token = plant.startToken

	task.delay(math.max(0, startAt - Util.now()), function()
		if not plant.alive or plant.state ~= "soil" or plant.startToken ~= token then
			return
		end
		plant.growthStartAt = nil
		-- النمو يبدأ من الوقت المحدد بالضبط (وليس من لحظة تنفيذ المؤقت)
		PalmGrowthService.start(plant, startAt)
	end)
end

-- delay = ثوانٍ من الآن (تُستخدم عند الزراعة الجديدة)
function PalmGrowthService.scheduleStart(plant, delay)
	PalmGrowthService.scheduleStartAt(plant, Util.now() + math.max(0, delay or 0))
end

------------------------------------------------------------------
-- بدء نمو نخلة أو استكماله
-- startAt : وقت Unix لبدء النمو (الافتراضي: الآن)
-- total   : المدة الكلية (الافتراضي: عشوائية حسب النوع)
-- إذا انتهت المدة بالفعل (مثلاً أثناء الغياب) تكتمل النخلة مباشرة.
------------------------------------------------------------------
function PalmGrowthService.start(plant, startAt, total)
	if not plant or not plant.alive then return end
	if plant.model then return end -- منع إنشاء نخلتين لنفس الزراعة

	local def = getDef(plant)
	local now = Util.now()
	startAt = tonumber(startAt) or now
	if startAt > now then
		startAt = now
	end
	total = tonumber(total)
	if not total or total ~= total or total <= 0 then
		total = PalmGrowthService.randomTotalTime(def)
	end

	local model, numbered, unnumbered = buildPalmModel(plant)
	if not model then return end

	local count = #numbered
	local interval = total / count

	-- إخفاء البارتات قبل وضع الموديل في العالم
	for _, part in ipairs(numbered) do
		Util.setPartVisible(part, false)
	end
	if Config.Growth.HideUnnumberedParts then
		for _, part in ipairs(unnumbered) do
			Util.setPartVisible(part, false)
		end
	end

	-- عدد البارتات التي كان يجب أن تظهر حتى الآن (حسب الوقت الحقيقي)
	local revealed = math.clamp(math.floor((now - startAt) / interval), 0, count)
	for index = 1, revealed do
		Util.setPartVisible(numbered[index], true)
		numbered[index].Anchored = true
	end

	-- للعرض عند العميل فقط (عداد الوقت المتبقي لاكتمال النخلة)
	model:SetAttribute("GrowthStartAt", Util.toClientTime(startAt))
	model:SetAttribute("GrowthEndAt", Util.toClientTime(startAt + total))

	model.Parent = plant.container
	plant.model = model
	plant.state = "growing"
	plant.growthStartAt = nil
	plant.growth = {
		startAt  = startAt,
		total    = total,
		interval = interval,
		revealed = revealed,
		count    = count,
	}

	-- خيط مستقل لكل نخلة: لا حلقات عامة ولا استهلاك دائم للأداء
	task.spawn(function()
		local growth = plant.growth
		while growth.revealed < count do
			local dueAt = growth.startAt + (growth.revealed + 1) * growth.interval
			local waitTime = dueAt - Util.now()
			if waitTime > 0 then
				task.wait(waitTime)
			end

			if not plant.alive or plant.model ~= model or not model.Parent then
				return
			end

			-- إظهار كل البارتات المستحقة (قد تكون أكثر من واحد إذا تأخر السيرفر)
			local shouldBe = math.clamp(math.floor((Util.now() - growth.startAt) / growth.interval), growth.revealed + 1, count)
			while growth.revealed < shouldBe do
				growth.revealed += 1
				local part = numbered[growth.revealed]
				if part and part.Parent then
					Util.setPartVisible(part, true)
					part.Anchored = true
				end
			end
		end

		if not plant.alive or plant.model ~= model or not model.Parent then
			return
		end

		local completedAt = growth.startAt + growth.total
		finishGrowth(plant, model, unnumbered)
		DateService.onPalmComplete(plant, completedAt)
	end)
end

------------------------------------------------------------------
-- إنشاء نخلة مكتملة مباشرة (عند الاسترجاع من الحفظ)
-- لا تبدأ دورة التمر هنا؛ يتولاها DateService.restore بالحالة المحفوظة.
------------------------------------------------------------------
function PalmGrowthService.restoreComplete(plant)
	if not plant or not plant.alive then return false end
	if plant.model then return true end

	local model, _, unnumbered = buildPalmModel(plant)
	if not model then return false end

	model.Parent = plant.container
	plant.model = model
	finishGrowth(plant, model, unnumbered)
	return true
end

------------------------------------------------------------------
-- بيانات الحفظ (أوقات Unix مطلقة)
------------------------------------------------------------------
function PalmGrowthService.serialize(plant)
	if plant.state == "soil" then
		return { growthStartAt = plant.growthStartAt or Util.now() }
	elseif plant.state == "growing" and plant.growth then
		return {
			startAt = plant.growth.startAt,
			total   = plant.growth.total,
		}
	end
	return nil
end

return PalmGrowthService
```

---

## 19. PlantPersistence (معدّل)
📍 `ServerScriptService > Modules > PlantPersistence` **(ModuleScript)**

```lua
--[[
	PlantPersistence  (ModuleScript)
	المكان: ServerScriptService > Modules > PlantPersistence

	تحويل النخلات والتمر إلى بيانات قابلة للحفظ، وإعادة إنشائها من البيانات.
	لا تُحفظ الموديلات نفسها، بل (الصيغة 2):
		fmt             = 2 (رقم صيغة النخلة)
		x, z            الموقع النسبي داخل GatPart (لأن المزرعة قد تختلف في سيرفر آخر)
		type            معرّف نوع النخلة (PalmTypes)
		state           "soil" | "growing" | "complete"
		growthStartAt   وقت Unix لبدء النمو (لحالة soil)
		growth          { startAt, total } بتوقيت Unix (لحالة growing)
		dates           { { slot, stage, ripe, dueAt, m } } (لحالة complete، m = تطوير الحبة)
		spawnDueAt      وقت Unix لظهور حبة جديدة (لحالة complete)

	استمرار النمو أثناء الغياب:
		كل الأوقات مطلقة (Unix)، فعند العودة يُحسب ما مر فعلاً:
			soil     → إذا حان وقت النمو يبدأ من وقته الحقيقي (وقد يكتمل مباشرة)
			growing  → إذا انتهت المدة تظهر مكتملة، وإلا يُستكمل من النقطة الصحيحة
			complete → DateService يحاكي مراحل التمر والحبات الجديدة التي ظهرت

	التوافق مع البيانات القديمة (الصيغة 1: أوقات متبقية بدون نوع):
		تُحوّل تلقائياً، ويُعتبر نوعها "النخلة الأصيلة".
]]

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Runtime = require(script.Parent.Runtime)
local PalmTypes = require(script.Parent.PalmTypes)
local FarmService = require(script.Parent.FarmService)
local PlantRegistry = require(script.Parent.PlantRegistry)
local PalmGrowthService = require(script.Parent.PalmGrowthService)
local DateService = require(script.Parent.DateService)

local PlantPersistence = {}

local FORMAT = 2
local VALID_STATES = { soil = true, growing = true, complete = true }

local function safeNumber(value, default)
	local number = tonumber(value)
	if not number or number ~= number or number == math.huge or number == -math.huge then
		return default
	end
	return number
end

local function soilDelay()
	return Config.Soil.HoldTime + Config.Soil.FadeTime + Config.Soil.GrowthDelayAfterFade
end

------------------------------------------------------------------
-- الحفظ: كل نخلات اللاعب كبيانات
------------------------------------------------------------------
function PlantPersistence.serializePlayer(userId)
	local list = {}
	local plants = {}
	for _, plant in pairs(PlantRegistry.getPlayerPlants(userId)) do
		if plant.alive and plant.localPosition then
			table.insert(plants, plant)
		end
	end
	table.sort(plants, function(a, b) return a.id < b.id end)

	for _, plant in ipairs(plants) do
		if plant.rawSaved then
			-- نخلة تعذّر استرجاعها: تُحفظ بياناتها الأصلية كما هي حتى لا تضيع
			table.insert(list, plant.rawSaved)
		else
			local entry = {
				fmt   = FORMAT,
				x     = plant.localPosition.X,
				z     = plant.localPosition.Z,
				type  = plant.palmType,
				state = plant.state,
			}

			if plant.state == "soil" or plant.state == "growing" then
				local growth = PalmGrowthService.serialize(plant)
				if plant.state == "soil" then
					entry.growthStartAt = growth and growth.growthStartAt or Util.now()
				elseif growth then
					entry.growth = growth
				end
			elseif plant.state == "complete" then
				local dates, spawnDueAt = DateService.serialize(plant)
				entry.dates = dates
				entry.spawnDueAt = spawnDueAt
			end

			table.insert(list, entry)
		end
	end

	return list
end

------------------------------------------------------------------
-- تحويل نخلة محفوظة (قديمة أو جديدة) إلى الصيغة 2 بأوقات Unix
------------------------------------------------------------------
local function normalize(saved, def, now)
	local entry = {
		state = saved.state,
		growthStartAt = nil,
		growth = nil,
		dates = {},
		spawnDueAt = nil,
	}

	local isNew = saved.fmt == FORMAT

	if saved.state == "soil" then
		if isNew then
			entry.growthStartAt = safeNumber(saved.growthStartAt, now)
		else
			entry.growthStartAt = now + math.clamp(safeNumber(saved.soilRemaining, 0), 0, soilDelay())
		end
		-- لا يمكن أن يكون أبعد من مدة التربة (حماية من بيانات خاطئة)
		entry.growthStartAt = math.min(entry.growthStartAt, now + soilDelay())

	elseif saved.state == "growing" then
		local growth = type(saved.growth) == "table" and saved.growth or {}
		local total = math.clamp(safeNumber(growth.total, def.growthTime.min), 1, def.growthTime.max * 4) -- ×4 يسمح بإبطاء النمو من لوحة الأونر
		local startAt
		if isNew then
			startAt = safeNumber(growth.startAt, now)
		else
			-- القديمة: { total, revealed, nextRemaining } → وقت البدء التقريبي
			local count = math.max(1, PalmGrowthService.getPartCount(def))
			local interval = total / count
			local revealed = math.clamp(math.floor(safeNumber(growth.revealed, 0)), 0, count)
			local nextRemaining = math.clamp(safeNumber(growth.nextRemaining, interval), 0, interval)
			startAt = now - (revealed * interval + (interval - nextRemaining))
		end
		entry.growth = { startAt = math.min(startAt, now), total = total }

	elseif saved.state == "complete" then
		if type(saved.dates) == "table" then
			for _, savedDate in ipairs(saved.dates) do
				if type(savedDate) == "table" then
					local dueAt
					if isNew then
						dueAt = safeNumber(savedDate.dueAt, nil)
					elseif savedDate.remaining ~= nil then
						dueAt = now + math.max(0, safeNumber(savedDate.remaining, 0))
					end
					table.insert(entry.dates, {
						slot  = savedDate.slot,
						stage = savedDate.stage,
						ripe  = savedDate.ripe,
						dueAt = dueAt,
						m     = savedDate.m, -- تطوير الحبة (قولد / رينبو)
					})
				end
			end
		end
		if isNew then
			entry.spawnDueAt = safeNumber(saved.spawnDueAt, nil)
		elseif saved.spawnRemaining ~= nil then
			entry.spawnDueAt = now + math.max(0, safeNumber(saved.spawnRemaining, 0))
		end
	end

	return entry
end

------------------------------------------------------------------
-- إنشاء نخلة واحدة بالحالة الصحيحة حسب الوقت الحقيقي
------------------------------------------------------------------
local function restorePlant(plant, entry, now)
	local def = plant.typeDef

	if entry.state == "soil" then
		if entry.growthStartAt > now then
			-- ما زالت في مرحلة التربة (بدون إعادة تأثير الدائرة الترابية)
			PalmGrowthService.scheduleStartAt(plant, entry.growthStartAt)
			return
		end
		-- حان وقت النمو أثناء الغياب: النمو بدأ في وقته الحقيقي
		entry.state = "growing"
		entry.growth = { startAt = entry.growthStartAt, total = PalmGrowthService.randomTotalTime(def) }
	end

	if entry.state == "growing" then
		local growth = entry.growth
		local completedAt = growth.startAt + growth.total
		if completedAt > now then
			PalmGrowthService.start(plant, growth.startAt, growth.total)
			return
		end
		-- اكتملت أثناء الغياب: تظهر مكتملة، ودورة التمر تبدأ من وقت الاكتمال الحقيقي
		if PalmGrowthService.restoreComplete(plant) then
			DateService.restore(plant, {}, completedAt + (def.firstDateDelay or 7))
		end
		return
	end

	if entry.state == "complete" then
		if PalmGrowthService.restoreComplete(plant) then
			DateService.restore(plant, entry.dates, entry.spawnDueAt)
		end
	end
end

------------------------------------------------------------------
-- الاسترجاع: إعادة إنشاء النخلات في مزرعة اللاعب الحالية
------------------------------------------------------------------
function PlantPersistence.restorePlayer(player, farmIndex, savedPlants)
	local basePart = FarmService.getBasePart(farmIndex)
	if not basePart then
		warn("[PlantPersistence] لم يتم العثور على أرضية المزرعة " .. tostring(farmIndex))
		return false
	end

	-- منع التكرار: أي نخلات سابقة لهذا اللاعب في هذا السيرفر تُحذف قبل الاسترجاع
	PlantRegistry.clearPlayer(player.UserId)
	Runtime.clearPlayer(player)

	if type(savedPlants) ~= "table" then
		return true
	end

	local half = basePart.Size * 0.5
	local restored = 0
	local now = Util.now()

	for _, saved in ipairs(savedPlants) do
		if restored >= Config.Planting.MaxPalmsPerFarm then
			break
		end

		if type(saved) == "table" and VALID_STATES[saved.state] then
			-- الموقع داخل حدود المزرعة الحالية
			local localX = math.clamp(safeNumber(saved.x, 0), -half.X, half.X)
			local localZ = math.clamp(safeNumber(saved.z, 0), -half.Z, half.Z)
			local approx = basePart.CFrame:PointToWorldSpace(Vector3.new(localX, half.Y, localZ))
			local surfacePoint = Util.getTopSurfacePoint(basePart, approx)

			-- منع تكرار نخلة في نفس المكان
			if not PlantRegistry.isTooClose(player.UserId, surfacePoint, 0.5) then
				local def = PalmTypes.resolve(saved.type)
				local plant = PlantRegistry.create(player, farmIndex, surfacePoint, def.id)
				plant.localPosition = basePart.CFrame:PointToObjectSpace(surfacePoint)
				plant.container = Runtime.createPlantContainer(player, plant.id)

				local ok, err = pcall(function()
					restorePlant(plant, normalize(saved, def, now), now)
				end)
				if not ok then
					warn("[PlantPersistence] فشل استرجاع نخلة: " .. tostring(err))
					plant.rawSaved = saved
				end

				restored += 1
			end
		end
	end

	return true
end

return PlantPersistence
```

---

## 20. HarvestService (معدّل)
📍 `ServerScriptService > Modules > HarvestService` **(ModuleScript)**

```lua
--[[
	HarvestService  (ModuleScript)
	المكان: ServerScriptService > Modules > HarvestService

	نظام جمع التمر:
		• الجمع يتم عبر ProximityPrompt الموجود على الحبة الناضجة فقط.
		• كل نخلة تعطي أداة التمر الخاصة بنوعها (PalmTypes.dateTool).
		• الحبة المطوّرة (قولد / رينبو) تعطي أداة التمر المطوّرة بنفس التطوير.
		• التحقق كامل في السيرفر:
			- بيانات اللاعب محمّلة ومسترجعة (DataService).
			- اللاعب هو صاحب المزرعة.
			- الحبة وصلت المرحلة الأخيرة لنوعها.
			- لم يتم جمعها مسبقاً.
			- المسافة بين اللاعب والحبة منطقية.
			- تهدئة لمنع سبام الجمع.

	حركة الجمع (تلاحق الشخصية حتى تلمسها فعلياً):
		1) عند الضغط تُعلَّم الحبة كمجموعة ويُحذف زر التفاعل فوراً (لا جمع مرتين).
		2) يُحرَّر مكان الحبة على النخلة (يمكن أن تنمو حبة جديدة مكانها).
		3) يطير موديل التمر نحو HumanoidRootPart بسرعة متزايدة، ويُعاد حساب الهدف
		   في كل إطار، فإذا تحرك اللاعب يتبعه التمر. لا توجد مدة ثابتة تنتهي قبل الوصول.
		4) الوصول = عندما يلمس التمر جسم الشخصية فعلياً (المسافة بين التمر ومركز
		   الشخصية أقل من نصف عرض الجسم + هامش اللمس).
		5) بعد اللمس يلتصق التمر بالشخصية لحظة قصيرة ثم يختفي، وبعدها مباشرة
		   تُعطى أداة التمر في Backpack. لا تُعطى الأداة قبل الوصول، ومرة واحدة فقط.

	الأمان أثناء الطيران:
		• الحبة الطائرة تُسجَّل "قيد التسليم" في InventoryService، فإذا خرج
		  اللاعب أثناء الطيران تُحفظ ضمن أدواته ولا تضيع، ولا تُعطى مرة ثانية.
		• إذا مات اللاعب أثناء الطيران يختفي التمر وتُحجز الأداة له وتُعطى مع
		  شخصيته الجديدة (بدون فقدان أو تكرار).
		• حد أمان زمني (FlyMaxTime) لو تعطل شيء، يسلّم الأداة بنفس الطريقة الآمنة.

	ملاحظة أمنية: لا يوجد أي RemoteEvent لجمع التمر، فالحدث يأتي من
	ProximityPrompt.Triggered وهو حدث سيرفر لا يستطيع اللاعب تزويره بمكان
	أو حبة من اختياره.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local Runtime = require(script.Parent.Runtime)
local RateLimiter = require(script.Parent.RateLimiter)
local PalmTypes = require(script.Parent.PalmTypes)
local FarmService = require(script.Parent.FarmService)
local DateService = require(script.Parent.DateService)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local DateMutations = require(script.Parent.DateMutations)

local HarvestService = {}

local limiter = RateLimiter.new(Config.Dates.CollectCooldown)

------------------------------------------------------------------
-- نقطة الهدف على الشخصية ونصف عرض الجسم (للمس الحقيقي)
------------------------------------------------------------------
local function getCharacterTarget(player)
	local character, _, root = Util.getCharacterParts(player)
	if not character then
		return nil
	end
	-- نصف عرض الجسم أفقياً (HumanoidRootPart عرضه 2 عادة)
	local bodyRadius = math.max(root.Size.X, root.Size.Z) * 0.5
	return root.Position, bodyRadius, character
end

-- نصف حجم موديل التمر (حتى يُحسب اللمس من سطحه وليس من مركزه)
local function getModelRadius(model)
	local ok, size = pcall(function()
		local _, boundsSize = model:GetBoundingBox()
		return boundsSize
	end)
	if ok and size then
		return math.min(size.X, size.Y, size.Z) * 0.5
	end
	return 0.5
end

------------------------------------------------------------------
-- طيران موديل التمر نحو اللاعب حتى يلمسه
-- onFinish(arrived) يُستدعى مرة واحدة فقط
------------------------------------------------------------------
local function flyToPlayer(player, model, onFinish)
	local settings = Config.Dates

	-- فصل الموديل عن النخلة: لو حُذفت النخلة أثناء الطيران لا يتأثر
	model.Parent = Runtime.getPlayerFolder(player)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		elseif descendant:IsA("ProximityPrompt") then
			descendant:Destroy()
		end
	end

	local startPivot = model:GetPivot()
	local rotation = startPivot - startPivot.Position
	local startCenter = Util.getModelCenter(model)
	local pivotOffset = startPivot.Position - startCenter
	local modelRadius = getModelRadius(model)

	local position = startCenter     -- موقع التمر على المسار (بدون القوس)
	local speed = settings.FlyStartSpeed
	local traveled = 0
	local elapsed = 0
	local finished = false
	local absorbing = false
	local absorbElapsed = 0
	local connection

	local function finish(arrived)
		if finished then return end
		finished = true
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if model.Parent then
			model:Destroy()
		end
		onFinish(arrived)
	end

	connection = RunService.Heartbeat:Connect(function(deltaTime)
		-- خرج اللاعب: الأداة محفوظة مسبقاً كـ "قيد التسليم"
		if not player.Parent then
			finish(false)
			return
		end
		-- حُذف الموديل لأي سبب: نُكمل التسليم حتى لا يخسر اللاعب الحبة
		if not model.Parent then
			finish(false)
			return
		end

		elapsed += deltaTime
		if elapsed >= settings.FlyMaxTime then
			finish(false)
			return
		end

		local target, bodyRadius = getCharacterTarget(player)
		if not target then
			-- مات اللاعب أو لا توجد شخصية: تُحجز الأداة للشخصية القادمة
			finish(false)
			return
		end

		-- بعد اللمس: يلتصق التمر بالشخصية لحظة قصيرة ثم يختفي
		if absorbing then
			absorbElapsed += deltaTime
			model:PivotTo(CFrame.new(target + pivotOffset) * rotation)
			if absorbElapsed >= settings.FlyAbsorbTime then
				finish(true)
			end
			return
		end

		-- تحرك بسرعة متزايدة نحو الموقع الحالي للشخصية (ملاحقة مستمرة)
		speed = math.min(speed + settings.FlyAcceleration * deltaTime, settings.FlyMaxSpeed)
		local toTarget = target - position
		local remaining = toTarget.Magnitude
		local step = speed * deltaTime
		if step >= remaining then
			position = target
			traveled += remaining
			remaining = 0
		else
			position += toTarget.Unit * step
			traveled += step
			remaining -= step
		end

		-- قوس ناعم: أعلى نقطة في منتصف المسار ويتلاشى تماماً عند الوصول
		local progress = traveled / math.max(traveled + remaining, 1e-3)
		local arc = Vector3.new(0, settings.FlyArcHeight * math.sin(math.pi * progress), 0)
		local visual = position + arc

		model:PivotTo(CFrame.new(visual + pivotOffset) * rotation)

		-- اللمس الفعلي: سطح التمر وصل لجسم الشخصية
		local touchDistance = bodyRadius + modelRadius + settings.FlyTouchDistance
		if (visual - target).Magnitude <= touchDistance then
			absorbing = true
			absorbElapsed = 0
		end
	end)
end

------------------------------------------------------------------
-- التحقق وتنفيذ الجمع
------------------------------------------------------------------
function HarvestService.collect(player, plant, date)
	if not player or not player.Parent then return false end
	if not plant or not plant.alive then return false end
	if not date or date.collected then return false end

	-- لا جمع قبل اكتمال تحميل البيانات
	if not DataService.isReady(player) then
		Remotes.notify(player, "جاري تحميل بياناتك، انتظر لحظة")
		return false
	end

	-- الملكية
	if plant.userId ~= player.UserId then
		Remotes.notify(player, "هذه ليست مزرعتك")
		return false
	end
	if not FarmService.isOwner(player, plant.farmIndex) then
		return false
	end

	-- المرحلة الأخيرة لنوع هذه النخلة فقط
	local def = plant.typeDef or PalmTypes.getDefault()
	if not date.ripe or date.stage ~= PalmTypes.getFinalStage(def) then
		Remotes.notify(player, "التمر لم ينضج بعد")
		return false
	end

	if not date.model or not date.model.Parent then
		return false
	end

	-- تهدئة
	local allowed, reason = limiter:tryUse(player)
	if not allowed then
		if reason then Remotes.notify(player, reason) end
		return false
	end

	-- المسافة
	local _, _, root = Util.getCharacterParts(player)
	if not root then
		return false
	end
	local center = Util.getModelCenter(date.model)
	if (center - root.Position).Magnitude > Config.Dates.HarvestDistance + 5 then
		Remotes.notify(player, "أنت بعيد عن التمر")
		return false
	end

	-- أداة التمر الخاصة بهذا النوع وتطوير الحبة (قولد / رينبو) الذي حدده السيرفر عند إنشائها
	local toolName = DateMutations.getToolName(def, date.mutation)
	if not InventoryService.hasTemplate(toolName) then
		warn(("[HarvestService] الأداة %s غير موجودة في ServerStorage"):format(toolName))
		Remotes.notify(player, "أداة التمر غير متوفرة حالياً")
		return false
	end

	-- 1) تعليم الحبة كمجموعة وحذف زر التفاعل قبل أي شيء (منع الجمع المزدوج)
	date.collected = true
	if date.prompt then
		date.prompt.Enabled = false
		date.prompt:Destroy()
		date.prompt = nil
	end

	-- 2) تحرير المكان على النخلة مع الاحتفاظ بالموديل للطيران
	local flyingModel = DateService.releaseDate(plant, date, true)

	-- 3) تسجيل الأداة "قيد التسليم" (تُحفظ لو خرج اللاعب أثناء الطيران)
	InventoryService.addPending(player, toolName)

	local function deliver()
		InventoryService.deliverPending(player, toolName)
	end

	-- 4) الطيران ثم التسليم بعد اللمس
	if flyingModel then
		flyToPlayer(player, flyingModel, deliver)
	else
		deliver()
	end

	return true
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function HarvestService.init()
	for _, def in ipairs(PalmTypes.getPlantable()) do
		if not InventoryService.hasTemplate(def.dateTool) then
			warn(("[HarvestService] أداة التمر %s غير موجودة في ServerStorage"):format(def.dateTool))
		end
	end

	-- حقن المعالج في نظام التمر (بدون تبعية دائرية)
	DateService.OnPromptTriggered = function(player, plant, date)
		HarvestService.collect(player, plant, date)
	end

	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
	end)
end

return HarvestService
```

---

## 21. SellService (معدّل)
📍 `ServerScriptService > Modules > SellService` **(ModuleScript)**

```lua
--[[
	SellService  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > SellService

	نظام بيع التمر:
		• ProximityPrompt باسم SellGui2 (في أي مكان داخل Workspace): عند الضغط
		  يطلب السيرفر من العميل فتح واجهة البيع (RemoteEvent: OpenGui).
		• RemoteEvent: SellDates يرسل نوع البيع فقط:
			"all"  = بيع كل أدوات التمر في Backpack واليد.
			"held" = بيع أداة التمر الممسوكة في اليد فقط.
		• السعر عشوائي صحيح لكل حبة ضمن نطاق نوعها (PalmTypes.sellPrice)،
		  ويُحسب في السيرفر فقط. العميل لا يرسل سعراً ولا اسم أداة.

	الحماية:
		• البيع فقط لأدوات حقيقية موجودة مع اللاعب الآن (Backpack أو الشخصية).
		• كل أداة تُفصل وتُحذف فوراً في نفس خطوة الحساب، فلا يمكن بيعها مرتين.
		• نوع الأداة وقيمتها يُحددان في السيرفر من اسمها.
		• تحميل البيانات، القرب من مكان البيع، تهدئة لمنع السبام.
		• الفلوس تُضاف عبر MoneyService فقط ثم يُطلب حفظ سريع.

	التحديث السادس:
		• التمر المطوّر: سعر الحبة = سعر النوع العشوائي × مضاعف التطوير
		  (قولد ×1.5، رينبو ×5) مقرّباً لعدد صحيح. التطوير يُعرف من اسم الأداة الذي
		  يحدده السيرفر عند الجمع، ولا يمكن للعميل تغييره.
		• مضاعف الأموال من لوحة الأونر (LiveSettings) يُطبَّق على مجموع البيع.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local RateLimiter = require(script.Parent.RateLimiter)
local DateMutations = require(script.Parent.DateMutations)
local LiveSettings = require(script.Parent.LiveSettings)
local DataService = require(script.Parent.DataService)
local MoneyService = require(script.Parent.MoneyService)
local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local NumberFormat = require(SharedModules:WaitForChild("NumberFormat"))

local SellService = {}

local SellConfig = Config.Sell
local limiter = RateLimiter.new(SellConfig.Cooldown)
local random = Random.new()

local sellPrompts = {} -- [prompt] = true (يمكن وجود أكثر من مكان بيع بنفس الاسم)

------------------------------------------------------------------
-- أماكن البيع
------------------------------------------------------------------
local function bindPrompt(prompt)
	if not prompt:IsA("ProximityPrompt") or prompt.Name ~= SellConfig.PromptName then
		return
	end
	if sellPrompts[prompt] then
		return
	end
	sellPrompts[prompt] = true

	prompt.Triggered:Connect(function(player)
		if not DataService.isReady(player) then
			Remotes.notify(player, "جاري تحميل بياناتك، انتظر لحظة")
			return
		end
		Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.Sell)
	end)

	prompt.Destroying:Connect(function()
		sellPrompts[prompt] = nil
	end)
end

local function isNearSellPoint(player)
	local _, _, root = Util.getCharacterParts(player)
	if not root then
		return false
	end
	for prompt in pairs(sellPrompts) do
		local position = Util.getInstancePosition(prompt.Parent)
		if position and (position - root.Position).Magnitude <= SellConfig.MaxDistance then
			return true
		end
	end
	return false
end

------------------------------------------------------------------
-- سعر حبة واحدة (عشوائي صحيح ضمن نطاق نوعها)
------------------------------------------------------------------
local function rollPrice(def, mutation)
	local minPrice = math.floor(def.sellPrice.min)
	local maxPrice = math.max(minPrice, math.floor(def.sellPrice.max))
	local base = random:NextInteger(minPrice, maxPrice)
	return math.floor(base * DateMutations.getMultiplier(mutation) + 0.5)
end

-- أدوات التمر الحقيقية داخل حاوية (Backpack أو الشخصية)
local function collectDateTools(container, list)
	if not container then return end
	for _, child in ipairs(container:GetChildren()) do
		if #list >= SellConfig.MaxPerSale then
			return
		end
		if child:IsA("Tool") then
			local def, mutation = DateMutations.parseDateTool(child.Name)
			if def then
				table.insert(list, { tool = child, def = def, mutation = mutation })
			end
		end
	end
end

------------------------------------------------------------------
-- تنفيذ البيع
------------------------------------------------------------------
function SellService.sell(player, mode)
	if mode ~= RemoteNames.SellModes.All and mode ~= RemoteNames.SellModes.Held then
		return false, "طلب غير صالح"
	end

	local allowed, reason = limiter:tryUse(player)
	if not allowed then
		return false, reason
	end

	if not DataService.isReady(player) or not MoneyService.isTracking(player) then
		return false, "جاري تحميل بياناتك، انتظر لحظة"
	end

	local character = Util.getCharacterParts(player)
	if not character then
		return false, "شخصيتك غير جاهزة"
	end

	if not isNearSellPoint(player) then
		return false, "يجب أن تكون عند مكان البيع"
	end

	-- جمع الأدوات المطلوب بيعها
	local items = {}
	if mode == RemoteNames.SellModes.Held then
		collectDateTools(character, items)
		if #items == 0 then
			return false, "يجب أن تمسك تمراً في يدك"
		end
		-- اليد تحمل أداة واحدة فقط
		items = { items[1] }
	else
		collectDateTools(player:FindFirstChildOfClass("Backpack"), items)
		collectDateTools(character, items)
		if #items == 0 then
			return false, "لا يوجد معك تمر للبيع"
		end
	end

	-- حساب القيمة وحذف كل أداة في نفس الخطوة (بدون أي انتظار)
	local total, count = 0, 0
	for _, item in ipairs(items) do
		local tool = item.tool
		-- الأداة ما زالت مع اللاعب فعلاً (لم تُبع ولم تُنقل)
		local parent = tool.Parent
		local stillOwned = parent ~= nil
			and (parent == character or (parent:IsA("Backpack") and parent.Parent == player))
		if stillOwned then
			tool.Parent = nil
			tool:Destroy()
			total += rollPrice(item.def, item.mutation)
			count += 1
		end
	end

	if count == 0 or total <= 0 then
		return false, "لا يوجد معك تمر للبيع"
	end

	-- مضاعف الأموال (إن كان مفعّلاً من لوحة الأونر)
	local boost = LiveSettings.getMoneyMultiplier()
	total = math.floor(total * boost + 0.5)

	MoneyService.add(player, total)
	DataService.requestSave(player)

	local boostText = boost > 1 and (" (مضاعف ×%s)"):format(tostring(boost)) or ""
	return true, ("بعت %d تمرة وحصلت على %s فلوس%s"):format(count, NumberFormat.abbreviate(total), boostText)
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function SellService.init()
	for _, descendant in ipairs(Workspace:GetDescendants()) do
		if descendant.Name == SellConfig.PromptName then
			bindPrompt(descendant)
		end
	end
	Workspace.DescendantAdded:Connect(function(descendant)
		if descendant.Name == SellConfig.PromptName then
			bindPrompt(descendant)
		end
	end)
	if next(sellPrompts) == nil then
		warn(("[SellService] لم يتم العثور على ProximityPrompt باسم %s، سيتم الربط عند إضافته"):format(SellConfig.PromptName))
	end

	-- sell لا تحتوي أي انتظار، فكل طلب يُنفَّذ كاملاً قبل التالي (لا بيع مزدوج)
	Remotes.get(RemoteNames.SellDates).OnServerEvent:Connect(function(player, mode)
		local ok, success, message = pcall(SellService.sell, player, mode)
		if not ok then
			warn("[SellService] خطأ: " .. tostring(success))
			Remotes.notify(player, "حدث خطأ أثناء البيع")
			return
		end
		if message then
			Remotes.notify(player, message)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
	end)
end

return SellService
```

---

## 22. ShopService (معدّل)
📍 `ServerScriptService > Modules > ShopService` **(ModuleScript)**

```lua
--[[
	ShopService  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > ShopService

	نظام متجر البذور:
		• ProximityPrompt باسم ShopGuiPr داخل BayPat: عند الضغط يطلب السيرفر من
		  العميل فتح واجهة المتجر (RemoteEvent: OpenGui).
		• المخزون موحّد لكل لاعبي السيرفر، ويُحدَّث كل 5 دقائق (ShopConfig):
			- لكل بذرة احتمال توفر (100% / 67% / 33% / 18% / 10%).
			- إذا توفرت تُختار كمية عشوائية أكبر من صفر.
			- إذا لم تتوفر تظهر "غير متوفر" حتى التحديث القادم.
		• حالة المتجر تُنشر للعملاء في ReplicatedStorage > PalmShopState كخصائص:
			Stock1..5      الكمية الحالية
			Available1..5  هل ظهر هذا النوع في آخر تحديث
			NextRestock    وقت التحديث القادم (Workspace:GetServerTimeNow)
		  العميل يعرض فقط، ولا يستطيع تغيير المخزون الحقيقي.
		• فتح وإغلاق الواجهة لا يغيّر المخزون.

	الشراء (RemoteEvent: BuySeed يرسل رقم الزر فقط):
		• العميل لا يرسل السعر ولا اسم البذرة؛ السيرفر يحددهما من ShopConfig.
		• التحقق: رقم صالح، تحميل البيانات، قرب اللاعب من BayPat، توفر المخزون،
		  كفاية الرصيد، وجود أداة البذرة في ServerStorage.
		• التنفيذ بدون أي انتظار بين الفحص والخصم: خصم الفلوس، إنقاص المخزون،
		  إعطاء البذرة. فلا يمكن شراء نفس القطعة مرتين بإرسال طلبات متعددة.
		• تهدئة + منع تنفيذ طلبين في نفس الوقت لكل لاعب.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local RateLimiter = require(script.Parent.RateLimiter)
local PalmTypes = require(script.Parent.PalmTypes)
local ShopConfig = require(script.Parent.ShopConfig)
local DataService = require(script.Parent.DataService)
local MoneyService = require(script.Parent.MoneyService)
local InventoryService = require(script.Parent.InventoryService)
local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))
local NumberFormat = require(SharedModules:WaitForChild("NumberFormat"))

local ShopService = {}

local limiter = RateLimiter.new(ShopConfig.PurchaseCooldown)
local random = Random.new()

local stateFolder
local shopPart
local stocks = {}     -- [index] = الكمية الحالية
local available = {}  -- [index] = ظهر في آخر تحديث
local nextRestockAt = 0
local restockId = 0   -- يزيد مع كل تجديد حقيقي (العميل يعرض إشعار ShopRes عند تغيّره)
local chances = {}    -- [index] = احتمال التوفر الحالي (يبدأ من ShopConfig، والأونر يغيّره)
for index, item in ipairs(ShopConfig.Items) do
	chances[index] = item.chance
end

------------------------------------------------------------------
-- نشر الحالة للعملاء (عرض فقط)
------------------------------------------------------------------
local function publishItem(index)
	if not stateFolder then return end
	stateFolder:SetAttribute("Stock" .. index, stocks[index] or 0)
	stateFolder:SetAttribute("Available" .. index, available[index] == true)
end

local function publishAll()
	for index in ipairs(ShopConfig.Items) do
		publishItem(index)
	end
	stateFolder:SetAttribute("NextRestock", nextRestockAt)
	stateFolder:SetAttribute("RestockInterval", ShopConfig.RestockInterval)
	stateFolder:SetAttribute("RestockId", restockId)
end

------------------------------------------------------------------
-- إعادة تحديث المخزون (موحّد لكل السيرفر)
------------------------------------------------------------------
function ShopService.restock()
	for index, item in ipairs(ShopConfig.Items) do
		if random:NextNumber() < (chances[index] or item.chance) then
			local minStock = math.max(1, math.floor(item.minStock))
			local maxStock = math.max(minStock, math.floor(item.maxStock))
			stocks[index] = random:NextInteger(minStock, maxStock)
			available[index] = true
		else
			stocks[index] = 0
			available[index] = false
		end
	end
	nextRestockAt = Workspace:GetServerTimeNow() + ShopConfig.RestockInterval
	-- تجديد حقيقي واحد = رقم جديد واحد (إشعار واحد وصوت واحد عند كل لاعب)
	restockId += 1
	publishAll()
end

function ShopService.getStock(index)
	return stocks[index] or 0
end

------------------------------------------------------------------
-- أوامر الإدارة (تُستدعى من OwnerPanelService فقط بعد التحقق من الأونر)
------------------------------------------------------------------
local function validIndex(index)
	return type(index) == "number" and index % 1 == 0 and ShopConfig.Items[index] ~= nil
end

local function clampStock(amount)
	return math.clamp(math.floor(tonumber(amount) or 0), 0, 9999)
end

-- إعادة تعيين: كل المخزون صفر (بدون إشعار تجديد)
function ShopService.resetStock()
	for index in ipairs(ShopConfig.Items) do
		stocks[index] = 0
		available[index] = false
	end
	publishAll()
end

function ShopService.setStock(index, amount)
	if not validIndex(index) then return false end
	stocks[index] = clampStock(amount)
	available[index] = stocks[index] > 0
	publishItem(index)
	return true
end

function ShopService.addStock(index, amount)
	if not validIndex(index) then return false end
	stocks[index] = clampStock((stocks[index] or 0) + clampStock(amount))
	available[index] = stocks[index] > 0
	publishItem(index)
	return true
end

-- كل الأنواع متوفرة بأقصى كمية لها
function ShopService.fillAll()
	for index, item in ipairs(ShopConfig.Items) do
		stocks[index] = math.max(stocks[index] or 0, math.max(1, math.floor(item.maxStock)))
		available[index] = true
	end
	publishAll()
end

-- percent: 0 - 100
function ShopService.setChance(index, percent)
	if not validIndex(index) then return false end
	percent = tonumber(percent)
	if not percent or percent ~= percent then return false end
	chances[index] = math.clamp(percent, 0, 100) / 100
	return true
end

-- التجديد القادم بعد عدد ثوانٍ
function ShopService.setNextRestockIn(seconds)
	seconds = tonumber(seconds)
	if not seconds or seconds ~= seconds then return false end
	nextRestockAt = Workspace:GetServerTimeNow() + math.clamp(seconds, 1, 86400)
	publishAll()
	return true
end

function ShopService.getState()
	local items = {}
	for index, item in ipairs(ShopConfig.Items) do
		local def = PalmTypes.get(item.palmType)
		table.insert(items, {
			index     = index,
			name      = def and def.displayName or tostring(item.palmType),
			price     = item.price,
			stock     = stocks[index] or 0,
			available = available[index] == true,
			chance    = math.floor((chances[index] or item.chance) * 1000 + 0.5) / 10,
		})
	end
	return {
		items       = items,
		nextRestock = math.max(0, nextRestockAt - Workspace:GetServerTimeNow()),
	}
end

-- خيارات القائمة في لوحة الأونر
function ShopService.getItemOptions()
	local options = {}
	for index, item in ipairs(ShopConfig.Items) do
		local def = PalmTypes.get(item.palmType)
		table.insert(options, { value = index, label = ("%d - %s"):format(index, def and def.displayName or tostring(item.palmType)) })
	end
	return options
end

------------------------------------------------------------------
-- ربط ProximityPrompt الخاص بالمتجر
------------------------------------------------------------------
local function bindPrompt(prompt)
	if not prompt or not prompt:IsA("ProximityPrompt") or prompt:GetAttribute("PF_ShopBound") then
		return
	end
	prompt:SetAttribute("PF_ShopBound", true)
	prompt.Triggered:Connect(function(player)
		if not DataService.isReady(player) then
			Remotes.notify(player, "جاري تحميل بياناتك، انتظر لحظة")
			return
		end
		Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.Shop)
	end)
end

local function findShop()
	local part = Util.findWorkspaceDescendant(ShopConfig.PromptPartName)
	if not part then
		return false
	end
	shopPart = part
	local prompt = part:FindFirstChild(ShopConfig.PromptName, true)
	if prompt then
		bindPrompt(prompt)
		return true
	end
	return false
end

------------------------------------------------------------------
-- الشراء
------------------------------------------------------------------
local function isNearShop(player)
	local _, _, root = Util.getCharacterParts(player)
	if not root then
		return false
	end
	local position = Util.getInstancePosition(shopPart)
	if not position then
		return false
	end
	return (position - root.Position).Magnitude <= ShopConfig.MaxDistance
end

function ShopService.purchase(player, index)
	-- 1) نوع البيانات: رقم صحيح ضمن عدد الأزرار فقط
	if type(index) ~= "number" or index ~= index or index % 1 ~= 0 or index < 1 or index > #ShopConfig.Items then
		return false, "طلب غير صالح"
	end

	local allowed, reason = limiter:tryUse(player)
	if not allowed then
		return false, reason
	end

	local item = ShopConfig.Items[index]
	local def = PalmTypes.get(item.palmType)
	if not def then
		warn(("[ShopService] النوع %s غير موجود في PalmTypes"):format(tostring(item.palmType)))
		return false, "هذا المنتج غير متاح"
	end

	-- 2) البيانات محمّلة
	if not DataService.isReady(player) then
		return false, "جاري تحميل بياناتك، انتظر لحظة"
	end

	-- 3) قرب اللاعب من المتجر
	if not shopPart or not shopPart.Parent then
		findShop()
	end
	if not isNearShop(player) then
		return false, "يجب أن تكون عند المتجر"
	end

	-- 4) المخزون
	if not available[index] then
		return false, "هذه البذرة غير متوفرة حالياً"
	end
	if (stocks[index] or 0) <= 0 then
		return false, "نفد مخزون " .. def.displayName
	end

	-- 5) الأداة موجودة
	if not InventoryService.hasTemplate(def.seedTool) then
		warn(("[ShopService] البذرة %s غير موجودة في ServerStorage"):format(def.seedTool))
		return false, "هذه البذرة غير متوفرة حالياً"
	end

	-- 6) الرصيد والخصم في خطوة واحدة (بدون أي انتظار قبلها)
	local price = item.price
	local spent = MoneyService.trySpend(player, price)
	if not spent then
		return false, ("فلوسك غير كافية (السعر %s)"):format(NumberFormat.abbreviate(price))
	end

	-- 7) إنقاص المخزون ثم إعطاء البذرة
	stocks[index] -= 1
	publishItem(index)

	if not InventoryService.giveTool(player, def.seedTool, 1) then
		-- فشل الإعطاء: إرجاع الفلوس والمخزون
		MoneyService.add(player, price)
		stocks[index] += 1
		publishItem(index)
		return false, "تعذّر إعطاء البذرة، لم يتم خصم أي فلوس"
	end

	DataService.requestSave(player)
	return true, ("اشتريت %s بـ %s فلوس"):format(def.seedTool, NumberFormat.abbreviate(price))
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function ShopService.init()
	stateFolder = ReplicatedStorage:FindFirstChild(SharedConfig.ShopStateFolder)
	if not stateFolder then
		stateFolder = Instance.new("Folder")
		stateFolder.Name = SharedConfig.ShopStateFolder
		stateFolder.Parent = ReplicatedStorage
	end

	ShopService.restock()

	-- مؤقت التحديث الموحّد
	task.spawn(function()
		while true do
			local waitTime = nextRestockAt - Workspace:GetServerTimeNow()
			if waitTime > 0 then
				task.wait(math.min(waitTime, 1))
			else
				ShopService.restock()
			end
		end
	end)

	-- ربط المتجر (ولو أُضيف للماب لاحقاً)
	if not findShop() then
		warn(("[ShopService] لم يتم العثور على %s > %s، سيتم الربط عند إضافته"):format(ShopConfig.PromptPartName, ShopConfig.PromptName))
		local connection
		connection = Workspace.DescendantAdded:Connect(function(descendant)
			if descendant.Name == ShopConfig.PromptName or descendant.Name == ShopConfig.PromptPartName then
				task.defer(function()
					if findShop() and connection then
						connection:Disconnect()
						connection = nil
					end
				end)
			end
		end)
	end

	-- ملاحظة: purchase لا تحتوي أي انتظار (yield)، فكل طلب يُنفَّذ كاملاً قبل الطلب التالي
	-- ولا يمكن لطلبين متزامنين أن يريا نفس الرصيد أو نفس المخزون.
	Remotes.get(RemoteNames.BuySeed).OnServerEvent:Connect(function(player, index)
		local ok, success, message = pcall(ShopService.purchase, player, index)
		if not ok then
			warn("[ShopService] خطأ: " .. tostring(success))
			Remotes.notify(player, "حدث خطأ أثناء الشراء")
			return
		end
		if message then
			Remotes.notify(player, message)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
	end)
end

return ShopService
```

---

## 23. MoneyService (معدّل)
📍 `ServerScriptService > Modules > MoneyService` **(ModuleScript)**

```lua
--[[
	MoneyService  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > MoneyService

	نظام العملة "فلوس":
		• الرصيد موجود في ذاكرة السيرفر فقط، ويُحفظ ضمن ملف بيانات اللاعب (DataService).
		• كل إضافة أو خصم تتم من السيرفر فقط عبر add / trySpend، ولا يوجد أي
		  RemoteEvent يسمح للعميل بتغيير رصيده.
		• العميل يعرض الرصيد من خاصية Money على اللاعب (يضبطها السيرفر).
		  تغيير الخاصية من العميل لا يصل للسيرفر ولا يؤثر على الرصيد الحقيقي.
		• لا أرصدة سالبة، ولا أرقام غير صالحة (NaN / لا نهائية / كسور).
]]

local Config = require(script.Parent.Config)

local MoneyService = {}

local balances = {} -- [userId] = number

local MoneyConfig = Config.Money

local function sanitize(value)
	value = tonumber(value)
	if not value or value ~= value or value == math.huge or value == -math.huge then
		return 0
	end
	return math.clamp(math.floor(value), 0, MoneyConfig.MaxMoney)
end

-- مبلغ صالح للعمليات: عدد صحيح موجب
local function isValidAmount(amount)
	return type(amount) == "number"
		and amount == amount
		and amount > 0
		and amount ~= math.huge
		and amount % 1 == 0
		and amount <= MoneyConfig.MaxMoney
end

local function publish(player)
	local balance = balances[player.UserId]
	if balance ~= nil and player.Parent then
		player:SetAttribute(MoneyConfig.AttributeName, balance)
	end
end

------------------------------------------------------------------
-- تجهيز اللاعب بعد تحميل بياناته
------------------------------------------------------------------
-- savedMoney = القيمة المحفوظة (nil للاعب جديد)
function MoneyService.setup(player, savedMoney)
	if savedMoney == nil then
		balances[player.UserId] = sanitize(MoneyConfig.StartingMoney)
	else
		balances[player.UserId] = sanitize(savedMoney)
	end
	publish(player)
end

function MoneyService.isTracking(player)
	return balances[player.UserId] ~= nil
end

function MoneyService.get(player)
	return balances[player.UserId] or 0
end

------------------------------------------------------------------
-- إضافة فلوس (البيع مثلاً). يعيد true والرصيد الجديد.
------------------------------------------------------------------
function MoneyService.add(player, amount)
	local balance = balances[player.UserId]
	if balance == nil or not isValidAmount(amount) then
		return false, balance or 0
	end
	balance = math.min(balance + amount, MoneyConfig.MaxMoney)
	balances[player.UserId] = balance
	publish(player)
	return true, balance
end

------------------------------------------------------------------
-- خصم فلوس إذا كان الرصيد كافياً (الشراء مثلاً). يعيد true والرصيد الجديد.
-- الفحص والخصم في نفس الخطوة بدون أي انتظار، فلا يمكن خصم نفس الرصيد مرتين.
------------------------------------------------------------------
function MoneyService.trySpend(player, amount)
	local balance = balances[player.UserId]
	if balance == nil or not isValidAmount(amount) then
		return false, balance or 0
	end
	if balance < amount then
		return false, balance
	end
	balance -= amount
	balances[player.UserId] = balance
	publish(player)
	return true, balance
end

------------------------------------------------------------------
-- خصم إداري (لوحة الأونر): يخصم المبلغ أو كل الرصيد إن كان أقل، ولا يصبح سالباً أبداً.
-- يعيد true والرصيد الجديد والمبلغ الذي خُصم فعلاً.
------------------------------------------------------------------
function MoneyService.remove(player, amount)
	local balance = balances[player.UserId]
	if balance == nil or not isValidAmount(amount) then
		return false, balance or 0, 0
	end
	local taken = math.min(balance, amount)
	balance -= taken
	balances[player.UserId] = balance
	publish(player)
	return true, balance, taken
end

-- القيمة التي تُحفظ في DataStore
function MoneyService.getForSave(player)
	return balances[player.UserId]
end

function MoneyService.cleanup(player)
	balances[player.UserId] = nil
end

function MoneyService.init()
	-- التحميل والحفظ والتنظيف تتم من DataService
end

return MoneyService
```

---

## 24. SecretMissionService (معدّل)
📍 `ServerScriptService > Modules > SecretMissionService` **(ModuleScript)**

```lua
--[[
	SecretMissionService  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > SecretMissionService

	المهمة السرية (كل القرارات في السيرفر):
		1) اللاعب يضغط ProximityPrompt "MhmtZr11" داخل MhmtPart:
			• لم يبدأ المهمة   → يطلب السيرفر فتح واجهة SecrQw (OpenGui: "Mission").
			• المهمة نشطة      → إذا كان يملك "العود الضايع": يُحذف العود من كل أماكن أدواته،
			                       تُعطى بذرة "نخلة العود" مرة واحدة، وتنتهي المهمة.
			                       وإلا تظهر رسالة: يحتاج إحضار العود (ويُعاد إظهار عوده إذا اختفى).
			• المهمة مكتملة    → رسالة أنه أكملها مسبقاً (المكافأة مرة واحدة فقط).
		2) زر SecrZr1 يرسل RemoteEvent "StartMission" بدون أي بيانات:
			• التحقق: تحميل البيانات، القرب من MhmtPart، المهمة غير نشطة وغير مكتملة،
			  وجود الأدوات في ServerStorage، ثم خصم 150,000 فلوس في خطوة واحدة.
			• نجاح → تبدأ المهمة، يظهر عود خاص باللاعب فوق MhmtAly، ويُرسل
			  OpenGui: "MissionStarted" لإغلاق الواجهة وإظهار إشعار البدء.
			• رصيد غير كافٍ → رسالة واضحة، لا خصم ولا بدء.
		3) العود في العالم نسخة خاصة بكل لاعب (Model وليس Tool، فلا يُلتقط باللمس):
			• زر "التقاط" يملكه صاحب العود فقط (OwnerUserId)، والسيرفر يرفض أي لاعب آخر.
			• عند الالتقاط يحصل على Tool "العود الضايع" في Backpack.
			• العود محفوظ ضمن أدوات اللاعب (InventoryService)، فلا يفقده عند الموت أو الخروج.

	البيانات المحفوظة (قسم "mission" داخل ملف بيانات اللاعب):
		{ status = "none" | "active" | "completed", paid, startedAt,
		  oudPickedUp, completedAt, rewardGiven }
	إذا خرج قبل التقاط العود، يظهر عوده من جديد عند عودته والمهمة ما زالت نشطة.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local RateLimiter = require(script.Parent.RateLimiter)
local PalmTypes = require(script.Parent.PalmTypes)
local MissionConfig = require(script.Parent.MissionConfig)
local DataService = require(script.Parent.DataService)
local MoneyService = require(script.Parent.MoneyService)
local InventoryService = require(script.Parent.InventoryService)
local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local NumberFormat = require(SharedModules:WaitForChild("NumberFormat"))

local SecretMissionService = {}

local STATUS = { None = "none", Active = "active", Completed = "completed" }

local limiter = RateLimiter.new(MissionConfig.Cooldown)
local pickupLimiter = RateLimiter.new(0.5)

local states = {}   -- [userId] = حالة المهمة
local pickups = {}  -- [userId] = Model العود في العالم
local runtimeFolder

------------------------------------------------------------------
-- الحالة والحفظ
------------------------------------------------------------------
local function defaultState()
	return {
		status      = STATUS.None,
		paid        = false,
		startedAt   = nil,
		oudPickedUp = false,
		completedAt = nil,
		rewardGiven = false,
	}
end

local function sanitize(saved)
	local state = defaultState()
	if type(saved) ~= "table" then
		return state
	end
	if saved.status == STATUS.Active or saved.status == STATUS.Completed then
		state.status = saved.status
	end
	state.paid        = saved.paid == true
	state.startedAt   = tonumber(saved.startedAt)
	state.oudPickedUp = saved.oudPickedUp == true
	state.completedAt = tonumber(saved.completedAt)
	state.rewardGiven = saved.rewardGiven == true
	-- مكافأة مستلمة = مهمة مكتملة دائماً (منع تكرار المكافأة)
	if state.rewardGiven then
		state.status = STATUS.Completed
	end
	return state
end

local function publish(player)
	local state = states[player.UserId]
	if state and player.Parent then
		player:SetAttribute("SecretMission", state.status)
	end
end

------------------------------------------------------------------
-- أدوات مساعدة
------------------------------------------------------------------
local partCache = {} -- [name] = Instance (بحث عميق مرة واحدة ثم من الذاكرة)

local function findPart(name, className)
	local cached = partCache[name]
	if cached and cached.Parent and cached:IsDescendantOf(Workspace) then
		return cached
	end
	local found = Util.findWorkspaceDescendant(name, className)
	partCache[name] = found
	return found
end

local function isNearMission(player)
	local _, _, root = Util.getCharacterParts(player)
	if not root then
		return false
	end
	local position = Util.getInstancePosition(findPart(MissionConfig.PromptPartName))
	if not position then
		return false
	end
	return (position - root.Position).Magnitude <= MissionConfig.MaxDistance
end

local function getRewardDef()
	return PalmTypes.get(MissionConfig.RewardPalmType)
end

local function templatesReady()
	local oud = ServerStorage:FindFirstChild(MissionConfig.OudToolName)
	local rewardDef = getRewardDef()
	return oud ~= nil and oud:IsA("Tool")
		and rewardDef ~= nil
		and InventoryService.hasTemplate(rewardDef.seedTool)
end

local function getRuntimeFolder()
	if runtimeFolder and runtimeFolder.Parent then
		return runtimeFolder
	end
	runtimeFolder = Workspace:FindFirstChild(MissionConfig.RuntimeFolderName)
	if not runtimeFolder then
		runtimeFolder = Instance.new("Folder")
		runtimeFolder.Name = MissionConfig.RuntimeFolderName
		runtimeFolder.Parent = Workspace
	end
	return runtimeFolder
end

------------------------------------------------------------------
-- العود في العالم (نسخة خاصة بكل لاعب)
------------------------------------------------------------------
local function removePickup(userId)
	local model = pickups[userId]
	pickups[userId] = nil
	if model and model.Parent then
		model:Destroy()
	end
end

-- مكان مختلف لكل نسخة حتى لا تتداخل عوود اللاعبين: 0، +1، -1، +2، -2 ...
local function getFreeSlot()
	local used = {}
	for _, model in pairs(pickups) do
		local slot = model:GetAttribute("Slot")
		if slot then used[slot] = true end
	end
	local slot = 0
	while used[slot] do
		slot += 1
	end
	return slot
end

local function slotOffset(slot)
	if slot == 0 then return 0 end
	local step = math.ceil(slot / 2)
	return (slot % 2 == 1) and step or -step
end

local onPickupTriggered

local function spawnPickup(player)
	local userId = player.UserId
	if pickups[userId] and pickups[userId].Parent then
		return pickups[userId]
	end

	local template = ServerStorage:FindFirstChild(MissionConfig.OudToolName)
	local spawnPart = findPart(MissionConfig.SpawnPartName, "BasePart")
	if not template or not template:IsA("Tool") then
		warn(("[SecretMissionService] الأداة %s غير موجودة في ServerStorage"):format(MissionConfig.OudToolName))
		return nil
	end
	if not spawnPart or not spawnPart:IsA("BasePart") then
		warn(("[SecretMissionService] البارت %s غير موجود في Workspace"):format(MissionConfig.SpawnPartName))
		return nil
	end

	-- نحوّل نسخة الأداة إلى Model ثابت (لا يُلتقط باللمس ولا تعمل سكربتاته)
	local toolCopy = template:Clone()
	local model = Instance.new("Model")
	model.Name = "LostOud_" .. userId
	for _, child in ipairs(toolCopy:GetChildren()) do
		child.Parent = model
	end
	toolCopy:Destroy()

	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BaseScript") or descendant:IsA("ModuleScript") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = true
			descendant.AssemblyLinearVelocity = Vector3.zero
		elseif descendant:IsA("JointInstance") or descendant:IsA("WeldConstraint") then
			-- الأجزاء مثبتة كلها، فلا حاجة للحام (ويمنع تحرك الأجزاء عند التثبيت)
			descendant:Destroy()
		end
	end

	local parts = Util.getVisibleParts(model, false)
	if #parts == 0 then
		warn("[SecretMissionService] أداة العود لا تحتوي أي بارت")
		model:Destroy()
		return nil
	end
	model.PrimaryPart = model:FindFirstChild("Handle") or parts[1]

	-- فوق سطح MhmtAly، داخل حدوده، وكل لاعب في مكان مختلف قليلاً
	local slot = getFreeSlot()
	local half = spawnPart.Size * 0.5
	local maxOffset = math.max(0, half.X - 1)
	local offsetX = math.clamp(slotOffset(slot) * MissionConfig.PickupSpread, -maxOffset, maxOffset)
	local approx = spawnPart.CFrame:PointToWorldSpace(Vector3.new(offsetX, 0, 0))
	local surfacePoint = Util.getTopSurfacePoint(spawnPart, approx)
	Util.placeModelOnSurface(model, surfacePoint + Vector3.new(0, MissionConfig.PickupHeightOffset, 0), parts, "center")

	model:SetAttribute("OwnerUserId", userId)
	model:SetAttribute("Slot", slot)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PickupOudPrompt"
	prompt.ActionText = "التقاط"
	prompt.ObjectText = MissionConfig.OudToolName
	prompt.HoldDuration = 0
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = MissionConfig.PickupDistance
	-- PalmInteractionClient يخفي هذا الزر عن كل اللاعبين ما عدا صاحبه
	prompt:SetAttribute("OwnerUserId", userId)
	prompt.Parent = model.PrimaryPart

	prompt.Triggered:Connect(function(triggeringPlayer)
		onPickupTriggered(triggeringPlayer, userId, model)
	end)

	model.Parent = getRuntimeFolder()
	pickups[userId] = model
	return model
end

onPickupTriggered = function(player, ownerUserId, model)
	-- لا يمكن لأي لاعب أخذ عود لاعب آخر
	if player.UserId ~= ownerUserId then
		return
	end
	if pickups[ownerUserId] ~= model or not model.Parent then
		return
	end
	if not pickupLimiter:tryUse(player) then
		return
	end
	if not DataService.isReady(player) then
		return
	end

	local state = states[player.UserId]
	if not state or state.status ~= STATUS.Active then
		removePickup(player.UserId)
		return
	end

	-- يملك عوداً بالفعل: لا نعطيه نسخة ثانية
	if InventoryService.countOwned(player, MissionConfig.OudToolName) > 0 then
		removePickup(player.UserId)
		state.oudPickedUp = true
		return
	end

	-- المسافة (حماية إضافية فوق مسافة الزر)
	local _, _, root = Util.getCharacterParts(player)
	if not root or not model.PrimaryPart
		or (model.PrimaryPart.Position - root.Position).Magnitude > MissionConfig.PickupDistance + 6 then
		return
	end

	removePickup(player.UserId)
	if not InventoryService.giveTool(player, MissionConfig.OudToolName, 1) then
		-- فشل الإعطاء: نعيد العود للعالم حتى لا تتوقف المهمة
		spawnPickup(player)
		Remotes.notify(player, "تعذّر التقاط العود، حاول مرة أخرى")
		return
	end

	state.oudPickedUp = true
	DataService.requestSave(player)
	Remotes.notify(player, "التقطت " .. MissionConfig.OudToolName .. "! ارجع إلى المهمة لتسليمه")
end

------------------------------------------------------------------
-- إنهاء المهمة
------------------------------------------------------------------
local function completeMission(player, state)
	local rewardDef = getRewardDef()
	if not rewardDef or not InventoryService.hasTemplate(rewardDef.seedTool) then
		warn("[SecretMissionService] بذرة المكافأة غير موجودة في ServerStorage")
		return false, "المكافأة غير متاحة حالياً، حاول لاحقاً"
	end

	-- حذف العود من كل أماكن أدوات اللاعب
	local removed = InventoryService.removeAll(player, MissionConfig.OudToolName)
	if removed <= 0 then
		return false, "تحتاج إلى إحضار " .. MissionConfig.OudToolName
	end

	-- المكافأة مرة واحدة فقط
	if not state.rewardGiven then
		state.rewardGiven = true
		InventoryService.giveTool(player, rewardDef.seedTool, MissionConfig.RewardAmount)
	end

	state.status = STATUS.Completed
	state.completedAt = os.time()
	removePickup(player.UserId)
	publish(player)
	DataService.requestSave(player)

	return true, ("أكملت المهمة السرية! حصلت على بذرة %s"):format(rewardDef.seedTool)
end

------------------------------------------------------------------
-- زر المهمة MhmtZr11
------------------------------------------------------------------
local function onMissionPrompt(player)
	if not limiter:tryUse(player) then
		return
	end
	if not DataService.isReady(player) then
		Remotes.notify(player, "جاري تحميل بياناتك، انتظر لحظة")
		return
	end
	if not isNearMission(player) then
		return
	end

	local state = states[player.UserId]
	if not state then return end

	if state.status == STATUS.Completed then
		Remotes.notify(player, "أكملت المهمة السرية من قبل")
		return
	end

	if state.status == STATUS.Active then
		if InventoryService.countOwned(player, MissionConfig.OudToolName) > 0 then
			local _, message = completeMission(player, state)
			if message then
				Remotes.notify(player, message)
			end
		else
			-- إذا اختفى عوده (مثلاً خرج قبل التقاطه) يظهر من جديد
			state.oudPickedUp = false
			spawnPickup(player)
			Remotes.notify(player, "تحتاج إلى إحضار " .. MissionConfig.OudToolName)
		end
		return
	end

	-- لم يبدأ المهمة بعد: فتح واجهة المهمة
	Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.Mission)
end

------------------------------------------------------------------
-- بدء المهمة (SecrZr1)
------------------------------------------------------------------
function SecretMissionService.start(player)
	local allowed = limiter:tryUse(player)
	if not allowed then
		return false, nil
	end
	if not DataService.isReady(player) or not MoneyService.isTracking(player) then
		return false, "جاري تحميل بياناتك، انتظر لحظة"
	end

	local state = states[player.UserId]
	if not state then
		return false, "جاري تحميل بياناتك، انتظر لحظة"
	end
	if state.status == STATUS.Active then
		return false, "المهمة السرية نشطة بالفعل"
	end
	if state.status == STATUS.Completed then
		return false, "أكملت المهمة السرية من قبل"
	end

	if not isNearMission(player) then
		return false, "يجب أن تكون عند مكان المهمة"
	end
	if not templatesReady() then
		warn("[SecretMissionService] أداة العود أو بذرة نخلة العود غير موجودة في ServerStorage")
		return false, "المهمة غير متاحة حالياً"
	end

	-- الفحص والخصم في خطوة واحدة (لا يمكن الخصم مرتين)
	local spent = MoneyService.trySpend(player, MissionConfig.Cost)
	if not spent then
		return false, ("فلوسك غير كافية! تحتاج %s فلوس لبدء المهمة"):format(NumberFormat.abbreviate(MissionConfig.Cost))
	end

	state.status = STATUS.Active
	state.paid = true
	state.startedAt = os.time()
	state.oudPickedUp = false
	publish(player)

	spawnPickup(player)
	DataService.requestSave(player)

	Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.MissionStarted)
	return true, nil
end

------------------------------------------------------------------
-- أوامر الإدارة (تُستدعى من OwnerPanelService فقط بعد التحقق من الأونر)
------------------------------------------------------------------
-- نسخة من حالة المهمة للعرض
function SecretMissionService.getStatus(player)
	local state = states[player.UserId]
	if not state then
		return nil
	end
	return {
		status      = state.status,
		paid        = state.paid,
		startedAt   = state.startedAt,
		oudPickedUp = state.oudPickedUp,
		ownsOud     = InventoryService.countOwned(player, MissionConfig.OudToolName) > 0,
		completedAt = state.completedAt,
		rewardGiven = state.rewardGiven,
	}
end

-- إعادة ضبط المهمة بالكامل: يحذف العود من اللاعب ومن العالم، ويستطيع البدء من جديد
function SecretMissionService.adminReset(player)
	if not states[player.UserId] then
		return false
	end
	InventoryService.removeAll(player, MissionConfig.OudToolName)
	removePickup(player.UserId)
	states[player.UserId] = defaultState()
	publish(player)
	DataService.requestSave(player)
	return true
end

-- إكمال المهمة إدارياً. giveReward = true يعطي بذرة المكافأة إذا لم تُستلم من قبل.
function SecretMissionService.adminComplete(player, giveReward)
	local state = states[player.UserId]
	if not state then
		return false, "بيانات اللاعب غير محمّلة"
	end
	InventoryService.removeAll(player, MissionConfig.OudToolName)
	removePickup(player.UserId)
	local rewarded = false
	if giveReward and not state.rewardGiven then
		local rewardDef = getRewardDef()
		if rewardDef and InventoryService.giveTool(player, rewardDef.seedTool, MissionConfig.RewardAmount) then
			state.rewardGiven = true
			rewarded = true
		end
	end
	state.status = STATUS.Completed
	state.completedAt = os.time()
	publish(player)
	DataService.requestSave(player)
	return true, rewarded
end

-- إعطاء مكافأة المهمة (بذور نخلة العود) يدوياً بدون تغيير حالة المهمة
function SecretMissionService.adminGiveReward(player, amount)
	local rewardDef = getRewardDef()
	if not rewardDef or not InventoryService.hasTemplate(rewardDef.seedTool) then
		return false
	end
	local ok = InventoryService.giveTool(player, rewardDef.seedTool, amount)
	if ok then
		DataService.requestSave(player)
	end
	return ok
end

------------------------------------------------------------------
-- ربط زر المهمة
------------------------------------------------------------------
local function bindPrompt(prompt)
	if not prompt:IsA("ProximityPrompt") or prompt:GetAttribute("PF_MissionBound") then
		return
	end
	prompt:SetAttribute("PF_MissionBound", true)
	prompt.Triggered:Connect(function(player)
		local ok, err = pcall(onMissionPrompt, player)
		if not ok then
			warn("[SecretMissionService] خطأ: " .. tostring(err))
		end
	end)
end

local function findPrompt()
	local part = findPart(MissionConfig.PromptPartName)
	local prompt = part and part:FindFirstChild(MissionConfig.PromptName, true)
	if prompt then
		bindPrompt(prompt)
		return true
	end
	return false
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function SecretMissionService.init()
	-- قسم "mission" داخل ملف بيانات اللاعب
	DataService.registerSection("mission", {
		setup = function(player, saved)
			states[player.UserId] = sanitize(saved)
			publish(player)
		end,
		getForSave = function(player)
			local state = states[player.UserId]
			if not state then return nil end
			return {
				status      = state.status,
				paid        = state.paid,
				startedAt   = state.startedAt,
				oudPickedUp = state.oudPickedUp,
				completedAt = state.completedAt,
				rewardGiven = state.rewardGiven,
			}
		end,
		cleanup = function(player)
			removePickup(player.UserId)
			states[player.UserId] = nil
		end,
	})

	-- عند العودة: إذا كانت المهمة نشطة ولا يملك العود يظهر عوده من جديد
	DataService.onPlayerReady(function(player)
		local state = states[player.UserId]
		if not state or state.status ~= STATUS.Active then
			return
		end
		-- ننتظر إعطاء الأدوات المحفوظة للشخصية قبل الفحص
		task.wait(2)
		if not player.Parent or states[player.UserId] ~= state or state.status ~= STATUS.Active then
			return
		end
		if InventoryService.countOwned(player, MissionConfig.OudToolName) == 0 then
			state.oudPickedUp = false
			spawnPickup(player)
		end
	end)

	if not findPrompt() then
		warn(("[SecretMissionService] لم يتم العثور على %s > %s، سيتم الربط عند إضافته"):format(MissionConfig.PromptPartName, MissionConfig.PromptName))
		local connection
		connection = Workspace.DescendantAdded:Connect(function(descendant)
			if descendant.Name == MissionConfig.PromptName or descendant.Name == MissionConfig.PromptPartName then
				task.defer(function()
					if connection and findPrompt() then
						connection:Disconnect()
						connection = nil
					end
				end)
			end
		end)
	end

	-- start لا تحتوي أي انتظار، فلا يمكن لطلبين متزامنين الخصم مرتين
	Remotes.get(RemoteNames.StartMission).OnServerEvent:Connect(function(player)
		local ok, result, message = pcall(SecretMissionService.start, player)
		if not ok then
			warn("[SecretMissionService] خطأ: " .. tostring(result))
			Remotes.notify(player, "حدث خطأ أثناء بدء المهمة")
			return
		end
		if message then
			Remotes.notify(player, message)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
		pickupLimiter:clear(player)
		removePickup(player.UserId)
	end)
end

return SecretMissionService
```

---

## 25. ShovelService (معدّل)
📍 `ServerScriptService > Modules > ShovelService` **(ModuleScript)**

```lua
--[[
	ShovelService  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > ShovelService

	نظام حذف النخيل بالمجرفة (Tool باسم "المجرفة" داخل ServerStorage):
		• العميل يرسل رقم النخلة فقط (PlantId) عبر RemoteEvent "RemovePalm".
		• السيرفر لا يثق بأي شيء من العميل، ويتحقق من:
			- نوع البيانات (رقم صحيح موجب).
			- اكتمال تحميل بيانات اللاعب.
			- أن اللاعب يمسك المجرفة فعلياً في يده.
			- أن النخلة موجودة فعلاً ولم تُحذف من قبل.
			- أن النخلة ملك اللاعب وداخل مزرعته هو.
			- المسافة بين اللاعب وقاعدة النخلة.
			- تهدئة لمنع سبام الطلبات.
		• الحذف كامل: الموديل وكل أجزائه، التربة، كل حبات التمر، وأماكن ظهورها.
		• الحذف دائم: النخلة تُزال من سجل النخلات فلا تُكتب في الحفظ، ثم يُطلب
		  حفظ سريع (DataService.requestSave) فلا تعود حتى لو أُغلق السيرفر.

	المجرفة أداة دائمة: تُعطى للاعب عند كل ظهور إذا لم تكن معه
	(يمكن إيقاف ذلك من Config.Shovel.GiveOnSpawn).
]]

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local RateLimiter = require(script.Parent.RateLimiter)
local FarmService = require(script.Parent.FarmService)
local PlantRegistry = require(script.Parent.PlantRegistry)
local DataService = require(script.Parent.DataService)
local RemoteNames = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("RemoteNames"))

local ShovelService = {}

local limiter = RateLimiter.new(Config.Shovel.Cooldown)
local shovelTemplate

------------------------------------------------------------------
-- أداة المجرفة
------------------------------------------------------------------
local function findShovelIn(container)
	if not container then return nil end
	local tool = container:FindFirstChild(Config.ShovelToolName)
	if tool and tool:IsA("Tool") then
		return tool
	end
	return nil
end

-- المجرفة يجب أن تكون ممسوكة في اليد (داخل الشخصية) وليس فقط في الحقيبة
local function findEquippedShovel(character)
	return findShovelIn(character)
end

local function giveShovelIfMissing(player, character)
	if not shovelTemplate then return end

	player:WaitForChild("Backpack", 10)
	task.wait(0.5)

	if not player.Parent or player.Character ~= character or not character.Parent then
		return
	end

	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then return end

	-- منع التكرار: لا نعطي مجرفة إذا كانت معه بالفعل
	if findShovelIn(backpack) or findShovelIn(character) then
		return
	end

	local tool = shovelTemplate:Clone()
	tool.Name = Config.ShovelToolName
	tool.Parent = backpack
end

------------------------------------------------------------------
-- التحقق من طلب الحذف
------------------------------------------------------------------
local function validateRequest(player, plantId)
	-- 1) نوع البيانات: رقم صحيح موجب فقط
	if type(plantId) ~= "number" or plantId ~= plantId or plantId <= 0 or plantId % 1 ~= 0 or plantId > 1e9 then
		return nil, "طلب غير صالح"
	end

	-- 2) البيانات محمّلة
	if not DataService.isReady(player) then
		return nil, "جاري تحميل بياناتك، انتظر لحظة"
	end

	-- 3) الشخصية والمجرفة في اليد
	local character, _, root = Util.getCharacterParts(player)
	if not character then
		return nil, "شخصيتك غير جاهزة"
	end
	if not findEquippedShovel(character) then
		return nil, "يجب أن تمسك " .. Config.ShovelToolName
	end

	-- 4) النخلة موجودة ولم تُحذف
	local plant = PlantRegistry.get(plantId)
	if not plant or not plant.alive or plant.removing then
		return nil, "هذه النخلة غير موجودة"
	end

	-- 5) الملكية: النخلة للاعب نفسه وداخل مزرعته
	if plant.userId ~= player.UserId then
		return nil, "لا يمكنك حذف نخلة لاعب آخر"
	end
	local farmIndex = FarmService.getFarmIndex(player)
	if not farmIndex or plant.farmIndex ~= farmIndex or not FarmService.isOwner(player, farmIndex) then
		return nil, "هذه النخلة ليست في مزرعتك"
	end
	local basePart = FarmService.getBasePart(farmIndex)
	if not basePart or not Util.isPointInsidePart(basePart, plant.position, Config.Planting.BoundsTolerance) then
		return nil, "هذه النخلة ليست في مزرعتك"
	end

	-- 6) المسافة الأفقية بين اللاعب وقاعدة النخلة
	local offset = plant.position - root.Position
	local horizontal = Vector3.new(offset.X, 0, offset.Z).Magnitude
	if horizontal > Config.Shovel.MaxDistance then
		return nil, "أنت بعيد عن النخلة"
	end

	return plant
end

------------------------------------------------------------------
-- تنفيذ الحذف
------------------------------------------------------------------
function ShovelService.removePalm(player, plantId)
	local allowed, reason = limiter:tryUse(player)
	if not allowed then
		return false, reason
	end

	local plant, failReason = validateRequest(player, plantId)
	if not plant then
		return false, failReason
	end

	-- منع حذف نفس النخلة مرتين
	plant.removing = true

	-- حذف كامل: الموديل، التربة، التمر، أماكن الظهور، ومجلد النخلة
	PlantRegistry.remove(plant)

	-- حفظ الحذف بشكل دائم
	DataService.requestSave(player)

	return true, "تم حذف النخلة"
end

------------------------------------------------------------------
-- حذف إداري (لوحة الأونر فقط، بعد التحقق من الأونر في OwnerPanelService)
-- targetUserId: صاحب النخلة المتوقع (حماية من حذف نخلة لاعب آخر بالخطأ)
------------------------------------------------------------------
function ShovelService.adminRemovePalm(targetUserId, plantId)
	if type(plantId) ~= "number" or plantId % 1 ~= 0 then
		return false, "رقم النخلة غير صالح"
	end
	local plant = PlantRegistry.get(plantId)
	if not plant or not plant.alive or plant.removing then
		return false, "هذه النخلة غير موجودة"
	end
	if plant.userId ~= targetUserId then
		return false, "هذه النخلة ليست لهذا اللاعب"
	end
	plant.removing = true
	PlantRegistry.remove(plant)
	local owner = Players:GetPlayerByUserId(targetUserId)
	if owner then
		DataService.requestSave(owner)
	end
	return true, "تم حذف النخلة"
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function ShovelService.init()
	shovelTemplate = ServerStorage:FindFirstChild(Config.ShovelToolName)
	if not shovelTemplate or not shovelTemplate:IsA("Tool") then
		warn(("[ShovelService] الأداة %s غير موجودة في ServerStorage"):format(Config.ShovelToolName))
		shovelTemplate = nil
	end

	Remotes.get(RemoteNames.RemovePalm).OnServerEvent:Connect(function(player, plantId)
		local ok, success, message = pcall(ShovelService.removePalm, player, plantId)
		if not ok then
			warn("[ShovelService] خطأ: " .. tostring(success))
			Remotes.notify(player, "حدث خطأ أثناء حذف النخلة")
			return
		end
		if message then
			Remotes.notify(player, message)
		end
	end)

	if Config.Shovel.GiveOnSpawn then
		local function setupPlayer(player)
			player.CharacterAdded:Connect(function(character)
				giveShovelIfMissing(player, character)
			end)
			if player.Character then
				task.spawn(giveShovelIfMissing, player, player.Character)
			end
		end
		for _, player in ipairs(Players:GetPlayers()) do
			setupPlayer(player)
		end
		Players.PlayerAdded:Connect(setupPlayer)
	end

	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
	end)
end

return ShovelService
```

---

## 26. Remotes (معدّل)
📍 `ServerScriptService > Modules > Remotes` **(ModuleScript)**

```lua
--[[
	Remotes  (ModuleScript)
	المكان: ServerScriptService > Modules > Remotes

	ينشئ مجلد RemoteEvents داخل ReplicatedStorage وكل الأحداث المطلوبة
	تلقائياً عند بدء السيرفر، فلا حاجة لإنشائها يدوياً في الاستوديو.

	الاستخدام من السيرفر:  Remotes.get(RemoteNames.PlantSapling)
	الاستخدام من العميل:   يبحث عن المجلد ثم الحدث بـ WaitForChild
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("RemoteNames"))

local Remotes = {}

local folder
local cache = {}

local function ensureEvent(name)
	local existing = folder:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		cache[name] = existing
		return existing
	end
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = folder
	cache[name] = event
	return event
end

-- RemoteFunction (يُستخدم للوحة الأونر فقط: العميل يطلب والسيرفر يرد بعد التحقق)
local function ensureFunction(name)
	local existing = folder:FindFirstChild(name)
	if existing and existing:IsA("RemoteFunction") then
		cache[name] = existing
		return existing
	end
	local remote = Instance.new("RemoteFunction")
	remote.Name = name
	remote.Parent = folder
	cache[name] = remote
	return remote
end

function Remotes.init()
	if folder then
		return folder
	end

	folder = ReplicatedStorage:FindFirstChild(RemoteNames.Folder)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = RemoteNames.Folder
		folder.Parent = ReplicatedStorage
	end

	ensureEvent(RemoteNames.PlantSapling)
	ensureEvent(RemoteNames.RequestTeleport)
	ensureEvent(RemoteNames.RemovePalm)
	ensureEvent(RemoteNames.BuySeed)
	ensureEvent(RemoteNames.SellDates)
	ensureEvent(RemoteNames.StartMission)
	ensureEvent(RemoteNames.FarmAssigned)
	ensureEvent(RemoteNames.Notify)
	ensureEvent(RemoteNames.OpenGui)
	ensureEvent(RemoteNames.BuyTeleport)
	ensureFunction(RemoteNames.OwnerRequest)

	return folder
end

function Remotes.get(name)
	assert(folder, "Remotes.init() لم يتم تنفيذه بعد")
	local event = cache[name] or folder:FindFirstChild(name)
	assert(event, "RemoteEvent غير موجود: " .. tostring(name))
	cache[name] = event
	return event
end

-- إرسال رسالة قصيرة للاعب (نجاح أو سبب الرفض)
function Remotes.notify(player, message)
	if not player or not player.Parent then
		return
	end
	Remotes.get(RemoteNames.Notify):FireClient(player, message)
end

return Remotes
```

---

## 27. PalmFarmBootstrap (معدّل)
📍 `ServerScriptService > PalmFarmBootstrap` **(Script)**

```lua
--[[
	PalmFarmBootstrap  (Script - عادي وليس ModuleScript)
	المكان: ServerScriptService > PalmFarmBootstrap

	نقطة تشغيل واحدة لكل أنظمة السيرفر.
	كل نظام موجود في ModuleScript مستقل داخل ServerScriptService > Modules،
	وهذا السكربت يتولى الترتيب الصحيح للتهيئة فقط:

		1) Remotes   : إنشاء مجلد RemoteEvents والأحداث داخل ReplicatedStorage
		2) Runtime   : إنشاء مجلد الأشياء المؤقتة في Workspace
		3) FarmService : توزيع المزارع
		4) TeleportService : أزرار الانتقال
		5) DateService / PalmGrowthService : النمو
		6) PlantingService : الزراعة
		7) HarvestService : جمع التمر (طيران التمر نحو اللاعب)
		7.5) ShovelService : حذف النخيل بالمجرفة
		8) InventoryService : حفظ واسترجاع الأدوات والبذور
		8.1) MoneyService : الفلوس
		8.2) ShopService : متجر البذور والمخزون الموحّد
		8.3) SellService : بيع التمر
		8.4) SecretMissionService : المهمة السرية (العود الضايع ← بذرة نخلة العود)
		8.5) PromptTeleportService : أزرار الانتقال TlePro1 (مدفوع) و TlePro2 (مجاني)
		8.6) OwnerPanelService : لوحة تحكم الأونر (UserId فقط)
	0) LiveSettings (أول نظام): سرعة النمو ومضاعف الأموال المشترك
		9) DataService : الحفظ في DataStore واسترجاع تقدّم اللاعب

	أنواع النخيل في PalmTypes، وإعدادات المتجر في ShopConfig، وإعدادات المهمة السرية
	في MissionConfig، وتطويرات التمر في DateMutations، والانتقال في PromptTeleportConfig،
	وصلاحيات الأونر في OwnerConfig (ModuleScripts بدون init).

	لإضافة نظام جديد مستقبلاً: أنشئ ModuleScript داخل Modules يحتوي دالة init()
	ثم أضف سطراً واحداً في القائمة أدناه. لا حاجة لتعديل أي نظام آخر.
]]

local ServerScriptService = game:GetService("ServerScriptService")
local Modules = ServerScriptService:WaitForChild("Modules")

-- بذرة عشوائية مختلفة لكل سيرفر
math.randomseed(os.clock() * 1e6 % 2 ^ 31)

local Remotes = require(Modules:WaitForChild("Remotes"))
local Runtime = require(Modules:WaitForChild("Runtime"))

-- يجب أن تُنشأ الـ RemoteEvents ومجلدات التشغيل قبل أي نظام آخر
Remotes.init()
Runtime.init()

local systems = {
	{ name = "LiveSettings",      module = require(Modules:WaitForChild("LiveSettings")) },
	{ name = "FarmService",       module = require(Modules:WaitForChild("FarmService")) },
	{ name = "TeleportService",   module = require(Modules:WaitForChild("TeleportService")) },
	{ name = "DateService",       module = require(Modules:WaitForChild("DateService")) },
	{ name = "PalmGrowthService", module = require(Modules:WaitForChild("PalmGrowthService")) },
	{ name = "PlantingService",   module = require(Modules:WaitForChild("PlantingService")) },
	{ name = "HarvestService",    module = require(Modules:WaitForChild("HarvestService")) },
	{ name = "ShovelService",     module = require(Modules:WaitForChild("ShovelService")) },
	{ name = "InventoryService",  module = require(Modules:WaitForChild("InventoryService")) },
	{ name = "MoneyService",      module = require(Modules:WaitForChild("MoneyService")) },
	{ name = "ShopService",       module = require(Modules:WaitForChild("ShopService")) },
	{ name = "SellService",       module = require(Modules:WaitForChild("SellService")) },
	-- قبل DataService حتى يُسجَّل قسم حفظ المهمة قبل تحميل أي لاعب
	{ name = "SecretMissionService", module = require(Modules:WaitForChild("SecretMissionService")) },
	{ name = "PromptTeleportService", module = require(Modules:WaitForChild("PromptTeleportService")) },
	{ name = "OwnerPanelService", module = require(Modules:WaitForChild("OwnerPanelService")) },
	-- DataService آخر نظام: يحمّل البيانات ثم يسترجع النخلات والأدوات
	{ name = "DataService",       module = require(Modules:WaitForChild("DataService")) },
}

for _, system in ipairs(systems) do
	if type(system.module.init) == "function" then
		local ok, err = pcall(system.module.init)
		if ok then
			print(("[PalmFarm] تم تشغيل %s"):format(system.name))
		else
			warn(("[PalmFarm] فشل تشغيل %s: %s"):format(system.name, tostring(err)))
		end
	end
end

print("[PalmFarm] النظام جاهز")
```

---

## 28. RemoteNames (معدّل)
📍 `ReplicatedStorage > SharedModules > RemoteNames` **(ModuleScript)**

```lua
--[[
	RemoteNames  (ModuleScript)
	المكان: ReplicatedStorage > SharedModules > RemoteNames

	أسماء مجلد وأحداث RemoteEvents المستخدمة بين السيرفر والعميل.
	هذا الملف هو المصدر الوحيد للأسماء، لذلك أي تعديل يتم من هنا فقط.
	يقوم السيرفر بإنشاء الأحداث تلقائياً عند بدء اللعبة (انظر Modules/Remotes).
]]

local RemoteNames = {}

-- اسم المجلد الذي يحتوي كل الـ RemoteEvents داخل ReplicatedStorage
RemoteNames.Folder = "RemoteEvents"

-- أحداث يرسلها العميل إلى السيرفر
RemoteNames.PlantSapling   = "PlantSapling"    -- طلب زراعة نخلة
RemoteNames.RequestTeleport = "RequestTeleport" -- طلب انتقال
RemoteNames.RemovePalm      = "RemovePalm"      -- طلب حذف نخلة بالمجرفة (يرسل رقم النخلة فقط)
RemoteNames.BuySeed         = "BuySeed"         -- طلب شراء بذرة (يرسل رقم الزر فقط 1..5)
RemoteNames.SellDates       = "SellDates"       -- طلب بيع التمر (يرسل "all" أو "held" فقط)
RemoteNames.StartMission    = "StartMission"    -- طلب بدء المهمة السرية (بدون أي بيانات)
RemoteNames.BuyTeleport     = "BuyTeleport"     -- طلب شراء ميزة انتقال (يرسل معرّف الانتقال فقط، والسيرفر يتحقق)
RemoteNames.OwnerRequest    = "OwnerRequest"    -- RemoteFunction: أوامر لوحة الأونر (السيرفر يتحقق من UserId في كل طلب)

-- أحداث يرسلها السيرفر إلى العميل
RemoteNames.FarmAssigned = "FarmAssigned" -- إبلاغ اللاعب برقم مزرعته
RemoteNames.Notify       = "Notify"       -- رسالة قصيرة للاعب (نجاح / رفض)
RemoteNames.OpenGui      = "OpenGui"      -- فتح واجهة (المتجر / البيع) بعد ضغط ProximityPrompt

-- الواجهات التي يمكن للسيرفر فتحها عبر OpenGui
RemoteNames.GuiKinds = {
	Shop = "Shop",
	Sell = "Sell",
	Mission        = "Mission",        -- فتح واجهة المهمة السرية (SecrQw > SecrFrame)
	MissionStarted = "MissionStarted", -- بدأت المهمة بنجاح: إغلاق الواجهة وإظهار SecrNsQw
	TeleportBuy    = "TeleportBuy",    -- فتح واجهة شراء الانتقال (JzrGui) مع معرّف الانتقال
	TeleportBought = "TeleportBought", -- تم الشراء: إغلاق الواجهة تدريجياً
}

-- أنواع البيع المسموح بها في SellDates
RemoteNames.SellModes = {
	All  = "all",
	Held = "held",
}

-- وجهات الانتقال المسموح بها (يتم التحقق منها في السيرفر أيضاً)
RemoteNames.TeleportTargets = {
	Farm = "farm",
	Shop = "shop",
	Sell = "sell",
}

return RemoteNames
```

---

## 29. SharedConfig (معدّل)
📍 `ReplicatedStorage > SharedModules > SharedConfig` **(ModuleScript)**

```lua
--[[
	SharedConfig  (ModuleScript)
	المكان: ReplicatedStorage > SharedModules > SharedConfig

	إعدادات يحتاجها العميل والسيرفر معاً.
	ملاحظة مهمة: القيم الحساسة (الأوقات، المسافات، الحدود، الأسعار) موجودة في
	ServerScriptService > Modules (Config / PalmTypes / ShopConfig) ويتم التحقق منها في السيرفر.
	القيم هنا للواجهة فقط ولا يُعتمد عليها في الحماية.
]]

local SharedConfig = {}

-- أسماء الواجهة الموجودة في StarterGui (لا تُغيّر)
SharedConfig.Gui = {
	ScreenGui = "TleGui",
	Frame     = "TleFrame",
	FarmButton = "MzrTle",
	ShopButton = "BayTle",
	SellButton = "SellTle",
}

-- واجهة المتجر
SharedConfig.ShopGui = {
	ScreenGui    = "ShopGui",
	Frame        = "ImageFrame",
	CloseButton  = "CloseShop",
	List         = "NojlFrame",
	Timer        = "GtReShop",
	ItemCount    = 5,          -- BayTle1..5 و Stock1..5
	ButtonPrefix = "BayTle",
	StockPrefix  = "Stock",
	PromptPart   = "BayPat",   -- للإغلاق التلقائي عند الابتعاد فقط
}

-- واجهة الفلوس
SharedConfig.MoneyGui = {
	ScreenGui = "MonyGui",
	Frame     = "MonyFrame",
	Text      = "MonyText",
}

-- واجهة البيع
SharedConfig.SellGui = {
	ScreenGui  = "SellItemTm",
	Frame      = "SellFrame",
	SellAll    = "SellZr1",
	SellHeld   = "SellZr2",
	Close      = "SellZr3",
	Text       = "SellNs",
	PromptName = "SellGui2",  -- للإغلاق التلقائي عند الابتعاد فقط
}

-- نصوص المتجر
SharedConfig.ShopText = {
	StockFormat   = "المخزون: %d",
	OutOfStock    = "نفد المخزون",
	Unavailable   = "غير متوفر",
	TimerFormat   = "%d:%02d", -- 5:00 ثم 4:59 ...
}

-- مجلد حالة المتجر الموحدة داخل ReplicatedStorage (ينشئه السيرفر، العميل يقرأ فقط)
SharedConfig.ShopStateFolder = "PalmShopState"

-- خاصية الرصيد على اللاعب (يضبطها السيرفر فقط)
SharedConfig.MoneyAttribute = "Money"

-- خاصية على الأدوات التي يعطيها السيرفر: "Seed" للبذور، "Date" للتمر
SharedConfig.ToolKindAttribute = "PF_Kind"

-- اسم أداة الزراعة الأولى (نفس الاسم الموجود في ServerStorage)
SharedConfig.SaplingToolName = "النخلة الاصيلة"

-- اسم أداة المجرفة (نفس الاسم الموجود في ServerStorage)
SharedConfig.ShovelToolName = "المجرفة"

-- مجلد النخلات المزروعة في Workspace (ينشئه السيرفر)
SharedConfig.RuntimeFolderName = "PalmFarmRuntime"

-- إعدادات واجهة المجرفة (للعرض فقط، الحماية في السيرفر)
SharedConfig.ShovelClientCooldown = 0.3
SharedConfig.ShovelRayDistance    = 500
SharedConfig.ShovelHitboxColor    = Color3.fromRGB(255, 40, 40) -- لون تحديد النخلة (Highlight)
SharedConfig.ShovelHighlightFillTransparency    = 0.45
SharedConfig.ShovelHighlightOutlineTransparency = 0
SharedConfig.ShovelHighlightAlwaysOnTop         = false -- true = يظهر التحديد حتى خلف الجدران

-- تهدئة من جهة العميل فقط لتقليل الطلبات (الحماية الحقيقية في السيرفر)
SharedConfig.ClientTeleportCooldown = 0.5 -- كولداون أزرار MzrTle و BayTle و SellTle
SharedConfig.ClientPlantCooldown    = 1.5
SharedConfig.ClientBuyCooldown      = 0.4
SharedConfig.ClientSellCooldown     = 0.6

-- إغلاق واجهة المتجر/البيع تلقائياً إذا ابتعد اللاعب (0 = بدون إغلاق تلقائي)
SharedConfig.AutoCloseDistance = 35

-- أنميشن واجهة البيع
SharedConfig.SellAnimation = {
	WordDelay      = 0.12, -- بين كل كلمة وأخرى
	TextFadeTime   = 0.25,
	ButtonDelay    = 0.12, -- بين ظهور كل زر وآخر
	ButtonTime     = 0.3,
	ButtonOffsetY  = 12,   -- الأزرار تصعد هذه المسافة (بكسل) أثناء ظهورها
}

------------------------------------------------------------------
-- التحديث الخامس
------------------------------------------------------------------

-- نافذة تأكيد حذف النخلة بالمجرفة
SharedConfig.ShovelConfirmGui = {
	ScreenGui = "MgaGui",
	Frame     = "MgaFrame",
	Confirm   = "MgaButt1", -- تأكيد الحذف
	Cancel    = "MgaButt2", -- إلغاء
}

-- واجهة المهمة السرية
SharedConfig.MissionGui = {
	ScreenGui    = "SecrQw",
	Frame        = "SecrFrame",
	StartButton  = "SecrZr1",  -- بدء المهمة (السيرفر يتحقق ويخصم 150,000)
	CloseButton  = "SecrZr2",  -- إغلاق فقط
	Text         = "SecrNs",   -- نص المهمة (يُكتب حرفاً حرفاً)
	StartedLabel = "SecrNsQw", -- إشعار بدء المهمة
	PromptPart   = "MhmtPart", -- للإغلاق التلقائي عند الابتعاد فقط
}

-- أنميشن واجهة المهمة
SharedConfig.MissionAnimation = {
	CharDelay       = 0.035, -- بين كل حرف وآخر (SecrNs)
	NotifyCharDelay = 0.04,  -- بين كل حرف وآخر (SecrNsQw)
	NotifyHold      = 7,     -- يبقى الإشعار 7 ثوانٍ بعد اكتمال الكتابة
	NotifyFadeTime  = 0.6,   -- ثم يختفي تدريجياً
	ButtonDelay     = 0.12,  -- بين ظهور كل زر وآخر
	ButtonTime      = 0.3,
	ButtonOffsetY   = 12,
}

-- مجلد عوود المهمة في Workspace (ينشئه السيرفر؛ كل لاعب يرى عوده فقط)
SharedConfig.MissionRuntimeFolderName = "SecretMissionRuntime"
SharedConfig.ClientMissionCooldown    = 1

-- زر إخفاء نخلات اللاعبين الآخرين (محلي فقط، لا يُحفظ ولا يغيّر العالم)
SharedConfig.HideOthersToggle = {
	ScreenGui   = "TleGui",
	Button      = "AfaAln11",
	TextShown   = "إخفاء نخلات الآخرين",
	TextHidden  = "إظهار نخلات الآخرين",
	ColorShown  = Color3.fromRGB(60, 140, 70),  -- النخلات ظاهرة
	ColorHidden = Color3.fromRGB(170, 55, 55),  -- النخلات مخفية
	Attribute   = "PF_HideOthers",              -- خاصية محلية على اللاعب (عند العميل فقط)
}

-- عداد وقت النمو: يتبع مؤشر الماوس (كمبيوتر) أو إصبع اللاعب (جوال/تابلت)
SharedConfig.GrowthTimer = {
	MaxDistance     = 120,  -- أقصى مسافة بين الكاميرا والهدف
	TouchHoldTime   = 1.5,  -- الجوال: يبقى العداد لحظة بعد رفع الإصبع ثم يختفي
	UpdateInterval  = 1,    -- تحديث النص كل ثانية
	RaycastInterval = 0.1,  -- فحص ما تحت المؤشر 10 مرات في الثانية (خفيف)
	CursorOffset    = Vector2.new(18, -12), -- مكان النص بجانب المؤشر
	TouchOffset     = Vector2.new(0, -70),  -- فوق الإصبع حتى لا يغطيه
	PalmFormat      = "اكتمال النخلة: %s",
	DateNextFormat  = "التمر %d/%d%s — المرحلة التالية: %s",
	DateRipeFormat  = "التمر %d/%d%s — جاهز للجمع بعد: %s",
	TextColor       = Color3.fromRGB(255, 255, 255),
	StrokeColor     = Color3.fromRGB(0, 0, 0),
	BackColor       = Color3.fromRGB(25, 25, 25),
	BackTransparency = 0.3,
}

------------------------------------------------------------------
-- التحديث السادس
------------------------------------------------------------------

-- تطويرات التمر (المظهر عند العميل فقط؛ النوع والسعر يحددهما السيرفر)
SharedConfig.Mutations = {
	Attribute          = "PF_Mutation", -- "Gold" / "Rainbow" على موديل التمر والأداة
	RainbowTag         = "PF_Rainbow",  -- CollectionService: كل ما يجب تلوينه بألوان قوس قزح
	RainbowCycle       = 7,     -- ثوانٍ لدورة ألوان كاملة (بطيء وناعم)
	RainbowUpdateRate  = 20,    -- تحديثات في الثانية
	RainbowMaxDistance = 220,   -- لا تُلوَّن التمور البعيدة عن الكاميرا (توفير الأداء)
	Labels = { Gold = " (قولد)", Rainbow = " (رينبو)" },
}

-- حالة اللعبة المشتركة (مضاعف الأموال وسرعة النمو) داخل ReplicatedStorage
SharedConfig.GameStateFolder = "PalmGameState"

-- إشعار تجديد المتجر (StarterGui > ShopGui > ShopRes)
SharedConfig.ShopRestockNotice = {
	Label    = "ShopRes",
	SoundId  = "rbxassetid://115037290162561",
	TypeTime = 2,    -- كتابة النص كاملاً خلال ثانيتين
	HoldTime = 5,    -- يبقى 5 ثوانٍ
	FadeTime = 0.6,  -- ثم يختفي تدريجياً
}

-- واجهة شراء ميزة الانتقال (StarterGui > JzrGui)
SharedConfig.TeleportGui = {
	ScreenGui = "JzrGui",
	Frame     = "JzrFrame",
	Buy       = "JzrButt1", -- الدفع (السيرفر يتحقق ويخصم)
	Close     = "JzrButt2", -- إغلاق فقط
	Text      = "JzrText",
	PromptPart = "TleProPart1", -- للإغلاق التلقائي عند الابتعاد فقط
	CharDelay     = 0.035,
	ButtonDelay   = 0.12,
	ButtonTime    = 0.3,
	ButtonOffsetY = 12,
	CloseTime     = 0.3,   -- اختفاء الفريم تدريجياً
	ClientCooldown = 1,
}

return SharedConfig
```

---

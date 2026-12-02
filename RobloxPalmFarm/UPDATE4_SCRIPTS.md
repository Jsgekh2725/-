# التحديث الرابع – كل السكربتات الجديدة والمعدّلة (كود كامل)

---

## 1. PalmTypes (جديد)
📍 `ServerScriptService > Modules > PalmTypes` **(ModuleScript)**

```lua
--[[
	PalmTypes  (ModuleScript)  ← جديد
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
		newDateTime      الانتظار بعد نضج حبة قبل بدء حبة جديدة (min / max)
		firstDateDelay   الانتظار بعد اكتمال النخلة قبل أول حبة
		maxDates         الحد الأقصى لحبات التمر في نفس الوقت
		dateAttachParts  أسماء البارتات التي يظهر عليها التمر (nil = القائمة الافتراضية)
		sellPrice        سعر بيع حبة التمر (min / max، عدد صحيح عشوائي لكل حبة)
		seedKey/dateKey  مفاتيح الحفظ داخل inventory (لا تغيّرها بعد النشر)

	لإضافة نوع جديد مستقبلاً: أضف جدولاً جديداً في PalmTypes.List فقط
	(ثم أضفه للمتجر من ShopConfig إن أردت بيعه). لا حاجة لتعديل أي نظام آخر.
]]

local PalmTypes = {}

-- النوع المستخدم للبيانات القديمة التي لا تحتوي نوعاً (قبل هذا التحديث)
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
		growthTime     = { min = 90,  max = 120 },
		dateStageTime  = { min = 20,  max = 30 },
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 10,  max = 15 },
		seedKey        = "saplings", -- نفس مفتاح النسخة السابقة (توافق مع البيانات القديمة)
		dateKey        = "dates",    -- نفس مفتاح النسخة السابقة
	},
	{
		id             = "Nafud",
		displayName    = "نخلة النفود",
		seedTool       = "نخلة النفود",
		dateTool       = "تمر نخلة النفود",
		palmModel      = "Palm2",
		dateStages     = { "Palm21", "Palm22", "Palm23" },
		growthTime     = { min = 160, max = 180 },
		dateStageTime  = { min = 45,  max = 50 },
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 30,  max = 50 },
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
		growthTime     = { min = 250, max = 300 },
		dateStageTime  = { min = 60,  max = 70 },
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 150, max = 200 },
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
		growthTime     = { min = 650, max = 800 },
		dateStageTime  = { min = 80,  max = 100 },
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 700, max = 1250 },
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
		growthTime     = { min = 1500, max = 2000 },
		dateStageTime  = { min = 120, max = 130 },
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 3500, max = 7500 },
		seedKey        = "seed_Tibr",
		dateKey        = "dates_Tibr",
	},
}

------------------------------------------------------------------
-- الفهارس (تُبنى مرة واحدة)
------------------------------------------------------------------
local byId, bySeedTool, byDateTool = {}, {}, {}

for order, def in ipairs(PalmTypes.List) do
	def.order = order
	assert(not byId[def.id], "[PalmTypes] معرّف مكرر: " .. tostring(def.id))
	assert(#def.dateStages >= 1, "[PalmTypes] لا توجد مراحل تمر للنوع " .. tostring(def.id))
	byId[def.id] = def
	bySeedTool[def.seedTool] = def
	byDateTool[def.dateTool] = def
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

-- النوع من معرّف محفوظ (أي قيمة غير معروفة تعود للنوع الافتراضي)
function PalmTypes.resolve(typeId)
	return (type(typeId) == "string" and byId[typeId]) or PalmTypes.getDefault()
end

function PalmTypes.getBySeedTool(toolName)
	return bySeedTool[toolName]
end

function PalmTypes.getByDateTool(toolName)
	return byDateTool[toolName]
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

## 2. ShopConfig (جديد)
📍 `ServerScriptService > Modules > ShopConfig` **(ModuleScript)**

```lua
--[[
	ShopConfig  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > ShopConfig

	كل إعدادات المتجر في مكان واحد (السيرفر فقط، لا يقرأها العميل):
		• Items: كل زر في المتجر مرتبط بنوع نخلة من PalmTypes.
			button     اسم الزر داخل NojlFrame
			stockLabel اسم النص الذي يعرض المخزون
			palmType   معرّف النوع في PalmTypes (منه تُعرف البذرة)
			price      السعر بالفلوس
			chance     احتمال توفر هذا النوع عند كل تحديث (1 = 100%)
			minStock / maxStock  الكمية العشوائية عند التوفر (أكبر من صفر)

	لإضافة بذرة جديدة للمتجر: أضف سطراً في Items بنفس الشكل (وزراً ونصاً بنفس الأسماء في الواجهة).
]]

local ShopConfig = {}

-- مكان فتح المتجر في Workspace
ShopConfig.PromptPartName = "BayPat"
ShopConfig.PromptName     = "ShopGuiPr"

-- أقصى مسافة بين اللاعب و BayPat لتنفيذ الشراء
ShopConfig.MaxDistance = 30

-- منع تكرار الشراء بسبب الضغط السريع
ShopConfig.PurchaseCooldown = 0.35

-- إعادة تحديث المخزون كل 5 دقائق (موحّد لكل لاعبي السيرفر)
ShopConfig.RestockInterval = 300

ShopConfig.Items = {
	{ button = "BayTle1", stockLabel = "Stock1", palmType = "Asil",     price = 100,   chance = 1.00, minStock = 5, maxStock = 10 },
	{ button = "BayTle2", stockLabel = "Stock2", palmType = "Nafud",    price = 300,   chance = 0.67, minStock = 3, maxStock = 6 },
	{ button = "BayTle3", stockLabel = "Stock3", palmType = "Shamikha", price = 1500,  chance = 0.33, minStock = 2, maxStock = 4 },
	{ button = "BayTle4", stockLabel = "Stock4", palmType = "Wadiah",   price = 5000,  chance = 0.18, minStock = 1, maxStock = 3 },
	{ button = "BayTle5", stockLabel = "Stock5", palmType = "Tibr",     price = 25000, chance = 0.10, minStock = 1, maxStock = 2 },
}

return ShopConfig
```

---

## 3. MoneyService (جديد)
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

## 4. ShopService (جديد)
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
end

------------------------------------------------------------------
-- إعادة تحديث المخزون (موحّد لكل السيرفر)
------------------------------------------------------------------
function ShopService.restock()
	for index, item in ipairs(ShopConfig.Items) do
		if random:NextNumber() < item.chance then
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
	publishAll()
end

function ShopService.getStock(index)
	return stocks[index] or 0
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

## 5. SellService (جديد)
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
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local RateLimiter = require(script.Parent.RateLimiter)
local PalmTypes = require(script.Parent.PalmTypes)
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
local function rollPrice(def)
	local minPrice = math.floor(def.sellPrice.min)
	local maxPrice = math.max(minPrice, math.floor(def.sellPrice.max))
	return random:NextInteger(minPrice, maxPrice)
end

-- أدوات التمر الحقيقية داخل حاوية (Backpack أو الشخصية)
local function collectDateTools(container, list)
	if not container then return end
	for _, child in ipairs(container:GetChildren()) do
		if #list >= SellConfig.MaxPerSale then
			return
		end
		if child:IsA("Tool") then
			local def = PalmTypes.getByDateTool(child.Name)
			if def then
				table.insert(list, { tool = child, def = def })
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
			total += rollPrice(item.def)
			count += 1
		end
	end

	if count == 0 or total <= 0 then
		return false, "لا يوجد معك تمر للبيع"
	end

	MoneyService.add(player, total)
	DataService.requestSave(player)

	return true, ("بعت %d تمرة وحصلت على %s فلوس"):format(count, NumberFormat.abbreviate(total))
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

## 6. NumberFormat (جديد)
📍 `ReplicatedStorage > SharedModules > NumberFormat` **(ModuleScript)**

```lua
--[[
	NumberFormat  (ModuleScript)  ← جديد
	المكان: ReplicatedStorage > SharedModules > NumberFormat

	تنسيق الأرقام للعرض (يستخدمه العميل والسيرفر):
		500        -> 500
		1,000      -> 1k
		1,500      -> 1.5k
		28,000     -> 28k
		1,500,000  -> 1.5m
		37,000,000 -> 37m
		2,000,000,000 -> 2b

	الاختصار يقطع (لا يقرّب للأعلى) حتى لا يظهر رصيد أكبر من الحقيقي،
	مثلاً 999,999 تظهر 999.9k وليس 1000k.
]]

local NumberFormat = {}

local UNITS = {
	{ value = 1e12, suffix = "t" },
	{ value = 1e9,  suffix = "b" },
	{ value = 1e6,  suffix = "m" },
	{ value = 1e3,  suffix = "k" },
}

local function trimDecimal(number)
	-- رقم عشري واحد فقط، وبدون ".0"
	local truncated = math.floor(number * 10 + 1e-9) / 10
	if truncated == math.floor(truncated) then
		return string.format("%d", truncated)
	end
	return string.format("%.1f", truncated)
end

-- اختصار الأرقام الكبيرة
function NumberFormat.abbreviate(value)
	value = tonumber(value) or 0
	if value ~= value then
		value = 0
	end
	local negative = value < 0
	value = math.floor(math.abs(value))

	local text
	if value < 1000 then
		text = string.format("%d", value)
	else
		for _, unit in ipairs(UNITS) do
			if value >= unit.value then
				text = trimDecimal(value / unit.value) .. unit.suffix
				break
			end
		end
	end

	return negative and ("-" .. text) or text
end

-- رقم كامل مع فواصل (1,500,000)
function NumberFormat.commas(value)
	value = math.floor(tonumber(value) or 0)
	local text = string.format("%d", math.abs(value))
	local formatted = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if formatted:sub(1, 1) == "," then
		formatted = formatted:sub(2)
	end
	return (value < 0 and "-" or "") .. formatted
end

return NumberFormat
```

---

## 7. ShopClient (جديد)
📍 `StarterGui > ShopGui > ShopClient` **(LocalScript)**

```lua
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
```

---

## 8. MoneyClient (جديد)
📍 `StarterGui > MonyGui > MoneyClient` **(LocalScript)**

```lua
--[[
	MoneyClient  (LocalScript)  ← جديد
	المكان: StarterGui > MonyGui > MoneyClient

	يعرض رصيد "فلوس" في MonyGui > MonyFrame > MonyText ويتحدث تلقائياً
	عند أي تغيير (شراء، بيع، إضافة، خصم).

	الرصيد الحقيقي في السيرفر فقط (MoneyService). هذا السكربت يقرأ خاصية
	Money التي يضبطها السيرفر على اللاعب للعرض فقط.

	التنسيق: 500 / 1k / 28k / 1.5m / 37m (NumberFormat).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))
local NumberFormat = require(SharedModules:WaitForChild("NumberFormat"))

local GuiNames = SharedConfig.MoneyGui

local player = Players.LocalPlayer
local gui = script.Parent

local frame = gui:WaitForChild(GuiNames.Frame)
local moneyText = frame:FindFirstChild(GuiNames.Text, true) or frame:WaitForChild(GuiNames.Text)

local function refresh()
	local balance = tonumber(player:GetAttribute(SharedConfig.MoneyAttribute)) or 0
	moneyText.Text = NumberFormat.abbreviate(balance)
end

refresh()
player:GetAttributeChangedSignal(SharedConfig.MoneyAttribute):Connect(refresh)
```

---

## 9. SellClient (جديد)
📍 `StarterGui > SellItemTm > SellClient` **(LocalScript)**

```lua
--[[
	SellClient  (LocalScript)  ← جديد
	المكان: StarterGui > SellItemTm > SellClient

	واجهة بيع التمر (عرض فقط، البيع والأسعار في السيرفر):
		• تُفتح عندما يطلب السيرفر ذلك بعد ضغط ProximityPrompt "SellGui2"
		  (RemoteEvent: OpenGui) → SellFrame.Visible = true.
		• SellZr1 → بيع كل التمور    (يرسل "all" فقط)
		• SellZr2 → بيع التمر الممسوك (يرسل "held" فقط)
		• SellZr3 → إغلاق SellFrame
		• نتيجة البيع (العدد والمبلغ) تصل كرسالة من السيرفر.

	أنميشن الفتح (بسيط وناعم):
		1) يظهر النص SellNs أولاً كلمة بكلمة.
		2) بعد انتهاء النص تظهر الأزرار الثلاثة واحداً تلو الآخر بصعود وظهور تدريجي.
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
local sellRemote = remotesFolder:WaitForChild(RemoteNames.SellDates)

local GuiNames = SharedConfig.SellGui
local Anim = SharedConfig.SellAnimation

local player = Players.LocalPlayer
local gui = script.Parent

local frame = gui:WaitForChild(GuiNames.Frame)
local textLabel = frame:FindFirstChild(GuiNames.Text, true) or frame:WaitForChild(GuiNames.Text, 10)

local buttons = {}
for _, name in ipairs({ GuiNames.SellAll, GuiNames.SellHeld, GuiNames.Close }) do
	local button = frame:FindFirstChild(name, true) or frame:WaitForChild(name, 10)
	if button and button:IsA("GuiButton") then
		table.insert(buttons, button)
	else
		warn(("[SellClient] الزر %s غير موجود داخل %s"):format(name, GuiNames.Frame))
	end
end

local animToken = 0
local lastSell = 0

------------------------------------------------------------------
-- حفظ القيم الأصلية للعناصر (حتى يعود الأنميشن لنفس التصميم دائماً)
------------------------------------------------------------------
local originals = {}

local function remember(instance)
	local data = { position = nil, props = {}, strokes = {} }
	if instance:IsA("GuiObject") then
		data.position = instance.Position
		data.props.BackgroundTransparency = instance.BackgroundTransparency
	end
	if instance:IsA("TextLabel") or instance:IsA("TextButton") then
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
	originals[instance] = data
end

if textLabel then
	remember(textLabel)
end
for _, button in ipairs(buttons) do
	remember(button)
end

local fullText = textLabel and textLabel.Text or ""

local function setHidden(instance)
	local data = originals[instance]
	if not data then return end
	for prop in pairs(data.props) do
		instance[prop] = 1
	end
	for stroke in pairs(data.strokes) do
		if stroke.Parent then stroke.Transparency = 1 end
	end
end

local function restore(instance)
	local data = originals[instance]
	if not data then return end
	for prop, value in pairs(data.props) do
		instance[prop] = value
	end
	for stroke, value in pairs(data.strokes) do
		if stroke.Parent then stroke.Transparency = value end
	end
	if data.position then
		instance.Position = data.position
	end
end

local function tweenIn(instance, duration)
	local data = originals[instance]
	if not data then return end
	local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local goal = {}
	for prop, value in pairs(data.props) do
		goal[prop] = value
	end
	if data.position then
		goal.Position = data.position
	end
	TweenService:Create(instance, info, goal):Play()
	for stroke, value in pairs(data.strokes) do
		if stroke.Parent then
			TweenService:Create(stroke, info, { Transparency = value }):Play()
		end
	end
end

------------------------------------------------------------------
-- حدود الكلمات للنص (عدد الحروف المرئية بعد كل كلمة)
------------------------------------------------------------------
local function computeWordStops(text)
	local stops = {}
	local ok = pcall(function()
		local count = 0
		local previousSpace = true
		for first, last in utf8.graphemes(text) do
			local grapheme = string.sub(text, first, last)
			local isSpace = string.match(grapheme, "^%s+$") ~= nil
			if isSpace and not previousSpace then
				table.insert(stops, count)
			end
			count += 1
			previousSpace = isSpace
		end
		table.insert(stops, count)
	end)
	if not ok then
		return nil
	end
	return stops
end

------------------------------------------------------------------
-- الأنميشن
------------------------------------------------------------------
local function resetVisuals()
	if textLabel then
		textLabel.MaxVisibleGraphemes = -1
		textLabel.Text = fullText
		restore(textLabel)
	end
	for _, button in ipairs(buttons) do
		restore(button)
		button.Visible = true
	end
end

local function playOpenAnimation()
	animToken += 1
	local token = animToken

	-- الأزرار مخفية حتى ينتهي النص
	for _, button in ipairs(buttons) do
		restore(button)
		setHidden(button)
		local data = originals[button]
		if data and data.position then
			button.Position = data.position + UDim2.fromOffset(0, Anim.ButtonOffsetY)
		end
		button.Visible = false
	end

	-- 1) النص كلمة بكلمة
	if textLabel then
		restore(textLabel)
		textLabel.Text = fullText
		local stops = (not textLabel.RichText) and computeWordStops(fullText) or nil

		setHidden(textLabel)
		tweenIn(textLabel, Anim.TextFadeTime)

		if stops and #stops > 0 then
			textLabel.MaxVisibleGraphemes = 0
			for _, stop in ipairs(stops) do
				task.wait(Anim.WordDelay)
				if token ~= animToken then return end
				textLabel.MaxVisibleGraphemes = stop
			end
			textLabel.MaxVisibleGraphemes = -1
		else
			task.wait(Anim.TextFadeTime)
			if token ~= animToken then return end
		end
	end

	-- 2) الأزرار واحداً تلو الآخر
	for _, button in ipairs(buttons) do
		task.wait(Anim.ButtonDelay)
		if token ~= animToken then return end
		button.Visible = true
		tweenIn(button, Anim.ButtonTime)
	end
end

local function open()
	frame.Visible = true
	task.spawn(playOpenAnimation)
end

local function close()
	-- إيقاف أي أنميشن جارٍ
	animToken += 1
	frame.Visible = false
	resetVisuals()
end

openGuiRemote.OnClientEvent:Connect(function(kind)
	if kind == RemoteNames.GuiKinds.Sell then
		open()
	end
end)

------------------------------------------------------------------
-- الأزرار
------------------------------------------------------------------
local function requestSell(mode)
	if not frame.Visible then return end
	local now = os.clock()
	if now - lastSell < SharedConfig.ClientSellCooldown then
		return
	end
	lastSell = now
	sellRemote:FireServer(mode)
end

for _, button in ipairs(buttons) do
	button.Activated:Connect(function()
		if button.Name == GuiNames.SellAll then
			requestSell(RemoteNames.SellModes.All)
		elseif button.Name == GuiNames.SellHeld then
			requestSell(RemoteNames.SellModes.Held)
		elseif button.Name == GuiNames.Close then
			close()
		end
	end)
end

------------------------------------------------------------------
-- الإغلاق التلقائي عند الابتعاد عن مكان البيع
------------------------------------------------------------------
local sellPrompts = {} -- [prompt] = true

local function trackPrompt(descendant)
	if descendant:IsA("ProximityPrompt") and descendant.Name == GuiNames.PromptName then
		sellPrompts[descendant] = true
		descendant.Destroying:Connect(function()
			sellPrompts[descendant] = nil
		end)
	end
end

for _, descendant in ipairs(Workspace:GetDescendants()) do
	trackPrompt(descendant)
end
Workspace.DescendantAdded:Connect(trackPrompt)

local function isNearSellPoint(root)
	local found = false
	for prompt in pairs(sellPrompts) do
		if prompt.Parent then
			found = true
			local parent = prompt.Parent
			local position = (parent:IsA("BasePart") and parent.Position)
				or (parent:IsA("Attachment") and parent.WorldPosition)
				or nil
			if not position or (position - root.Position).Magnitude <= SharedConfig.AutoCloseDistance then
				return true
			end
		end
	end
	-- إذا لم يكن مكان البيع محمّلاً عند العميل لا نغلق الواجهة
	return not found
end

task.spawn(function()
	while gui.Parent do
		task.wait(1)
		local limit = SharedConfig.AutoCloseDistance
		if frame.Visible and limit and limit > 0 then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and not isNearSellPoint(root) then
				close()
			end
		end
	end
end)
```

---

## 10. Config (معدّل)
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
]]

local PalmTypes = require(script.Parent.PalmTypes)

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
	SavedTools = {},
}

for _, def in ipairs(PalmTypes.List) do
	table.insert(Config.Data.SavedTools, { key = def.seedKey, tool = def.seedTool, kind = "Seed", palmType = def.id })
	table.insert(Config.Data.SavedTools, { key = def.dateKey, tool = def.dateTool, kind = "Date", palmType = def.id })
end

------------------------------------------------------------------
-- أسماء مجلدات التشغيل داخل Workspace (ينشئها السيرفر تلقائياً)
------------------------------------------------------------------
Config.RuntimeFolderName = "PalmFarmRuntime"

return Config
```

---

## 11. DateService (معدّل)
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
]]

local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local PalmTypes = require(script.Parent.PalmTypes)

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
	return PalmTypes.randomIn(getDef(plant).dateStageTime)
end

local function randomNewDateDelay(plant)
	return PalmTypes.randomIn(getDef(plant).newDateTime)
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
local function collectAttachParts(plant)
	local parts = {}
	if not plant.model then
		return parts
	end
	for _, name in ipairs(PalmTypes.getAttachParts(getDef(plant))) do
		local part = plant.model:FindFirstChild(name, true)
		if part and part:IsA("BasePart") then
			parts[name] = part
		end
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
	prompt.ObjectText = getDef(plant).dateTool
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
local function createDateData(plant, slotName, attachPart, stage)
	local date = {
		slotName     = slotName,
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

	local date = createDateData(plant, slotName, attachPart, 1)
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
					local date = createDateData(plant, slotName, attachPart, 1)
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
				local date = createDateData(plant, slotName, attachPart, stage)
				if stage >= finalStage or saved.ripe == true then
					date.stage = finalStage
					date.ripe = true
				else
					local dueAt = tonumber(saved.dueAt)
					if not dueAt or dueAt ~= dueAt then
						dueAt = now + randomStageDelay(plant)
					end
					-- لا يمكن أن يكون الموعد أبعد من أقصى مدة مرحلة (حماية من بيانات خاطئة)
					date.stageDueAt = math.min(dueAt, now + def.dateStageTime.max)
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
	for _, def in ipairs(PalmTypes.List) do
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

## 12. PalmGrowthService (معدّل)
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
	for _, def in ipairs(PalmTypes.List) do
		if not getTemplate(def) then
			warn(("[PalmGrowthService] الموديل %s (%s) غير موجود في ServerStorage"):format(def.palmModel, def.displayName))
		end
	end
end

-- مدة نمو عشوائية حسب النوع
function PalmGrowthService.randomTotalTime(def)
	return PalmTypes.randomIn(def.growthTime)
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

## 13. PlantPersistence (معدّل)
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
		dates           { { slot, stage, ripe, dueAt } } (لحالة complete)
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
		local total = math.clamp(safeNumber(growth.total, def.growthTime.min), 1, def.growthTime.max * 2)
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

## 14. PlantingService (معدّل)
📍 `ServerScriptService > Modules > PlantingService` **(ModuleScript)**

```lua
--[[
	PlantingService  (ModuleScript)
	المكان: ServerScriptService > Modules > PlantingService

	نظام زراعة البذور (كل أنواع النخيل في PalmTypes):
		• يجب أن تكون بذرة في يد اللاعب (داخل الشخصية) وقت الزراعة.
		• السيرفر يتعرف على نوع البذرة من اسم الأداة الممسوكة فعلياً، وكل بذرة
		  تنتج نخلتها فقط (العميل لا يرسل النوع ولا يستطيع تحديده).
		• الزراعة مسموحة فقط داخل GatPart الخاص بمزرعة اللاعب.
		• تتم الزراعة في نفس النقطة التي ضغط عليها اللاعب (أفقياً)، وعلى سطح
		  GatPart تماماً (رأسياً).
		• تختفي الأداة من يده ومن حقيبته بعد نجاح الزراعة.
		• تظهر دائرة ترابية واحدة فقط، ثم تبدأ النخلة بالنمو حسب التوقيت في Config.
		• لا يُسمح بالزراعة قبل اكتمال تحميل بيانات اللاعب.

	كل تحقق يتم في السيرفر: الأداة، الملكية، الحدود، المسافة، التهدئة،
	والتباعد بين النخلات، والحد الأعلى لعدد النخلات، وتحميل البيانات.

	ملاحظة: تنظيف النخلات عند خروج اللاعب أصبح في DataService حتى يتم
	الحفظ أولاً ثم الحذف (منع فقدان البيانات).
]]

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local Runtime = require(script.Parent.Runtime)
local RateLimiter = require(script.Parent.RateLimiter)
local FarmService = require(script.Parent.FarmService)
local PlantRegistry = require(script.Parent.PlantRegistry)
local SoilEffect = require(script.Parent.SoilEffect)
local PalmGrowthService = require(script.Parent.PalmGrowthService)
local DataService = require(script.Parent.DataService)
local PalmTypes = require(script.Parent.PalmTypes)
local InventoryService = require(script.Parent.InventoryService)
local RemoteNames = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("RemoteNames"))

local PlantingService = {}

local limiter = RateLimiter.new(Config.Planting.Cooldown)

------------------------------------------------------------------
-- أداة الزراعة
------------------------------------------------------------------
-- البذرة الممسوكة في اليد ونوعها (الأداة داخل الشخصية = ممسوكة)
local function findEquippedSeed(character)
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Tool") then
			local def = PalmTypes.getBySeedTool(child.Name)
			if def then
				return child, def
			end
		end
	end
	return nil, nil
end

-- حذف أداة واحدة فقط: الممسوكة في اليد (التي تمت بها الزراعة)
-- باقي البذور في الحقيبة تبقى كما هي حتى لا يخسرها اللاعب.
local function consumeSeed(character, tool)
	if tool and tool.Parent == character then
		tool.Parent = nil
		tool:Destroy()
		return true
	end
	return false
end

-- إعطاء بذور (للأنظمة الأخرى). typeId اختياري، الافتراضي النخلة الأصيلة.
function PlantingService.giveSapling(player, amount, typeId)
	local def = PalmTypes.resolve(typeId)
	return InventoryService.giveTool(player, def.seedTool, amount or 1)
end

------------------------------------------------------------------
-- التحقق من طلب الزراعة
------------------------------------------------------------------
local function validateRequest(player, targetPart, position)
	-- 0) يجب أن تكون بيانات اللاعب محمّلة ومسترجعة
	if not DataService.isReady(player) then
		return nil, "جاري تحميل بياناتك، انتظر لحظة"
	end

	-- 1) نوع البيانات القادمة من العميل
	if typeof(position) ~= "Vector3" then
		return nil, "طلب غير صالح"
	end
	if targetPart ~= nil and (typeof(targetPart) ~= "Instance" or not targetPart:IsA("BasePart")) then
		return nil, "طلب غير صالح"
	end
	if position.Magnitude ~= position.Magnitude or position.Magnitude > 100000 then
		return nil, "طلب غير صالح"
	end

	-- 2) الشخصية
	local character, _, root = Util.getCharacterParts(player)
	if not character then
		return nil, "شخصيتك غير جاهزة"
	end

	-- 3) بذرة في يد اللاعب (النوع يُحدد من الأداة الحقيقية وليس من العميل)
	local seedTool, typeDef = findEquippedSeed(character)
	if not seedTool then
		return nil, "يجب أن تمسك بذرة نخلة"
	end

	-- 4) ملكية المزرعة
	local farmIndex = FarmService.getFarmIndex(player)
	if not farmIndex or not FarmService.isOwner(player, farmIndex) then
		return nil, "لا تملك مزرعة"
	end

	local basePart = FarmService.getBasePart(farmIndex)
	if not basePart then
		return nil, "لم يتم العثور على مزرعتك"
	end

	-- 5) مكان الضغط داخل مزرعة اللاعب فقط
	if targetPart and not Util.isPartOrDescendantOf(targetPart, basePart) then
		return nil, "لا يمكنك الزراعة خارج مزرعتك"
	end
	if not Util.isPointInsidePart(basePart, position, Config.Planting.BoundsTolerance) then
		return nil, "لا يمكنك الزراعة خارج مزرعتك"
	end

	-- نفس نقطة الضغط أفقياً، وعلى سطح GatPart تماماً رأسياً
	local surfacePoint = Util.getTopSurfacePoint(basePart, position)

	-- 6) المسافة بين اللاعب ومكان الزراعة
	if (surfacePoint - root.Position).Magnitude > Config.Planting.MaxDistance then
		return nil, "المكان بعيد جداً"
	end

	-- 7) منع زراعة نخلتين في نفس المكان
	if PlantRegistry.isTooClose(player.UserId, surfacePoint, Config.Planting.MinSpacing) then
		return nil, "يوجد نخلة قريبة من هذا المكان"
	end

	-- 8) الحد الأعلى لعدد النخلات
	if PlantRegistry.countPlayerPlants(player.UserId) >= Config.Planting.MaxPalmsPerFarm then
		return nil, "وصلت للحد الأقصى من النخلات"
	end

	return {
		character    = character,
		seedTool     = seedTool,
		typeDef      = typeDef,
		farmIndex    = farmIndex,
		basePart     = basePart,
		surfacePoint = surfacePoint,
	}
end

------------------------------------------------------------------
-- تنفيذ الزراعة
------------------------------------------------------------------
function PlantingService.plant(player, targetPart, position)
	local allowed, reason = limiter:tryUse(player)
	if not allowed then
		return false, reason
	end

	limiter:setBusy(player, true)
	local success, message = false, nil

	local ok, err = pcall(function()
		local context, failReason = validateRequest(player, targetPart, position)
		if not context then
			message = failReason
			return
		end

		-- حذف الأداة أولاً حتى لا يستغلها اللاعب مرتين
		if not consumeSeed(context.character, context.seedTool) then
			message = "يجب أن تمسك بذرة نخلة"
			return
		end

		local surfacePoint = context.surfacePoint
		local plant = PlantRegistry.create(player, context.farmIndex, surfacePoint, context.typeDef.id)
		-- الموقع النسبي داخل المزرعة (يُستخدم في الحفظ لأن رقم المزرعة قد يتغير في سيرفر آخر)
		plant.localPosition = context.basePart.CFrame:PointToObjectSpace(surfacePoint)
		plant.container = Runtime.createPlantContainer(player, plant.id)

		-- دائرة ترابية واحدة فقط مرتبطة بهذه الزراعة
		if not plant.soil then
			plant.soil = SoilEffect.play(plant.container, surfacePoint)
		end

		local soil = plant.soil
		task.delay(Config.Soil.HoldTime, function()
			if not plant.alive or plant.soil ~= soil then return end
			SoilEffect.fade(soil, function()
				if plant.soil == soil then
					plant.soil = nil
				end
			end)
		end)

		-- بعد انتهاء التربة ننتظر 5 ثوانٍ إضافية ثم يبدأ النمو
		local growthDelay = Config.Soil.HoldTime + Config.Soil.FadeTime + Config.Soil.GrowthDelayAfterFade
		PalmGrowthService.scheduleStart(plant, growthDelay)

		success = true
		message = "تمت زراعة " .. context.typeDef.displayName

		-- حفظ سريع: البذرة استُهلكت والنخلة أصبحت ضمن البيانات
		DataService.requestSave(player)
	end)

	limiter:setBusy(player, false)

	if not ok then
		warn("[PlantingService] خطأ: " .. tostring(err))
		return false, "حدث خطأ في الزراعة"
	end

	return success, message
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function PlantingService.init()
	for _, def in ipairs(PalmTypes.List) do
		local template = ServerStorage:FindFirstChild(def.seedTool)
		if not template or not template:IsA("Tool") then
			warn(("[PlantingService] البذرة %s غير موجودة في ServerStorage"):format(def.seedTool))
		end
	end

	Remotes.get(RemoteNames.PlantSapling).OnServerEvent:Connect(function(player, targetPart, position)
		local _, message = PlantingService.plant(player, targetPart, position)
		if message then
			Remotes.notify(player, message)
		end
	end)

	-- إعطاء الشتلات عند الظهور أصبح في InventoryService (مع الحفظ ومنع التكرار)

	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
	end)
end

return PlantingService
```

---

## 15. HarvestService (معدّل)
📍 `ServerScriptService > Modules > HarvestService` **(ModuleScript)**

```lua
--[[
	HarvestService  (ModuleScript)
	المكان: ServerScriptService > Modules > HarvestService

	نظام جمع التمر:
		• الجمع يتم عبر ProximityPrompt الموجود على الحبة الناضجة فقط.
		• كل نخلة تعطي أداة التمر الخاصة بنوعها (PalmTypes.dateTool).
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

	-- أداة التمر الخاصة بهذا النوع
	local toolName = def.dateTool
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
	for _, def in ipairs(PalmTypes.List) do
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

## 17. DataService (معدّل)
📍 `ServerScriptService > Modules > DataService` **(ModuleScript)**

```lua
--[[
	DataService  (ModuleScript)
	المكان: ServerScriptService > Modules > DataService

	نظام الحفظ باستخدام DataStoreService:
		• يحفظ: الفلوس، النخلات (النوع + المكان + حالة النمو + أوقات Unix)،
		  التمر (المكان + المرحلة + وقت المرحلة التالية)، والأدوات (بذور كل الأنواع
		  + تمر كل الأنواع في الحقيبة واليد + التمر الطائر قيد التسليم).
		• أوقات النمو مطلقة بتوقيت Unix، فالنمو يستمر أثناء غياب اللاعب
		  (انظر PlantPersistence)، ولا يعتمد على بقاء السيرفر مفتوحاً.
		• لا يحفظ الموديلات نفسها، بل بياناتها، ثم يعيد إنشاءها عند الدخول.
		• كل القراءة والكتابة عبر UpdateAsync لتجنّب تعارض عمليات الحفظ.
		• قفل جلسة (Session Lock): يمنع سيرفرين من الكتابة على نفس البيانات
		  في نفس الوقت (مثلاً عند الانتقال السريع بين السيرفرات).
		• إعادة المحاولة عند الفشل مع تأخير متزايد، والبيانات تبقى في الذاكرة
		  حتى ينجح الحفظ، فلا تضيع بسبب فشل مؤقت.
		• حفظ عند الخروج + حفظ دوري + BindToClose عند إغلاق السيرفر.
		• لا يُسمح بالزراعة أو الجمع قبل اكتمال التحميل والاسترجاع (isReady).
		• هدية البداية (بذرة واحدة) مرة واحدة فقط لكل UserId: تُسجَّل
		  starterGiftClaimed وتُضاف البذرة إلى الأدوات المحفوظة داخل نفس عملية
		  UpdateAsync الذرية، فلا تتكرر حتى مع الدخول السريع المتكرر أو تعدد
		  السيرفرات أو إعادة تشغيلها، ولا تعتمد على وجود البذرة في الحقيبة.
		• requestSave: حفظ سريع بعد التغييرات المهمة (حذف نخلة، زراعة، شراء، بيع).

	شكل البيانات المحفوظة (قابل للتوسعة: أي حقل جديد يُضاف بجانب الموجود):
	{
		version   = 2,
		money     = 0,
		plants    = { ...انظر PlantPersistence... },
		inventory = { saplings = 0, dates = 0, seed_Nafud = 0, dates_Nafud = 0, ... },
		starterGiftClaimed = true,
		createdAt = os.time(), updatedAt = os.time(),
		sessionLock = { jobId = "...", time = os.time() } أو nil
	}
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local Runtime = require(script.Parent.Runtime)
local FarmService = require(script.Parent.FarmService)
local PlantRegistry = require(script.Parent.PlantRegistry)
local PlantPersistence = require(script.Parent.PlantPersistence)
local InventoryService = require(script.Parent.InventoryService)
local MoneyService = require(script.Parent.MoneyService)

local DataService = {}

local DataConfig = Config.Data

local store             -- الـ DataStore (nil إذا لم يكن متاحاً)
local sessions = {}     -- [userId] = session
local activeSaves = 0   -- عمليات حفظ جارية الآن
local pendingFinals = 0 -- عمليات حفظ نهائي (خروج) لم تنتهِ بعد
local shuttingDown = false
local initialized = false

------------------------------------------------------------------
-- أدوات مساعدة
------------------------------------------------------------------
local function getKey(userId)
	return DataConfig.KeyPrefix .. tostring(userId)
end

local function defaultData()
	local now = os.time()
	return {
		version   = DataConfig.SchemaVersion,
		money     = Config.Money.StartingMoney,
		plants    = {},
		inventory = {},
		createdAt = now,
		updatedAt = now,
	}
end

-- تنظيف البيانات القادمة من DataStore مع الاحتفاظ بأي حقول مستقبلية
local function sanitize(raw)
	if type(raw) ~= "table" then
		return nil
	end
	local data = {}
	for key, value in pairs(raw) do
		data[key] = value
	end
	data.version   = tonumber(raw.version) or DataConfig.SchemaVersion
	data.plants    = type(raw.plants) == "table" and raw.plants or {}
	data.inventory = type(raw.inventory) == "table" and raw.inventory or {}
	data.createdAt = tonumber(raw.createdAt) or os.time()
	data.updatedAt = tonumber(raw.updatedAt) or os.time()
	if type(raw.sessionLock) ~= "table" then
		data.sessionLock = nil
	end
	return data
end

-- هدية البداية: مرة واحدة فقط. تُستدعى داخل UpdateAsync قبل الكتابة.
-- isNew = لا توجد بيانات سابقة لهذا اللاعب إطلاقاً.
-- اللاعبون القدامى (بيانات بدون العلامة) استلموا بذرة البداية في النسخة السابقة،
-- لذلك تُسجَّل لهم العلامة فقط بدون بذرة إضافية.
local function applyStarterGift(data, isNew)
	if data.starterGiftClaimed == true then
		return false
	end
	data.starterGiftClaimed = true

	if not isNew then
		return false
	end

	local saplingKey
	for _, entry in ipairs(DataConfig.SavedTools) do
		if entry.tool == Config.SaplingToolName then
			saplingKey = entry.key
			break
		end
	end
	if not saplingKey then
		warn("[DataService] أداة البذور غير موجودة في Config.Data.SavedTools، لا يمكن حفظ هدية البداية")
		return false
	end

	if type(data.inventory) ~= "table" then
		data.inventory = {}
	end
	local current = tonumber(data.inventory[saplingKey]) or 0
	data.inventory[saplingKey] = math.max(0, math.floor(current)) + DataConfig.StarterGiftSaplings
	return true
end

local function isLockedByOther(lock, now)
	if type(lock) ~= "table" then
		return false
	end
	if lock.jobId == game.JobId then
		return false
	end
	return (now - (tonumber(lock.time) or 0)) < DataConfig.SessionLockTimeout
end

-- البيانات التي ستُكتب (نسخة من بيانات الجلسة بدون القفل)
local function buildPayload(session)
	local payload = {}
	for key, value in pairs(session.data) do
		if key ~= "sessionLock" then
			payload[key] = value
		end
	end
	payload.version = DataConfig.SchemaVersion
	payload.updatedAt = os.time()
	return payload
end

local function waitForFarm(player, session, timeout)
	local started = os.clock()
	local farmIndex = FarmService.getFarmIndex(player)
	while not farmIndex and player.Parent and not session.leaving and (os.clock() - started) < timeout do
		task.wait(0.1)
		farmIndex = FarmService.getFarmIndex(player)
	end
	return farmIndex
end

------------------------------------------------------------------
-- التحميل (UpdateAsync + قفل الجلسة + إعادة المحاولة)
------------------------------------------------------------------
local function loadData(userId)
	if not store then
		return nil, false, false
	end

	local key = getKey(userId)
	local attempt = 0
	local lockWaits = 0

	while attempt < DataConfig.MaxRetries do
		attempt += 1

		local loaded, isNew, lockedByOther = nil, false, false
		local force = lockWaits >= DataConfig.LockWaitAttempts

		local ok, err = pcall(function()
			store:UpdateAsync(key, function(old)
				local now = os.time()
				local data = sanitize(old)
				isNew = (data == nil)
				data = data or defaultData()

				if not force and isLockedByOther(data.sessionLock, now) then
					lockedByOther = true
					loaded = nil
					return nil -- لا نكتب شيئاً، ننتظر تحرير القفل
				end

				lockedByOther = false
				-- الهدية والعلامة تُكتبان مع قفل الجلسة في نفس العملية الذرية
				applyStarterGift(data, isNew)
				data.sessionLock = { jobId = game.JobId, time = now }
				loaded = data
				return data
			end)
		end)

		if ok and loaded then
			return loaded, isNew, true
		end

		if not Players:GetPlayerByUserId(userId) then
			return nil, false, false -- خرج اللاعب أثناء التحميل
		end

		if ok and lockedByOther then
			-- البيانات مفتوحة في سيرفر آخر: ننتظر (لا تُحسب كمحاولة فاشلة)
			lockWaits += 1
			attempt -= 1
			warn(("[DataService] بيانات %d مفتوحة في سيرفر آخر، انتظار (%d/%d)")
				:format(userId, lockWaits, DataConfig.LockWaitAttempts))
			task.wait(DataConfig.LockWaitDelay)
		else
			warn(("[DataService] فشل تحميل بيانات %d (محاولة %d): %s")
				:format(userId, attempt, tostring(err)))
			if attempt < DataConfig.MaxRetries then
				task.wait(DataConfig.RetryDelay * attempt)
			end
		end
	end

	return nil, false, false
end

------------------------------------------------------------------
-- أخذ نسخة من الحالة الحالية للاعب داخل بيانات الجلسة (بدون انتظار)
------------------------------------------------------------------
local function capture(player, session)
	if not session or not session.loaded or not session.data then
		return
	end

	-- النخلات: إذا لم يتم الاسترجاع بعد نحتفظ بالبيانات القديمة كما هي
	if session.plantsRestored then
		session.data.plants = PlantPersistence.serializePlayer(player.UserId)
	end

	-- الأدوات: إذا لم تكن متاحة الآن نحتفظ بآخر عدد معروف
	local inventory = InventoryService.getForSave(player)
	if inventory then
		session.data.inventory = inventory
	end

	-- الفلوس
	local money = MoneyService.getForSave(player)
	if money ~= nil then
		session.data.money = money
	end
end

------------------------------------------------------------------
-- الكتابة في DataStore (UpdateAsync + إعادة المحاولة)
-- release = true عند الخروج: يُحرَّر قفل الجلسة
------------------------------------------------------------------
local function commit(userId, session, release)
	if not session or not session.loaded or not session.saveEnabled or not store then
		return true
	end

	-- حفظ آخر جارٍ لنفس اللاعب: نؤجل هذا الحفظ حتى ينتهي
	if session.saving then
		session.pendingSave = true
		session.pendingRelease = session.pendingRelease or release
		return false
	end

	session.saving = true
	activeSaves += 1

	local key = getKey(userId)
	local success = false

	for attempt = 1, DataConfig.MaxRetries do
		local lostLock = false
		local payload = buildPayload(session)

		local ok, err = pcall(function()
			store:UpdateAsync(key, function(old)
				local now = os.time()
				local current = sanitize(old)

				-- سيرفر آخر أخذ البيانات: لا نكتب فوق بياناته الأحدث
				if current and isLockedByOther(current.sessionLock, now) then
					lostLock = true
					return nil
				end

				if release then
					payload.sessionLock = nil
				else
					payload.sessionLock = { jobId = game.JobId, time = now }
				end
				payload.updatedAt = now
				return payload
			end)
		end)

		if ok then
			if lostLock then
				warn(("[DataService] تم إيقاف الحفظ للاعب %d لأن سيرفراً آخر يملك بياناته"):format(userId))
				session.saveEnabled = false
			else
				success = true
			end
			break
		end

		warn(("[DataService] فشل حفظ بيانات %d (محاولة %d): %s"):format(userId, attempt, tostring(err)))
		if attempt < DataConfig.MaxRetries then
			task.wait(DataConfig.RetryDelay * attempt)
		end
	end

	session.saving = false
	activeSaves -= 1

	if session.pendingSave then
		local pendingRelease = session.pendingRelease
		session.pendingSave = false
		session.pendingRelease = false
		return commit(userId, session, pendingRelease)
	end

	return success
end

------------------------------------------------------------------
-- الحفظ النهائي عند الخروج (يعيد المحاولة على دفعات حتى ينجح)
------------------------------------------------------------------
local function finalSave(userId, session)
	if session.finalStarted then
		return
	end
	session.finalStarted = true
	pendingFinals += 1

	local rounds = shuttingDown and 1 or 3
	for round = 1, rounds do
		-- إذا كان هناك حفظ دوري جارٍ ننتظر انتهاءه ثم نكتب النسخة الأخيرة
		local waitStarted = os.clock()
		while session.saving and (os.clock() - waitStarted) < 30 do
			task.wait(0.1)
		end

		local success = commit(userId, session, true)
		if success or not session.saveEnabled then
			break
		end
		if shuttingDown or round == rounds then
			warn(("[DataService] تعذّر الحفظ النهائي للاعب %d بعد كل المحاولات"):format(userId))
			break
		end
		task.wait(10)
	end

	pendingFinals -= 1
	if sessions[userId] == session then
		sessions[userId] = nil
	end
end

------------------------------------------------------------------
-- دخول اللاعب
------------------------------------------------------------------
local function onPlayerAdded(player)
	local userId = player.UserId

	-- إذا خرج ودخل بسرعة لنفس السيرفر: ننتظر انتهاء حفظه السابق أولاً
	local previous = sessions[userId]
	local waitStarted = os.clock()
	while previous and sessions[userId] == previous and (os.clock() - waitStarted) < 30 do
		task.wait(0.5)
	end
	if not player.Parent then
		return
	end

	local session = {
		loaded         = false,
		ready          = false,
		leaving        = false,
		saveEnabled    = store ~= nil,
		plantsRestored = false,
		data           = nil,
	}
	sessions[userId] = session
	player:SetAttribute("DataLoaded", false)

	local data, isNew, ok = loadData(userId)

	-- خرج اللاعب أثناء التحميل: نحرر القفل بدون تغيير بياناته
	if session.leaving or not player.Parent or sessions[userId] ~= session then
		if ok and data then
			session.data = data
			session.loaded = true
			task.spawn(finalSave, userId, session)
		elseif sessions[userId] == session then
			sessions[userId] = nil
		end
		return
	end

	if not ok then
		if RunService:IsStudio() then
			-- داخل Studio بدون تفعيل API Services: نلعب بدون حفظ حتى لا نكتب فوق شيء
			warn("[DataService] DataStore غير متاح في Studio. فعّل: Game Settings > Security > Enable Studio Access to API Services. اللعب الآن بدون حفظ.")
			data = defaultData()
			isNew = true
			applyStarterGift(data, true)
			session.saveEnabled = false
		else
			-- لا نسمح باللعب ببيانات فارغة قد تُكتب فوق بياناته الحقيقية
			sessions[userId] = nil
			player:Kick("تعذّر تحميل بياناتك، يرجى إعادة الدخول بعد قليل.")
			return
		end
	end

	session.data = data
	session.loaded = true
	session.isNew = isNew

	-- الأدوات والبذور (تُعطى مرة واحدة لكل شخصية بدون تكرار)
	-- البذرة المجانية (إن كانت أول مرة) أصبحت ضمن data.inventory بالفعل
	InventoryService.setup(player, data.inventory)

	-- الفلوس (لاعب قديم بدون رصيد محفوظ يبدأ بالرصيد الافتراضي)
	MoneyService.setup(player, data.money)

	-- النخلات والتمر: بعد تحديد المزرعة فقط
	local farmIndex = waitForFarm(player, session, Config.Teleport.FarmWaitTimeout)
	if session.leaving or not player.Parent or sessions[userId] ~= session then
		return
	end

	if farmIndex then
		local restoredOk, restoreErr = pcall(PlantPersistence.restorePlayer, player, farmIndex, data.plants)
		if restoredOk and restoreErr ~= false then
			session.plantsRestored = true
		else
			warn("[DataService] فشل استرجاع النخلات: " .. tostring(restoreErr))
		end
	else
		warn(("[DataService] لا توجد مزرعة للاعب %s، ستبقى نخلاته محفوظة كما هي"):format(player.Name))
	end

	session.ready = true
	player:SetAttribute("DataLoaded", true)
end

------------------------------------------------------------------
-- خروج اللاعب: نسخة الحفظ أولاً، ثم التنظيف، ثم الكتابة
------------------------------------------------------------------
local function onPlayerRemoving(player)
	local userId = player.UserId
	local session = sessions[userId]

	if session and session.loaded and not session.finalStarted then
		capture(player, session)
	end

	-- تنظيف النخلات والأشياء المؤقتة بعد أخذ نسخة الحفظ
	PlantRegistry.clearPlayer(userId)
	Runtime.clearPlayer(player)
	InventoryService.cleanup(player)
	MoneyService.cleanup(player)

	if not session then
		return
	end

	session.leaving = true
	session.ready = false

	if session.loaded then
		task.spawn(finalSave, userId, session)
	end
	-- إذا لم يكتمل التحميل بعد، فإن onPlayerAdded يتولى تحرير القفل
end

------------------------------------------------------------------
-- واجهة الأنظمة الأخرى
------------------------------------------------------------------
-- هل يمكن للاعب الزراعة وجمع التمر الآن؟
function DataService.isReady(player)
	local session = player and sessions[player.UserId]
	return session ~= nil and session.ready == true and not session.leaving
end

-- حفظ سريع بعد تغيير مهم (حذف نخلة، زراعة، شراء، بيع). تُجمع الطلبات المتتالية في حفظ واحد
-- كل Config.Data.SaveDebounce ثانية حتى لا نتجاوز حدود DataStore.
function DataService.requestSave(player)
	local session = player and sessions[player.UserId]
	if not session or not session.loaded or session.leaving or not session.saveEnabled then
		return
	end
	if session.saveQueued then
		return
	end
	session.saveQueued = true

	task.delay(DataConfig.SaveDebounce, function()
		session.saveQueued = false
		if session.leaving or sessions[player.UserId] ~= session or not player.Parent then
			return -- الحفظ النهائي عند الخروج سيتولى الأمر
		end
		capture(player, session)
		commit(player.UserId, session, false)
	end)
end

-- حفظ فوري (مفيد لأنظمة مستقبلية مثل البيع)
function DataService.saveNow(player)
	local session = sessions[player.UserId]
	if not session or not session.loaded or session.leaving then
		return false
	end
	capture(player, session)
	return commit(player.UserId, session, false)
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function DataService.init()
	if initialized then return end
	initialized = true

	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(DataConfig.StoreName)
	end)
	if ok then
		store = result
	else
		warn("[DataService] تعذّر الوصول إلى DataStore: " .. tostring(result))
		store = nil
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayerAdded, player)
	end

	-- الحفظ الدوري (حلقة واحدة لكل السيرفر)
	task.spawn(function()
		while not shuttingDown do
			task.wait(DataConfig.AutoSaveInterval)
			if shuttingDown then break end
			for userId, session in pairs(sessions) do
				if session.loaded and session.saveEnabled and not session.leaving and not session.saving then
					local player = Players:GetPlayerByUserId(userId)
					if player then
						capture(player, session)
						task.spawn(commit, userId, session, false)
					end
				end
			end
		end
	end)

	-- إغلاق السيرفر: حفظ كل اللاعبين وانتظار انتهاء الحفظ
	game:BindToClose(function()
		shuttingDown = true

		for _, player in ipairs(Players:GetPlayers()) do
			local session = sessions[player.UserId]
			if session and session.loaded and not session.finalStarted then
				capture(player, session)
				session.leaving = true
				session.ready = false
				task.spawn(finalSave, player.UserId, session)
			end
		end

		local started = os.clock()
		while (activeSaves > 0 or pendingFinals > 0) and (os.clock() - started) < DataConfig.ShutdownTimeout do
			task.wait(0.2)
		end
	end)
end

return DataService
```

---

## 18. PlantRegistry (معدّل)
📍 `ServerScriptService > Modules > PlantRegistry` **(ModuleScript)**

```lua
--[[
	PlantRegistry  (ModuleScript)
	المكان: ServerScriptService > Modules > PlantRegistry

	الذاكرة المركزية لكل النخلات الموجودة في السيرفر.
	كل نخلة = جدول (plant) يحتوي:
		id          رقم فريد
		userId      مالك المزرعة
		farmIndex   رقم المزرعة
		position    مكان الزراعة
		palmType    معرّف نوع النخلة (من PalmTypes)
		typeDef     جدول نوع النخلة (الموديلات، الأوقات، أداة التمر...)
		state       "soil" | "growing" | "complete"
		model       موديل النخلة (قد يكون nil قبل بدء النمو)
		alive       false بعد الحذف (لإيقاف أي عملية مؤجلة)
		dates       [slotName] = dateObject
		dateCount   عدد حبات التمر الموجودة حالياً (نامية أو ناضجة)

	أي نظام مستقبلي (سقاية، تسميد، أمراض…) يضيف حقوله الخاصة على نفس الجدول.
]]

local PalmTypes = require(script.Parent.PalmTypes)

local PlantRegistry = {}

local plantsByUser = {}  -- [userId] = { [plantId] = plant }
local plantsById = {}    -- [plantId] = plant
local nextId = 0

-- palmType: معرّف النوع (أي قيمة غير معروفة تعود للنوع الافتراضي)
function PlantRegistry.create(player, farmIndex, position, palmType)
	nextId += 1
	local typeDef = PalmTypes.resolve(palmType)
	local plant = {
		id        = nextId,
		userId    = player.UserId,
		farmIndex = farmIndex,
		position  = position,
		palmType  = typeDef.id,
		typeDef   = typeDef,
		state     = "soil",
		model     = nil,
		alive     = true,
		dates     = {},
		dateCount = 0,
	}

	plantsByUser[player.UserId] = plantsByUser[player.UserId] or {}
	plantsByUser[player.UserId][plant.id] = plant
	plantsById[plant.id] = plant
	return plant
end

function PlantRegistry.get(plantId)
	return plantsById[plantId]
end

function PlantRegistry.getPlayerPlants(userId)
	return plantsByUser[userId] or {}
end

function PlantRegistry.countPlayerPlants(userId)
	local count = 0
	for _ in pairs(plantsByUser[userId] or {}) do
		count += 1
	end
	return count
end

-- هل يوجد نخلة قريبة جداً من هذه النقطة في نفس المزرعة؟
function PlantRegistry.isTooClose(userId, position, minSpacing)
	for _, plant in pairs(plantsByUser[userId] or {}) do
		if plant.alive and (plant.position - position).Magnitude < minSpacing then
			return true
		end
	end
	return false
end

-- البحث عن النخلة التي يملكها هذا الموديل (يستخدم في التفاعل)
function PlantRegistry.findByModel(model)
	for _, plant in pairs(plantsById) do
		if plant.alive and plant.model == model then
			return plant
		end
	end
	return nil
end

-- حذف نخلة بالكامل (تُستخدم في المجرفة): الموديل، التربة، التمر، ومجلدها
function PlantRegistry.remove(plant)
	if not plant then return end
	plant.alive = false
	plant.spawnDueAt = nil
	plant.growth = nil
	if plant.model then
		plant.model:Destroy()
		plant.model = nil
	end
	if plant.soil then
		plant.soil:Destroy()
		plant.soil = nil
	end
	for _, date in pairs(plant.dates) do
		if date.model then
			date.model:Destroy()
			date.model = nil
		end
		date.collected = true
	end
	plant.dates = {}
	plant.dateCount = 0
	plant.dateAttachParts = nil

	-- مجلد النخلة يحتوي كل ما يخصها (التمر، التربة...)
	if plant.container then
		plant.container:Destroy()
		plant.container = nil
	end

	plantsById[plant.id] = nil
	local userPlants = plantsByUser[plant.userId]
	if userPlants then
		userPlants[plant.id] = nil
	end
end

function PlantRegistry.clearPlayer(userId)
	local userPlants = plantsByUser[userId]
	if not userPlants then return end
	for _, plant in pairs(userPlants) do
		plant.alive = false
		plantsById[plant.id] = nil
		-- الموديلات نفسها تُحذف مع مجلد اللاعب في Runtime.clearPlayer
	end
	plantsByUser[userId] = nil
end

return PlantRegistry
```

---

## 19. Util (معدّل)
📍 `ServerScriptService > Modules > Util` **(ModuleScript)**

```lua
--[[
	Util  (ModuleScript)
	المكان: ServerScriptService > Modules > Util

	دوال مساعدة عامة يستخدمها بقية الأنظمة.
	لا تحتوي أي منطق خاص بنظام معيّن حتى تبقى قابلة لإعادة الاستخدام.
]]

local Workspace = game:GetService("Workspace")

local Util = {}

------------------------------------------------------------------
-- البحث عن بارت في الماب بالاسم (بحث عميق لضمان العمل لو كان داخل مجلد)
------------------------------------------------------------------
function Util.findWorkspacePart(name)
	local found = Workspace:FindFirstChild(name, true)
	if found and found:IsA("BasePart") then
		return found
	end
	return nil
end

------------------------------------------------------------------
-- البحث عن عنصر بالاسم والنوع في أي مكان داخل الماب
------------------------------------------------------------------
function Util.findWorkspaceDescendant(name, className)
	for _, descendant in ipairs(Workspace:GetDescendants()) do
		if descendant.Name == name and (not className or descendant:IsA(className)) then
			return descendant
		end
	end
	return nil
end

-- موقع عنصر في العالم (BasePart أو Attachment أو Model)
function Util.getInstancePosition(instance)
	if not instance then return nil end
	if instance:IsA("BasePart") then
		return instance.Position
	elseif instance:IsA("Attachment") then
		return instance.WorldPosition
	elseif instance:IsA("Model") then
		return instance:GetPivot().Position
	end
	return nil
end

------------------------------------------------------------------
-- الوقت الحقيقي بتوقيت Unix (ثوانٍ بكسور). نفس القيمة في كل السيرفرات،
-- لذلك تُستخدم لكل أوقات النمو حتى يستمر النمو أثناء غياب اللاعب.
------------------------------------------------------------------
function Util.now()
	return DateTime.now().UnixTimestampMillis / 1000
end

------------------------------------------------------------------
-- شخصية اللاعب (تدعم R6 و R15)
------------------------------------------------------------------
function Util.getCharacterParts(player)
	local character = player and player.Character
	if not character or not character.Parent then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return nil
	end
	if humanoid.Health <= 0 then
		return nil
	end
	return character, humanoid, root
end

------------------------------------------------------------------
-- نقطة فوق سطح البارت مناسبة لوقوف اللاعب (ليست داخله)
-- تعمل مع R6 و R15 لأنها تحسب المسافة الحقيقية بين القدمين و HumanoidRootPart
------------------------------------------------------------------
function Util.getFeetOffset(character, humanoid, root)
	local ok, result = pcall(function()
		local boundsCFrame, boundsSize = character:GetBoundingBox()
		local bottomY = boundsCFrame.Position.Y - boundsSize.Y * 0.5
		return root.Position.Y - bottomY
	end)
	if ok and type(result) == "number" and result > 0 and result < 20 then
		return result
	end
	-- بديل آمن إذا تعذّر الحساب
	return (root.Size.Y * 0.5) + (humanoid.HipHeight or 2)
end

function Util.getStandCFrame(part, character, humanoid, root, extraHeight)
	local topPosition = (part.CFrame * CFrame.new(0, part.Size.Y * 0.5, 0)).Position
	local offset = Util.getFeetOffset(character, humanoid, root) + (extraHeight or 0)
	return CFrame.new(topPosition + Vector3.new(0, offset, 0))
end

------------------------------------------------------------------
-- هل النقطة داخل مساحة البارت أفقياً (مع تسامح بسيط)؟
------------------------------------------------------------------
function Util.isPointInsidePart(part, position, tolerance)
	tolerance = tolerance or 0
	local local_ = part.CFrame:PointToObjectSpace(position)
	local half = part.Size * 0.5
	if math.abs(local_.X) > half.X + tolerance then return false end
	if math.abs(local_.Z) > half.Z + tolerance then return false end
	-- السماح بمجال رأسي معقول (الضغط يكون على السطح)
	if math.abs(local_.Y) > half.Y + 10 then return false end
	return true
end

------------------------------------------------------------------
-- هل الكائن هو البارت نفسه أو أحد أبنائه؟
------------------------------------------------------------------
function Util.isPartOrDescendantOf(instance, ancestor)
	if not instance or not ancestor then return false end
	return instance == ancestor or instance:IsDescendantOf(ancestor)
end

------------------------------------------------------------------
-- البارتات المرقمة داخل موديل، مرتبة تصاعدياً حسب الرقم
------------------------------------------------------------------
function Util.getNumberedParts(model)
	local numbered, unnumbered = {}, {}
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			local number = tonumber(descendant.Name)
			if number then
				table.insert(numbered, { part = descendant, index = number })
			else
				table.insert(unnumbered, descendant)
			end
		end
	end
	table.sort(numbered, function(a, b)
		if a.index == b.index then
			return a.part:GetFullName() < b.part:GetFullName()
		end
		return a.index < b.index
	end)

	local sorted = {}
	for _, entry in ipairs(numbered) do
		table.insert(sorted, entry.part)
	end
	return sorted, unnumbered
end

------------------------------------------------------------------
-- إظهار / إخفاء بارت بشكل فوري (بدون تدريج) مع حفظ قيمه الأصلية
------------------------------------------------------------------
function Util.setPartVisible(part, visible)
	if visible then
		local transparency = part:GetAttribute("PF_Transparency")
		local canCollide = part:GetAttribute("PF_CanCollide")
		part.Transparency = transparency or 0
		if canCollide == nil then
			part.CanCollide = true
		else
			part.CanCollide = canCollide
		end
		part.CastShadow = true
	else
		if part:GetAttribute("PF_Transparency") == nil then
			part:SetAttribute("PF_Transparency", part.Transparency)
			part:SetAttribute("PF_CanCollide", part.CanCollide)
		end
		part.Transparency = 1
		part.CanCollide = false
		part.CastShadow = false
	end
end

------------------------------------------------------------------
-- تثبيت كل بارتات الموديل ومنع سقوطه أو تحركه
------------------------------------------------------------------
function Util.anchorModel(model)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.AssemblyLinearVelocity = Vector3.zero
			descendant.AssemblyAngularVelocity = Vector3.zero
		end
	end
	if model:IsA("Model") and not model.PrimaryPart then
		local first = model:FindFirstChildWhichIsA("BasePart", true)
		if first then
			model.PrimaryPart = first
		end
	end
end

------------------------------------------------------------------
-- وضع الموديل بحيث يكون أسفله عند النقطة المطلوبة
------------------------------------------------------------------
function Util.placeModelBottomAt(model, position)
	local boundsCFrame, boundsSize = model:GetBoundingBox()
	local targetCenter = Vector3.new(position.X, position.Y + boundsSize.Y * 0.5, position.Z)
	local delta = targetCenter - boundsCFrame.Position
	model:PivotTo(model:GetPivot() + delta)
end

------------------------------------------------------------------
-- وضع الموديل بحيث يكون مركزه عند النقطة المطلوبة (يستخدم للتمر)
-- إزاحة فقط بدون أي تدوير، حتى تبقى كل مراحل التمر بنفس المكان والاتجاه
------------------------------------------------------------------
function Util.placeModelCenterAt(model, position)
	local boundsCFrame = model:GetBoundingBox()
	local delta = position - boundsCFrame.Position
	model:PivotTo(model:GetPivot() + delta)
end

------------------------------------------------------------------
-- حسابات دقيقة للتموضع (تُستخدم للنخلة والتمر)
------------------------------------------------------------------

-- نصف امتداد البارت على محاور العالم (صحيح حتى لو كان البارت مُدوّراً)
function Util.getPartWorldHalfExtents(part)
	local cf = part.CFrame
	local half = part.Size * 0.5
	local right, up, look = cf.RightVector, cf.UpVector, cf.LookVector
	return Vector3.new(
		math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(look.X) * half.Z,
		math.abs(right.Y) * half.X + math.abs(up.Y) * half.Y + math.abs(look.Y) * half.Z,
		math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(look.Z) * half.Z
	)
end

-- أدنى وأعلى نقطة لمجموعة بارتات في العالم
function Util.getWorldBounds(parts)
	local minV, maxV
	for _, part in ipairs(parts) do
		local center = part.Position
		local extents = Util.getPartWorldHalfExtents(part)
		local pMin, pMax = center - extents, center + extents
		if not minV then
			minV, maxV = pMin, pMax
		else
			minV = Vector3.new(math.min(minV.X, pMin.X), math.min(minV.Y, pMin.Y), math.min(minV.Z, pMin.Z))
			maxV = Vector3.new(math.max(maxV.X, pMax.X), math.max(maxV.Y, pMax.Y), math.max(maxV.Z, pMax.Z))
		end
	end
	return minV, maxV
end

-- الشفافية الأصلية للبارت (حتى لو كان مخفياً حالياً بواسطة setPartVisible)
local function getOriginalTransparency(part)
	local saved = part:GetAttribute("PF_Transparency")
	if saved ~= nil then
		return saved
	end
	return part.Transparency
end

-- البارتات المرئية فعلاً في الموديل (تتجاهل بارتات التصادم الشفافة بالكامل)
-- onlyNumbered = true: البارتات المرقمة فقط (أجزاء النخلة الحقيقية)
function Util.getVisibleParts(model, onlyNumbered)
	local result = {}
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") and getOriginalTransparency(descendant) < 1 then
			if not onlyNumbered or tonumber(descendant.Name) then
				table.insert(result, descendant)
			end
		end
	end
	if #result == 0 then
		-- بديل: كل البارتات
		for _, descendant in ipairs(model:GetDescendants()) do
			if descendant:IsA("BasePart") then
				table.insert(result, descendant)
			end
		end
	end
	return result
end

-- نقطة على السطح العلوي أو السفلي للبارت فوق/تحت نقطة معيّنة مباشرة (رأسياً)
-- تعمل بدقة حتى لو كان البارت مائلاً. بدون position تُستخدم نقطة منتصف البارت.
local function getFaceSurfacePoint(part, position, upward)
	local cf = part.CFrame
	local half = part.Size * 0.5
	local axes = {
		{ vector = cf.RightVector, half = half.X },
		{ vector = cf.UpVector,    half = half.Y },
		{ vector = cf.LookVector,  half = half.Z },
	}

	-- الوجه المطلوب = الوجه الذي يتجه عموده أكثر شيء للأعلى (أو للأسفل)
	local normal, halfSize, bestY = nil, nil, 0
	for _, axis in ipairs(axes) do
		local y = axis.vector.Y
		if math.abs(y) > bestY then
			bestY = math.abs(y)
			if upward then
				normal = (y >= 0) and axis.vector or -axis.vector
			else
				normal = (y <= 0) and axis.vector or -axis.vector
			end
			halfSize = axis.half
		end
	end

	local center = cf.Position
	local point = position or center
	if not normal or bestY < 1e-4 then
		local offsetY = upward and half.Y or -half.Y
		return Vector3.new(point.X, center.Y + offsetY, point.Z)
	end

	-- معادلة مستوى الوجه: normal · (p - center) = halfSize
	local dx = point.X - center.X
	local dz = point.Z - center.Z
	local y = center.Y + (halfSize - normal.X * dx - normal.Z * dz) / normal.Y
	return Vector3.new(point.X, y, point.Z)
end

function Util.getTopSurfacePoint(part, position)
	return getFaceSurfacePoint(part, position, true)
end

-- السطح السفلي للبارت (يُستخدم لتعليق التمر أسفل بارت الظهور)
function Util.getBottomSurfacePoint(part, position)
	return getFaceSurfacePoint(part, position, false)
end

-- وضع الموديل بحيث تلامس أدنى نقطة مرئية فيه السطح تماماً (لا ارتفاع ولا اختراق)
-- parts        : البارتات التي يُحسب منها الشكل (عادة getVisibleParts)
-- anchorMode   : "lowestPart" = يُطابق منتصف أدنى بارت مع النقطة أفقياً (جذع النخلة)
--                "center"     = يُطابق منتصف الموديل مع النقطة أفقياً (التمر)
-- إزاحة فقط بدون تدوير، فيبقى اتجاه الموديل كما هو.
function Util.placeModelOnSurface(model, surfacePoint, parts, anchorMode)
	parts = parts or Util.getVisibleParts(model, false)
	if #parts == 0 then
		return
	end

	-- 1) الإزاحة الأفقية
	local anchorX, anchorZ
	if anchorMode == "lowestPart" then
		local lowestPart, lowestY = nil, math.huge
		for _, part in ipairs(parts) do
			local bottom = part.Position.Y - Util.getPartWorldHalfExtents(part).Y
			if bottom < lowestY then
				lowestY = bottom
				lowestPart = part
			end
		end
		anchorX, anchorZ = lowestPart.Position.X, lowestPart.Position.Z
	else
		local minV, maxV = Util.getWorldBounds(parts)
		anchorX, anchorZ = (minV.X + maxV.X) * 0.5, (minV.Z + maxV.Z) * 0.5
	end

	model:PivotTo(model:GetPivot() + Vector3.new(surfacePoint.X - anchorX, 0, surfacePoint.Z - anchorZ))

	-- 2) الإزاحة الرأسية بعد الإزاحة الأفقية (أدنى نقطة = السطح)
	local minV = Util.getWorldBounds(parts)
	model:PivotTo(model:GetPivot() + Vector3.new(0, surfacePoint.Y - minV.Y, 0))
end

-- وضع الموديل معلّقاً أسفل سطح: أعلى نقطة مرئية فيه تلامس النقطة تماماً
-- (لا يخترق البارت ولا يبتعد عنه). منتصف الموديل أفقياً = النقطة.
-- إزاحة فقط بدون تدوير، فيبقى اتجاه الموديل كما هو.
function Util.placeModelBelowSurface(model, surfacePoint, parts)
	parts = parts or Util.getVisibleParts(model, false)
	if #parts == 0 then
		return
	end

	local minV, maxV = Util.getWorldBounds(parts)
	local centerX, centerZ = (minV.X + maxV.X) * 0.5, (minV.Z + maxV.Z) * 0.5
	model:PivotTo(model:GetPivot() + Vector3.new(surfacePoint.X - centerX, 0, surfacePoint.Z - centerZ))

	local _, newMax = Util.getWorldBounds(parts)
	model:PivotTo(model:GetPivot() + Vector3.new(0, surfacePoint.Y - newMax.Y, 0))
end

------------------------------------------------------------------
-- مركز الموديل في العالم
------------------------------------------------------------------
function Util.getModelCenter(model)
	local boundsCFrame = model:GetBoundingBox()
	return boundsCFrame.Position
end

return Util
```

---

## 20. Remotes (معدّل)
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
	ensureEvent(RemoteNames.FarmAssigned)
	ensureEvent(RemoteNames.Notify)
	ensureEvent(RemoteNames.OpenGui)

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

## 21. PalmFarmBootstrap (معدّل)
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
		9) DataService : الحفظ في DataStore واسترجاع تقدّم اللاعب

	أنواع النخيل في PalmTypes، وإعدادات المتجر في ShopConfig (ModuleScripts بدون init).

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

## 22. RemoteNames (معدّل)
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

-- أحداث يرسلها السيرفر إلى العميل
RemoteNames.FarmAssigned = "FarmAssigned" -- إبلاغ اللاعب برقم مزرعته
RemoteNames.Notify       = "Notify"       -- رسالة قصيرة للاعب (نجاح / رفض)
RemoteNames.OpenGui      = "OpenGui"      -- فتح واجهة (المتجر / البيع) بعد ضغط ProximityPrompt

-- الواجهات التي يمكن للسيرفر فتحها عبر OpenGui
RemoteNames.GuiKinds = {
	Shop = "Shop",
	Sell = "Sell",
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

## 23. SharedConfig (معدّل)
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

return SharedConfig
```

---

## 24. ShovelClient (معدّل)
📍 `StarterPlayer > StarterPlayerScripts > ShovelClient` **(LocalScript)**

```lua
--[[
	ShovelClient  (LocalScript)
	المكان: StarterPlayer > StarterPlayerScripts > ShovelClient

	واجهة المجرفة من جهة العميل:
		• يعمل فقط أثناء إمساك أداة "المجرفة".
		• عند توجيه المؤشر نحو نخلة مزروعة يملكها اللاعب تظهر النخلة نفسها
		  باللون الأحمر (Highlight) بشكلها الحقيقي وأجزائها، بدون أي مربعات.
		• التحديد ينتقل للنخلة التي يشير إليها اللاعب.
		• يختفي التحديد عند عدم الإشارة إلى نخلة أو عند ترك المجرفة.
		• التحديد محلي (يراه اللاعب فقط) ولا يؤثر على التصادم أو الحركة.
		• لا يظهر على نخلات اللاعبين الآخرين ولا على الأشجار أو أي موديلات أخرى:
		  البحث يتم فقط داخل مجلد النخلات المزروعة PalmFarmRuntime.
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

local highlight         -- تحديد النخلة باللون الأحمر
local currentPlantId    -- النخلة المستهدفة حالياً
local currentModel
local renderConnection
local equippedCount = 0 -- عدد المجارف الممسوكة (عادة 0 أو 1)
local lastSend = 0
local toolConnections = {}

------------------------------------------------------------------
-- تحديد النخلة (Highlight أحمر يغطي شكلها الحقيقي)
------------------------------------------------------------------
local highlightDestroyed = true

local function ensureHighlight()
	-- إذا حُذف مع نخلة سابقة نُنشئ واحداً جديداً
	if highlight and not highlightDestroyed then
		return highlight
	end

	local created = Instance.new("Highlight")
	created.Name = "PalmShovelHighlight"
	created.FillColor = SharedConfig.ShovelHitboxColor
	created.OutlineColor = SharedConfig.ShovelHitboxColor
	created.FillTransparency = SharedConfig.ShovelHighlightFillTransparency
	created.OutlineTransparency = SharedConfig.ShovelHighlightOutlineTransparency
	created.DepthMode = SharedConfig.ShovelHighlightAlwaysOnTop
		and Enum.HighlightDepthMode.AlwaysOnTop
		or Enum.HighlightDepthMode.Occluded
	created.Enabled = false
	created.Destroying:Connect(function()
		if highlight == created then
			highlightDestroyed = true
		end
	end)

	highlight = created
	highlightDestroyed = false
	return created
end

local function hideHighlight()
	currentPlantId = nil
	currentModel = nil
	if highlight and not highlightDestroyed then
		highlight.Enabled = false
		highlight.Adornee = nil
		-- لا نتركه داخل نخلة قد تُحذف
		pcall(function() highlight.Parent = nil end)
	end
end

local function showHighlight(model, plantId)
	local current = ensureHighlight()
	if currentModel ~= model or current.Adornee ~= model or current.Parent ~= model then
		-- داخل موديل النخلة نفسه (نسخة محلية لا تنتقل للسيرفر)
		local ok = pcall(function()
			current.Adornee = model
			current.Parent = model
		end)
		if not ok then
			highlightDestroyed = true
			current = ensureHighlight()
			current.Adornee = model
			current.Parent = model
		end
	end
	current.Enabled = true
	currentModel = model
	currentPlantId = plantId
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
				return nil -- نخلة لاعب آخر: لا تحديد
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
		hideHighlight()
		return
	end

	raycastParams.FilterDescendantsInstances = { runtimeFolder }
	local ray = mouse.UnitRay
	local result = Workspace:Raycast(ray.Origin, ray.Direction * SharedConfig.ShovelRayDistance, raycastParams)

	if result and result.Instance then
		local model, plantId = findPalmFromPart(result.Instance, runtimeFolder)
		if model and model.Parent and type(plantId) == "number" then
			showHighlight(model, plantId)
			return
		end
	end

	hideHighlight()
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
	hideHighlight()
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
	hideHighlight()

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
```

---

## 25. PlantingClient (معدّل)
📍 `StarterPlayer > StarterPlayerScripts > PlantingClient` **(LocalScript)**

```lua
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
```

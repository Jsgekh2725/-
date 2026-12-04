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

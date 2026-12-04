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

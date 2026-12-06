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
local FanMissionService = require(script.Parent.FanMissionService)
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
	listPalms = true, missionStatus = true, viewLogs = true, fanMissionStatus = true,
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

-- مهمة MhmtMj8 ------------------------------------------------------
local fanStatusNames = { none = "لم يقبلها", active = "نشطة", completed = "مكتملة (لم يستلم)", rewarded = "استلم المكافأة" }

local function fanMissionText(player)
	local status = FanMissionService.getStatus(player)
	if not status then
		return "بيانات المهمة غير محمّلة"
	end
	local function yes(v) return v and "نعم" or "لا" end
	return table.concat({
		("الحالة: %s"):format(fanStatusNames[status.status] or status.status),
		("شاهد الواجهة: %s"):format(yes(status.seenGui)),
		("قبل: %s  |  رفض: %s (%d مرة)"):format(yes(status.accepted), yes(status.declined), status.declineCount or 0),
		("ثواني المشي: %.1f"):format(status.walkSeconds or 0),
		("الشخصيات المهزومة: %d  |  الملاحقة الآن: %d"):format(status.defeatedCount or 0, status.activeFans or 0),
		("مكتملة: %s  |  اختفت الشخصيات: %s"):format(yes(status.completed), yes(status.fansVanished)),
		("ضغط للاستلام: %s  |  استلم البذرة: %s"):format(yes(status.rewardClaimed), yes(status.rewardGiven)),
	}, "\n")
end

Handlers.fanMissionStatus = function(_, p)
	return true, "مهمة MhmtMj8: " .. p.target.Name, fanMissionText(p.target)
end

Handlers.fanMissionReset = function(_, p)
	local ok = FanMissionService.adminReset(p.target)
	return ok, ok and "تمت إعادة تعيين مهمة MhmtMj8" or "تعذّرت إعادة التعيين", ok and fanMissionText(p.target) or nil,
		playerLabel(p.target), "إعادة تعيين مهمة MhmtMj8"
end

Handlers.fanMissionComplete = function(_, p)
	local ok = FanMissionService.adminComplete(p.target)
	return ok, ok and "تم إكمال مهمة MhmtMj8 (يستلم البذرة من Mj8Pro)" or "بيانات اللاعب غير محمّلة",
		ok and fanMissionText(p.target) or nil, playerLabel(p.target), "إكمال مهمة MhmtMj8"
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

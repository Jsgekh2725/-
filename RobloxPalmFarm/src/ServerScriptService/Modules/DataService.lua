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

-- أقسام بيانات إضافية تسجّلها أنظمة أخرى (مثل المهمة السرية) بدون تعديل هذا الملف:
-- DataService.registerSection("mission", { setup = f(player, saved), getForSave = f(player), cleanup = f(player) })
local sections = {}      -- { { name, handlers } }
local readyCallbacks = {} -- دوال تُستدعى عند اكتمال تحميل اللاعب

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

	-- الأقسام المسجّلة (المهمة السرية...)
	for _, section in ipairs(sections) do
		if section.handlers.getForSave then
			local ok, value = pcall(section.handlers.getForSave, player)
			if ok and value ~= nil then
				session.data[section.name] = value
			elseif not ok then
				warn(("[DataService] خطأ في حفظ القسم %s: %s"):format(section.name, tostring(value)))
			end
		end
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

	-- الأقسام المسجّلة (كل قسم يقرأ بياناته المحفوظة أو nil للاعب جديد)
	for _, section in ipairs(sections) do
		if section.handlers.setup then
			local ok, err = pcall(section.handlers.setup, player, data[section.name])
			if not ok then
				warn(("[DataService] خطأ في تحميل القسم %s: %s"):format(section.name, tostring(err)))
			end
		end
	end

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

	for _, callback in ipairs(readyCallbacks) do
		task.spawn(function()
			local ok, err = pcall(callback, player)
			if not ok then
				warn("[DataService] خطأ في معالج اكتمال التحميل: " .. tostring(err))
			end
		end)
	end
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
	for _, section in ipairs(sections) do
		if section.handlers.cleanup then
			pcall(section.handlers.cleanup, player)
		end
	end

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
-- تسجيل قسم بيانات جديد (يُستدعى من init الخاص بالنظام قبل DataService.init)
function DataService.registerSection(name, handlers)
	assert(type(name) == "string" and name ~= "", "اسم القسم غير صالح")
	assert(name ~= "plants" and name ~= "inventory" and name ~= "money" and name ~= "sessionLock", "اسم القسم محجوز: " .. name)
	table.insert(sections, { name = name, handlers = handlers })
end

-- تنفيذ دالة بعد اكتمال تحميل بيانات اللاعب واسترجاع نخلاته
function DataService.onPlayerReady(callback)
	table.insert(readyCallbacks, callback)
end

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

--[[
	HarvestService  (ModuleScript)
	المكان: ServerScriptService > Modules > HarvestService

	نظام جمع التمر:
		• الجمع يتم عبر ProximityPrompt الموجود على الحبة الناضجة فقط.
		• التحقق كامل في السيرفر:
			- بيانات اللاعب محمّلة ومسترجعة (DataService).
			- اللاعب هو صاحب المزرعة.
			- الحبة وصلت المرحلة الأخيرة (Palm13).
			- لم يتم جمعها مسبقاً.
			- المسافة بين اللاعب والحبة منطقية.
			- تهدئة لمنع سبام الجمع.

	حركة الجمع:
		1) عند الضغط تُعلَّم الحبة كمجموعة ويُحذف زر التفاعل فوراً (لا جمع مرتين).
		2) يُحرَّر مكان الحبة على النخلة (يمكن أن تنمو حبة جديدة مكانها).
		3) يطير موديل التمر بسلاسة في مسار قوسي نحو اللاعب ويلاحقه إذا تحرك.
		4) عند الوصول يختفي الموديل، ثم مباشرة تُعطى أداة "التمر" في Backpack.
		5) لا تُعطى الأداة قبل الوصول، وتُعطى مرة واحدة فقط.

	الأمان أثناء الطيران:
		• الحبة الطائرة تُسجَّل "قيد التسليم" في InventoryService، فإذا خرج
		  اللاعب أثناء الطيران تُحفظ ضمن أدواته ولا تضيع، ولا تُعطى مرة ثانية.
		• الطيران يتم في السيرفر (حلقة Heartbeat خاصة بكل حبة تنتهي بانتهاء الطيران).

	ملاحظة أمنية: لا يوجد أي RemoteEvent لجمع التمر، فالحدث يأتي من
	ProximityPrompt.Triggered وهو حدث سيرفر لا يستطيع اللاعب تزويره بمكان
	أو حبة من اختياره.
]]

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local Runtime = require(script.Parent.Runtime)
local RateLimiter = require(script.Parent.RateLimiter)
local FarmService = require(script.Parent.FarmService)
local DateService = require(script.Parent.DateService)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)

local HarvestService = {}

local limiter = RateLimiter.new(Config.Dates.CollectCooldown)
local dateToolTemplate

------------------------------------------------------------------
-- طيران موديل التمر نحو اللاعب
-- onArrive يُستدعى مرة واحدة فقط عند الوصول (واللاعب ما زال موجوداً)
------------------------------------------------------------------
local function flyToPlayer(player, model, onArrive)
	local settings = Config.Dates

	-- فصل الموديل عن النخلة: لو حُذفت النخلة أثناء الطيران لا يتأثر
	model.Parent = Runtime.getPlayerFolder(player)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		end
	end

	local startPivot = model:GetPivot()
	local rotation = startPivot - startPivot.Position
	local startCenter = Util.getModelCenter(model)
	local pivotOffset = startPivot.Position - startCenter

	local _, _, root = Util.getCharacterParts(player)
	local target = root and root.Position or startCenter
	local distance = (target - startCenter).Magnitude
	local duration = math.clamp(distance / settings.FlySpeed, settings.FlyMinTime, settings.FlyMaxTime)

	local elapsed = 0
	local finished = false
	local connection

	local function finish()
		if finished then return end
		finished = true
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if model.Parent then
			model:Destroy()
		end
		-- إذا خرج اللاعب لا نعطي شيئاً (الأداة محفوظة مسبقاً كـ "قيد التسليم")
		if player.Parent then
			onArrive()
		end
	end

	connection = RunService.Heartbeat:Connect(function(deltaTime)
		if not player.Parent then
			finish()
			return
		end
		if not model.Parent then
			-- حُذف الموديل لأي سبب: نُكمل التسليم حتى لا يخسر اللاعب الحبة
			finish()
			return
		end

		elapsed += deltaTime

		-- ملاحقة اللاعب إذا تحرك
		local _, _, currentRoot = Util.getCharacterParts(player)
		if currentRoot then
			target = currentRoot.Position
		end

		local t = math.clamp(elapsed / duration, 0, 1)
		local eased = t * t * (3 - 2 * t) -- حركة ناعمة (smoothstep)

		-- مسار قوسي (Bezier تربيعي): من مكان الحبة إلى اللاعب مع ارتفاع في المنتصف
		local control = (startCenter + target) * 0.5 + Vector3.new(0, settings.FlyArcHeight, 0)
		local a = startCenter:Lerp(control, eased)
		local b = control:Lerp(target, eased)
		local position = a:Lerp(b, eased)

		model:PivotTo(CFrame.new(position + pivotOffset) * rotation)

		if t >= 1 or (position - target).Magnitude <= settings.FlyArriveDistance then
			finish()
		end
	end)

	-- إنهاء آمن إذا تعطل الطيران لأي سبب
	task.delay(duration + settings.FlySafetyTimeout, function()
		if not finished then
			finish()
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

	-- المرحلة الأخيرة فقط
	if not date.ripe or date.stage ~= #Config.DateStageModels then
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

	-- أداة التمر
	if not dateToolTemplate then
		warn("[HarvestService] أداة التمر غير متوفرة في ServerStorage")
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
	InventoryService.addPending(player, Config.DateToolName)

	local function deliver()
		InventoryService.deliverPending(player, Config.DateToolName)
	end

	-- 4) الطيران ثم التسليم عند الوصول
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
	dateToolTemplate = ServerStorage:FindFirstChild(Config.DateToolName)
	if not dateToolTemplate or not dateToolTemplate:IsA("Tool") then
		warn(("[HarvestService] الأداة %s غير موجودة في ServerStorage"):format(Config.DateToolName))
		dateToolTemplate = nil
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

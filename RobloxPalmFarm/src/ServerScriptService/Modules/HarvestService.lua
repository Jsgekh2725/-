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

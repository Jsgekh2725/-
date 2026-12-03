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
	local def = PalmTypes.get(typeId) or PalmTypes.getDefault()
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
	-- نوع لم تُجهَّز عناصره بعد (الموديل/مراحل التمر): البذرة تبقى مع اللاعب
	if not PalmTypes.isPlantable(typeDef) then
		return nil, typeDef.displayName .. " غير جاهزة للزراعة بعد"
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

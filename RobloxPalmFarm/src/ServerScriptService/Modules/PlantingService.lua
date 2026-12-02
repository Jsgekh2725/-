--[[
	PlantingService  (ModuleScript)
	المكان: ServerScriptService > Modules > PlantingService

	نظام زراعة "النخلة الاصيلة":
		• يجب أن تكون الأداة في يد اللاعب (داخل الشخصية) وقت الزراعة.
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
local RemoteNames = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("RemoteNames"))

local PlantingService = {}

local limiter = RateLimiter.new(Config.Planting.Cooldown)
local saplingTemplate

------------------------------------------------------------------
-- أداة الزراعة
------------------------------------------------------------------
local function findEquippedSapling(character)
	local tool = character:FindFirstChild(Config.SaplingToolName)
	if tool and tool:IsA("Tool") then
		return tool
	end
	return nil
end

-- حذف أداة واحدة فقط: الممسوكة في اليد (التي تمت بها الزراعة)
-- باقي الشتلات في الحقيبة تبقى كما هي حتى لا يخسرها اللاعب.
local function consumeEquippedSapling(character)
	local tool = findEquippedSapling(character)
	if tool then
		tool:Destroy()
		return true
	end
	return false
end

function PlantingService.giveSapling(player, amount)
	if not saplingTemplate then return end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then return end
	for _ = 1, (amount or 1) do
		local tool = saplingTemplate:Clone()
		tool.Name = Config.SaplingToolName
		tool.Parent = backpack
	end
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

	-- 3) الأداة في يد اللاعب
	if not findEquippedSapling(character) then
		return nil, "يجب أن تمسك " .. Config.SaplingToolName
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
		if not consumeEquippedSapling(context.character) then
			message = "يجب أن تمسك " .. Config.SaplingToolName
			return
		end

		local surfacePoint = context.surfacePoint
		local plant = PlantRegistry.create(player, context.farmIndex, surfacePoint)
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
	saplingTemplate = ServerStorage:FindFirstChild(Config.SaplingToolName)
	if not saplingTemplate or not saplingTemplate:IsA("Tool") then
		warn(("[PlantingService] الأداة %s غير موجودة في ServerStorage"):format(Config.SaplingToolName))
		saplingTemplate = nil
	end

	Remotes.get(RemoteNames.PlantSapling).OnServerEvent:Connect(function(player, targetPart, position)
		local success, message = PlantingService.plant(player, targetPart, position)
		if not success and message then
			Remotes.notify(player, message)
		end
	end)

	-- إعطاء الشتلات عند الظهور أصبح في InventoryService (مع الحفظ ومنع التكرار)

	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
	end)
end

return PlantingService

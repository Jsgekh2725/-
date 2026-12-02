--[[
	PlantingService  (ModuleScript)
	المكان: ServerScriptService > Modules > PlantingService

	نظام زراعة "النخلة الاصيلة":
		• يجب أن تكون الأداة في يد اللاعب (داخل الشخصية) وقت الزراعة.
		• الزراعة مسموحة فقط داخل GatPart الخاص بمزرعة اللاعب.
		• تتم الزراعة في نفس النقطة التي ضغط عليها اللاعب بالضبط.
		• تختفي الأداة من يده ومن حقيبته بعد نجاح الزراعة.
		• يظهر تأثير التربة، ثم تبدأ النخلة بالنمو حسب التوقيت في Config.

	كل تحقق يتم في السيرفر: الأداة، الملكية، الحدود، المسافة، التهدئة،
	والتباعد بين النخلات، والحد الأعلى لعدد النخلات.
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

-- حذف الأداة من اليد ومن الحقيبة
local function removeAllSaplings(player, character)
	if character then
		for _, child in ipairs(character:GetChildren()) do
			if child:IsA("Tool") and child.Name == Config.SaplingToolName then
				child:Destroy()
			end
		end
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, child in ipairs(backpack:GetChildren()) do
			if child:IsA("Tool") and child.Name == Config.SaplingToolName then
				child:Destroy()
			end
		end
	end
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

	-- 6) المسافة بين اللاعب ومكان الزراعة
	if (position - root.Position).Magnitude > Config.Planting.MaxDistance then
		return nil, "المكان بعيد جداً"
	end

	-- 7) منع زراعة نخلتين في نفس المكان
	if PlantRegistry.isTooClose(player.UserId, position, Config.Planting.MinSpacing) then
		return nil, "يوجد نخلة قريبة من هذا المكان"
	end

	-- 8) الحد الأعلى لعدد النخلات
	if PlantRegistry.countPlayerPlants(player.UserId) >= Config.Planting.MaxPalmsPerFarm then
		return nil, "وصلت للحد الأقصى من النخلات"
	end

	return {
		character = character,
		farmIndex = farmIndex,
		basePart  = basePart,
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
		removeAllSaplings(player, context.character)

		local plant = PlantRegistry.create(player, context.farmIndex, position)

		local container = Instance.new("Folder")
		container.Name = "Plant_" .. tostring(plant.id)
		container:SetAttribute("OwnerUserId", player.UserId)
		container.Parent = Runtime.getPlayerFolder(player)
		plant.container = container

		-- التربة: تبقى 3 ثوانٍ ثم تختفي تدريجياً
		local soil = SoilEffect.play(container, position, context.basePart)
		plant.soil = soil

		task.delay(Config.Soil.HoldTime, function()
			if not plant.alive then return end
			SoilEffect.fade(soil, function()
				plant.soil = nil
			end)
		end)

		-- بعد انتهاء التربة ننتظر 5 ثوانٍ إضافية ثم يبدأ النمو
		local growthDelay = Config.Soil.HoldTime + Config.Soil.FadeTime + Config.Soil.GrowthDelayAfterFade
		task.delay(growthDelay, function()
			if not plant.alive then return end
			PalmGrowthService.start(plant)
		end)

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

	if Config.GiveSaplingOnSpawn then
		local function setupCharacter(player)
			player.CharacterAdded:Connect(function()
				task.wait(0.5)
				if player.Parent then
					PlantingService.giveSapling(player, Config.SaplingsOnSpawn)
				end
			end)
			if player.Character then
				PlantingService.giveSapling(player, Config.SaplingsOnSpawn)
			end
		end

		for _, player in ipairs(Players:GetPlayers()) do
			setupCharacter(player)
		end
		Players.PlayerAdded:Connect(setupCharacter)
	end

	-- تنظيف بيانات التهدئة والنخلات والأشياء المؤقتة عند الخروج
	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
		PlantRegistry.clearPlayer(player.UserId)
		Runtime.clearPlayer(player)
	end)
end

return PlantingService

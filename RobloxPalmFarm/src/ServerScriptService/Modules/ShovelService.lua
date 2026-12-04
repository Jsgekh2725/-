--[[
	ShovelService  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > ShovelService

	نظام حذف النخيل بالمجرفة (Tool باسم "المجرفة" داخل ServerStorage):
		• العميل يرسل رقم النخلة فقط (PlantId) عبر RemoteEvent "RemovePalm".
		• السيرفر لا يثق بأي شيء من العميل، ويتحقق من:
			- نوع البيانات (رقم صحيح موجب).
			- اكتمال تحميل بيانات اللاعب.
			- أن اللاعب يمسك المجرفة فعلياً في يده.
			- أن النخلة موجودة فعلاً ولم تُحذف من قبل.
			- أن النخلة ملك اللاعب وداخل مزرعته هو.
			- المسافة بين اللاعب وقاعدة النخلة.
			- تهدئة لمنع سبام الطلبات.
		• الحذف كامل: الموديل وكل أجزائه، التربة، كل حبات التمر، وأماكن ظهورها.
		• الحذف دائم: النخلة تُزال من سجل النخلات فلا تُكتب في الحفظ، ثم يُطلب
		  حفظ سريع (DataService.requestSave) فلا تعود حتى لو أُغلق السيرفر.

	المجرفة أداة دائمة: تُعطى للاعب عند كل ظهور إذا لم تكن معه
	(يمكن إيقاف ذلك من Config.Shovel.GiveOnSpawn).
]]

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local RateLimiter = require(script.Parent.RateLimiter)
local FarmService = require(script.Parent.FarmService)
local PlantRegistry = require(script.Parent.PlantRegistry)
local DataService = require(script.Parent.DataService)
local RemoteNames = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("RemoteNames"))

local ShovelService = {}

local limiter = RateLimiter.new(Config.Shovel.Cooldown)
local shovelTemplate

------------------------------------------------------------------
-- أداة المجرفة
------------------------------------------------------------------
local function findShovelIn(container)
	if not container then return nil end
	local tool = container:FindFirstChild(Config.ShovelToolName)
	if tool and tool:IsA("Tool") then
		return tool
	end
	return nil
end

-- المجرفة يجب أن تكون ممسوكة في اليد (داخل الشخصية) وليس فقط في الحقيبة
local function findEquippedShovel(character)
	return findShovelIn(character)
end

local function giveShovelIfMissing(player, character)
	if not shovelTemplate then return end

	player:WaitForChild("Backpack", 10)
	task.wait(0.5)

	if not player.Parent or player.Character ~= character or not character.Parent then
		return
	end

	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then return end

	-- منع التكرار: لا نعطي مجرفة إذا كانت معه بالفعل
	if findShovelIn(backpack) or findShovelIn(character) then
		return
	end

	local tool = shovelTemplate:Clone()
	tool.Name = Config.ShovelToolName
	tool.Parent = backpack
end

------------------------------------------------------------------
-- التحقق من طلب الحذف
------------------------------------------------------------------
local function validateRequest(player, plantId)
	-- 1) نوع البيانات: رقم صحيح موجب فقط
	if type(plantId) ~= "number" or plantId ~= plantId or plantId <= 0 or plantId % 1 ~= 0 or plantId > 1e9 then
		return nil, "طلب غير صالح"
	end

	-- 2) البيانات محمّلة
	if not DataService.isReady(player) then
		return nil, "جاري تحميل بياناتك، انتظر لحظة"
	end

	-- 3) الشخصية والمجرفة في اليد
	local character, _, root = Util.getCharacterParts(player)
	if not character then
		return nil, "شخصيتك غير جاهزة"
	end
	if not findEquippedShovel(character) then
		return nil, "يجب أن تمسك " .. Config.ShovelToolName
	end

	-- 4) النخلة موجودة ولم تُحذف
	local plant = PlantRegistry.get(plantId)
	if not plant or not plant.alive or plant.removing then
		return nil, "هذه النخلة غير موجودة"
	end

	-- 5) الملكية: النخلة للاعب نفسه وداخل مزرعته
	if plant.userId ~= player.UserId then
		return nil, "لا يمكنك حذف نخلة لاعب آخر"
	end
	local farmIndex = FarmService.getFarmIndex(player)
	if not farmIndex or plant.farmIndex ~= farmIndex or not FarmService.isOwner(player, farmIndex) then
		return nil, "هذه النخلة ليست في مزرعتك"
	end
	local basePart = FarmService.getBasePart(farmIndex)
	if not basePart or not Util.isPointInsidePart(basePart, plant.position, Config.Planting.BoundsTolerance) then
		return nil, "هذه النخلة ليست في مزرعتك"
	end

	-- 6) المسافة الأفقية بين اللاعب وقاعدة النخلة
	local offset = plant.position - root.Position
	local horizontal = Vector3.new(offset.X, 0, offset.Z).Magnitude
	if horizontal > Config.Shovel.MaxDistance then
		return nil, "أنت بعيد عن النخلة"
	end

	return plant
end

------------------------------------------------------------------
-- تنفيذ الحذف
------------------------------------------------------------------
function ShovelService.removePalm(player, plantId)
	local allowed, reason = limiter:tryUse(player)
	if not allowed then
		return false, reason
	end

	local plant, failReason = validateRequest(player, plantId)
	if not plant then
		return false, failReason
	end

	-- منع حذف نفس النخلة مرتين
	plant.removing = true

	-- حذف كامل: الموديل، التربة، التمر، أماكن الظهور، ومجلد النخلة
	PlantRegistry.remove(plant)

	-- حفظ الحذف بشكل دائم
	DataService.requestSave(player)

	return true, "تم حذف النخلة"
end

------------------------------------------------------------------
-- حذف إداري (لوحة الأونر فقط، بعد التحقق من الأونر في OwnerPanelService)
-- targetUserId: صاحب النخلة المتوقع (حماية من حذف نخلة لاعب آخر بالخطأ)
------------------------------------------------------------------
function ShovelService.adminRemovePalm(targetUserId, plantId)
	if type(plantId) ~= "number" or plantId % 1 ~= 0 then
		return false, "رقم النخلة غير صالح"
	end
	local plant = PlantRegistry.get(plantId)
	if not plant or not plant.alive or plant.removing then
		return false, "هذه النخلة غير موجودة"
	end
	if plant.userId ~= targetUserId then
		return false, "هذه النخلة ليست لهذا اللاعب"
	end
	plant.removing = true
	PlantRegistry.remove(plant)
	local owner = Players:GetPlayerByUserId(targetUserId)
	if owner then
		DataService.requestSave(owner)
	end
	return true, "تم حذف النخلة"
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function ShovelService.init()
	shovelTemplate = ServerStorage:FindFirstChild(Config.ShovelToolName)
	if not shovelTemplate or not shovelTemplate:IsA("Tool") then
		warn(("[ShovelService] الأداة %s غير موجودة في ServerStorage"):format(Config.ShovelToolName))
		shovelTemplate = nil
	end

	Remotes.get(RemoteNames.RemovePalm).OnServerEvent:Connect(function(player, plantId)
		local ok, success, message = pcall(ShovelService.removePalm, player, plantId)
		if not ok then
			warn("[ShovelService] خطأ: " .. tostring(success))
			Remotes.notify(player, "حدث خطأ أثناء حذف النخلة")
			return
		end
		if message then
			Remotes.notify(player, message)
		end
	end)

	if Config.Shovel.GiveOnSpawn then
		local function setupPlayer(player)
			player.CharacterAdded:Connect(function(character)
				giveShovelIfMissing(player, character)
			end)
			if player.Character then
				task.spawn(giveShovelIfMissing, player, player.Character)
			end
		end
		for _, player in ipairs(Players:GetPlayers()) do
			setupPlayer(player)
		end
		Players.PlayerAdded:Connect(setupPlayer)
	end

	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
	end)
end

return ShovelService

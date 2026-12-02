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
		• بعد الجمع: تُنسخ أداة "التمر" من ServerStorage إلى حقيبة اللاعب،
		  وتختفي الحبة، ويُحرَّر مكانها، ويُسمح ببدء حبة جديدة.

	ملاحظة أمنية: لا يوجد أي RemoteEvent لجمع التمر، فالحدث يأتي من
	ProximityPrompt.Triggered وهو حدث سيرفر لا يستطيع اللاعب تزويره بمكان
	أو حبة من اختياره.
]]

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local RateLimiter = require(script.Parent.RateLimiter)
local FarmService = require(script.Parent.FarmService)
local DateService = require(script.Parent.DateService)
local DataService = require(script.Parent.DataService)

local HarvestService = {}

local limiter = RateLimiter.new(Config.Dates.CollectCooldown)
local dateToolTemplate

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
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return false
	end

	-- تعليم الحبة كمجموعة قبل أي شيء لمنع الجمع المزدوج
	date.collected = true
	if date.prompt then
		date.prompt.Enabled = false
		date.prompt:Destroy()
		date.prompt = nil
	end

	local tool = dateToolTemplate:Clone()
	tool.Name = Config.DateToolName
	tool.Parent = backpack

	-- تحرير المكان والسماح ببدء حبة جديدة
	DateService.releaseDate(plant, date)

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

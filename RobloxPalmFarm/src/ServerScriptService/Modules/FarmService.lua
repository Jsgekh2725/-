--[[
	FarmService  (ModuleScript)
	المكان: ServerScriptService > Modules > FarmService

	نظام توزيع المزارع:
		• 6 مزارع فقط (SpaPart1..6 مع GatPart1..6 بنفس الرقم).
		• كل لاعب يحصل على مزرعة عشوائية واحدة عند الدخول.
		• لا يمكن لاعبان امتلاك نفس المزرعة.
		• المزرعة لا تتغير طوال وجود اللاعب في السيرفر.
		• تُحرَّر المزرعة فوراً عند خروج اللاعب.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local RemoteNames = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("RemoteNames"))

local FarmService = {}

local owners = {}      -- [farmIndex] = userId
local playerFarm = {}  -- [userId] = farmIndex
local released = {}    -- قائمة الدوال التي تُنفّذ عند تحرير مزرعة (للأنظمة الأخرى)

------------------------------------------------------------------
-- بارتات المزرعة
------------------------------------------------------------------
function FarmService.getSpawnPart(farmIndex)
	if not farmIndex then return nil end
	return Util.findWorkspacePart(Config.SpawnPartPrefix .. tostring(farmIndex))
end

function FarmService.getBasePart(farmIndex)
	if not farmIndex then return nil end
	return Util.findWorkspacePart(Config.BasePartPrefix .. tostring(farmIndex))
end

------------------------------------------------------------------
-- استعلامات
------------------------------------------------------------------
function FarmService.getFarmIndex(player)
	return playerFarm[player.UserId]
end

function FarmService.getOwnerUserId(farmIndex)
	return owners[farmIndex]
end

function FarmService.isOwner(player, farmIndex)
	return farmIndex ~= nil and owners[farmIndex] == player.UserId
end

function FarmService.onFarmReleased(callback)
	table.insert(released, callback)
end

------------------------------------------------------------------
-- التوزيع
------------------------------------------------------------------
local function pickFreeFarm()
	local free = {}
	for index = 1, Config.FarmCount do
		if owners[index] == nil then
			-- نتأكد من وجود البارتات قبل اعتبار المزرعة صالحة
			if FarmService.getSpawnPart(index) and FarmService.getBasePart(index) then
				table.insert(free, index)
			end
		end
	end
	if #free == 0 then
		return nil
	end
	return free[math.random(1, #free)]
end

function FarmService.assign(player)
	if playerFarm[player.UserId] then
		return playerFarm[player.UserId]
	end

	local farmIndex = pickFreeFarm()
	if not farmIndex then
		warn(("[FarmService] لا توجد مزرعة متاحة للاعب %s"):format(player.Name))
		Remotes.notify(player, "لا توجد مزرعة متاحة حالياً")
		return nil
	end

	owners[farmIndex] = player.UserId
	playerFarm[player.UserId] = farmIndex

	-- خصائص على اللاعب نفسها مفيدة للعميل ولأنظمة مستقبلية
	player:SetAttribute("FarmIndex", farmIndex)

	Remotes.get(RemoteNames.FarmAssigned):FireClient(player, farmIndex)
	return farmIndex
end

function FarmService.release(player)
	local farmIndex = playerFarm[player.UserId]
	playerFarm[player.UserId] = nil
	if not farmIndex then
		return
	end
	if owners[farmIndex] == player.UserId then
		owners[farmIndex] = nil
	end
	for _, callback in ipairs(released) do
		local ok, err = pcall(callback, player, farmIndex)
		if not ok then
			warn("[FarmService] خطأ في معالج تحرير المزرعة: " .. tostring(err))
		end
	end
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function FarmService.init()
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(FarmService.assign, player)
	end

	Players.PlayerAdded:Connect(function(player)
		FarmService.assign(player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		FarmService.release(player)
	end)
end

return FarmService

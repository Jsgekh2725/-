--[[
	LiveSettings  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > LiveSettings

	إعدادات تتغير أثناء اللعب (تتحكم بها لوحة الأونر، للسيرفر الحالي فقط ولا تُحفظ):
		• GrowthSpeed : سرعة نمو النخيل والتمر (1 = طبيعي، 2 = أسرع مرتين).
		  تُطبَّق على المؤقتات الجديدة فقط (النمو الجاري يكمل بمدته المحفوظة).
		• مضاعف الأموال (×2 افتراضياً) لمدة بالدقائق، ويتوقف تلقائياً عند انتهاء المدة.
		  يُطبَّق على أرباح بيع التمر فقط، ولا يضاعف أوامر الإدارة أو المكافآت.

	المزامنة مع كل اللاعبين: خصائص على ReplicatedStorage > PalmGameState
		MoneyBoost        المضاعف الحالي (1 = متوقف)
		MoneyBoostEndsAt  وقت الانتهاء بساعة Workspace:GetServerTimeNow()
		GrowthSpeed       سرعة النمو الحالية
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SharedConfig = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("SharedConfig"))

local LiveSettings = {}

LiveSettings.GrowthSpeedLimits = { min = 0.25, max = 20 }
LiveSettings.BoostMultiplier = 2
LiveSettings.BoostMaxMinutes = 1440 -- 24 ساعة

local growthSpeed = 1
local boost = { multiplier = 1, endsAt = 0, token = 0 }
local stateFolder
local listeners = {}

local function publish()
	if not stateFolder then return end
	stateFolder:SetAttribute("MoneyBoost", boost.multiplier)
	stateFolder:SetAttribute("MoneyBoostEndsAt", boost.endsAt)
	stateFolder:SetAttribute("GrowthSpeed", growthSpeed)
end

local function fire(event)
	for _, callback in ipairs(listeners) do
		task.spawn(callback, event)
	end
end

-- callback(event) حيث event = "boostStarted" / "boostEnded"
function LiveSettings.onChanged(callback)
	table.insert(listeners, callback)
end

------------------------------------------------------------------
-- سرعة النمو
------------------------------------------------------------------
function LiveSettings.getGrowthSpeed()
	return growthSpeed
end

function LiveSettings.setGrowthSpeed(value)
	value = tonumber(value)
	if not value or value ~= value then
		return false
	end
	growthSpeed = math.clamp(value, LiveSettings.GrowthSpeedLimits.min, LiveSettings.GrowthSpeedLimits.max)
	publish()
	return true, growthSpeed
end

-- مدة بعد تطبيق السرعة
function LiveSettings.scaleDuration(seconds)
	return seconds / growthSpeed
end

------------------------------------------------------------------
-- مضاعف الأموال
------------------------------------------------------------------
local function now()
	return Workspace:GetServerTimeNow()
end

function LiveSettings.getMoneyMultiplier()
	if boost.multiplier > 1 and now() < boost.endsAt then
		return boost.multiplier
	end
	return 1
end

function LiveSettings.getBoostInfo()
	local active = LiveSettings.getMoneyMultiplier() > 1
	return {
		active     = active,
		multiplier = active and boost.multiplier or 1,
		remaining  = active and math.max(0, boost.endsAt - now()) or 0,
	}
end

function LiveSettings.stopMoneyBoost()
	local wasActive = LiveSettings.getMoneyMultiplier() > 1
	boost.token += 1
	boost.multiplier = 1
	boost.endsAt = 0
	publish()
	if wasActive then
		fire("boostEnded")
	end
	return wasActive
end

function LiveSettings.startMoneyBoost(minutes, multiplier)
	minutes = tonumber(minutes)
	if not minutes or minutes ~= minutes or minutes <= 0 then
		return false
	end
	minutes = math.min(minutes, LiveSettings.BoostMaxMinutes)
	boost.token += 1
	local token = boost.token
	boost.multiplier = math.max(1, tonumber(multiplier) or LiveSettings.BoostMultiplier)
	boost.endsAt = now() + minutes * 60
	publish()
	fire("boostStarted")

	-- إيقاف تلقائي عند انتهاء المدة
	task.delay(minutes * 60, function()
		if boost.token == token then
			LiveSettings.stopMoneyBoost()
		end
	end)
	return true
end

function LiveSettings.init()
	stateFolder = ReplicatedStorage:FindFirstChild(SharedConfig.GameStateFolder)
	if not stateFolder then
		stateFolder = Instance.new("Folder")
		stateFolder.Name = SharedConfig.GameStateFolder
		stateFolder.Parent = ReplicatedStorage
	end
	publish()
end

return LiveSettings

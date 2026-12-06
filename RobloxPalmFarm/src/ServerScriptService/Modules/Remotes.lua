--[[
	Remotes  (ModuleScript)
	المكان: ServerScriptService > Modules > Remotes

	ينشئ مجلد RemoteEvents داخل ReplicatedStorage وكل الأحداث المطلوبة
	تلقائياً عند بدء السيرفر، فلا حاجة لإنشائها يدوياً في الاستوديو.

	الاستخدام من السيرفر:  Remotes.get(RemoteNames.PlantSapling)
	الاستخدام من العميل:   يبحث عن المجلد ثم الحدث بـ WaitForChild
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("RemoteNames"))

local Remotes = {}

local folder
local cache = {}

local function ensureEvent(name)
	local existing = folder:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		cache[name] = existing
		return existing
	end
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = folder
	cache[name] = event
	return event
end

-- RemoteFunction (يُستخدم للوحة الأونر فقط: العميل يطلب والسيرفر يرد بعد التحقق)
local function ensureFunction(name)
	local existing = folder:FindFirstChild(name)
	if existing and existing:IsA("RemoteFunction") then
		cache[name] = existing
		return existing
	end
	local remote = Instance.new("RemoteFunction")
	remote.Name = name
	remote.Parent = folder
	cache[name] = remote
	return remote
end

function Remotes.init()
	if folder then
		return folder
	end

	folder = ReplicatedStorage:FindFirstChild(RemoteNames.Folder)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = RemoteNames.Folder
		folder.Parent = ReplicatedStorage
	end

	ensureEvent(RemoteNames.PlantSapling)
	ensureEvent(RemoteNames.RequestTeleport)
	ensureEvent(RemoteNames.RemovePalm)
	ensureEvent(RemoteNames.BuySeed)
	ensureEvent(RemoteNames.SellDates)
	ensureEvent(RemoteNames.StartMission)
	ensureEvent(RemoteNames.FarmAssigned)
	ensureEvent(RemoteNames.Notify)
	ensureEvent(RemoteNames.OpenGui)
	ensureEvent(RemoteNames.BuyTeleport)
	ensureEvent(RemoteNames.FanMissionRespond)
	ensureFunction(RemoteNames.OwnerRequest)

	return folder
end

function Remotes.get(name)
	assert(folder, "Remotes.init() لم يتم تنفيذه بعد")
	local event = cache[name] or folder:FindFirstChild(name)
	assert(event, "RemoteEvent غير موجود: " .. tostring(name))
	cache[name] = event
	return event
end

-- إرسال رسالة قصيرة للاعب (نجاح أو سبب الرفض)
function Remotes.notify(player, message)
	if not player or not player.Parent then
		return
	end
	Remotes.get(RemoteNames.Notify):FireClient(player, message)
end

return Remotes

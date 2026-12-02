--[[
	TeleportService  (ModuleScript)
	المكان: ServerScriptService > Modules > TeleportService

	نظام أزرار الانتقال الثلاثة:
		MzrTle  -> سبون مزرعة اللاعب (SpaPart بنفس رقم مزرعته)
		BayTle  -> فوق ShopPart
		SellTle -> فوق SellPart

	كل طلب يتم التحقق منه في السيرفر:
		• الوجهة من قائمة مسموح بها فقط (لا يستطيع العميل إرسال بارت كيفما شاء).
		• اللاعب لا يستطيع الانتقال إلا إلى مزرعته هو.
		• تهدئة بين كل انتقال ومنع تنفيذ طلبين في نفس الوقت.
		• الانتقال فوق سطح البارت وليس داخله، باستخدام HumanoidRootPart.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local RateLimiter = require(script.Parent.RateLimiter)
local FarmService = require(script.Parent.FarmService)
local RemoteNames = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("RemoteNames"))

local TeleportService = {}

local limiter = RateLimiter.new(Config.Teleport.Cooldown)

------------------------------------------------------------------
-- تحديد البارت الهدف حسب الوجهة
------------------------------------------------------------------
local function resolveTargetPart(player, target)
	local targets = RemoteNames.TeleportTargets

	if target == targets.Farm then
		local farmIndex = FarmService.getFarmIndex(player)
		if not farmIndex then
			return nil, "لا تملك مزرعة حالياً"
		end
		-- التحقق مرة أخرى من الملكية قبل الانتقال
		if not FarmService.isOwner(player, farmIndex) then
			return nil, "هذه ليست مزرعتك"
		end
		local part = FarmService.getSpawnPart(farmIndex)
		if not part then
			return nil, "لم يتم العثور على سبون المزرعة"
		end
		return part
	elseif target == targets.Shop then
		local part = Util.findWorkspacePart(Config.ShopPartName)
		if not part then
			return nil, "لم يتم العثور على " .. Config.ShopPartName
		end
		return part
	elseif target == targets.Sell then
		local part = Util.findWorkspacePart(Config.SellPartName)
		if not part then
			return nil, "لم يتم العثور على " .. Config.SellPartName
		end
		return part
	end

	return nil, "وجهة غير صالحة"
end

------------------------------------------------------------------
-- تنفيذ الانتقال
------------------------------------------------------------------
function TeleportService.teleport(player, target)
	if type(target) ~= "string" or #target > 20 then
		return false, "طلب غير صالح"
	end

	local allowed, reason = limiter:tryUse(player)
	if not allowed then
		return false, reason
	end

	limiter:setBusy(player, true)

	local success, message = false, nil
	local ok, err = pcall(function()
		local character, humanoid, root = Util.getCharacterParts(player)
		if not character then
			message = "شخصيتك غير جاهزة"
			return
		end

		local part, failReason = resolveTargetPart(player, target)
		if not part then
			message = failReason
			return
		end

		local destination = Util.getStandCFrame(part, character, humanoid, root, Config.Teleport.ExtraHeight)

		-- تصفير السرعة لمنع الطيران أو الارتداد بعد الانتقال
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = destination

		success = true
	end)

	limiter:setBusy(player, false)

	if not ok then
		warn("[TeleportService] خطأ: " .. tostring(err))
		return false, "حدث خطأ في الانتقال"
	end

	return success, message
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function TeleportService.init()
	Remotes.get(RemoteNames.RequestTeleport).OnServerEvent:Connect(function(player, target)
		local success, message = TeleportService.teleport(player, target)
		if not success and message then
			Remotes.notify(player, message)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
	end)
end

return TeleportService

--[[
	RateLimiter  (ModuleScript)
	المكان: ServerScriptService > Modules > RateLimiter

	أداة واحدة لكل عمليات التهدئة ومنع السبام ومنع تنفيذ طلبين في نفس الوقت.
	الاستخدام:
		local limiter = RateLimiter.new(2)      -- ثانيتان بين كل طلب
		if not limiter:tryUse(player) then return end
		limiter:setBusy(player, true)  ... limiter:setBusy(player, false)
]]

local RateLimiter = {}
RateLimiter.__index = RateLimiter

function RateLimiter.new(cooldown)
	return setmetatable({
		cooldown = cooldown or 1,
		lastUse  = {}, -- [userId] = os.clock()
		busy     = {}, -- [userId] = true
	}, RateLimiter)
end

-- هل اللاعب مشغول بطلب قيد التنفيذ؟
function RateLimiter:isBusy(player)
	return self.busy[player.UserId] == true
end

function RateLimiter:setBusy(player, state)
	if state then
		self.busy[player.UserId] = true
	else
		self.busy[player.UserId] = nil
	end
end

-- يعيد true إذا كان الطلب مسموحاً، ويسجّل وقت الاستخدام
function RateLimiter:tryUse(player)
	local userId = player.UserId
	if self.busy[userId] then
		return false, "طلب قيد التنفيذ"
	end
	local now = os.clock()
	local last = self.lastUse[userId]
	if last and (now - last) < self.cooldown then
		local remaining = self.cooldown - (now - last)
		return false, string.format("انتظر %.1f ثانية", remaining)
	end
	self.lastUse[userId] = now
	return true
end

function RateLimiter:clear(player)
	self.lastUse[player.UserId] = nil
	self.busy[player.UserId] = nil
end

return RateLimiter

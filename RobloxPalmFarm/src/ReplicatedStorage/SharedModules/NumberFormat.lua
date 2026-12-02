--[[
	NumberFormat  (ModuleScript)  ← جديد
	المكان: ReplicatedStorage > SharedModules > NumberFormat

	تنسيق الأرقام للعرض (يستخدمه العميل والسيرفر):
		500        -> 500
		1,000      -> 1k
		1,500      -> 1.5k
		28,000     -> 28k
		1,500,000  -> 1.5m
		37,000,000 -> 37m
		2,000,000,000 -> 2b

	الاختصار يقطع (لا يقرّب للأعلى) حتى لا يظهر رصيد أكبر من الحقيقي،
	مثلاً 999,999 تظهر 999.9k وليس 1000k.
]]

local NumberFormat = {}

local UNITS = {
	{ value = 1e12, suffix = "t" },
	{ value = 1e9,  suffix = "b" },
	{ value = 1e6,  suffix = "m" },
	{ value = 1e3,  suffix = "k" },
}

local function trimDecimal(number)
	-- رقم عشري واحد فقط، وبدون ".0"
	local truncated = math.floor(number * 10 + 1e-9) / 10
	if truncated == math.floor(truncated) then
		return string.format("%d", truncated)
	end
	return string.format("%.1f", truncated)
end

-- اختصار الأرقام الكبيرة
function NumberFormat.abbreviate(value)
	value = tonumber(value) or 0
	if value ~= value then
		value = 0
	end
	local negative = value < 0
	value = math.floor(math.abs(value))

	local text
	if value < 1000 then
		text = string.format("%d", value)
	else
		for _, unit in ipairs(UNITS) do
			if value >= unit.value then
				text = trimDecimal(value / unit.value) .. unit.suffix
				break
			end
		end
	end

	return negative and ("-" .. text) or text
end

-- رقم كامل مع فواصل (1,500,000)
function NumberFormat.commas(value)
	value = math.floor(tonumber(value) or 0)
	local text = string.format("%d", math.abs(value))
	local formatted = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if formatted:sub(1, 1) == "," then
		formatted = formatted:sub(2)
	end
	return (value < 0 and "-" or "") .. formatted
end

return NumberFormat

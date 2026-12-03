--[[
	PalmTypes  (ModuleScript)
	المكان: ServerScriptService > Modules > PalmTypes

	المصدر الوحيد لأنواع النخيل. كل نوع يحدد:
		id               معرّف ثابت يُحفظ في DataStore (لا تغيّره بعد النشر)
		displayName      الاسم الظاهر
		seedTool         اسم أداة البذرة في ServerStorage
		dateTool         اسم أداة التمر في ServerStorage
		palmModel        موديل النخلة في ServerStorage
		dateStages       موديلات مراحل التمر الثلاث بالترتيب
		growthTime       مدة نمو النخلة بالكامل (min / max بالثواني)
		dateStageTime    مدة الانتقال بين كل مرحلة تمر وأخرى (min / max)
		newDateTime      الانتظار بعد نضج حبة (أو جمعها) قبل ظهور حبة جديدة بالمرحلة الأولى
		firstDateDelay   الانتظار بعد اكتمال النخلة قبل أول حبة
		maxDates         الحد الأقصى لحبات التمر في نفس الوقت
		dateAttachParts  أسماء البارتات التي يظهر عليها التمر (nil = القائمة الافتراضية)
		sellPrice        سعر بيع حبة التمر (min / max، عدد صحيح عشوائي لكل حبة)
		seedKey/dateKey  مفاتيح الحفظ داخل inventory (لا تغيّرها بعد النشر)

	نوع "غير مكتمل": إذا لم تُحدَّد palmModel أو dateStages أو dateTool يبقى النوع
	موجوداً (بذرته تُعطى وتُحفظ)، لكن لا يمكن زراعته حتى تُكتب أسماء عناصره.

	لإضافة نوع جديد مستقبلاً: أضف جدولاً جديداً في PalmTypes.List فقط
	(ثم أضفه للمتجر من ShopConfig إن أردت بيعه). لا حاجة لتعديل أي نظام آخر.

	أوقات التحديث الخامس:
		• الأصيلة: النخلة 60-70 ث، التمر بالكامل 30 ث = 10 ث حتى تظهر الحبة (newDateTime)
		  + 10 ث من المرحلة 1 إلى 2 + 10 ث من المرحلة 2 إلى 3.
		• باقي الأنواع: أوقات النخلة ومراحل التمر = الأوقات السابقة × 0.8 (أقل بـ 20%).
	أسعار البيع = الأسعار السابقة × 1.05 مقرّبة لأقرب عدد صحيح.
]]

local PalmTypes = {}

-- النوع المستخدم للبيانات القديمة التي لا تحتوي نوعاً (قبل التحديث الرابع)
PalmTypes.DefaultTypeId = "Asil"

-- أماكن ظهور التمر الافتراضية (تُستخدم لأي نوع لا يحدد قائمته الخاصة)
PalmTypes.DefaultDateAttachParts = {
	"221", "168", "196", "170", "153", "181", "182", "210",
	"129", "158", "211", "160", "186", "189", "161", "166",
}

PalmTypes.List = {
	{
		id             = "Asil",
		displayName    = "النخلة الأصيلة",
		seedTool       = "النخلة الاصيلة",
		dateTool       = "تمر نخلة الاصيل",
		palmModel      = "Palm1",
		dateStages     = { "Palm11", "Palm12", "Palm13" },
		growthTime     = { min = 60,  max = 70 },   -- كان 90-120
		dateStageTime  = { min = 10,  max = 10 },   -- كان 20-30
		newDateTime    = { min = 10,  max = 10 },   -- كان 30-40 (حتى يكون التمر بالكامل 30 ث)
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 11,  max = 16 },   -- كان 10-15 (+5%)
		seedKey        = "saplings", -- نفس مفتاح النسخ السابقة (توافق مع البيانات القديمة)
		dateKey        = "dates",    -- نفس مفتاح النسخ السابقة
	},
	{
		id             = "Nafud",
		displayName    = "نخلة النفود",
		seedTool       = "نخلة النفود",
		dateTool       = "تمر نخلة النفود",
		palmModel      = "Palm2",
		dateStages     = { "Palm21", "Palm22", "Palm23" },
		growthTime     = { min = 128, max = 144 },  -- كان 160-180 (-20%)
		dateStageTime  = { min = 36,  max = 40 },   -- كان 45-50 (-20%)
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 32,  max = 53 },   -- كان 30-50 (+5%)
		seedKey        = "seed_Nafud",
		dateKey        = "dates_Nafud",
	},
	{
		id             = "Shamikha",
		displayName    = "النخلة الشامخة",
		seedTool       = "النخلة الشامخة",
		dateTool       = "تمر النخلة الشامخة",
		palmModel      = "Palm3",
		dateStages     = { "Palm31", "Palm32", "Palm33" },
		growthTime     = { min = 200, max = 240 },  -- كان 250-300 (-20%)
		dateStageTime  = { min = 48,  max = 56 },   -- كان 60-70 (-20%)
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 158, max = 210 },  -- كان 150-200 (+5%)
		seedKey        = "seed_Shamikha",
		dateKey        = "dates_Shamikha",
	},
	{
		id             = "Wadiah",
		displayName    = "نخلة الوديعة",
		seedTool       = "نخلة الوديعة",
		dateTool       = "تمر نخلة الوديعة",
		palmModel      = "Palm4",
		dateStages     = { "Palm41", "Palm42", "Palm43" },
		growthTime     = { min = 520, max = 640 },  -- كان 650-800 (-20%)
		dateStageTime  = { min = 64,  max = 80 },   -- كان 80-100 (-20%)
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 735, max = 1313 }, -- كان 700-1250 (+5%)
		seedKey        = "seed_Wadiah",
		dateKey        = "dates_Wadiah",
	},
	{
		id             = "Tibr",
		displayName    = "نخلة التبر",
		seedTool       = "نخلة التبر",
		dateTool       = "تمر نخلة التبر",
		palmModel      = "Palm5",
		dateStages     = { "Palm51", "Palm52", "Palm53" },
		growthTime     = { min = 1200, max = 1600 }, -- كان 1500-2000 (-20%)
		dateStageTime  = { min = 96,  max = 104 },   -- كان 120-130 (-20%)
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 3675, max = 7875 }, -- كان 3500-7500 (+5%)
		seedKey        = "seed_Tibr",
		dateKey        = "dates_Tibr",
	},
	{
		-- النوع السادس: مكافأة المهمة السرية.
		-- أسماء الموديل ومراحل التمر وأداة التمر غير محددة في المشروع بعد، لذلك
		-- تُركت فارغة (nil): البذرة تُعطى وتُحفظ، والزراعة تُرفض برسالة واضحة.
		-- عند تجهيز العناصر في ServerStorage اكتب أسماءها هنا (وأوقاتها وسعرها):
		--   palmModel = "...", dateStages = { "...", "...", "..." }, dateTool = "...",
		--   growthTime = { min = ..., max = ... }, dateStageTime = { min = ..., max = ... },
		--   sellPrice = { min = ..., max = ... }
		id             = "Oud",
		displayName    = "نخلة العود",
		seedTool       = "نخلة العود",
		dateTool       = nil,
		palmModel      = nil,
		dateStages     = nil,
		growthTime     = nil,
		dateStageTime  = nil,
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = nil,
		seedKey        = "seed_Oud",
		dateKey        = "dates_Oud",
	},
}

------------------------------------------------------------------
-- الفهارس (تُبنى مرة واحدة)
------------------------------------------------------------------
local byId, bySeedTool, byDateTool = {}, {}, {}

local function isRange(range)
	return type(range) == "table" and type(range.min) == "number" and type(range.max) == "number"
end

-- هل النوع مكتمل ويمكن زراعته؟
function PalmTypes.isPlantable(def)
	return def ~= nil
		and type(def.palmModel) == "string"
		and type(def.dateStages) == "table" and #def.dateStages >= 1
		and type(def.dateTool) == "string"
		and isRange(def.growthTime)
		and isRange(def.dateStageTime)
		and isRange(def.newDateTime)
		and isRange(def.sellPrice)
end

for order, def in ipairs(PalmTypes.List) do
	def.order = order
	assert(not byId[def.id], "[PalmTypes] معرّف مكرر: " .. tostring(def.id))
	assert(type(def.seedTool) == "string", "[PalmTypes] لا توجد بذرة للنوع " .. tostring(def.id))
	byId[def.id] = def
	bySeedTool[def.seedTool] = def
	if PalmTypes.isPlantable(def) then
		byDateTool[def.dateTool] = def
	end
end

------------------------------------------------------------------
-- واجهة الاستخدام
------------------------------------------------------------------
function PalmTypes.get(typeId)
	return byId[typeId]
end

function PalmTypes.getDefault()
	return byId[PalmTypes.DefaultTypeId] or PalmTypes.List[1]
end

-- النوع من معرّف محفوظ (أي قيمة غير معروفة أو نوع غير مكتمل تعود للنوع الافتراضي)
function PalmTypes.resolve(typeId)
	local def = type(typeId) == "string" and byId[typeId] or nil
	if def and PalmTypes.isPlantable(def) then
		return def
	end
	return PalmTypes.getDefault()
end

function PalmTypes.getBySeedTool(toolName)
	return bySeedTool[toolName]
end

function PalmTypes.getByDateTool(toolName)
	return byDateTool[toolName]
end

-- الأنواع المكتملة فقط (للأنظمة التي تحتاج الموديلات والأوقات)
function PalmTypes.getPlantable()
	local list = {}
	for _, def in ipairs(PalmTypes.List) do
		if PalmTypes.isPlantable(def) then
			table.insert(list, def)
		end
	end
	return list
end

function PalmTypes.getAttachParts(def)
	return def.dateAttachParts or PalmTypes.DefaultDateAttachParts
end

function PalmTypes.getFinalStage(def)
	return #def.dateStages
end

function PalmTypes.randomIn(range)
	return range.min + math.random() * (range.max - range.min)
end

return PalmTypes

--[[
	DateMutations  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > DateMutations

	تطويرات التمر النادرة (إعدادات + منطق، السيرفر فقط):
		• Gold    (قولد) : احتمال 1%    ← سعر التمرة × 1.5  ← لون ذهبي + لمعان + ضوء خفيف.
		• Rainbow (رينبو): احتمال 0.5%  ← سعر التمرة × 5    ← ألوان قوس قزح تتغير بنعومة
		  (التلوين المستمر يتم عند العميل في MutationVisualClient حتى لا يضغط على السيرفر).
		• الباقي (98.5%) تمر عادي.

	القواعد:
		• التطوير يُحدَّد عشوائياً في السيرفر مرة واحدة عند إنشاء الحبة (roll)، ولا يتغير.
		• لا يمكن للحبة أن تحصل على تطويرين معاً.
		• يُحفظ مع الحبة في DataStore (الحقل m)، ومع الأداة في inventory بمفتاح خاص.
		• الأداة المطوّرة لها اسم خاص: "<اسم أداة التمر> (قولد)" / "(رينبو)"
		  وتُنسخ من قالب أداة التمر العادية (لا حاجة لأدوات جديدة في ServerStorage).
		• السعر يُحسب في السيرفر فقط: سعر النوع العشوائي × المضاعف.

	لإضافة تطوير جديد مستقبلاً: أضف جدولاً في DateMutations.Types وأضف اسمه في Order.
	لوحة الأونر تستطيع تغيير الاحتمالات أو إيقاف التطويرات مؤقتاً (للسيرفر الحالي فقط).
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PalmTypes = require(script.Parent.PalmTypes)
local SharedConfig = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("SharedConfig"))

local DateMutations = {}

-- اسم الخاصية على موديل التمر والأداة (للعرض عند العميل فقط؛ السيرفر يعتمد على بياناته)
DateMutations.Attribute = SharedConfig.Mutations.Attribute
DateMutations.RainbowTag = SharedConfig.Mutations.RainbowTag

-- ترتيب الفحص عند السحب العشوائي (الأندر أولاً)
DateMutations.Order = { "Rainbow", "Gold" }

DateMutations.Types = {
	Gold = {
		id          = "Gold",
		displayName = "قولد",
		chance      = 1,     -- نسبة مئوية (التحديث السابع: كانت 15)
		multiplier  = 1.5,
		toolSuffix  = " (قولد)",
		saveSuffix  = "_gold",  -- مفتاح الحفظ = مفتاح التمر + هذا (لا تغيّره بعد النشر)
		color       = Color3.fromRGB(255, 196, 40),
		material    = Enum.Material.Foil,
		reflectance = 0.15,
		sparkle     = { color = Color3.fromRGB(255, 225, 120), rate = 4 },
		light       = { color = Color3.fromRGB(255, 200, 80), brightness = 0.8, range = 5 },
	},
	Rainbow = {
		id          = "Rainbow",
		displayName = "رينبو",
		chance      = 0.5,   -- (التحديث السابع: كانت 5)
		multiplier  = 5,
		toolSuffix  = " (رينبو)",
		saveSuffix  = "_rainbow",
		color       = Color3.fromRGB(255, 80, 80), -- لون البداية فقط (العميل يغيّره باستمرار)
		material    = Enum.Material.SmoothPlastic,
		reflectance = 0.05,
		sparkle     = { rainbow = true, rate = 3 },
		light       = nil,
	},
}

-- حالة التشغيل (تتحكم بها لوحة الأونر للسيرفر الحالي فقط)
DateMutations.Enabled = true

local random = Random.new()

------------------------------------------------------------------
-- السحب العشوائي (السيرفر فقط)
------------------------------------------------------------------
function DateMutations.roll()
	if not DateMutations.Enabled then
		return nil
	end
	local value = random:NextNumber() * 100
	local cumulative = 0
	for _, id in ipairs(DateMutations.Order) do
		local def = DateMutations.Types[id]
		cumulative += math.max(0, def.chance)
		if value < cumulative then
			return id
		end
	end
	return nil
end

-- قيمة محفوظة → تطوير صالح أو nil (تمر عادي)
function DateMutations.sanitize(value)
	if type(value) == "string" and DateMutations.Types[value] then
		return value
	end
	return nil
end

function DateMutations.get(id)
	return id and DateMutations.Types[id] or nil
end

function DateMutations.getMultiplier(id)
	local def = DateMutations.get(id)
	return def and def.multiplier or 1
end

function DateMutations.getDisplayName(id)
	local def = DateMutations.get(id)
	return def and def.displayName or "عادي"
end

------------------------------------------------------------------
-- الاحتمالات (لوحة الأونر). المجموع لا يتجاوز 100%.
------------------------------------------------------------------
function DateMutations.setChance(id, percent)
	local def = DateMutations.Types[id]
	percent = tonumber(percent)
	if not def or not percent or percent ~= percent then
		return false, "قيمة غير صالحة"
	end
	percent = math.clamp(percent, 0, 100)
	local others = 0
	for otherId, other in pairs(DateMutations.Types) do
		if otherId ~= id then
			others += other.chance
		end
	end
	if others + percent > 100 then
		return false, "مجموع الاحتمالات لا يمكن أن يتجاوز 100%"
	end
	def.chance = percent
	return true
end

function DateMutations.setEnabled(enabled)
	DateMutations.Enabled = enabled == true
end

------------------------------------------------------------------
-- أسماء الأدوات ومفاتيح الحفظ
------------------------------------------------------------------
function DateMutations.getToolName(typeDef, id)
	local def = DateMutations.get(id)
	if not typeDef or type(typeDef.dateTool) ~= "string" then
		return nil
	end
	if not def then
		return typeDef.dateTool
	end
	return typeDef.dateTool .. def.toolSuffix
end

function DateMutations.getSaveKey(typeDef, id)
	local def = DateMutations.get(id)
	if not def then
		return typeDef.dateKey
	end
	return typeDef.dateKey .. def.saveSuffix
end

-- اسم أداة → نوع النخلة + التطوير (للبيع). يعيد nil إذا لم تكن أداة تمر.
local byToolName = {}
for _, typeDef in ipairs(PalmTypes.getPlantable()) do
	byToolName[typeDef.dateTool] = { def = typeDef, mutation = nil }
	for id in pairs(DateMutations.Types) do
		byToolName[DateMutations.getToolName(typeDef, id)] = { def = typeDef, mutation = id }
	end
end

function DateMutations.parseDateTool(toolName)
	local entry = byToolName[toolName]
	if entry then
		return entry.def, entry.mutation
	end
	return nil, nil
end

------------------------------------------------------------------
-- المظهر (يُطبَّق في السيرفر على موديل التمر في العالم وعلى الأداة)
------------------------------------------------------------------
local function isVisiblePart(part)
	return part:IsA("BasePart") and part.Transparency < 1
end

local function makeSparkle(parent, settings)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "PF_MutationSparkle"
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Rate = settings.rate or 3
	emitter.Lifetime = NumberRange.new(0.6, 1)
	emitter.Speed = NumberRange.new(0.3, 0.8)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	if settings.rainbow then
		emitter.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
			ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 80)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 255, 120)),
			ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 160, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 90, 255)),
		})
	else
		emitter.Color = ColorSequence.new(settings.color)
	end
	emitter.Parent = parent
	return emitter
end

-- root: موديل التمر أو الأداة. يغيّر النسخة فقط (وليس القالب في ServerStorage).
function DateMutations.applyVisual(root, id)
	local def = DateMutations.get(id)
	if not root or not def then
		return
	end
	root:SetAttribute(DateMutations.Attribute, def.id)

	local largest, largestSize = nil, -1
	for _, descendant in ipairs(root:GetDescendants()) do
		if isVisiblePart(descendant) then
			descendant.Color = def.color
			descendant.Material = def.material
			descendant.Reflectance = def.reflectance
			if descendant:IsA("MeshPart") then
				-- النسيج يغطي اللون، فنزيله حتى يظهر لون التطوير
				descendant.TextureID = ""
			end
			local size = descendant.Size.X * descendant.Size.Y * descendant.Size.Z
			if size > largestSize then
				largest, largestSize = descendant, size
			end
		elseif descendant:IsA("SpecialMesh") then
			descendant.TextureId = ""
		elseif descendant:IsA("SurfaceAppearance") then
			descendant:Destroy()
		end
	end

	if largest then
		if def.sparkle then
			makeSparkle(largest, def.sparkle)
		end
		if def.light then
			local light = Instance.new("PointLight")
			light.Name = "PF_MutationLight"
			light.Color = def.light.color
			light.Brightness = def.light.brightness
			light.Range = def.light.range
			light.Shadows = false
			light.Parent = largest
		end
	end

	if def.id == "Rainbow" then
		CollectionService:AddTag(root, DateMutations.RainbowTag)
	end

	if root:IsA("Tool") then
		root.ToolTip = ("%s ×%s"):format(def.displayName, tostring(def.multiplier))
	end
end

return DateMutations

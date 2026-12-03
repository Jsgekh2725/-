--[[
	Util  (ModuleScript)
	المكان: ServerScriptService > Modules > Util

	دوال مساعدة عامة يستخدمها بقية الأنظمة.
	لا تحتوي أي منطق خاص بنظام معيّن حتى تبقى قابلة لإعادة الاستخدام.
]]

local Workspace = game:GetService("Workspace")

local Util = {}

------------------------------------------------------------------
-- البحث عن بارت في الماب بالاسم (بحث عميق لضمان العمل لو كان داخل مجلد)
------------------------------------------------------------------
function Util.findWorkspacePart(name)
	local found = Workspace:FindFirstChild(name, true)
	if found and found:IsA("BasePart") then
		return found
	end
	return nil
end

------------------------------------------------------------------
-- البحث عن عنصر بالاسم والنوع في أي مكان داخل الماب
------------------------------------------------------------------
function Util.findWorkspaceDescendant(name, className)
	for _, descendant in ipairs(Workspace:GetDescendants()) do
		if descendant.Name == name and (not className or descendant:IsA(className)) then
			return descendant
		end
	end
	return nil
end

-- موقع عنصر في العالم (BasePart أو Attachment أو Model)
function Util.getInstancePosition(instance)
	if not instance then return nil end
	if instance:IsA("BasePart") then
		return instance.Position
	elseif instance:IsA("Attachment") then
		return instance.WorldPosition
	elseif instance:IsA("Model") then
		return instance:GetPivot().Position
	end
	return nil
end

------------------------------------------------------------------
-- الوقت الحقيقي بتوقيت Unix (ثوانٍ بكسور). نفس القيمة في كل السيرفرات،
-- لذلك تُستخدم لكل أوقات النمو حتى يستمر النمو أثناء غياب اللاعب.
------------------------------------------------------------------
function Util.now()
	return DateTime.now().UnixTimestampMillis / 1000
end

-- تحويل وقت Unix (من Util.now) إلى ساعة Workspace:GetServerTimeNow() التي يقرؤها العميل،
-- حتى يحسب العميل الوقت المتبقي بدقة من بيانات السيرفر وليس من ساعة جهازه.
function Util.toClientTime(unixTime)
	return unixTime + (Workspace:GetServerTimeNow() - Util.now())
end

------------------------------------------------------------------
-- شخصية اللاعب (تدعم R6 و R15)
------------------------------------------------------------------
function Util.getCharacterParts(player)
	local character = player and player.Character
	if not character or not character.Parent then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return nil
	end
	if humanoid.Health <= 0 then
		return nil
	end
	return character, humanoid, root
end

------------------------------------------------------------------
-- نقطة فوق سطح البارت مناسبة لوقوف اللاعب (ليست داخله)
-- تعمل مع R6 و R15 لأنها تحسب المسافة الحقيقية بين القدمين و HumanoidRootPart
------------------------------------------------------------------
function Util.getFeetOffset(character, humanoid, root)
	local ok, result = pcall(function()
		local boundsCFrame, boundsSize = character:GetBoundingBox()
		local bottomY = boundsCFrame.Position.Y - boundsSize.Y * 0.5
		return root.Position.Y - bottomY
	end)
	if ok and type(result) == "number" and result > 0 and result < 20 then
		return result
	end
	-- بديل آمن إذا تعذّر الحساب
	return (root.Size.Y * 0.5) + (humanoid.HipHeight or 2)
end

function Util.getStandCFrame(part, character, humanoid, root, extraHeight)
	local topPosition = (part.CFrame * CFrame.new(0, part.Size.Y * 0.5, 0)).Position
	local offset = Util.getFeetOffset(character, humanoid, root) + (extraHeight or 0)
	return CFrame.new(topPosition + Vector3.new(0, offset, 0))
end

------------------------------------------------------------------
-- هل النقطة داخل مساحة البارت أفقياً (مع تسامح بسيط)؟
------------------------------------------------------------------
function Util.isPointInsidePart(part, position, tolerance)
	tolerance = tolerance or 0
	local local_ = part.CFrame:PointToObjectSpace(position)
	local half = part.Size * 0.5
	if math.abs(local_.X) > half.X + tolerance then return false end
	if math.abs(local_.Z) > half.Z + tolerance then return false end
	-- السماح بمجال رأسي معقول (الضغط يكون على السطح)
	if math.abs(local_.Y) > half.Y + 10 then return false end
	return true
end

------------------------------------------------------------------
-- هل الكائن هو البارت نفسه أو أحد أبنائه؟
------------------------------------------------------------------
function Util.isPartOrDescendantOf(instance, ancestor)
	if not instance or not ancestor then return false end
	return instance == ancestor or instance:IsDescendantOf(ancestor)
end

------------------------------------------------------------------
-- البارتات المرقمة داخل موديل، مرتبة تصاعدياً حسب الرقم
------------------------------------------------------------------
function Util.getNumberedParts(model)
	local numbered, unnumbered = {}, {}
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			local number = tonumber(descendant.Name)
			if number then
				table.insert(numbered, { part = descendant, index = number })
			else
				table.insert(unnumbered, descendant)
			end
		end
	end
	table.sort(numbered, function(a, b)
		if a.index == b.index then
			return a.part:GetFullName() < b.part:GetFullName()
		end
		return a.index < b.index
	end)

	local sorted = {}
	for _, entry in ipairs(numbered) do
		table.insert(sorted, entry.part)
	end
	return sorted, unnumbered
end

------------------------------------------------------------------
-- إظهار / إخفاء بارت بشكل فوري (بدون تدريج) مع حفظ قيمه الأصلية
------------------------------------------------------------------
function Util.setPartVisible(part, visible)
	if visible then
		local transparency = part:GetAttribute("PF_Transparency")
		local canCollide = part:GetAttribute("PF_CanCollide")
		part.Transparency = transparency or 0
		if canCollide == nil then
			part.CanCollide = true
		else
			part.CanCollide = canCollide
		end
		part.CastShadow = true
	else
		if part:GetAttribute("PF_Transparency") == nil then
			part:SetAttribute("PF_Transparency", part.Transparency)
			part:SetAttribute("PF_CanCollide", part.CanCollide)
		end
		part.Transparency = 1
		part.CanCollide = false
		part.CastShadow = false
	end
end

------------------------------------------------------------------
-- تثبيت كل بارتات الموديل ومنع سقوطه أو تحركه
------------------------------------------------------------------
function Util.anchorModel(model)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.AssemblyLinearVelocity = Vector3.zero
			descendant.AssemblyAngularVelocity = Vector3.zero
		end
	end
	if model:IsA("Model") and not model.PrimaryPart then
		local first = model:FindFirstChildWhichIsA("BasePart", true)
		if first then
			model.PrimaryPart = first
		end
	end
end

------------------------------------------------------------------
-- وضع الموديل بحيث يكون أسفله عند النقطة المطلوبة
------------------------------------------------------------------
function Util.placeModelBottomAt(model, position)
	local boundsCFrame, boundsSize = model:GetBoundingBox()
	local targetCenter = Vector3.new(position.X, position.Y + boundsSize.Y * 0.5, position.Z)
	local delta = targetCenter - boundsCFrame.Position
	model:PivotTo(model:GetPivot() + delta)
end

------------------------------------------------------------------
-- وضع الموديل بحيث يكون مركزه عند النقطة المطلوبة (يستخدم للتمر)
-- إزاحة فقط بدون أي تدوير، حتى تبقى كل مراحل التمر بنفس المكان والاتجاه
------------------------------------------------------------------
function Util.placeModelCenterAt(model, position)
	local boundsCFrame = model:GetBoundingBox()
	local delta = position - boundsCFrame.Position
	model:PivotTo(model:GetPivot() + delta)
end

------------------------------------------------------------------
-- حسابات دقيقة للتموضع (تُستخدم للنخلة والتمر)
------------------------------------------------------------------

-- نصف امتداد البارت على محاور العالم (صحيح حتى لو كان البارت مُدوّراً)
function Util.getPartWorldHalfExtents(part)
	local cf = part.CFrame
	local half = part.Size * 0.5
	local right, up, look = cf.RightVector, cf.UpVector, cf.LookVector
	return Vector3.new(
		math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(look.X) * half.Z,
		math.abs(right.Y) * half.X + math.abs(up.Y) * half.Y + math.abs(look.Y) * half.Z,
		math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(look.Z) * half.Z
	)
end

-- أدنى وأعلى نقطة لمجموعة بارتات في العالم
function Util.getWorldBounds(parts)
	local minV, maxV
	for _, part in ipairs(parts) do
		local center = part.Position
		local extents = Util.getPartWorldHalfExtents(part)
		local pMin, pMax = center - extents, center + extents
		if not minV then
			minV, maxV = pMin, pMax
		else
			minV = Vector3.new(math.min(minV.X, pMin.X), math.min(minV.Y, pMin.Y), math.min(minV.Z, pMin.Z))
			maxV = Vector3.new(math.max(maxV.X, pMax.X), math.max(maxV.Y, pMax.Y), math.max(maxV.Z, pMax.Z))
		end
	end
	return minV, maxV
end

-- الشفافية الأصلية للبارت (حتى لو كان مخفياً حالياً بواسطة setPartVisible)
local function getOriginalTransparency(part)
	local saved = part:GetAttribute("PF_Transparency")
	if saved ~= nil then
		return saved
	end
	return part.Transparency
end

-- البارتات المرئية فعلاً في الموديل (تتجاهل بارتات التصادم الشفافة بالكامل)
-- onlyNumbered = true: البارتات المرقمة فقط (أجزاء النخلة الحقيقية)
function Util.getVisibleParts(model, onlyNumbered)
	local result = {}
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") and getOriginalTransparency(descendant) < 1 then
			if not onlyNumbered or tonumber(descendant.Name) then
				table.insert(result, descendant)
			end
		end
	end
	if #result == 0 then
		-- بديل: كل البارتات
		for _, descendant in ipairs(model:GetDescendants()) do
			if descendant:IsA("BasePart") then
				table.insert(result, descendant)
			end
		end
	end
	return result
end

-- نقطة على السطح العلوي أو السفلي للبارت فوق/تحت نقطة معيّنة مباشرة (رأسياً)
-- تعمل بدقة حتى لو كان البارت مائلاً. بدون position تُستخدم نقطة منتصف البارت.
local function getFaceSurfacePoint(part, position, upward)
	local cf = part.CFrame
	local half = part.Size * 0.5
	local axes = {
		{ vector = cf.RightVector, half = half.X },
		{ vector = cf.UpVector,    half = half.Y },
		{ vector = cf.LookVector,  half = half.Z },
	}

	-- الوجه المطلوب = الوجه الذي يتجه عموده أكثر شيء للأعلى (أو للأسفل)
	local normal, halfSize, bestY = nil, nil, 0
	for _, axis in ipairs(axes) do
		local y = axis.vector.Y
		if math.abs(y) > bestY then
			bestY = math.abs(y)
			if upward then
				normal = (y >= 0) and axis.vector or -axis.vector
			else
				normal = (y <= 0) and axis.vector or -axis.vector
			end
			halfSize = axis.half
		end
	end

	local center = cf.Position
	local point = position or center
	if not normal or bestY < 1e-4 then
		local offsetY = upward and half.Y or -half.Y
		return Vector3.new(point.X, center.Y + offsetY, point.Z)
	end

	-- معادلة مستوى الوجه: normal · (p - center) = halfSize
	local dx = point.X - center.X
	local dz = point.Z - center.Z
	local y = center.Y + (halfSize - normal.X * dx - normal.Z * dz) / normal.Y
	return Vector3.new(point.X, y, point.Z)
end

function Util.getTopSurfacePoint(part, position)
	return getFaceSurfacePoint(part, position, true)
end

-- السطح السفلي للبارت (يُستخدم لتعليق التمر أسفل بارت الظهور)
function Util.getBottomSurfacePoint(part, position)
	return getFaceSurfacePoint(part, position, false)
end

-- وضع الموديل بحيث تلامس أدنى نقطة مرئية فيه السطح تماماً (لا ارتفاع ولا اختراق)
-- parts        : البارتات التي يُحسب منها الشكل (عادة getVisibleParts)
-- anchorMode   : "lowestPart" = يُطابق منتصف أدنى بارت مع النقطة أفقياً (جذع النخلة)
--                "center"     = يُطابق منتصف الموديل مع النقطة أفقياً (التمر)
-- إزاحة فقط بدون تدوير، فيبقى اتجاه الموديل كما هو.
function Util.placeModelOnSurface(model, surfacePoint, parts, anchorMode)
	parts = parts or Util.getVisibleParts(model, false)
	if #parts == 0 then
		return
	end

	-- 1) الإزاحة الأفقية
	local anchorX, anchorZ
	if anchorMode == "lowestPart" then
		local lowestPart, lowestY = nil, math.huge
		for _, part in ipairs(parts) do
			local bottom = part.Position.Y - Util.getPartWorldHalfExtents(part).Y
			if bottom < lowestY then
				lowestY = bottom
				lowestPart = part
			end
		end
		anchorX, anchorZ = lowestPart.Position.X, lowestPart.Position.Z
	else
		local minV, maxV = Util.getWorldBounds(parts)
		anchorX, anchorZ = (minV.X + maxV.X) * 0.5, (minV.Z + maxV.Z) * 0.5
	end

	model:PivotTo(model:GetPivot() + Vector3.new(surfacePoint.X - anchorX, 0, surfacePoint.Z - anchorZ))

	-- 2) الإزاحة الرأسية بعد الإزاحة الأفقية (أدنى نقطة = السطح)
	local minV = Util.getWorldBounds(parts)
	model:PivotTo(model:GetPivot() + Vector3.new(0, surfacePoint.Y - minV.Y, 0))
end

-- وضع الموديل معلّقاً أسفل سطح: أعلى نقطة مرئية فيه تلامس النقطة تماماً
-- (لا يخترق البارت ولا يبتعد عنه). منتصف الموديل أفقياً = النقطة.
-- إزاحة فقط بدون تدوير، فيبقى اتجاه الموديل كما هو.
function Util.placeModelBelowSurface(model, surfacePoint, parts)
	parts = parts or Util.getVisibleParts(model, false)
	if #parts == 0 then
		return
	end

	local minV, maxV = Util.getWorldBounds(parts)
	local centerX, centerZ = (minV.X + maxV.X) * 0.5, (minV.Z + maxV.Z) * 0.5
	model:PivotTo(model:GetPivot() + Vector3.new(surfacePoint.X - centerX, 0, surfacePoint.Z - centerZ))

	local _, newMax = Util.getWorldBounds(parts)
	model:PivotTo(model:GetPivot() + Vector3.new(0, surfacePoint.Y - newMax.Y, 0))
end

------------------------------------------------------------------
-- مركز الموديل في العالم
------------------------------------------------------------------
function Util.getModelCenter(model)
	local boundsCFrame = model:GetBoundingBox()
	return boundsCFrame.Position
end

return Util

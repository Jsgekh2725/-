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
-- مركز الموديل في العالم
------------------------------------------------------------------
function Util.getModelCenter(model)
	local boundsCFrame = model:GetBoundingBox()
	return boundsCFrame.Position
end

return Util

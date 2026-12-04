--[[
	InventoryService  (ModuleScript)
	المكان: ServerScriptService > Modules > InventoryService

	حفظ واسترجاع أدوات اللاعب (بذور كل أنواع النخيل وأدوات التمر لكل نوع):
		• يعدّ الأدوات الموجودة في Backpack والممسوكة في اليد (داخل الشخصية).
		• عند دخول اللاعب يعطيه نفس العدد المحفوظ بالضبط (بدون تكرار أو فقدان).
		• عند الموت: يُحفظ العدد قبل حذف الشخصية ويُعاد للشخصية الجديدة،
		  لأن Roblox يمسح الحقيبة عند كل ظهور جديد.
		• الأدوات التي تُحفظ معرّفة في Config.Data.SavedTools (تُبنى تلقائياً من
		  PalmTypes)، فإضافة نوع نخلة جديد يضيف بذرته وتمره للحفظ تلقائياً.
		• كل أداة يعطيها السيرفر تحمل خاصية PF_Kind ("Seed" / "Date") يستخدمها
		  العميل للواجهة فقط، ولا يمكن إسقاطها (CanBeDropped = false) حتى لا تنتقل
		  للاعب آخر.

	البذرة المجانية:
		• تُعطى مرة واحدة فقط في DataService (داخل نفس عملية UpdateAsync التي
		  تسجّل أنها استُلمت)، وتصل هنا كجزء من العدد المحفوظ مثل أي بذرة عادية.
		• لا يوجد هنا أي إعطاء تلقائي آخر للبذور.

	الأدوات قيد التسليم (pending):
		• حبة التمر التي تطير نحو اللاعب تُحسب "قيد التسليم" حتى تصل.
		• إذا خرج اللاعب أثناء الطيران تُحفظ ضمن أدواته فلا تضيع،
		  وعند الوصول تتحول لأداة حقيقية مرة واحدة فقط (بدون تكرار).

	منع التكرار:
		• الأدوات تُعطى مرة واحدة فقط لكل شخصية (givenCharacter).
		• لا يُعاد العدّ من الحقيبة قبل أن تُعطى الأدوات للشخصية الحالية،
		  حتى لا يُحفظ صفر بالخطأ.
]]

local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.Config)
local DateMutations = require(script.Parent.DateMutations)

local InventoryService = {}

local states = {} -- [userId] = { counts, pending, givenCharacter, connections }

------------------------------------------------------------------
-- أدوات مساعدة
------------------------------------------------------------------
local function emptyCounts()
	local counts = {}
	for _, entry in ipairs(Config.Data.SavedTools) do
		counts[entry.key] = 0
	end
	return counts
end

local function sanitizeCounts(saved)
	local counts = emptyCounts()
	if type(saved) == "table" then
		for _, entry in ipairs(Config.Data.SavedTools) do
			local value = tonumber(saved[entry.key])
			if value and value == value and value > 0 then
				counts[entry.key] = math.clamp(math.floor(value), 0, 1000)
			end
		end
	end
	return counts
end

local entryByTool = {}
for _, entry in ipairs(Config.Data.SavedTools) do
	entryByTool[entry.tool] = entry
end

local function getKeyForTool(toolName)
	local entry = entryByTool[toolName]
	return entry and entry.key or nil
end
InventoryService.getKeyForTool = getKeyForTool

-- قالب الأداة في ServerStorage (مع الأسماء البديلة في Config.ToolTemplateAliases)
local function getTemplate(toolName)
	-- أداة التمر المطوّر تُنسخ من قالب التمر العادي
	local savedEntry = entryByTool[toolName]
	if savedEntry and savedEntry.template and savedEntry.template ~= toolName then
		local mutatedTemplate = ServerStorage:FindFirstChild(toolName)
		if mutatedTemplate and mutatedTemplate:IsA("Tool") then
			return mutatedTemplate
		end
		return getTemplate(savedEntry.template)
	end

	local template = ServerStorage:FindFirstChild(toolName)
	if template and template:IsA("Tool") then
		return template
	end
	local aliases = Config.ToolTemplateAliases and Config.ToolTemplateAliases[toolName]
	if aliases then
		for _, alias in ipairs(aliases) do
			local fallback = ServerStorage:FindFirstChild(alias)
			if fallback and fallback:IsA("Tool") then
				return fallback
			end
		end
	end
	return nil
end

function InventoryService.hasTemplate(toolName)
	return getTemplate(toolName) ~= nil
end

local function cloneInto(toolName, backpack)
	local template = getTemplate(toolName)
	if not template or not backpack then
		return false
	end
	local tool = template:Clone()
	tool.Name = toolName
	tool.CanBeDropped = false
	local entry = entryByTool[toolName]
	if entry then
		tool:SetAttribute("PF_Kind", entry.kind)
		tool:SetAttribute("PF_PalmType", entry.palmType)
		if entry.mutation then
			-- مظهر التطوير على الأداة في الحقيبة وفي اليد
			DateMutations.applyVisual(tool, entry.mutation)
		end
	end
	tool.Parent = backpack
	return true
end

------------------------------------------------------------------
-- عدّ الأدوات الحالية (الحقيبة + اليد). يعيد nil إذا لم تكن الحقيبة متاحة.
------------------------------------------------------------------
function InventoryService.countTools(player, character)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return nil
	end

	local counts = emptyCounts()
	local function scan(container)
		if not container then return end
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") then
				local key = getKeyForTool(child.Name)
				if key then
					counts[key] += 1
				end
			end
		end
	end

	scan(backpack)
	scan(character or player.Character)
	return counts
end

------------------------------------------------------------------
-- تحديث العدد المحفوظ من الأدوات الفعلية (إذا كان ذلك آمناً)
------------------------------------------------------------------
local function snapshot(player, character)
	local state = states[player.UserId]
	if not state then return end
	character = character or player.Character

	-- لا نعدّ من شخصية لم تستلم أدواتها بعد (حتى لا يُحفظ صفر بالخطأ)
	if not character or state.givenCharacter ~= character then
		return
	end

	local counts = InventoryService.countTools(player, character)
	if counts then
		state.counts = counts
	end
end

------------------------------------------------------------------
-- إعطاء الأدوات المحفوظة للشخصية الحالية (مرة واحدة لكل شخصية)
------------------------------------------------------------------
local function giveToCharacter(player, character)
	local state = states[player.UserId]
	if not state then return end
	if state.givenCharacter == character then return end

	-- انتظار الحقيبة الجديدة واستقرار الشخصية
	local backpack = player:WaitForChild("Backpack", 10)
	task.wait(0.5)

	state = states[player.UserId]
	if not state or not player.Parent then return end
	if player.Character ~= character or not character.Parent then return end
	if state.givenCharacter == character then return end

	backpack = player:FindFirstChildOfClass("Backpack") or backpack
	if not backpack then return end

	for _, entry in ipairs(Config.Data.SavedTools) do
		local amount = state.counts[entry.key] or 0
		if amount > 0 then
			if getTemplate(entry.tool) then
				for _ = 1, amount do
					cloneInto(entry.tool, backpack)
				end
			else
				warn(("[InventoryService] الأداة %s غير موجودة في ServerStorage"):format(entry.tool))
			end
		end
	end

	state.givenCharacter = character
end

------------------------------------------------------------------
-- تجهيز اللاعب بعد تحميل بياناته
-- savedInventory يحتوي العدد المحفوظ (والبذرة المجانية إن كانت أول مرة)
------------------------------------------------------------------
function InventoryService.setup(player, savedInventory)
	InventoryService.cleanup(player)

	local state = {
		counts         = sanitizeCounts(savedInventory),
		pending        = emptyCounts(),
		givenCharacter = nil,
		connections    = {},
	}
	states[player.UserId] = state

	table.insert(state.connections, player.CharacterAdded:Connect(function(character)
		giveToCharacter(player, character)
	end))

	-- قبل حذف الشخصية (موت أو خروج) نحفظ العدد الحالي
	table.insert(state.connections, player.CharacterRemoving:Connect(function(character)
		snapshot(player, character)
	end))

	if player.Character then
		task.spawn(giveToCharacter, player, player.Character)
	end
end

------------------------------------------------------------------
-- الأدوات قيد التسليم (مثل حبة تمر تطير نحو اللاعب)
------------------------------------------------------------------
-- يعيد true إذا تم تسجيل أداة قيد التسليم
function InventoryService.addPending(player, toolName)
	local state = states[player.UserId]
	local key = getKeyForTool(toolName)
	if not state or not key then
		return false
	end
	state.pending[key] = (state.pending[key] or 0) + 1
	return true
end

-- تسليم أداة كانت قيد التسليم. يعيد true إذا وصلت للاعب (أو حُجزت له بأمان).
-- إذا كان اللاعب يخرج (لا توجد حالة) لا يُعطى شيء، لأن الأداة حُفظت مسبقاً ضمن بياناته.
function InventoryService.deliverPending(player, toolName)
	local key = getKeyForTool(toolName)

	-- أداة غير مسجلة في الحفظ: تُعطى مباشرة
	if not key then
		return cloneInto(toolName, player:FindFirstChildOfClass("Backpack"))
	end

	local state = states[player.UserId]
	if not state or not player.Parent then
		return false
	end
	if (state.pending[key] or 0) <= 0 then
		return false -- لا يوجد شيء قيد التسليم (منع إعطاء أداة إضافية)
	end
	state.pending[key] -= 1

	local character = player.Character
	local backpack = player:FindFirstChildOfClass("Backpack")
	if character and character.Parent and backpack and state.givenCharacter == character then
		if cloneInto(toolName, backpack) then
			return true
		end
	end

	-- الشخصية غير جاهزة (موت/إعادة ظهور): نضيفها للعدد وتُعطى مع الشخصية القادمة
	state.counts[key] = (state.counts[key] or 0) + 1
	return true
end

------------------------------------------------------------------
-- إعطاء أداة مباشرة (الشراء من المتجر مثلاً). يعيد true إذا وصلت أو حُجزت للاعب.
-- إذا كانت الشخصية غير جاهزة (موت/إعادة ظهور) تُضاف للعدد وتُعطى مع الشخصية القادمة.
------------------------------------------------------------------
function InventoryService.giveTool(player, toolName, amount)
	amount = math.clamp(math.floor(tonumber(amount) or 1), 1, 100)
	if not getTemplate(toolName) then
		warn(("[InventoryService] الأداة %s غير موجودة في ServerStorage"):format(toolName))
		return false
	end

	local key = getKeyForTool(toolName)
	local backpack = player:FindFirstChildOfClass("Backpack")

	-- أداة غير مسجلة في الحفظ: تُعطى مباشرة فقط
	if not key then
		if not backpack then return false end
		for _ = 1, amount do
			cloneInto(toolName, backpack)
		end
		return true
	end

	local state = states[player.UserId]
	if not state or not player.Parent then
		return false
	end

	local character = player.Character
	local ready = character and character.Parent and backpack and state.givenCharacter == character
	for _ = 1, amount do
		if not (ready and cloneInto(toolName, backpack)) then
			state.counts[key] = (state.counts[key] or 0) + 1
		end
	end
	return true
end

------------------------------------------------------------------
-- عدد ما يملكه اللاعب فعلاً من أداة معيّنة (يُستخدم في المهام)
-- يشمل: الأدوات في الحقيبة واليد، أو العدد المحفوظ إذا لم تُعطَ للشخصية بعد،
-- والأدوات قيد التسليم.
------------------------------------------------------------------
function InventoryService.countOwned(player, toolName)
	local key = getKeyForTool(toolName)
	local state = states[player.UserId]
	if not key or not state then
		return 0
	end
	local character = player.Character
	local total = state.counts[key] or 0
	if character and state.givenCharacter == character then
		local counts = InventoryService.countTools(player, character)
		if counts then
			total = counts[key] or 0
		end
	end
	return total + (state.pending[key] or 0)
end

------------------------------------------------------------------
-- حذف كل نسخ أداة من اللاعب: الحقيبة، اليد، StarterGear، والعدد المحفوظ.
-- يعيد عدد ما تم حذفه.
------------------------------------------------------------------
function InventoryService.removeAll(player, toolName)
	local removed = 0
	local function scan(container)
		if not container then return end
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") and child.Name == toolName then
				child.Parent = nil
				child:Destroy()
				removed += 1
			end
		end
	end
	scan(player:FindFirstChildOfClass("Backpack"))
	scan(player.Character)
	scan(player:FindFirstChild("StarterGear"))

	local key = getKeyForTool(toolName)
	local state = states[player.UserId]
	if key and state then
		local character = player.Character
		if not (character and state.givenCharacter == character) then
			-- أدوات محفوظة لم تُعطَ للشخصية بعد
			removed += (state.counts[key] or 0)
		end
		state.counts[key] = 0
		removed += (state.pending[key] or 0)
		state.pending[key] = 0
	end
	return removed
end

------------------------------------------------------------------
-- البيانات التي تُحفظ في DataStore (الأدوات الفعلية + قيد التسليم)
------------------------------------------------------------------
function InventoryService.getForSave(player)
	local state = states[player.UserId]
	if not state then
		return nil
	end
	snapshot(player, player.Character)

	local copy = {}
	for key, value in pairs(state.counts) do
		copy[key] = value + (state.pending[key] or 0)
	end
	return copy
end

function InventoryService.isTracking(player)
	return states[player.UserId] ~= nil
end

function InventoryService.cleanup(player)
	local state = states[player.UserId]
	if not state then return end
	for _, connection in ipairs(state.connections) do
		connection:Disconnect()
	end
	states[player.UserId] = nil
end

function InventoryService.init()
	-- التنظيف يتم من DataService بعد أخذ نسخة الحفظ
end

return InventoryService

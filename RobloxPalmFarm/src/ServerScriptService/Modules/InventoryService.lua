--[[
	InventoryService  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > InventoryService

	حفظ واسترجاع أدوات اللاعب (بذور النخيل وأدوات التمر):
		• يعدّ الأدوات الموجودة في Backpack والممسوكة في اليد (داخل الشخصية).
		• عند دخول اللاعب يعطيه نفس العدد المحفوظ بالضبط (بدون تكرار أو فقدان).
		• عند الموت: يُحفظ العدد قبل حذف الشخصية ويُعاد للشخصية الجديدة،
		  لأن Roblox يمسح الحقيبة عند كل ظهور جديد.
		• الأدوات التي تُحفظ معرّفة في Config.Data.SavedTools، وإضافة أداة جديدة
		  مستقبلاً تكون بسطر واحد هناك.

	منع التكرار:
		• الأدوات تُعطى مرة واحدة فقط لكل شخصية (givenCharacter).
		• لا يُعاد العدّ من الحقيبة قبل أن تُعطى الأدوات للشخصية الحالية،
		  حتى لا يُحفظ صفر بالخطأ.
]]

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.Config)

local InventoryService = {}

local states = {} -- [userId] = { counts, givenCharacter, connections }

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

local function getKeyForTool(toolName)
	for _, entry in ipairs(Config.Data.SavedTools) do
		if entry.tool == toolName then
			return entry.key
		end
	end
	return nil
end

local function getTemplate(toolName)
	local template = ServerStorage:FindFirstChild(toolName)
	if template and template:IsA("Tool") then
		return template
	end
	return nil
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

	-- للتجربة: شتلة واحدة إذا لم يكن معه أي شتلة
	if Config.GiveSaplingOnSpawn then
		for _, entry in ipairs(Config.Data.SavedTools) do
			if entry.tool == Config.SaplingToolName and (state.counts[entry.key] or 0) <= 0 then
				state.counts[entry.key] = 1
			end
		end
	end

	for _, entry in ipairs(Config.Data.SavedTools) do
		local amount = state.counts[entry.key] or 0
		if amount > 0 then
			local template = getTemplate(entry.tool)
			if template then
				for _ = 1, amount do
					local tool = template:Clone()
					tool.Name = entry.tool
					tool.Parent = backpack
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
------------------------------------------------------------------
function InventoryService.setup(player, savedInventory, isNewPlayer)
	InventoryService.cleanup(player)

	local counts = sanitizeCounts(savedInventory)
	if isNewPlayer then
		for _, entry in ipairs(Config.Data.SavedTools) do
			if entry.tool == Config.SaplingToolName then
				counts[entry.key] = math.max(counts[entry.key], Config.Data.StarterSaplings)
			end
		end
	end

	local state = {
		counts         = counts,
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
-- البيانات التي تُحفظ في DataStore
------------------------------------------------------------------
function InventoryService.getForSave(player)
	local state = states[player.UserId]
	if not state then
		return nil
	end
	snapshot(player, player.Character)

	local copy = {}
	for key, value in pairs(state.counts) do
		copy[key] = value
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

--[[
	SellService  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > SellService

	نظام بيع التمر:
		• ProximityPrompt باسم SellGui2 (في أي مكان داخل Workspace): عند الضغط
		  يطلب السيرفر من العميل فتح واجهة البيع (RemoteEvent: OpenGui).
		• RemoteEvent: SellDates يرسل نوع البيع فقط:
			"all"  = بيع كل أدوات التمر في Backpack واليد.
			"held" = بيع أداة التمر الممسوكة في اليد فقط.
		• السعر عشوائي صحيح لكل حبة ضمن نطاق نوعها (PalmTypes.sellPrice)،
		  ويُحسب في السيرفر فقط. العميل لا يرسل سعراً ولا اسم أداة.

	الحماية:
		• البيع فقط لأدوات حقيقية موجودة مع اللاعب الآن (Backpack أو الشخصية).
		• كل أداة تُفصل وتُحذف فوراً في نفس خطوة الحساب، فلا يمكن بيعها مرتين.
		• نوع الأداة وقيمتها يُحددان في السيرفر من اسمها.
		• تحميل البيانات، القرب من مكان البيع، تهدئة لمنع السبام.
		• الفلوس تُضاف عبر MoneyService فقط ثم يُطلب حفظ سريع.

	التحديث السادس:
		• التمر المطوّر: سعر الحبة = سعر النوع العشوائي × مضاعف التطوير
		  (قولد ×1.5، رينبو ×5) مقرّباً لعدد صحيح. التطوير يُعرف من اسم الأداة الذي
		  يحدده السيرفر عند الجمع، ولا يمكن للعميل تغييره.
		• مضاعف الأموال من لوحة الأونر (LiveSettings) يُطبَّق على مجموع البيع.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local RateLimiter = require(script.Parent.RateLimiter)
local DateMutations = require(script.Parent.DateMutations)
local LiveSettings = require(script.Parent.LiveSettings)
local DataService = require(script.Parent.DataService)
local MoneyService = require(script.Parent.MoneyService)
local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local NumberFormat = require(SharedModules:WaitForChild("NumberFormat"))

local SellService = {}

local SellConfig = Config.Sell
local limiter = RateLimiter.new(SellConfig.Cooldown)
local random = Random.new()

local sellPrompts = {} -- [prompt] = true (يمكن وجود أكثر من مكان بيع بنفس الاسم)

------------------------------------------------------------------
-- أماكن البيع
------------------------------------------------------------------
local function bindPrompt(prompt)
	if not prompt:IsA("ProximityPrompt") or prompt.Name ~= SellConfig.PromptName then
		return
	end
	if sellPrompts[prompt] then
		return
	end
	sellPrompts[prompt] = true

	prompt.Triggered:Connect(function(player)
		if not DataService.isReady(player) then
			Remotes.notify(player, "جاري تحميل بياناتك، انتظر لحظة")
			return
		end
		Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.Sell)
	end)

	prompt.Destroying:Connect(function()
		sellPrompts[prompt] = nil
	end)
end

local function isNearSellPoint(player)
	local _, _, root = Util.getCharacterParts(player)
	if not root then
		return false
	end
	for prompt in pairs(sellPrompts) do
		local position = Util.getInstancePosition(prompt.Parent)
		if position and (position - root.Position).Magnitude <= SellConfig.MaxDistance then
			return true
		end
	end
	return false
end

------------------------------------------------------------------
-- سعر حبة واحدة (عشوائي صحيح ضمن نطاق نوعها)
------------------------------------------------------------------
local function rollPrice(def, mutation)
	local minPrice = math.floor(def.sellPrice.min)
	local maxPrice = math.max(minPrice, math.floor(def.sellPrice.max))
	local base = random:NextInteger(minPrice, maxPrice)
	return math.floor(base * DateMutations.getMultiplier(mutation) + 0.5)
end

-- أدوات التمر الحقيقية داخل حاوية (Backpack أو الشخصية)
local function collectDateTools(container, list)
	if not container then return end
	for _, child in ipairs(container:GetChildren()) do
		if #list >= SellConfig.MaxPerSale then
			return
		end
		if child:IsA("Tool") then
			local def, mutation = DateMutations.parseDateTool(child.Name)
			if def then
				table.insert(list, { tool = child, def = def, mutation = mutation })
			end
		end
	end
end

------------------------------------------------------------------
-- تنفيذ البيع
------------------------------------------------------------------
function SellService.sell(player, mode)
	if mode ~= RemoteNames.SellModes.All and mode ~= RemoteNames.SellModes.Held then
		return false, "طلب غير صالح"
	end

	local allowed, reason = limiter:tryUse(player)
	if not allowed then
		return false, reason
	end

	if not DataService.isReady(player) or not MoneyService.isTracking(player) then
		return false, "جاري تحميل بياناتك، انتظر لحظة"
	end

	local character = Util.getCharacterParts(player)
	if not character then
		return false, "شخصيتك غير جاهزة"
	end

	if not isNearSellPoint(player) then
		return false, "يجب أن تكون عند مكان البيع"
	end

	-- جمع الأدوات المطلوب بيعها
	local items = {}
	if mode == RemoteNames.SellModes.Held then
		collectDateTools(character, items)
		if #items == 0 then
			return false, "يجب أن تمسك تمراً في يدك"
		end
		-- اليد تحمل أداة واحدة فقط
		items = { items[1] }
	else
		collectDateTools(player:FindFirstChildOfClass("Backpack"), items)
		collectDateTools(character, items)
		if #items == 0 then
			return false, "لا يوجد معك تمر للبيع"
		end
	end

	-- حساب القيمة وحذف كل أداة في نفس الخطوة (بدون أي انتظار)
	local total, count = 0, 0
	for _, item in ipairs(items) do
		local tool = item.tool
		-- الأداة ما زالت مع اللاعب فعلاً (لم تُبع ولم تُنقل)
		local parent = tool.Parent
		local stillOwned = parent ~= nil
			and (parent == character or (parent:IsA("Backpack") and parent.Parent == player))
		if stillOwned then
			tool.Parent = nil
			tool:Destroy()
			total += rollPrice(item.def, item.mutation)
			count += 1
		end
	end

	if count == 0 or total <= 0 then
		return false, "لا يوجد معك تمر للبيع"
	end

	-- مضاعف الأموال (إن كان مفعّلاً من لوحة الأونر)
	local boost = LiveSettings.getMoneyMultiplier()
	total = math.floor(total * boost + 0.5)

	MoneyService.add(player, total)
	DataService.requestSave(player)

	local boostText = boost > 1 and (" (مضاعف ×%s)"):format(tostring(boost)) or ""
	return true, ("بعت %d تمرة وحصلت على %s فلوس%s"):format(count, NumberFormat.abbreviate(total), boostText)
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function SellService.init()
	for _, descendant in ipairs(Workspace:GetDescendants()) do
		if descendant.Name == SellConfig.PromptName then
			bindPrompt(descendant)
		end
	end
	Workspace.DescendantAdded:Connect(function(descendant)
		if descendant.Name == SellConfig.PromptName then
			bindPrompt(descendant)
		end
	end)
	if next(sellPrompts) == nil then
		warn(("[SellService] لم يتم العثور على ProximityPrompt باسم %s، سيتم الربط عند إضافته"):format(SellConfig.PromptName))
	end

	-- sell لا تحتوي أي انتظار، فكل طلب يُنفَّذ كاملاً قبل التالي (لا بيع مزدوج)
	Remotes.get(RemoteNames.SellDates).OnServerEvent:Connect(function(player, mode)
		local ok, success, message = pcall(SellService.sell, player, mode)
		if not ok then
			warn("[SellService] خطأ: " .. tostring(success))
			Remotes.notify(player, "حدث خطأ أثناء البيع")
			return
		end
		if message then
			Remotes.notify(player, message)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
	end)
end

return SellService

--[[
	ShopRestockClient  (LocalScript)  ← جديد
	المكان: StarterGui > ShopGui > ShopRestockClient

	إشعار تجديد المتجر (StarterGui > ShopGui > ShopRes):
		• السيرفر يزيد الخاصية RestockId على ReplicatedStorage > PalmShopState مع كل تجديد
		  حقيقي للمخزون المشترك (لكل لاعبي السيرفر في نفس اللحظة).
		• عند تغيّرها: ShopRes.Visible = true، يعمل الصوت مرة واحدة، يُكتب النص حرفاً حرفاً
		  خلال ثانيتين، يبقى 5 ثوانٍ، ثم يختفي تدريجياً.
		• لا يظهر عند فتح المتجر أو إغلاقه، ولا عند دخول اللاعب (الرقم الحالي يُحفظ كمعروض).
		• كل رقم تجديد يُعرض مرة واحدة فقط. إذا حدث تجديد جديد أثناء الإشعار يبدأ الإشعار
		  من جديد بدون تداخل (أنميشن واحد فقط في كل وقت).
	ملاحظة: يجب أن يكون ShopRes داخل ShopGui مباشرة (وليس داخل ImageFrame) حتى يظهر
	والمتجر مغلق.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))
local UiAnim = require(SharedModules:WaitForChild("UiAnim"))

local Settings = SharedConfig.ShopRestockNotice
local gui = script.Parent

local label = gui:FindFirstChild(Settings.Label, true) or gui:WaitForChild(Settings.Label, 10)
if not label or not label:IsA("TextLabel") then
	warn("[ShopRestockClient] لم يتم العثور على TextLabel باسم ShopRes داخل ShopGui")
	return
end

local stateFolder = ReplicatedStorage:WaitForChild(SharedConfig.ShopStateFolder)

UiAnim.remember(label)
local fullText = label.Text
label.Visible = false

-- صوت واحد يُعاد استخدامه (محلي للاعب فقط)
local sound = Instance.new("Sound")
sound.Name = "ShopRestockSound"
sound.SoundId = Settings.SoundId
sound.Volume = 0.8
sound.Parent = SoundService

local lastShownId = stateFolder:GetAttribute("RestockId") or 0
local token = 0

local function playNotice()
	token += 1
	local myToken = token
	local function isCurrent()
		return myToken == token and label.Parent ~= nil
	end

	gui.Enabled = true
	UiAnim.restore(label)
	label.Visible = true

	-- مرة واحدة لكل تجديد
	sound.TimePosition = 0
	sound:Play()

	if not UiAnim.typewrite(label, fullText, { totalTime = Settings.TypeTime, isCurrent = isCurrent }) then
		return
	end

	task.wait(Settings.HoldTime)
	if not isCurrent() then return end

	UiAnim.tween(label, Settings.FadeTime, true)
	task.wait(Settings.FadeTime)
	if not isCurrent() then return end
	label.Visible = false
	label.MaxVisibleGraphemes = -1
	UiAnim.restore(label)
end

stateFolder:GetAttributeChangedSignal("RestockId"):Connect(function()
	local id = stateFolder:GetAttribute("RestockId")
	if type(id) ~= "number" or id <= lastShownId then
		return -- نفس التجديد أو أقدم: لا تكرار
	end
	lastShownId = id
	task.spawn(playNotice)
end)

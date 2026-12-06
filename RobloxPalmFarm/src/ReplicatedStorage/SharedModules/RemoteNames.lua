--[[
	RemoteNames  (ModuleScript)
	المكان: ReplicatedStorage > SharedModules > RemoteNames

	أسماء مجلد وأحداث RemoteEvents المستخدمة بين السيرفر والعميل.
	هذا الملف هو المصدر الوحيد للأسماء، لذلك أي تعديل يتم من هنا فقط.
	يقوم السيرفر بإنشاء الأحداث تلقائياً عند بدء اللعبة (انظر Modules/Remotes).
]]

local RemoteNames = {}

-- اسم المجلد الذي يحتوي كل الـ RemoteEvents داخل ReplicatedStorage
RemoteNames.Folder = "RemoteEvents"

-- أحداث يرسلها العميل إلى السيرفر
RemoteNames.PlantSapling   = "PlantSapling"    -- طلب زراعة نخلة
RemoteNames.RequestTeleport = "RequestTeleport" -- طلب انتقال
RemoteNames.RemovePalm      = "RemovePalm"      -- طلب حذف نخلة بالمجرفة (يرسل رقم النخلة فقط)
RemoteNames.BuySeed         = "BuySeed"         -- طلب شراء بذرة (يرسل رقم الزر فقط 1..5)
RemoteNames.SellDates       = "SellDates"       -- طلب بيع التمر (يرسل "all" أو "held" فقط)
RemoteNames.StartMission    = "StartMission"    -- طلب بدء المهمة السرية (بدون أي بيانات)
RemoteNames.BuyTeleport     = "BuyTeleport"     -- طلب شراء ميزة انتقال (يرسل معرّف الانتقال فقط، والسيرفر يتحقق)
RemoteNames.FanMissionRespond = "FanMissionRespond" -- قبول/رفض مهمة MhmtMj8 (يرسل "accept" أو "decline" فقط)
RemoteNames.OwnerRequest    = "OwnerRequest"    -- RemoteFunction: أوامر لوحة الأونر (السيرفر يتحقق من UserId في كل طلب)

-- أحداث يرسلها السيرفر إلى العميل
RemoteNames.FarmAssigned = "FarmAssigned" -- إبلاغ اللاعب برقم مزرعته
RemoteNames.Notify       = "Notify"       -- رسالة قصيرة للاعب (نجاح / رفض)
RemoteNames.OpenGui      = "OpenGui"      -- فتح واجهة (المتجر / البيع) بعد ضغط ProximityPrompt

-- الواجهات التي يمكن للسيرفر فتحها عبر OpenGui
RemoteNames.GuiKinds = {
	Shop = "Shop",
	Sell = "Sell",
	Mission        = "Mission",        -- فتح واجهة المهمة السرية (SecrQw > SecrFrame)
	MissionStarted = "MissionStarted", -- بدأت المهمة بنجاح: إغلاق الواجهة وإظهار SecrNsQw
	TeleportBuy    = "TeleportBuy",    -- فتح واجهة شراء الانتقال (JzrGui) مع معرّف الانتقال
	TeleportBought = "TeleportBought", -- تم الشراء: إغلاق الواجهة تدريجياً
	FanOffer       = "FanOffer",       -- فتح واجهة مهمة MhmtMj8 (MhmtMjFrame)
	FanClose       = "FanClose",       -- إغلاق واجهة المهمة تدريجياً
	FanReward      = "FanReward",      -- عرض نص المكافأة MhmtMjNs2 (البذرة تُعطى من السيرفر بعده)
}

-- الردود المسموحة في FanMissionRespond
RemoteNames.FanResponses = {
	Accept  = "accept",
	Decline = "decline",
}

-- أنواع البيع المسموح بها في SellDates
RemoteNames.SellModes = {
	All  = "all",
	Held = "held",
}

-- وجهات الانتقال المسموح بها (يتم التحقق منها في السيرفر أيضاً)
RemoteNames.TeleportTargets = {
	Farm = "farm",
	Shop = "shop",
	Sell = "sell",
}

return RemoteNames

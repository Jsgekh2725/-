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

-- أحداث يرسلها السيرفر إلى العميل
RemoteNames.FarmAssigned = "FarmAssigned" -- إبلاغ اللاعب برقم مزرعته
RemoteNames.Notify       = "Notify"       -- رسالة قصيرة للاعب (نجاح / رفض)

-- وجهات الانتقال المسموح بها (يتم التحقق منها في السيرفر أيضاً)
RemoteNames.TeleportTargets = {
	Farm = "farm",
	Shop = "shop",
	Sell = "sell",
}

return RemoteNames

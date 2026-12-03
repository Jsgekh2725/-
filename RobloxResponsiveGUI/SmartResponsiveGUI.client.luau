--!nonstrict
--[[
================================================================================
  SmartResponsiveGUI  •  v1.0
  نظام تحجيم تلقائي ذكي لواجهات Roblox (Luau)

  الاستخدام:
      ضع هذا السكربت كـ LocalScript مباشرةً داخل الـ ScreenGui المستهدف.
      (أو داخل StarterPlayerScripts ليعمل على كل واجهات اللاعب تلقائيًا)

  لا يغيّر الألوان، الخطوط، الصور، الأنيميشن، الأسماء، أو ترتيب العناصر.
  يعمل فقط على: UIScale / Size.Offset / Position.Offset / القيود (Constraints)
  وحجم النص عند الضرورة فقط، مع إمكانية الإرجاع الكامل (Restore).

  تخصيص اختياري عبر Attributes على الـ ScreenGui:
      Responsive_DesignResolution : Vector2  (دقة التصميم الأصلية)
      Responsive_PreserveAspect   : boolean
      Responsive_ClampIntoScreen  : boolean
      Responsive_ScaleText        : boolean
      Responsive_TouchTargets     : boolean
      Responsive_GamepadSupport   : boolean
      Responsive_ApplySafeInsets  : boolean
      Responsive_Debug            : boolean
  استثناء أي عنصر (هو وأبنائه): اضبط عليه Attribute  ResponsiveIgnore = true
================================================================================
]]

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService       = game:GetService("GuiService")
local Workspace        = game:GetService("Workspace")

if not RunService:IsClient() then return end

local LOCAL_PLAYER = Players.LocalPlayer

--==============================================================================
-- 1) الإعدادات الافتراضية + بروفايلات الأجهزة
--==============================================================================

local DEFAULTS = {
	DesignResolution     = Vector2.new(1280, 720), -- الدقة التي صُممت عليها الواجهة
	AutoDesignResolution = true,  -- استنتاج دقة التصميم من حجم الواجهة الفعلي
	GrowthDamping        = 0.55,  -- كم ننمو على الشاشات الكبيرة (0 = لا نمو)
	ShrinkDamping        = 0.85,  -- كم نصغر على الشاشات الصغيرة
	PreserveAspect       = true,  -- UIAspectRatioConstraint لمنع التشوه
	ClampIntoScreen      = true,  -- منع الخروج خارج حدود الشاشة
	ApplySafeInsets      = true,  -- النوتش + الشريط العلوي
	ScaleText            = true,  -- ضمان قراءة النصوص
	TouchTargets         = true,  -- أزرار مناسبة للمس
	GamepadSupport       = true,  -- تنقل بيد التحكم
	HardMinScale         = 0.15,
	HardMaxScale         = 2.00,
	MaxDepth             = 6,
	StretchThreshold     = 0.90,  -- Size.Scale >= هذا يعني عنصر ممتد مع الشاشة
	Debug                = false,
}

-- Min/Max: حدود التحجيم | Mult: معامل الجهاز | Coverage: أقصى تغطية للشاشة
-- Pad: هامش أمان | MinText: أصغر حجم نص مقروء (px) | MinTouch: أصغر زر للمس (px)
local PROFILES = {
	PhoneSmall = { Min=0.52, Max=0.95, Mult=1.10, Coverage=0.99, Pad=0.015, MinText=11, MinTouch=44 },
	Phone      = { Min=0.58, Max=1.02, Mult=1.06, Coverage=0.99, Pad=0.015, MinText=11, MinTouch=44 },
	Tablet     = { Min=0.70, Max=1.15, Mult=1.00, Coverage=0.97, Pad=0.020, MinText=12, MinTouch=40 },
	Desktop    = { Min=0.70, Max=1.35, Mult=1.00, Coverage=0.95, Pad=0.010, MinText=10, MinTouch=0  },
	Console    = { Min=0.80, Max=1.50, Mult=1.15, Coverage=0.90, Pad=0.050, MinText=18, MinTouch=0  },
}

local SCALE_TAG  = "_ResponsiveScale"
local SIZE_TAG   = "_ResponsiveSizeConstraint"
local ASPECT_TAG = "_ResponsiveAspect"

--==============================================================================
-- 2) أدوات مساعدة
--==============================================================================

local function clamp(v, a, b)
	if v < a then return a elseif v > b then return b end
	return v
end

local function isGui(x)
	return typeof(x) == "Instance" and x:IsA("GuiObject")
end

-- هل العنصر (أو أحد آبائه) مستثنى؟
local function isIgnored(inst, root)
	local cur = inst
	while cur and cur ~= root do
		if cur:GetAttribute("ResponsiveIgnore") == true then return true end
		cur = cur.Parent
	end
	return false
end

-- حاصل ضرب كل UIScale من العنصر حتى الجذر (التحجيم الفعلي على الشاشة)
local function cumulativeScale(inst, root)
	local s = 1
	local cur = inst
	while cur and cur ~= root do
		if isGui(cur) then
			local us = cur:FindFirstChildWhichIsA("UIScale")
			if us then s *= us.Scale end
		end
		cur = cur.Parent
	end
	return s
end

local function hasGuiChildren(inst)
	for _, c in ipairs(inst:GetChildren()) do
		if isGui(c) then return true end
	end
	return false
end

-- هل الأب يتحكم بترتيب الأبناء عبر UIListLayout / UIGridLayout؟
local function parentHasLayout(inst)
	local p = inst.Parent
	if not p then return false end
	for _, c in ipairs(p:GetChildren()) do
		if c:IsA("UIListLayout") or c:IsA("UIGridLayout")
			or c:IsA("UIPageLayout") or c:IsA("UITableLayout") then
			return true
		end
	end
	return false
end

local function scaleUDim(u, k)
	return UDim.new(u.Scale, math.round(u.Offset * k))
end

--==============================================================================
-- 3) اكتشاف الجهاز
--==============================================================================

local Device = {}

function Device.detect(canvas)
	local vw, vh   = canvas.X, canvas.Y
	local minDim   = math.min(vw, vh)
	local maxDim   = math.max(vw, vh)
	local diagonal = math.sqrt(vw * vw + vh * vh)
	local aspect   = (vh > 0) and (vw / vh) or 1

	local touch    = UserInputService.TouchEnabled
	local keyboard = UserInputService.KeyboardEnabled
	local mouse    = UserInputService.MouseEnabled
	local gamepad  = UserInputService.GamepadEnabled

	local tenFoot = false
	pcall(function() tenFoot = GuiService:IsTenFootInterface() end)

	local class
	if tenFoot then
		class = "Console"
	elseif touch and not keyboard and not mouse then
		-- لمس خالص: هاتف أو جهاز لوحي
		if minDim >= 700 or diagonal >= 1250 then
			class = "Tablet"
		elseif maxDim <= 720 then
			class = "PhoneSmall"
		else
			class = "Phone"
		end
	elseif touch and (keyboard or mouse) and minDim >= 700 then
		class = "Tablet"            -- جهاز لوحي بلوحة مفاتيح / شاشة لمس بحجم كبير
	else
		class = "Desktop"
	end

	return {
		class       = class,
		profile     = PROFILES[class] or PROFILES.Desktop,
		canvas      = canvas,
		aspect      = aspect,
		diagonal    = diagonal,
		portrait    = vh > vw,
		ultrawide   = aspect >= 2.1,
		isTouch     = touch,
		isGamepad   = gamepad and not keyboard,
		tenFoot     = tenFoot,
	}
end

--==============================================================================
-- 4) المتحكم (Controller) — نسخة واحدة لكل ScreenGui
--==============================================================================

local Controller = {}
Controller.__index = Controller

function Controller.new(gui)
	local self = setmetatable({}, Controller)
	self.gui         = gui
	self.conns       = {}
	self.orig        = {}      -- Instance -> الخصائص الأصلية
	self.added       = {}      -- العناصر التي أضفناها (للإرجاع)
	self.token       = 0
	self.destroyed   = false
	self.lastScale   = nil
	self.designRes   = nil
	return self
end

--------------------------------------------------- الإعدادات (مع الـ Attributes)
function Controller:config()
	local cfg = {}
	for k, v in pairs(DEFAULTS) do cfg[k] = v end
	for k in pairs(DEFAULTS) do
		local ok, v = pcall(function() return self.gui:GetAttribute("Responsive_" .. k) end)
		if ok and v ~= nil and typeof(v) == typeof(cfg[k]) then
			cfg[k] = v
		end
	end
	return cfg
end

function Controller:log(...)
	if self._debug then
		print(("[SmartResponsiveGUI][%s]"):format(self.gui.Name), ...)
	end
end

--------------------------------------------------- تذكّر الخصائص الأصلية
function Controller:record(inst)
	local rec = self.orig[inst]
	if rec then return rec end
	rec = {}
	if isGui(inst) then
		rec.Size     = inst.Size
		rec.Position = inst.Position
		if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
			rec.TextSize = inst.TextSize
		end
		rec.Selectable = inst.Selectable
	elseif inst:IsA("UIScale") then
		rec.Scale = inst.Scale
	elseif inst:IsA("UISizeConstraint") then
		rec.MinSize = inst.MinSize
		rec.MaxSize = inst.MaxSize
	elseif inst:IsA("UIPadding") then
		rec.PaddingTop    = inst.PaddingTop
		rec.PaddingBottom = inst.PaddingBottom
		rec.PaddingLeft   = inst.PaddingLeft
		rec.PaddingRight  = inst.PaddingRight
	elseif inst:IsA("UIListLayout") or inst:IsA("UIGridLayout") then
		rec.Padding = inst.Padding
		if inst:IsA("UIGridLayout") then
			rec.CellSize    = inst.CellSize
			rec.CellPadding = inst.CellPadding
		end
	end
	self.orig[inst] = rec
	return rec
end

function Controller:origSize(inst)      return self:record(inst).Size end
function Controller:origPosition(inst)  return self:record(inst).Position end

--------------------------------------------------- إنشاء/إعادة استخدام المكوّنات
function Controller:getUIScale(inst)
	-- لا ننشئ UIScale مكرر: نعيد استخدام أي UIScale موجود مسبقًا
	local us = inst:FindFirstChildWhichIsA("UIScale")
	if us then
		self:record(us)
		return us
	end
	us = Instance.new("UIScale")
	us.Name   = SCALE_TAG
	us.Scale  = 1
	us.Parent = inst
	self.orig[us] = { Scale = 1 }
	table.insert(self.added, us)
	return us
end

function Controller:getSizeConstraint(inst)
	local c = inst:FindFirstChildWhichIsA("UISizeConstraint")
	if c then
		self:record(c)
		return c, false
	end
	c = Instance.new("UISizeConstraint")
	c.Name   = SIZE_TAG
	c.Parent = inst
	table.insert(self.added, c)
	return c, true
end

--==============================================================================
-- 5) جمع أهداف التحجيم (الجزء الذكي)
--    العنصر الممتد مع الشاشة (Scale كبير) لا نضع عليه UIScale — نغوص لأبنائه
--    ونعدّل الـ Offset فقط، حتى لا تتشوه الخلفيات والأشرطة الممتدة.
--==============================================================================

function Controller:collect()
	local cfg = self._cfg
	local out = { panels = {}, stretch = {} }

	local function walk(parent, depth)
		for _, child in ipairs(parent:GetChildren()) do
			if isGui(child) and not isIgnored(child, self.gui) then
				local size     = self:origSize(child)
				local stretchX = size.X.Scale >= cfg.StretchThreshold
				local stretchY = size.Y.Scale >= cfg.StretchThreshold

				if stretchX or stretchY then
					table.insert(out.stretch, {
						inst = child, stretchX = stretchX, stretchY = stretchY,
					})
					if depth < cfg.MaxDepth and hasGuiChildren(child) then
						walk(child, depth + 1)
					end
				else
					table.insert(out.panels, child)
				end
			end
		end
	end

	walk(self.gui, 0)
	return out
end

--==============================================================================
-- 6) القياس الهندسي (بدون انتظار إطارات)
--==============================================================================

-- مقاس الأب بالبكسل داخل مساحة الـ ScreenGui
function Controller:parentBox(inst)
	local p = inst.Parent
	if p == self.gui or not isGui(p) then
		return Vector2.zero, self.canvas
	end
	local pos  = p.AbsolutePosition - self.gui.AbsolutePosition
	local size = p.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then size = self.canvas end
	return pos, size
end

-- مستطيل العنصر بالبكسل عند معامل تحجيم معيّن
function Controller:rectAt(inst, scale)
	local size   = self:origSize(inst)
	local pos    = self:origPosition(inst)
	local anchor = inst.AnchorPoint
	local pOff, pSize = self:parentBox(inst)

	local w = (size.X.Scale * pSize.X + size.X.Offset) * scale
	local h = (size.Y.Scale * pSize.Y + size.Y.Offset) * scale
	local x = pOff.X + pos.X.Scale * pSize.X + pos.X.Offset - anchor.X * w
	local y = pOff.Y + pos.Y.Scale * pSize.Y + pos.Y.Offset - anchor.Y * h
	return x, y, w, h
end

-- المساحة الآمنة داخل الـ ScreenGui
function Controller:safeArea()
	local cfg  = self._cfg
	local prof = self.device.profile
	local c    = self.canvas
	local pad  = math.min(c.X, c.Y) * prof.Pad

	local minX, minY = pad, pad
	local maxX, maxY = c.X - pad, c.Y - pad

	-- الشريط العلوي لـ Roblox + أزرار التحكم (عند IgnoreGuiInset)
	if cfg.ApplySafeInsets and self.gui.IgnoreGuiInset then
		local ok, inset = pcall(function() return GuiService:GetGuiInset() end)
		if ok and inset then minY = math.max(minY, inset.Y + pad) end
	end

	-- مناطق الأمان (النوتش) على الهواتف
	if cfg.ApplySafeInsets and self.device.isTouch then
		-- هامش إضافي أفقي للنوتش في الوضع الأفقي
		if not self.device.portrait then
			local nx = c.X * 0.035
			minX = math.max(minX, nx)
			maxX = math.min(maxX, c.X - nx)
		end
		-- منطقة أزرار التحكم (شمال أسفل) + شريط الإيماءات (أسفل)
		maxY = math.min(maxY, c.Y - math.max(pad, c.Y * 0.02))
	end

	-- الشاشات العريضة جدًا: لا نسمح للواجهة باستغلال كل العرض
	if self.device.ultrawide then
		local usable = c.Y * 2.0
		if usable < (maxX - minX) then
			local cx = (minX + maxX) * 0.5
			minX, maxX = cx - usable * 0.5, cx + usable * 0.5
		end
	end

	return minX, minY, maxX, maxY
end

--==============================================================================
-- 7) حساب معامل التحجيم الذكي
--==============================================================================

function Controller:designResolution(panels)
	local cfg = self._cfg
	local attr = self.gui:GetAttribute("Responsive_DesignResolution")
	if typeof(attr) == "Vector2" and attr.X > 0 and attr.Y > 0 then
		return attr
	end

	local base = cfg.DesignResolution
	if not cfg.AutoDesignResolution then return base end

	-- استنتاج ذكي: دقة التصميم يجب أن تكون كبيرة بما يكفي لاحتواء أكبر لوحة
	-- بنسبة تغطية معقولة (85%) — هكذا نفهم "نية" المصمم لا نفترضها.
	local needW, needH = base.X, base.Y
	for _, panel in ipairs(panels) do
		local size = self:origSize(panel)
		local _, pSize = self:parentBox(panel)
		local w = size.X.Scale * pSize.X + size.X.Offset
		local h = size.Y.Scale * pSize.Y + size.Y.Offset
		needW = math.max(needW, w / 0.85)
		needH = math.max(needH, h / 0.85)
	end
	return Vector2.new(needW, needH)
end

function Controller:candidateScale(design)
	local cfg  = self._cfg
	local prof = self.device.profile
	local c    = self.canvas

	-- إذا كانت الشاشة عمودية والتصميم أفقي، نقارن بما يناسب الاتجاه
	local dW, dH = design.X, design.Y
	local ratio = math.min(c.X / dW, c.Y / dH)

	local damping = (ratio >= 1) and cfg.GrowthDamping or cfg.ShrinkDamping
	local scale = 1 + (ratio - 1) * damping

	scale *= prof.Mult

	-- الشاشات العريضة جدًا: الارتفاع هو المرجع لمنع التشوه
	if self.device.ultrawide then
		scale = math.min(scale, 1 + (c.Y / dH - 1) * damping)
	end

	return clamp(scale, prof.Min, prof.Max)
end

-- أكبر معامل تحجيم يبقي كل اللوحات داخل المساحة الآمنة
function Controller:fitScale(panels, candidate)
	local cfg  = self._cfg
	local prof = self.device.profile
	local minX, minY, maxX, maxY = self:safeArea()
	local limW = (maxX - minX) * prof.Coverage
	local limH = (maxY - minY) * prof.Coverage
	local canClamp = cfg.ClampIntoScreen

	local function fits(scale)
		for _, panel in ipairs(panels) do
			local x, y, w, h = self:rectAt(panel, scale)
			if w > limW or h > limH then return false end
			if not canClamp then
				-- لو ممنوع تعديل الموضع، يجب أن يبقى داخل الحدود بموضعه الأصلي
				if x < minX or y < minY or x + w > maxX or y + h > maxY then
					return false
				end
			end
		end
		return true
	end

	if fits(candidate) then return candidate end

	local lo, hi = cfg.HardMinScale, candidate
	for _ = 1, 16 do
		local mid = (lo + hi) * 0.5
		if fits(mid) then lo = mid else hi = mid end
	end
	return clamp(lo, cfg.HardMinScale, cfg.HardMaxScale)
end

--==============================================================================
-- 8) التطبيق
--==============================================================================

function Controller:applyPanel(panel, scale)
	local cfg = self._cfg
	local us  = self:getUIScale(panel)
	local baseScale = (self.orig[us] and self.orig[us].Scale) or 1
	us.Scale = math.max(0.01, baseScale * scale)

	-- المحافظة على تناسب الأبعاد الأصلي (يمنع التشوه على النسب المختلفة)
	if cfg.PreserveAspect and not parentHasLayout(panel) then
		local size = self:origSize(panel)
		if size.X.Scale > 0 and size.Y.Scale > 0 then
			local arc = panel:FindFirstChildWhichIsA("UIAspectRatioConstraint")
			if not arc then
				local dw = size.X.Scale * self.designRes.X + size.X.Offset
				local dh = size.Y.Scale * self.designRes.Y + size.Y.Offset
				if dw > 0 and dh > 0 then
					arc = Instance.new("UIAspectRatioConstraint")
					arc.Name         = ASPECT_TAG
					arc.AspectRatio  = dw / dh
					arc.AspectType   = Enum.AspectType.FitWithinMaxSize
					arc.DominantAxis = Enum.DominantAxis.Width
					arc.Parent       = panel
					table.insert(self.added, arc)
				end
			end
		end
	end
end

-- العناصر الممتدة: نحافظ على امتدادها ونحجّم الـ Offset فقط + المسافات الداخلية
function Controller:applyStretch(entry, scale)
	local inst = entry.inst
	local size = self:origSize(inst)
	local pos  = self:origPosition(inst)

	local newX = entry.stretchX and size.X or scaleUDim(size.X, scale)
	local newY = entry.stretchY and size.Y or scaleUDim(size.Y, scale)
	local target = UDim2.new(newX.Scale, newX.Offset, newY.Scale, newY.Offset)
	if inst.Size ~= target then inst.Size = target end

	local pTarget = UDim2.new(
		pos.X.Scale, math.round(pos.X.Offset * scale),
		pos.Y.Scale, math.round(pos.Y.Offset * scale)
	)
	if inst.Position ~= pTarget then inst.Position = pTarget end

	-- المسافات والتناسق بين العناصر داخل الحاويات الممتدة
	for _, child in ipairs(inst:GetChildren()) do
		if child:IsA("UIPadding") then
			local r = self:record(child)
			child.PaddingTop    = scaleUDim(r.PaddingTop, scale)
			child.PaddingBottom = scaleUDim(r.PaddingBottom, scale)
			child.PaddingLeft   = scaleUDim(r.PaddingLeft, scale)
			child.PaddingRight  = scaleUDim(r.PaddingRight, scale)
		elseif child:IsA("UIListLayout") then
			local r = self:record(child)
			child.Padding = scaleUDim(r.Padding, scale)
		elseif child:IsA("UIGridLayout") then
			local r = self:record(child)
			local cs, cp = r.CellSize, r.CellPadding
			child.CellSize = UDim2.new(
				cs.X.Scale, math.round(cs.X.Offset * scale),
				cs.Y.Scale, math.round(cs.Y.Offset * scale))
			child.CellPadding = UDim2.new(
				cp.X.Scale, math.round(cp.X.Offset * scale),
				cp.Y.Scale, math.round(cp.Y.Offset * scale))
		end
	end
end

-- منع خروج اللوحات عن حدود الشاشة (تعديل الموضع فقط عند الحاجة)
function Controller:clampPanels(panels, scale)
	if not self._cfg.ClampIntoScreen then return end
	local minX, minY, maxX, maxY = self:safeArea()

	for _, panel in ipairs(panels) do
		if parentHasLayout(panel) then continue end   -- الموضع يديره الـ Layout
		local x, y, w, h = self:rectAt(panel, scale)
		local dx, dy = 0, 0

		if w <= (maxX - minX) then
			if x < minX then dx = minX - x
			elseif x + w > maxX then dx = maxX - (x + w) end
		else
			dx = minX + ((maxX - minX) - w) * 0.5 - x
		end

		if h <= (maxY - minY) then
			if y < minY then dy = minY - y
			elseif y + h > maxY then dy = maxY - (y + h) end
		else
			dy = minY + ((maxY - minY) - h) * 0.5 - y
		end

		local pos = self:origPosition(panel)
		local target = UDim2.new(
			pos.X.Scale, math.round(pos.X.Offset + dx),
			pos.Y.Scale, math.round(pos.Y.Offset + dy)
		)
		if panel.Position ~= target then panel.Position = target end
	end
end

-- الأزرار: مناسبة للمس | النصوص: مقروءة دائمًا
function Controller:applyElementRules()
	local cfg  = self._cfg
	local prof = self.device.profile

	for _, inst in ipairs(self.gui:GetDescendants()) do
		if isGui(inst) and not isIgnored(inst, self.gui) then
			local ok = pcall(function()
				local cum = cumulativeScale(inst, self.gui)
				if cum <= 0 then cum = 1 end

				-- (أ) أهداف اللمس
				if cfg.TouchTargets and prof.MinTouch > 0
					and (inst:IsA("TextButton") or inst:IsA("ImageButton")) then
					local abs = inst.AbsoluteSize
					local baseW = (abs.X > 0) and (abs.X / cum) or 0
					local baseH = (abs.Y > 0) and (abs.Y / cum) or 0
					if baseW > 0 and baseH > 0 then
						-- لا نكبّر زرًا زخرفيًا أكثر من 1.6× من تصميمه الأصلي
						local wantW = math.min(prof.MinTouch, baseW * 1.6)
						local wantH = math.min(prof.MinTouch, baseH * 1.6)
						local needW = (baseW * cum) < prof.MinTouch
						local needH = (baseH * cum) < prof.MinTouch
						if needW or needH then
							local c = self:getSizeConstraint(inst)
							c.MinSize = Vector2.new(
								needW and (wantW / cum) or 0,
								needH and (wantH / cum) or 0
							)
						end
					end
				end

				-- (ب) قراءة النصوص (نرفع الحجم فقط إذا أصبح غير مقروء)
				if cfg.ScaleText
					and (inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox"))
					and not inst.TextScaled then
					local rec = self:record(inst)
					local base = rec.TextSize or inst.TextSize
					local onScreen = base * cum
					if onScreen < prof.MinText then
						local want = math.ceil(prof.MinText / cum)
						-- لا نضاعف الخط أكثر من 1.8× حفاظًا على التصميم
						want = math.min(want, math.ceil(base * 1.8))
						if inst.TextSize ~= want then inst.TextSize = want end
					elseif inst.TextSize ~= base then
						inst.TextSize = base
					end
				end

				-- (ج) دعم يد التحكم
				if cfg.GamepadSupport and self.device.isGamepad
					and (inst:IsA("TextButton") or inst:IsA("ImageButton")) then
					self:record(inst)
					if not inst.Selectable then inst.Selectable = true end
				end
			end)
			if not ok then self:log("تم تجاوز عنصر غير مدعوم:", inst:GetFullName()) end
		end
	end
end

function Controller:applySafeInsets()
	if not self._cfg.ApplySafeInsets then return end
	pcall(function()
		if self.device.isTouch and Enum.ScreenInsets then
			if self.gui.ScreenInsets ~= Enum.ScreenInsets.DeviceSafeInsets then
				self.gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
			end
		end
	end)
end

function Controller:applyGamepadFocus()
	if not (self._cfg.GamepadSupport and self.device.isGamepad) then return end
	pcall(function()
		if not self.gui.Enabled then return end
		local sel = GuiService.SelectedObject
		if sel and sel:IsDescendantOf(self.gui) then return end
		for _, inst in ipairs(self.gui:GetDescendants()) do
			if (inst:IsA("TextButton") or inst:IsA("ImageButton"))
				and inst.Visible and inst.Active and inst.Selectable then
				GuiService.SelectedObject = inst
				break
			end
		end
	end)
end

--==============================================================================
-- 9) الدورة الكاملة
--==============================================================================

function Controller:apply()
	if self.destroyed or not self.gui.Parent then return end

	self._cfg  = self:config()
	self._debug = self._cfg.Debug

	local canvas = self.gui.AbsoluteSize
	if canvas.X < 1 or canvas.Y < 1 then
		local cam = Workspace.CurrentCamera
		canvas = cam and cam.ViewportSize or Vector2.new(1280, 720)
	end
	self.canvas = canvas
	self.device = Device.detect(canvas)

	local targets = self:collect()
	self.designRes = self:designResolution(targets.panels)

	local candidate = self:candidateScale(self.designRes)
	local scale     = self:fitScale(targets.panels, candidate)
	scale = clamp(scale, self._cfg.HardMinScale, self._cfg.HardMaxScale)

	-- الحاويات الممتدة أولًا (تحدد مقاسات الآباء) ثم اللوحات
	for _, entry in ipairs(targets.stretch) do
		pcall(function() self:applyStretch(entry, scale) end)
	end
	for _, panel in ipairs(targets.panels) do
		pcall(function() self:applyPanel(panel, scale) end)
	end

	self:applySafeInsets()
	self:clampPanels(targets.panels, scale)
	self:applyElementRules()
	self:applyGamepadFocus()

	self.lastScale = scale
	pcall(function()
		self.gui:SetAttribute("Responsive_AppliedScale", scale)
		self.gui:SetAttribute("Responsive_DeviceClass", self.device.class)
	end)

	-- تمريرة تصحيح واحدة لكل مقاس شاشة جديد (بعد تحديث AbsoluteSize للعناصر)
	local key = ("%d_%d"):format(canvas.X, canvas.Y)
	if self._refineKey ~= key then
		self._refineKey = key
		self:request(0.08)
	end

	self:log(("جهاز=%s  شاشة=%dx%d  تصميم=%dx%d  تحجيم=%.3f  لوحات=%d  ممتد=%d")
		:format(self.device.class, canvas.X, canvas.Y,
			self.designRes.X, self.designRes.Y, scale,
			#targets.panels, #targets.stretch))
end

-- إعادة الحساب بتهدئة (بدون حلقات مستمرة)
function Controller:request(delay)
	if self.destroyed then return end
	self.token += 1
	local token = self.token
	task.delay(delay or 0.05, function()
		if self.destroyed or token ~= self.token then return end
		local ok, err = pcall(function() self:apply() end)
		if not ok then warn("[SmartResponsiveGUI] خطأ أثناء التحجيم: " .. tostring(err)) end
	end)
end

--==============================================================================
-- 10) الأحداث + التنظيف
--==============================================================================

function Controller:bind(signal, fn)
	local ok, conn = pcall(function() return signal:Connect(fn) end)
	if ok and conn then table.insert(self.conns, conn) end
end

function Controller:start()
	local gui = self.gui

	-- أهم حدث: AbsoluteSize يغطي تغيّر الدقة، الاتجاه، حجم النافذة والمساحة المتاحة
	self:bind(gui:GetPropertyChangedSignal("AbsoluteSize"), function()
		self:request(0.03)
	end)
	self:bind(gui:GetPropertyChangedSignal("Enabled"), function()
		if gui.Enabled then self:request(0.03) end
	end)
	self:bind(gui:GetPropertyChangedSignal("IgnoreGuiInset"), function() self:request(0.05) end)
	self:bind(gui.AttributeChanged, function() self:request(0.05) end)

	self:bind(gui.DescendantAdded, function(inst)
		if isGui(inst) then self:request(0.10) end
	end)
	self:bind(gui.DescendantRemoving, function(inst)
		self.orig[inst] = nil
		if isGui(inst) then self:request(0.10) end
	end)

	-- الكاميرا (احتياطي عند تغيّر الدقة قبل تحديث AbsoluteSize)
	local camConn
	local function hookCamera()
		if camConn then camConn:Disconnect() end
		local cam = Workspace.CurrentCamera
		if cam then
			camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				self:request(0.03)
			end)
			table.insert(self.conns, camConn)
		end
	end
	hookCamera()
	self:bind(Workspace:GetPropertyChangedSignal("CurrentCamera"), hookCamera)

	-- تغيّر نوع الإدخال (ماوس / لمس / يد تحكم)
	self:bind(UserInputService.LastInputTypeChanged, function()
		self:request(0.25)
	end)
	pcall(function()
		self:bind(GuiService:GetPropertyChangedSignal("TopbarInset"), function()
			self:request(0.10)
		end)
	end)

	self:bind(gui.Destroying, function() self:destroy() end)

	self:request(0)
end

function Controller:restore()
	for _, inst in ipairs(self.added) do
		pcall(function() if inst.Parent then inst:Destroy() end end)
	end
	table.clear(self.added)
	for inst, rec in pairs(self.orig) do
		pcall(function()
			if not inst.Parent then return end
			for prop, value in pairs(rec) do inst[prop] = value end
		end)
	end
	table.clear(self.orig)
end

function Controller:destroy()
	if self.destroyed then return end
	self.destroyed = true
	for _, c in ipairs(self.conns) do pcall(function() c:Disconnect() end) end
	table.clear(self.conns)
	table.clear(self.orig)
	table.clear(self.added)
end

--==============================================================================
-- 11) التشغيل: داخل ScreenGui مباشرةً، أو لكل الواجهات من StarterPlayerScripts
--==============================================================================

local activeControllers = {}   -- ScreenGui -> Controller

local function attach(gui)
	if not gui or not gui:IsA("ScreenGui") then return end
	if activeControllers[gui] then return end          -- لا تكرار للاتصالات
	if gui:GetAttribute("ResponsiveIgnore") == true then return end

	local controller = Controller.new(gui)
	activeControllers[gui] = controller
	controller:start()

	gui.Destroying:Connect(function()
		activeControllers[gui] = nil
	end)
end

local myGui = script:FindFirstAncestorWhichIsA("ScreenGui")

if myGui then
	-- الحالة الأساسية: السكربت داخل الواجهة المستهدفة
	attach(myGui)
else
	-- حالة إضافية: السكربت في StarterPlayerScripts → يخدم كل واجهات اللاعب
	local playerGui = LOCAL_PLAYER and LOCAL_PLAYER:WaitForChild("PlayerGui", 10)
	if playerGui then
		for _, child in ipairs(playerGui:GetChildren()) do attach(child) end
		playerGui.ChildAdded:Connect(function(child)
			task.defer(attach, child)
		end)
	else
		warn("[SmartResponsiveGUI] لم يتم العثور على ScreenGui ولا PlayerGui — تأكد من مكان السكربت.")
	end
end

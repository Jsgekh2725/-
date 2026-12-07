--[[
	FanNpc  (ModuleScript)  ← معدّل (التحديث الثامن)
	المكان: ServerScriptService > Modules > FanNpc

	الشخصيات الخمس حول MhmtMj8 (السيرفر):
		• R6 فقط: كل قالب يُبنى بـ CreateHumanoidModelFromDescription(..., R6) ويُفحص
		  (الأجزاء الست + HumanoidRootPart + مفاصل Neck/Shoulders/Hips/RootJoint) قبل استخدامه.
		  الإكسسوارات غير المتوافقة مع R6 (Layered Clothing أو بدون نقطة تثبيت) تُزال فقط.
		• تحميل مضمون: لكل شخصية خيط تحميل مستقل يعيد المحاولة حتى ينجح؛ فشل شخصية
		  لا يوقف الباقي، وكل شخصية تظهر لحظة جاهزية قالبها (بدون توقيت ثابت).
		• مكان الظهور: Raycast للأرض (يحترم CanCollide) + فحص فراغ (GetPartBoundsInBox)
		  + مسافة بين الشخصيات، وارتفاع القدمين محسوب من أجزاء R6 (وليس من الإكسسوارات)،
		  و PrimaryPart = HumanoidRootPart حتى يتطابق PivotTo مع الجذر.
		• المشهد الثابت: مثبّت في السيرفر، والحركات والحوارات عند العميل (FanSceneClient)،
		  مع فحص دوري يعيد أي شخصية مفقودة أو تالفة.
		• الملاحقة: Pathfinding فقط عند وجود عائق، وإعادة الحساب فقط عند الحاجة.
		• التنظيف: stripEffects يوقف/يحذف ParticleEmitter و Trail و Beam و Fire و Smoke
		  و Sparkles والأضواء و Highlight والأصوات داخل الشخصية، قبل حذفها.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Util = require(script.Parent.Util)
local FanMissionConfig = require(script.Parent.FanMissionConfig)
local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))
local FanSceneData = require(SharedModules:WaitForChild("FanSceneData"))

local SceneNames = SharedConfig.FanScene
local Tags = FanSceneData.Tags
local R6 = Enum.HumanoidRigType.R6

local FanNpc = {}

local COLLISION_GROUP = "Mj8Fans"
local BACKUP_FOLDER = "Mj8Backup"
local FAN_COUNT = #FanMissionConfig.FanUsernames

local templates = {}      -- [index] = Model (R6 جاهز، خارج اللعبة)
local readyCallbacks = {} -- [index] = { callback ... }
local loading = {}        -- [index] = true
local userIds = {}        -- [index] = UserId (ذاكرة)
local runtimeFolder

local scene = {
	main = nil,       -- موديل MhmtMj8 الحالي
	slots = {},       -- [index] = Model
	spots = {},       -- [index] = CFrame (مكان الوقوف المحسوب)
	started = false,
}

------------------------------------------------------------------
-- مجلدات التشغيل ومجموعة التصادم
------------------------------------------------------------------
function FanNpc.getRuntimeFolder()
	if runtimeFolder and runtimeFolder.Parent then
		return runtimeFolder
	end
	runtimeFolder = Workspace:FindFirstChild(SceneNames.RuntimeFolder)
	if not runtimeFolder then
		runtimeFolder = Instance.new("Folder")
		runtimeFolder.Name = SceneNames.RuntimeFolder
		runtimeFolder.Parent = Workspace
	end
	return runtimeFolder
end

function FanNpc.getSubFolder(name)
	local root = FanNpc.getRuntimeFolder()
	local folder = root:FindFirstChild(name)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = root
	end
	return folder
end

local function setupCollisionGroup()
	pcall(function()
		PhysicsService:RegisterCollisionGroup(COLLISION_GROUP)
	end)
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable(COLLISION_GROUP, COLLISION_GROUP, false)
	end)
end

------------------------------------------------------------------
-- R6: الفحص والتحويل
------------------------------------------------------------------
local R6_PARTS = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "HumanoidRootPart" }
local R6_JOINTS = {
	{ "Torso", "Neck" }, { "Torso", "Left Shoulder" }, { "Torso", "Right Shoulder" },
	{ "Torso", "Left Hip" }, { "Torso", "Right Hip" }, { "HumanoidRootPart", "RootJoint" },
}

function FanNpc.isValidR6(model)
	if not model or not model:IsA("Model") then
		return false, "ليس موديلاً"
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return false, "لا يوجد Humanoid"
	end
	if humanoid.RigType ~= R6 then
		return false, "الـ Rig ليس R6"
	end
	for _, name in ipairs(R6_PARTS) do
		local part = model:FindFirstChild(name)
		if not part or not part:IsA("BasePart") then
			return false, "الجزء مفقود: " .. name
		end
	end
	for _, joint in ipairs(R6_JOINTS) do
		local motor = model[joint[1]]:FindFirstChild(joint[2])
		if not motor or not motor:IsA("Motor6D") or not motor.Part0 or not motor.Part1 then
			return false, "المفصل مفقود: " .. joint[2]
		end
	end
	return true
end

local function isRig(model)
	return model and model:IsA("Model")
		and model:FindFirstChildOfClass("Humanoid") ~= nil
		and model:FindFirstChild("HumanoidRootPart") ~= nil
end

local function buildFromDescription(description)
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(description, R6)
	end)
	if ok and model then
		return model
	end
	return nil, tostring(model)
end

-- البحث عن نقطة تثبيت داخل جسم الشخصية (وليس داخل الإكسسوارات)
local function findBodyAttachment(model, name)
	for _, partName in ipairs(R6_PARTS) do
		local part = model:FindFirstChild(partName)
		local attachment = part and part:FindFirstChild(name)
		if attachment and attachment:IsA("Attachment") then
			return attachment
		end
	end
	return nil
end

-- تثبيت إكسسوار بنقاط التثبيت (يعمل والموديل خارج اللعبة). يعيد false إذا لم يكن متوافقاً.
local function attachAccessory(model, accessory)
	local handle = accessory:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") or handle:FindFirstChildOfClass("WrapLayer") then
		return false
	end
	local accessoryAttachment = handle:FindFirstChildOfClass("Attachment")
	local bodyAttachment = accessoryAttachment and findBodyAttachment(model, accessoryAttachment.Name)
	if not bodyAttachment then
		return false
	end
	for _, child in ipairs(handle:GetChildren()) do
		if child:IsA("JointInstance") or child:IsA("WeldConstraint") then
			child:Destroy()
		end
	end
	handle.Anchored = false
	handle.CanCollide = false
	handle.Massless = true
	handle.CFrame = bodyAttachment.WorldCFrame * accessoryAttachment.CFrame:Inverse()
	local weld = Instance.new("Weld")
	weld.Name = "AccessoryWeld"
	weld.Part0 = handle
	weld.Part1 = bodyAttachment.Parent
	weld.C0 = accessoryAttachment.CFrame
	weld.C1 = bodyAttachment.CFrame
	weld.Parent = handle
	accessory.Parent = model
	return true
end

local function partColor(source, names)
	for _, name in ipairs(names) do
		local part = source:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			return part.Color
		end
	end
	return nil
end

-- نقل المظهر الكلاسيكي من أي Rig (R15 مثلاً) إلى R6 جديد
local function copyLook(source, target)
	for _, child in ipairs(target:GetChildren()) do
		if child:IsA("Shirt") or child:IsA("Pants") or child:IsA("ShirtGraphic") or child:IsA("BodyColors") then
			child:Destroy()
		end
	end
	for _, child in ipairs(source:GetChildren()) do
		if child:IsA("Shirt") or child:IsA("Pants") or child:IsA("ShirtGraphic") or child:IsA("BodyColors") then
			child:Clone().Parent = target
		end
	end
	if not target:FindFirstChildOfClass("BodyColors") then
		local colors = Instance.new("BodyColors")
		colors.HeadColor3     = partColor(source, { "Head" }) or colors.HeadColor3
		colors.TorsoColor3    = partColor(source, { "UpperTorso", "Torso" }) or colors.TorsoColor3
		colors.LeftArmColor3  = partColor(source, { "LeftUpperArm", "Left Arm" }) or colors.LeftArmColor3
		colors.RightArmColor3 = partColor(source, { "RightUpperArm", "Right Arm" }) or colors.RightArmColor3
		colors.LeftLegColor3  = partColor(source, { "LeftUpperLeg", "Left Leg" }) or colors.LeftLegColor3
		colors.RightLegColor3 = partColor(source, { "RightUpperLeg", "Right Leg" }) or colors.RightLegColor3
		colors.Parent = target
	end
	local sourceHead = source:FindFirstChild("Head")
	local sourceFace = sourceHead and sourceHead:FindFirstChildOfClass("Decal")
	local targetHead = target:FindFirstChild("Head")
	if sourceFace and targetHead then
		local face = targetHead:FindFirstChild("face") or targetHead:FindFirstChildOfClass("Decal")
		if face then
			face.Texture = sourceFace.Texture
		else
			sourceFace:Clone().Parent = targetHead
		end
	end
	for _, child in ipairs(source:GetChildren()) do
		if child:IsA("Accessory") then
			local copy = child:Clone()
			if not attachAccessory(target, copy) then
				copy:Destroy() -- غير متوافق مع R6: يُتجاهل فقط
			end
		end
	end
end

-- أي Rig → R6 حقيقي بنفس المظهر قدر الإمكان
local function convertToR6(source)
	local humanoid = source:FindFirstChildOfClass("Humanoid")
	local description = humanoid and humanoid:FindFirstChildOfClass("HumanoidDescription")
	if description then
		local model = buildFromDescription(description:Clone())
		if model then
			return model
		end
	end
	local model, err = buildFromDescription(Instance.new("HumanoidDescription"))
	if not model then
		return nil, err
	end
	copyLook(source, model)
	return model
end

-- تجهيز القالب مرة واحدة: إزالة السكربتات والإكسسوارات غير المتوافقة وضبط الجذر
local function sanitizeRig(model)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BaseScript") or descendant:IsA("ModuleScript") then
			descendant:Destroy()
		end
	end
	for _, child in ipairs(model:GetChildren()) do
		if child:IsA("Accessory") then
			local handle = child:FindFirstChild("Handle")
			local attachment = handle and handle:FindFirstChildOfClass("Attachment")
			if not handle or handle:FindFirstChildOfClass("WrapLayer")
				or not attachment or not findBodyAttachment(model, attachment.Name) then
				child:Destroy()
			elseif handle:IsA("BasePart") then
				handle.CanCollide = false
				handle.Massless = true
			end
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	root.Anchored = false
	root.Transparency = 1
	root.PivotOffset = CFrame.identity
	model.PrimaryPart = root
	if not humanoid:FindFirstChildOfClass("Animator") then
		Instance.new("Animator").Parent = humanoid
	end
	return model
end

------------------------------------------------------------------
-- تحميل القوالب (مضمون: إعادة المحاولة حتى النجاح، كل شخصية مستقلة)
------------------------------------------------------------------
local function tryLoadTemplate(index)
	local username = FanMissionConfig.FanUsernames[index]

	-- 1) موديل جاهز في ServerStorage > Mj8Fans
	local folder = ServerStorage:FindFirstChild(FanMissionConfig.FanTemplatesFolder)
	local provided = folder and folder:FindFirstChild(username)
	if isRig(provided) then
		local model
		if FanNpc.isValidR6(provided) then
			model = provided:Clone()
		else
			model = convertToR6(provided)
		end
		if model and FanNpc.isValidR6(model) then
			return model
		end
		warn(("[FanNpc] موديل %s في %s غير صالح، سيتم استخدام مظهر اللاعب من Roblox"):format(
			username, FanMissionConfig.FanTemplatesFolder))
	end

	-- 2) مظهر اللاعب الحقيقي من Roblox بنظام R6
	if not userIds[index] then
		local ok, userId = pcall(function()
			return Players:GetUserIdFromNameAsync(username)
		end)
		if not ok or type(userId) ~= "number" then
			return nil, "تعذّر معرفة UserId: " .. tostring(userId)
		end
		userIds[index] = userId
	end
	local ok, description = pcall(function()
		return Players:GetHumanoidDescriptionFromUserId(userIds[index])
	end)
	if not ok or not description then
		return nil, "تعذّر تحميل المظهر: " .. tostring(description)
	end
	local model, err = buildFromDescription(description)
	if not model then
		return nil, "تعذّر إنشاء R6: " .. tostring(err)
	end
	local valid, reason = FanNpc.isValidR6(model)
	if not valid then
		model:Destroy()
		return nil, reason
	end
	return model
end

local function startLoading(index)
	if loading[index] or templates[index] then return end
	loading[index] = true
	task.spawn(function()
		local delays = FanMissionConfig.TemplateRetryDelays
		local attempt = 0
		while not templates[index] do
			attempt += 1
			local ok, model, reason = pcall(tryLoadTemplate, index)
			if ok and model then
				local username = FanMissionConfig.FanUsernames[index]
				model.Name = username
				sanitizeRig(model)
				local humanoid = model:FindFirstChildOfClass("Humanoid")
				humanoid.DisplayName = username
				templates[index] = model
				local callbacks = readyCallbacks[index] or {}
				readyCallbacks[index] = nil
				for _, callback in ipairs(callbacks) do
					task.spawn(callback, model)
				end
				break
			end
			if attempt == 1 or attempt % 5 == 0 then
				warn(("[FanNpc] الشخصية %s غير جاهزة (محاولة %d): %s. ستتم إعادة المحاولة تلقائياً؛ يمكنك أيضاً وضع موديلها في ServerStorage > %s"):format(
					FanMissionConfig.FanUsernames[index], attempt, tostring(ok and reason or model),
					FanMissionConfig.FanTemplatesFolder))
			end
			task.wait(delays[math.min(attempt, #delays)])
		end
		loading[index] = nil
	end)
end

function FanNpc.getTemplate(index)
	return templates[index]
end

-- تُنفَّذ فوراً إذا كان القالب جاهزاً، وإلا لحظة جاهزيته
function FanNpc.whenTemplateReady(index, callback)
	if templates[index] then
		task.spawn(callback, templates[index])
		return
	end
	readyCallbacks[index] = readyCallbacks[index] or {}
	table.insert(readyCallbacks[index], callback)
	startLoading(index)
end

------------------------------------------------------------------
-- نسخة من القالب
------------------------------------------------------------------
local function prepareClone(index)
	local template = templates[index]
	if not template then return nil end
	local model = template:Clone()
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.CollisionGroup = COLLISION_GROUP
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	model.PrimaryPart = root
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
	model:SetAttribute("FanIndex", index)
	return model, humanoid, root
end

------------------------------------------------------------------
-- مكان الوقوف (أرض حقيقية + فراغ + بدون تداخل)
------------------------------------------------------------------
-- ارتفاع HumanoidRootPart فوق القدمين (من أجزاء الجسم فقط)
function FanNpc.getRootHeight(model, humanoid, root)
	if humanoid.RigType == R6 then
		local leg = model:FindFirstChild("Left Leg") or model:FindFirstChild("Right Leg")
		return root.Size.Y * 0.5 + (leg and leg.Size.Y or 2) + humanoid.HipHeight
	end
	return root.Size.Y * 0.5 + humanoid.HipHeight
end

local function buildIgnoreList(extra)
	local list = { FanNpc.getRuntimeFolder() }
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	if scene.main then
		table.insert(list, scene.main)
	end
	for _, instance in ipairs(extra or {}) do
		table.insert(list, instance)
	end
	return list
end

local function findGround(position, topY, depth, ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local origin = Vector3.new(position.X, topY, position.Z)
	local result = Workspace:Raycast(origin, Vector3.new(0, -depth, 0), params)
	return result and result.Position or nil
end

local function isSpaceClear(feet, ignore)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local box = CFrame.new(feet + Vector3.new(0, 2.65, 0))
	return #Workspace:GetPartBoundsInBox(box, Vector3.new(2.2, 4.7, 1.4), params) == 0
end

local function farFromOthers(position, avoid)
	for _, other in ipairs(avoid or {}) do
		local flat = Vector3.new(other.X - position.X, 0, other.Z - position.Z)
		if flat.Magnitude < FanMissionConfig.MinFanSpacing then
			return false
		end
	end
	return true
end

--[[
	يبحث عن مكان وقوف آمن حول center على زاوية angle (راديان، حسب baseCFrame) ونصف قطر radius.
	opts: { baseCFrame, refFeetY, lookAt, avoid = {Vector3}, rootHeight }
	يعيد CFrame للـ HumanoidRootPart
]]
function FanNpc.findStandCFrame(center, angle, radius, opts)
	local base = opts.baseCFrame or CFrame.new(center)
	local refFeetY = opts.refFeetY or (center.Y - 3)
	local rootHeight = opts.rootHeight or 3
	local ignore = buildIgnoreList()
	local radii = { radius, radius + 1, radius + 2 }
	if radius > 4 then
		table.insert(radii, radius - 1)
	end
	local angleOffsets = { 0, 8, -8, 16, -16, 24, -24 }
	local firstGround

	for _, r in ipairs(radii) do
		for _, offset in ipairs(angleOffsets) do
			local direction = (base * CFrame.Angles(0, angle + math.rad(offset), 0)).LookVector
			local flatDirection = Vector3.new(direction.X, 0, direction.Z)
			if flatDirection.Magnitude > 0 then
				flatDirection = flatDirection.Unit
				local position = Vector3.new(center.X, refFeetY, center.Z) + flatDirection * r
				local ground = findGround(position, refFeetY + 7, 30, ignore)
				if ground and math.abs(ground.Y - refFeetY) <= 8 then
					firstGround = firstGround or ground
					if farFromOthers(ground, opts.avoid) and isSpaceClear(ground, ignore) then
						local standPosition = ground + Vector3.new(0, rootHeight, 0)
						local look = opts.lookAt and Vector3.new(opts.lookAt.X, standPosition.Y, opts.lookAt.Z)
						if not look or (look - standPosition).Magnitude < 0.1 then
							look = standPosition - flatDirection
						end
						return CFrame.lookAt(standPosition, look)
					end
				end
			end
		end
	end

	-- لا يوجد مكان مثالي: أول أرض حقيقية، وإلا ارتفاع المرجع
	local feet = firstGround
		or (Vector3.new(center.X, refFeetY, center.Z) + (base * CFrame.Angles(0, angle, 0)).LookVector * Vector3.new(radius, 0, radius))
	local standPosition = Vector3.new(feet.X, (firstGround and firstGround.Y or refFeetY) + rootHeight, feet.Z)
	local look = opts.lookAt and Vector3.new(opts.lookAt.X, standPosition.Y, opts.lookAt.Z) or (standPosition + Vector3.new(0, 0, -1))
	if (look - standPosition).Magnitude < 0.1 then
		look = standPosition + Vector3.new(0, 0, -1)
	end
	return CFrame.lookAt(standPosition, look)
end

------------------------------------------------------------------
-- التأثيرات (تنظيف شامل)
------------------------------------------------------------------
-- destroy = false: إيقاف فوري (يظهر لكل اللاعبين) | true: حذف نهائي
function FanNpc.stripEffects(model, destroy)
	if not model then return end
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("ParticleEmitter") then
			descendant.Enabled = false
			descendant:Clear()
			if destroy then descendant:Destroy() end
		elseif descendant:IsA("Trail") or descendant:IsA("Beam") then
			descendant.Enabled = false
			if destroy then descendant:Destroy() end
		elseif descendant:IsA("Fire") or descendant:IsA("Smoke") or descendant:IsA("Sparkles") then
			descendant.Enabled = false
			if destroy then descendant:Destroy() end
		elseif descendant:IsA("Light") then
			descendant.Enabled = false
			if destroy then descendant:Destroy() end
		elseif descendant:IsA("Highlight") or descendant:IsA("ForceField") or descendant:IsA("Explosion") then
			descendant:Destroy()
		elseif descendant:IsA("Sound") then
			descendant:Stop()
			descendant:Destroy()
		elseif descendant:IsA("LayerCollector") then
			descendant.Enabled = false
			if destroy then descendant:Destroy() end
		end
	end
	-- Highlight موضوع خارج الموديل ويستهدفه (داخل مجلد المهمة أو بعلامة المهمة)
	local function clearAdorning(instance)
		if instance:IsA("Highlight") and instance.Adornee
			and (instance.Adornee == model or instance.Adornee:IsDescendantOf(model)) then
			instance:Destroy()
		end
	end
	for _, descendant in ipairs(FanNpc.getRuntimeFolder():GetDescendants()) do
		clearAdorning(descendant)
	end
	for _, tagged in ipairs(CollectionService:GetTagged(Tags.Effect)) do
		clearAdorning(tagged)
	end
end

-- حذف أي مؤثر أنشأته المهمة لهذا المالك (بعلامة PF_FanFx + خاصية FxOwner)
function FanNpc.purgeOwnedEffects(ownerKey)
	for _, tagged in ipairs(CollectionService:GetTagged(Tags.Effect)) do
		if tagged:GetAttribute("FxOwner") == ownerKey then
			tagged:Destroy()
		end
	end
end

local function stopTracks(humanoid)
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then return end
	for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
		track:Stop(0.2)
	end
end

function FanNpc.destroyModel(model)
	if not model then return end
	FanNpc.stripEffects(model, true)
	stopTracks(model:FindFirstChildOfClass("Humanoid"))
	if model.Parent then
		model:Destroy()
	end
end

------------------------------------------------------------------
-- الأنميشن (R6 فقط، تُحمَّل مرة واحدة لكل شخصية)
------------------------------------------------------------------
local function loadTracks(humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	local tracks = {}
	if not animator or humanoid.RigType ~= R6 then
		return tracks
	end
	for name, id in pairs(FanMissionConfig.Animations) do
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if ok and track then
			tracks[name] = track
		end
	end
	for name, track in pairs(tracks) do
		if name == "idle" or name == "idleLook" or name == "walk" then
			track.Looped = true
			track.Priority = name == "walk" and Enum.AnimationPriority.Movement or Enum.AnimationPriority.Idle
		else
			track.Looped = false
			track.Priority = Enum.AnimationPriority.Action
		end
	end
	return tracks
end

local function bindMovementAnimations(humanoid, tracks)
	if tracks.idle then tracks.idle:Play(0.2) end
	local walking = false
	return humanoid.Running:Connect(function(speed)
		local moving = speed > 0.5
		if moving == walking then return end
		walking = moving
		if moving then
			if tracks.idle then tracks.idle:Stop(0.25) end
			if tracks.walk then tracks.walk:Play(0.25) end
		else
			if tracks.walk then tracks.walk:Stop(0.25) end
			if tracks.idle then tracks.idle:Play(0.25) end
		end
	end)
end

------------------------------------------------------------------
-- MhmtMj8 (R6)
------------------------------------------------------------------
local function findMainModel()
	local model = Util.findWorkspaceDescendant(FanMissionConfig.MainModelName, "Model")
	if model and model:FindFirstChildOfClass("Humanoid") then
		return model
	end
	return nil
end

local function getMainFeetY(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	if not root then return nil end
	if humanoid and root.Name == "HumanoidRootPart" then
		return root.Position.Y - FanNpc.getRootHeight(model, humanoid, root)
	end
	local cf, size = model:GetBoundingBox()
	return cf.Position.Y - size.Y * 0.5
end

-- إذا كانت MhmtMj8 بنظام R15: تُبنى نسخة R6 بنفس المظهر في نفس المكان،
-- والأصلية تُنقل إلى ServerStorage > Mj8Backup (لا تُحذف).
local function ensureMainR6(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.RigType == R6 or not FanMissionConfig.ConvertMainToR6 then
		return model
	end
	if model:FindFirstChild(FanMissionConfig.PromptPartName, true) or model:FindFirstChild(FanMissionConfig.PromptName, true) then
		warn("[FanNpc] لم يتم تحويل MhmtMj8 إلى R6 لأن Mj8Part / Mj8Pro داخل الموديل نفسه. انقلهما خارجه.")
		return model
	end
	local r6, err = convertToR6(model)
	if not r6 or not FanNpc.isValidR6(r6) then
		warn("[FanNpc] تعذّر تحويل MhmtMj8 إلى R6: " .. tostring(err))
		if r6 then r6:Destroy() end
		return model
	end
	sanitizeRig(r6)
	local feetY = getMainFeetY(model)
	local newHumanoid = r6:FindFirstChildOfClass("Humanoid")
	local newRoot = r6:FindFirstChild("HumanoidRootPart")
	r6.Name = model.Name
	for key, value in pairs(model:GetAttributes()) do
		r6:SetAttribute(key, value)
	end
	newHumanoid.DisplayName = humanoid.DisplayName
	newHumanoid.DisplayDistanceType = humanoid.DisplayDistanceType
	newHumanoid.NameDisplayDistance = humanoid.NameDisplayDistance
	newHumanoid.HealthDisplayType = humanoid.HealthDisplayType
	newHumanoid.MaxHealth = humanoid.MaxHealth
	newHumanoid.Health = humanoid.Health
	newRoot.Anchored = true
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude < 0.01 then look = Vector3.new(0, 0, -1) end
	local position = Vector3.new(root.Position.X, feetY + FanNpc.getRootHeight(r6, newHumanoid, newRoot), root.Position.Z)
	r6:PivotTo(CFrame.lookAt(position, position + look.Unit))
	r6.Parent = model.Parent

	local backup = ServerStorage:FindFirstChild(BACKUP_FOLDER)
	if not backup then
		backup = Instance.new("Folder")
		backup.Name = BACKUP_FOLDER
		backup.Parent = ServerStorage
	end
	model.Parent = backup
	print("[FanNpc] تم تحويل MhmtMj8 إلى R6 (الأصلية محفوظة في ServerStorage > Mj8Backup)")
	return r6
end

function FanNpc.getMainModel()
	if scene.main and scene.main.Parent and scene.main:IsDescendantOf(Workspace) then
		return scene.main
	end
	return nil
end

------------------------------------------------------------------
-- المشهد الثابت حول MhmtMj8
------------------------------------------------------------------
local function getMainFrame()
	local main = FanNpc.getMainModel()
	local root = main and (main:FindFirstChild("HumanoidRootPart") or main.PrimaryPart)
	if not root then return nil end
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude < 0.01 then look = Vector3.new(0, 0, -1) end
	return CFrame.lookAt(root.Position, root.Position + look.Unit), root, getMainFeetY(main)
end

local function ringAngle(index)
	local alpha = FAN_COUNT > 1 and (index - 1) / (FAN_COUNT - 1) or 0.5
	return math.rad(FanMissionConfig.RingStartAngle + (FanMissionConfig.RingEndAngle - FanMissionConfig.RingStartAngle) * alpha)
end

-- مكان وقوف شخصية المشهد (يُستخدم أيضاً لظهور شخصيات الملاحقة من نفس المكان)
function FanNpc.getSceneSpot(index)
	if scene.spots[index] then
		return scene.spots[index]
	end
	local frame, mainRoot, feetY = getMainFrame()
	local template = templates[index]
	if not frame or not template then return nil end
	local humanoid = template:FindFirstChildOfClass("Humanoid")
	local root = template:FindFirstChild("HumanoidRootPart")
	local avoid = {}
	for otherIndex, spot in pairs(scene.spots) do
		if otherIndex ~= index then
			table.insert(avoid, spot.Position)
		end
	end
	local spot = FanNpc.findStandCFrame(mainRoot.Position, ringAngle(index), FanMissionConfig.RingRadius, {
		baseCFrame = frame,
		refFeetY = feetY,
		lookAt = mainRoot.Position,
		avoid = avoid,
		rootHeight = FanNpc.getRootHeight(template, humanoid, root),
	})
	scene.spots[index] = spot
	return spot
end

local function sceneSlotHealthy(index)
	local model = scene.slots[index]
	if not model or not model.Parent then return false end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root.Anchored or not model:FindFirstChild("Head") or not model:FindFirstChild("Torso")
		or not model:FindFirstChildOfClass("Humanoid") then
		return false
	end
	local spot = scene.spots[index]
	return spot == nil or (root.Position - spot.Position).Magnitude < 3
end

local function buildSceneSlot(index)
	if not FanNpc.getMainModel() or not templates[index] then return end
	local old = scene.slots[index]
	scene.slots[index] = nil
	if old then
		FanNpc.destroyModel(old)
	end
	local spot = FanNpc.getSceneSpot(index)
	if not spot then return end

	local ok, err = pcall(function()
		local model, humanoid, root = prepareClone(index)
		root.Anchored = true
		humanoid.MaxHealth = math.huge
		humanoid.Health = math.huge
		humanoid.BreakJointsOnDeath = false
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		humanoid.EvaluateStateMachine = false -- ثابت: لا يحاول السقوط أو القفز (الحركات عند العميل)
		local shield = Instance.new("ForceField")
		shield.Visible = false
		shield.Parent = model
		model:PivotTo(spot)
		CollectionService:AddTag(model, Tags.Scene)
		model.Parent = FanNpc.getSubFolder(SceneNames.SceneFolder)
		scene.slots[index] = model
	end)
	if not ok then
		warn(("[FanNpc] تعذّر إظهار %s في المشهد: %s"):format(FanMissionConfig.FanUsernames[index], tostring(err)))
	end
end

local function rebuildScene()
	scene.spots = {}
	for index = 1, FAN_COUNT do
		if templates[index] then
			buildSceneSlot(index)
		end
	end
end

-- يبدأ المشهد: يجد MhmtMj8 (ويحوّلها R6 عند الحاجة)، كل شخصية تظهر عند جاهزيتها،
-- وفحص دوري يعيد أي شخصية مفقودة أو تالفة. لا يتوقف إذا فشلت شخصية.
function FanNpc.startScene()
	if scene.started then return end
	scene.started = true
	for index = 1, FAN_COUNT do
		FanNpc.whenTemplateReady(index, function()
			if FanNpc.getMainModel() and not sceneSlotHealthy(index) then
				buildSceneSlot(index)
			end
		end)
	end
	task.spawn(function()
		local warned = false
		while true do
			local ok, err = pcall(function()
				if not FanNpc.getMainModel() then
					local found = findMainModel()
					if found then
						found = ensureMainR6(found)
						CollectionService:AddTag(found, Tags.Main)
						scene.main = found
						rebuildScene()
					elseif not warned then
						warned = true
						warn(("[FanNpc] الموديل %s غير موجود في Workspace (المشهد ينتظر إضافته)"):format(FanMissionConfig.MainModelName))
					end
				else
					for index = 1, FAN_COUNT do
						if templates[index] and not sceneSlotHealthy(index) then
							buildSceneSlot(index)
						end
					end
				end
			end)
			if not ok then
				warn("[FanNpc] خطأ في فحص المشهد: " .. tostring(err))
			end
			task.wait(scene.main and FanMissionConfig.SceneCheckInterval or 2)
		end
	end)
end

------------------------------------------------------------------
-- شخصيات الملاحقة (خاصة بلاعب واحد)
-- spot: CFrame للـ HumanoidRootPart (من getSceneSpot أو findStandCFrame)
-- يعيد model, humanoid, tracks أو nil إذا لم يكن القالب جاهزاً
------------------------------------------------------------------
function FanNpc.spawnChaser(index, spot, ownerUserId, parent)
	if not templates[index] or not spot then
		return nil
	end
	local model, humanoid, root = prepareClone(index)
	model:SetAttribute(SceneNames.OwnerAttribute, ownerUserId)
	humanoid.MaxHealth = FanMissionConfig.FanHealth
	humanoid.Health = FanMissionConfig.FanHealth
	humanoid.WalkSpeed = FanMissionConfig.FanWalkSpeed
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	root.Anchored = false
	model:PivotTo(spot)
	CollectionService:AddTag(model, Tags.Chaser)
	model.Parent = parent
	pcall(function()
		root:SetNetworkOwner(nil) -- حركة السيرفر (لا يتحكم بها أي لاعب)
	end)
	local tracks = loadTracks(humanoid)
	local connection = bindMovementAnimations(humanoid, tracks)
	model.Destroying:Connect(function()
		connection:Disconnect()
	end)
	return model, humanoid, tracks
end

-- مكان آمن حول اللاعب لشخصية ملاحقة
function FanNpc.getSpotAroundPlayer(index, playerRoot, radius, avoid)
	local template = templates[index]
	if not template or not playerRoot then return nil end
	local humanoid = template:FindFirstChildOfClass("Humanoid")
	local root = template:FindFirstChild("HumanoidRootPart")
	local character = playerRoot.Parent
	local playerHumanoid = character and character:FindFirstChildOfClass("Humanoid")
	local feetY = playerRoot.Position.Y - (playerHumanoid and FanNpc.getRootHeight(character, playerHumanoid, playerRoot) or 3)
	return FanNpc.findStandCFrame(playerRoot.Position, math.rad((index - 1) * (360 / FAN_COUNT)), radius, {
		refFeetY = feetY,
		lookAt = playerRoot.Position,
		avoid = avoid,
		rootHeight = FanNpc.getRootHeight(template, humanoid, root),
	})
end

------------------------------------------------------------------
-- الملاحقة. getTarget() يعيد HumanoidRootPart للاعب أو nil. يعيد دالة إيقاف.
------------------------------------------------------------------
function FanNpc.startChase(model, slot, getTarget, tracks)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	local running = true
	local path = PathfindingService:CreatePath({
		AgentRadius = 2,
		AgentHeight = 5,
		AgentCanJump = true,
		WaypointSpacing = 4,
	})
	local waypoints, waypointIndex, lastPathAt, lastGoal = nil, 0, -math.huge, nil
	local blockedConnection = path.Blocked:Connect(function(blockedIndex)
		if waypoints and blockedIndex >= waypointIndex then
			waypoints = nil -- يُعاد الحساب في الدورة القادمة
		end
	end)
	local losParams = RaycastParams.new()
	losParams.FilterType = Enum.RaycastFilterType.Exclude
	losParams.RespectCanCollide = true

	local slotAngle = math.rad((slot - 1) * (360 / FAN_COUNT))
	local offset = Vector3.new(math.sin(slotAngle), 0, math.cos(slotAngle)) * FanMissionConfig.SurroundRadius
	local nextGestureAt = os.clock() + math.random(20, 50) / 10

	local function stand()
		humanoid:MoveTo(root.Position)
	end

	task.spawn(function()
		while running and model.Parent and humanoid.Health > 0 and root.Parent do
			local targetRoot = getTarget()
			if not targetRoot then
				stand()
				waypoints = nil
			else
				local targetPosition = targetRoot.Position
				local goal = targetPosition + offset
				local flatDistance = Vector3.new(targetPosition.X - root.Position.X, 0, targetPosition.Z - root.Position.Z).Magnitude

				if flatDistance <= FanMissionConfig.KeepDistance then
					-- قريب بما يكفي: يقف وينظر للاعب، ويلوّح/يشير أحياناً (يريد صورة)
					stand()
					waypoints = nil
					local look = Vector3.new(targetPosition.X, root.Position.Y, targetPosition.Z)
					if (look - root.Position).Magnitude > 0.1 then
						root.CFrame = CFrame.lookAt(root.Position, look)
					end
					if tracks and os.clock() >= nextGestureAt then
						local interval = FanMissionConfig.GestureInterval
						nextGestureAt = os.clock() + interval[1] + math.random() * (interval[2] - interval[1])
						local options = { tracks.wave, tracks.point, tracks.cheer }
						local gesture = options[math.random(1, #options)]
						if gesture and not gesture.IsPlaying then
							gesture:Play(0.25)
						end
					end
				else
					losParams.FilterDescendantsInstances = { FanNpc.getRuntimeFolder(), targetRoot.Parent }
					local clear = flatDistance <= FanMissionConfig.DirectChaseDistance
						and Workspace:Raycast(root.Position, targetPosition - root.Position, losParams) == nil
					if clear then
						waypoints = nil
						humanoid:MoveTo(goal)
					else
						local now = os.clock()
						local goalMoved = not lastGoal or (goal - lastGoal).Magnitude > FanMissionConfig.PathGoalTolerance
						local needPath = not waypoints or not waypoints[waypointIndex] or goalMoved
						if needPath and now - lastPathAt >= FanMissionConfig.PathRecompute then
							lastPathAt = now
							lastGoal = goal
							local ok = pcall(function()
								path:ComputeAsync(root.Position, goal)
							end)
							if not running then break end
							if ok and path.Status == Enum.PathStatus.Success then
								waypoints = path:GetWaypoints()
								waypointIndex = math.min(2, #waypoints)
							else
								waypoints = nil
								humanoid:MoveTo(goal)
							end
						end
						if waypoints and waypoints[waypointIndex] then
							local waypoint = waypoints[waypointIndex]
							if waypoint.Action == Enum.PathWaypointAction.Jump then
								humanoid.Jump = true
							end
							humanoid:MoveTo(waypoint.Position)
							local flat = Vector3.new(waypoint.Position.X - root.Position.X, 0, waypoint.Position.Z - root.Position.Z)
							if flat.Magnitude < 3 then
								waypointIndex += 1
							end
						end
					end
				end
			end
			task.wait(FanMissionConfig.ChaseTick)
		end
		blockedConnection:Disconnect()
	end)

	return function()
		running = false
		if blockedConnection.Connected then
			blockedConnection:Disconnect()
		end
		if model.Parent and humanoid.Health > 0 and root.Parent then
			stand()
		end
	end
end

------------------------------------------------------------------
-- الاختفاء التدريجي: إيقاف الحركة والأنميشن والمؤثرات فوراً،
-- العميل يتولى التلاشي، ثم حذف نهائي مع كل ما بداخل الشخصية.
------------------------------------------------------------------
function FanNpc.vanish(model, duration)
	if not model or not model.Parent or model:GetAttribute("Vanishing") then return end
	model:SetAttribute("VanishTime", duration)
	model:SetAttribute("Vanishing", true)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		stopTracks(humanoid)
		if humanoid.Health > 0 then
			humanoid.WalkSpeed = 0
			humanoid:Move(Vector3.zero)
		end
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root.Parent then
		root.Anchored = true
	end
	FanNpc.stripEffects(model, false)
	task.delay(duration, function()
		FanNpc.destroyModel(model)
	end)
end

function FanNpc.init()
	setupCollisionGroup()
	FanNpc.getRuntimeFolder()
	for index = 1, FAN_COUNT do
		startLoading(index)
	end
end

return FanNpc

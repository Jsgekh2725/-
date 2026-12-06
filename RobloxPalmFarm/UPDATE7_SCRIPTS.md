# التحديث السابع – كل السكربتات الجديدة والمعدّلة (كود كامل)

انسخ كل سكربت كاملاً واستبدل القديم بنفس الاسم والمكان. السكربتات غير المذكورة هنا لم تتغير.

⚠️ `FanMissionClient` هو **LocalScript داخل ScreenGui `MhmtMj8`** في StarterGui (بجانب `MhmtMjFrame` و `MhmtMjNs2`).

---

## 1. FanMissionConfig (جديد)
📍 `ServerScriptService > Modules > FanMissionConfig` **(ModuleScript)**

```lua
--[[
	FanMissionConfig  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > FanMissionConfig

	إعدادات مهمة MhmtMj8 (التصوير والملاحقة) - السيرفر فقط.

	الشخصيات الخمس:
		• إذا وُجد موديل بنفس اسم اللاعب داخل ServerStorage > Mj8Fans يُستخدم كما هو.
		• وإلا يُنشأ بمظهر اللاعب الحقيقي من Roblox
		  (Players:GetUserIdFromNameAsync ثم Players:CreateHumanoidModelFromUserId)،
		  فيحتفظ بشكله الأصلي ونوع الجسم R6 / R15 الخاص به.
]]

local FanMissionConfig = {}

-- مكان بدء المهمة واستلام المكافأة
FanMissionConfig.PromptPartName = "Mj8Part"
FanMissionConfig.PromptName     = "Mj8Pro"
FanMissionConfig.MaxDistance    = 25     -- أقصى مسافة من Mj8Part لقبول الطلبات
FanMissionConfig.Cooldown       = 1      -- تهدئة طلبات المهمة

-- الشخصية الخائفة
FanMissionConfig.MainModelName = "MhmtMj8"

-- الشخصيات الخمس (بالترتيب حول MhmtMj8)
FanMissionConfig.FanUsernames = { "4sweet74", "Marina52007", "mohmmedda", "noop17482", "BaffyMilana" }
FanMissionConfig.FanTemplatesFolder = "Mj8Fans" -- ServerStorage > Mj8Fans > <اسم اللاعب> (اختياري)

-- الحلقة غير المكتملة خلف MhmtMj8 وحولها (0° = أمامها مباشرة، الأمام يبقى مفتوحاً)
FanMissionConfig.RingRadius     = 6.5
FanMissionConfig.RingStartAngle = 65   -- درجة
FanMissionConfig.RingEndAngle   = 295  -- درجة

-- شرط الإكمال
FanMissionConfig.RequiredWalkSeconds = 7
FanMissionConfig.WalkMinSpeed  = 3     -- أقل سرعة أفقية (ستود/ث) تُحسب مشياً
FanMissionConfig.WalkMaxSpeed  = 60    -- أكثر من هذا = انتقال/تلاعب، لا يُحسب
FanMissionConfig.WalkSampleInterval = 0.25

-- الملاحقة
FanMissionConfig.FanWalkSpeed    = 15   -- أبطأ قليلاً من اللاعب (16)
FanMissionConfig.FanHealth       = 100
FanMissionConfig.KeepDistance    = 4    -- مسافة يتوقفون عندها حول اللاعب
FanMissionConfig.SurroundRadius  = 4.5  -- كل شخصية تستهدف نقطة مختلفة حول اللاعب (لا يتكدسون)
FanMissionConfig.DirectChaseDistance = 30 -- أقرب من هذا مع خط رؤية واضح = MoveTo مباشر
FanMissionConfig.PathRecompute   = 1    -- أقل وقت بين حسابين لمسار Pathfinding (ثانية)
FanMissionConfig.ChaseTick       = 0.25 -- تحديث الملاحقة
FanMissionConfig.ResumeSpawnRadius = 14 -- عند العودة للعبة تظهر الشخصيات المتبقية حول اللاعب
FanMissionConfig.RelocateDistance  = 160 -- إذا ابتعد اللاعب أكثر من هذا (إعادة ظهور بعيدة) تنتقل الشخصية قربه
FanMissionConfig.OfferTimeout      = 120 -- مدة صلاحية الواجهة المفتوحة لقبول/رفض المهمة (ثانية)

-- الاختفاء بعد الإكمال (واحدة تلو الأخرى)
FanMissionConfig.VanishGap  = 0.5
FanMissionConfig.VanishTime = 0.8

-- المكافأة
FanMissionConfig.RewardPalmType = "Nafud" -- بذرة "نخلة النفود" من PalmTypes / ServerStorage
FanMissionConfig.RewardAmount   = 1

-- اسم قسم الحفظ (لا تغيّره بعد النشر)
FanMissionConfig.SaveSection = "fanMission"

-- أنميشنات Roblox الافتراضية (من سكربت Animate الأصلي) لكل نوع جسم
FanMissionConfig.Animations = {
	R15 = {
		idle  = "rbxassetid://507766388",
		walk  = "rbxassetid://507777826",
		wave  = "rbxassetid://507770239",
		point = "rbxassetid://507770453",
	},
	R6 = {
		idle  = "rbxassetid://180435571",
		walk  = "rbxassetid://180426354",
		wave  = "rbxassetid://128777973",
		point = "rbxassetid://128853357",
	},
}

return FanMissionConfig
```

---

## 2. FanNpc (جديد)
📍 `ServerScriptService > Modules > FanNpc` **(ModuleScript)**

```lua
--[[
	FanNpc  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > FanNpc

	الشخصيات الخمس حول MhmtMj8 (المظهر، المشهد، الأنميشن، الملاحقة، الاختفاء):
		• المظهر: موديل جاهز من ServerStorage > Mj8Fans > <اسم اللاعب> إن وُجد،
		  وإلا مظهر اللاعب الحقيقي من Roblox (CreateHumanoidModelFromUserId) بنفس نوع جسمه R6/R15.
		• المشهد: حلقة غير مكتملة خلف MhmtMj8 وحولها، مسافات متساوية، كلهم ينظرون إليها،
		  مع وقوف وتلويح وإشارة (أنميشنات Roblox الافتراضية). محمية بـ ForceField مخفي.
		• الملاحقة: لكل شخصية نقطة مختلفة حول اللاعب (لا يتكدسون) + Pathfinding عند وجود
		  عوائق + MoveTo مباشر عند القرب، وتتوقف على مسافة مناسبة وتنظر للاعب.
		• لا تتصادم الشخصيات مع بعضها (CollisionGroup خاص).
		• الاختفاء: خاصية Vanishing يقرؤها العميل لاختفاء تدريجي خفيف، ثم يُحذف الموديل.
]]

local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Util = require(script.Parent.Util)
local FanMissionConfig = require(script.Parent.FanMissionConfig)
local SharedConfig = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("SharedConfig"))

local SceneNames = SharedConfig.FanScene

local FanNpc = {}

local COLLISION_GROUP = "Mj8Fans"
local templates = {}     -- [index] = Model
local loadState = {}     -- [index] = "loading" / "done" / "failed"
local runtimeFolder

------------------------------------------------------------------
-- مجلد التشغيل ومجموعة التصادم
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
-- القوالب (مظهر اللاعبين الحقيقي)
------------------------------------------------------------------
local function isRig(model)
	return model and model:IsA("Model")
		and model:FindFirstChildOfClass("Humanoid") ~= nil
		and model:FindFirstChild("HumanoidRootPart") ~= nil
end

local function loadTemplate(index)
	local username = FanMissionConfig.FanUsernames[index]
	local folder = ServerStorage:FindFirstChild(FanMissionConfig.FanTemplatesFolder)
	local existing = folder and folder:FindFirstChild(username)
	if isRig(existing) then
		return existing
	end

	for attempt = 1, 3 do
		local okId, userId = pcall(function()
			return Players:GetUserIdFromNameAsync(username)
		end)
		if okId and type(userId) == "number" then
			local okModel, model = pcall(function()
				return Players:CreateHumanoidModelFromUserId(userId)
			end)
			if okModel and isRig(model) then
				model.Name = username
				return model
			end
			warn(("[FanNpc] تعذّر إنشاء مظهر %s (محاولة %d): %s"):format(username, attempt, tostring(model)))
		else
			warn(("[FanNpc] تعذّر معرفة UserId للاعب %s (محاولة %d): %s"):format(username, attempt, tostring(userId)))
		end
		task.wait(3 * attempt)
	end
	return nil
end

function FanNpc.loadTemplates()
	for index in ipairs(FanMissionConfig.FanUsernames) do
		if not loadState[index] then
			loadState[index] = "loading"
			task.spawn(function()
				local template = loadTemplate(index)
				templates[index] = template
				loadState[index] = template and "done" or "failed"
				if not template then
					warn(("[FanNpc] الشخصية %s غير متوفرة. ضع موديلها في ServerStorage > %s"):format(
						FanMissionConfig.FanUsernames[index], FanMissionConfig.FanTemplatesFolder))
				end
			end)
		end
	end
end

-- ينتظر تحميل القالب (حتى 30 ثانية)
function FanNpc.getTemplate(index)
	local waited = 0
	while loadState[index] == "loading" and waited < 30 do
		task.wait(0.25)
		waited += 0.25
	end
	return templates[index]
end

------------------------------------------------------------------
-- تجهيز نسخة من القالب
------------------------------------------------------------------
local function prepare(template)
	local model = template:Clone()
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BaseScript") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.CollisionGroup = COLLISION_GROUP
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	model.PrimaryPart = root
	if not humanoid:FindFirstChildOfClass("Animator") then
		Instance.new("Animator").Parent = humanoid
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	return model, humanoid, root
end

------------------------------------------------------------------
-- الأنميشن (وقوف، مشي، تلويح، إشارة)
------------------------------------------------------------------
local function loadTracks(humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	local rig = humanoid.RigType == Enum.HumanoidRigType.R15 and "R15" or "R6"
	local tracks = {}
	for name, id in pairs(FanMissionConfig.Animations[rig]) do
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if ok and track then
			tracks[name] = track
		end
	end
	if tracks.idle then
		tracks.idle.Looped = true
		tracks.idle.Priority = Enum.AnimationPriority.Idle
	end
	if tracks.walk then
		tracks.walk.Looped = true
		tracks.walk.Priority = Enum.AnimationPriority.Movement
	end
	for _, name in ipairs({ "wave", "point" }) do
		if tracks[name] then
			tracks[name].Looped = false
			tracks[name].Priority = Enum.AnimationPriority.Action
		end
	end
	return tracks
end

-- تبديل الوقوف/المشي حسب الحركة الفعلية
local function bindMovementAnimations(humanoid, tracks)
	if tracks.idle then tracks.idle:Play(0.2) end
	local walking = false
	return humanoid.Running:Connect(function(speed)
		local moving = speed > 0.5
		if moving == walking then return end
		walking = moving
		if moving then
			if tracks.idle then tracks.idle:Stop(0.2) end
			if tracks.walk then tracks.walk:Play(0.2) end
		else
			if tracks.walk then tracks.walk:Stop(0.2) end
			if tracks.idle then tracks.idle:Play(0.2) end
		end
	end)
end

------------------------------------------------------------------
-- الوقوف على الأرض في نقطة معيّنة
------------------------------------------------------------------
local function groundY(position, ignore, fallbackY)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local result = Workspace:Raycast(position + Vector3.new(0, 12, 0), Vector3.new(0, -60, 0), params)
	return result and result.Position.Y or fallbackY
end

-- يضع الموديل واقفاً على الأرض عند position وينظر نحو lookAt
local function placeStanding(model, humanoid, root, position, lookAt, ignore, fallbackY)
	local feet = Util.getFeetOffset(model, humanoid, root)
	local y = groundY(position, ignore, fallbackY) + feet
	local standPosition = Vector3.new(position.X, y, position.Z)
	local look = Vector3.new(lookAt.X, y, lookAt.Z)
	if (look - standPosition).Magnitude < 0.05 then
		look = standPosition + Vector3.new(0, 0, -1)
	end
	model:PivotTo(CFrame.lookAt(standPosition, look))
end

------------------------------------------------------------------
-- المشهد الثابت حول MhmtMj8
------------------------------------------------------------------
function FanNpc.getMainRoot(mainModel)
	if not mainModel then return nil end
	return mainModel:FindFirstChild("HumanoidRootPart") or mainModel.PrimaryPart
		or mainModel:FindFirstChildWhichIsA("BasePart", true)
end

-- موضع كل شخصية في الحلقة غير المكتملة (0° = أمام MhmtMj8)
function FanNpc.getRingPositions(mainModel)
	local root = FanNpc.getMainRoot(mainModel)
	if not root then return {} end
	local count = #FanMissionConfig.FanUsernames
	local positions = {}
	local flat = CFrame.lookAt(root.Position, root.Position + Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z))
	for index = 1, count do
		local alpha = count > 1 and (index - 1) / (count - 1) or 0.5
		local angle = math.rad(FanMissionConfig.RingStartAngle + (FanMissionConfig.RingEndAngle - FanMissionConfig.RingStartAngle) * alpha)
		local direction = (flat * CFrame.Angles(0, angle, 0)).LookVector
		positions[index] = root.Position + direction * FanMissionConfig.RingRadius
	end
	return positions
end

local function startIdleGestures(model, tracks)
	task.spawn(function()
		while model.Parent do
			task.wait(math.random(40, 80) / 10)
			if not model.Parent then break end
			local gesture = math.random() < 0.6 and tracks.wave or tracks.point
			if gesture then
				gesture:Play(0.2)
			end
		end
	end)
end

function FanNpc.buildScene(mainModel)
	local folder = FanNpc.getSubFolder(SceneNames.SceneFolder)
	folder:ClearAllChildren()
	local root = FanNpc.getMainRoot(mainModel)
	if not root then
		warn("[FanNpc] لا يوجد HumanoidRootPart داخل " .. FanMissionConfig.MainModelName)
		return
	end
	local positions = FanNpc.getRingPositions(mainModel)
	local mainHumanoid = mainModel:FindFirstChildOfClass("Humanoid")
	local fallbackY = root.Position.Y - (mainHumanoid and Util.getFeetOffset(mainModel, mainHumanoid, root) or 3)

	for index, position in ipairs(positions) do
		local template = FanNpc.getTemplate(index)
		if template then
			local model, humanoid, fanRoot = prepare(template)
			model:SetAttribute("FanIndex", index)
			placeStanding(model, humanoid, fanRoot, position, root.Position, { mainModel, FanNpc.getRuntimeFolder() }, fallbackY)
			fanRoot.Anchored = true
			-- المشهد ثابت ومحمي (للزينة فقط، لا يُقتل)
			local shield = Instance.new("ForceField")
			shield.Visible = false
			shield.Parent = model
			model.Parent = folder
			local tracks = loadTracks(humanoid)
			if tracks.idle then tracks.idle:Play(0.2) end
			startIdleGestures(model, tracks)
		end
	end
end

------------------------------------------------------------------
-- شخصيات الملاحقة (خاصة بلاعب واحد)
------------------------------------------------------------------
-- يعيد الموديل والهيومنويد أو nil
function FanNpc.spawnChaser(index, position, lookAt, ownerUserId, parent)
	local template = FanNpc.getTemplate(index)
	if not template then
		return nil
	end
	local model, humanoid, root = prepare(template)
	model:SetAttribute("FanIndex", index)
	model:SetAttribute(SceneNames.OwnerAttribute, ownerUserId)
	humanoid.MaxHealth = FanMissionConfig.FanHealth
	humanoid.Health = FanMissionConfig.FanHealth
	humanoid.WalkSpeed = FanMissionConfig.FanWalkSpeed
	placeStanding(model, humanoid, root, position, lookAt, { FanNpc.getRuntimeFolder() }, position.Y)
	root.Anchored = false
	model.Parent = parent
	pcall(function()
		root:SetNetworkOwner(nil) -- حركة السيرفر (لا يتحكم بها أي لاعب)
	end)
	local tracks = loadTracks(humanoid)
	local connection = bindMovementAnimations(humanoid, tracks)
	model.Destroying:Connect(function()
		connection:Disconnect()
	end)
	return model, humanoid
end

------------------------------------------------------------------
-- الملاحقة
-- getTarget() يعيد HumanoidRootPart للاعب أو nil (ميت / غير موجود)
-- يعيد دالة إيقاف
------------------------------------------------------------------
function FanNpc.startChase(model, slot, getTarget)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	local running = true
	local path = PathfindingService:CreatePath({
		AgentRadius = 2,
		AgentHeight = 5,
		AgentCanJump = true,
		WaypointSpacing = 4,
	})
	local waypoints, waypointIndex, lastPathAt = nil, 0, -math.huge
	local losParams = RaycastParams.new()
	losParams.FilterType = Enum.RaycastFilterType.Exclude

	local count = #FanMissionConfig.FanUsernames
	local slotAngle = math.rad((slot - 1) * (360 / count))

	local function stand()
		humanoid:MoveTo(root.Position)
	end

	task.spawn(function()
		while running and model.Parent and humanoid.Health > 0 do
			local targetRoot = getTarget()
			if not targetRoot then
				stand()
				waypoints = nil
			else
				local targetPosition = targetRoot.Position
				local offset = Vector3.new(math.sin(slotAngle), 0, math.cos(slotAngle)) * FanMissionConfig.SurroundRadius
				local goal = targetPosition + offset
				local flatDistance = Vector3.new(targetPosition.X - root.Position.X, 0, targetPosition.Z - root.Position.Z).Magnitude

				if flatDistance <= FanMissionConfig.KeepDistance then
					-- قريب بما يكفي: يقف وينظر للاعب (كأنه يريد التصوير)
					stand()
					waypoints = nil
					local look = Vector3.new(targetPosition.X, root.Position.Y, targetPosition.Z)
					if (look - root.Position).Magnitude > 0.1 then
						root.CFrame = CFrame.lookAt(root.Position, look)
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
						if not waypoints or now - lastPathAt >= FanMissionConfig.PathRecompute then
							lastPathAt = now
							local ok = pcall(function()
								path:ComputeAsync(root.Position, goal)
							end)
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
	end)

	return function()
		running = false
		if model.Parent and humanoid.Health > 0 then
			stand()
		end
	end
end

------------------------------------------------------------------
-- الاختفاء التدريجي (العميل يتولى التلاشي، السيرفر يحذف بعدها)
------------------------------------------------------------------
function FanNpc.vanish(model, duration)
	if not model or not model.Parent then return end
	model:SetAttribute("Vanishing", true)
	local root = model:FindFirstChild("HumanoidRootPart")
	if root then
		root.Anchored = true
	end
	task.delay(duration, function()
		if model.Parent then
			model:Destroy()
		end
	end)
end

function FanNpc.init()
	setupCollisionGroup()
	FanNpc.getRuntimeFolder()
	FanNpc.loadTemplates()
end

return FanNpc
```

---

## 3. FanMissionService (جديد)
📍 `ServerScriptService > Modules > FanMissionService` **(ModuleScript)**

```lua
--[[
	FanMissionService  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > FanMissionService

	مهمة MhmtMj8 (كل القرارات في السيرفر):
		1) ProximityPrompt "Mj8Pro" داخل Workspace > Mj8Part:
			• لم يقبل المهمة        → يفتح السيرفر واجهة MhmtMj8 (OpenGui: "FanOffer").
			• المهمة نشطة            → رسالة بالتقدّم (والشخصيات تلاحقه).
			• مكتملة ولم يستلم       → يُسجَّل الاستلام فوراً (منع التكرار)، يظهر نص MhmtMjNs2،
			                            وبعد انتهاء النص يحصل على بذرة "نخلة النفود" مرة واحدة.
			• استلم المكافأة         → رسالة أنه استلمها من قبل.
		2) RemoteEvent "FanMissionRespond" يقبل "accept" أو "decline" فقط:
			• لا يُقبل إلا إذا فتح السيرفر الواجهة لهذا اللاعب نفسه قبل قليل،
			  واللاعب قرب Mj8Part، ولم يقبل المهمة من قبل.
			• decline → إغلاق الواجهة فقط (لا بدء ولا مكافأة).
			• accept  → تبدأ المهمة وتلاحقه الشخصيات الخمس (خاصة به فقط).
		3) الإكمال (أحد الشرطين):
			• 7 ثوانٍ من المشي الفعلي: السيرفر يقيس تحرّك HumanoidRootPart نفسه
			  (السرعة الأفقية بين 3 و 60، على الأرض، حيّ، غير جالس، وفي اتجاه حركة اللاعب)،
			  ووقت التوقف لا يُحسب. لا يعتمد على ضغط الأزرار.
			• أو قتل الشخصيات الخمس بأي طريقة (السيرفر يرصد Humanoid.Died / سقوط الشخصية).
			  ضرر لاعب آخر (علامة creator) لا يُحتسب، فلا يكمل أحد مهمة غيره.
		   بعد الإكمال تختفي الشخصيات المتبقية واحدة تلو الأخرى ولا تعود أبداً.
		4) الموت: التقدّم محفوظ، الشخصيات تتوقف حتى يعود، ثم تكمل الملاحقة.
		5) الخروج: الشخصيات تُحذف، وعند العودة تظهر الشخصيات المتبقية حوله وتكمل المهمة.

	البيانات المحفوظة (قسم "fanMission" داخل ملف بيانات اللاعب - نفس DataService):
		{ seenGui, accepted, declined, declineCount, started, startedAt,
		  walkSeconds, defeated = {أرقام الشخصيات}, fansVanished,
		  completed, completedAt, rewardClaimed, rewardGiven, rewardAt }
	المكافأة والأدوات في نفس الملف، فتُحفظ معاً (لا تكرار ولا ضياع).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Util = require(script.Parent.Util)
local Remotes = require(script.Parent.Remotes)
local RateLimiter = require(script.Parent.RateLimiter)
local PalmTypes = require(script.Parent.PalmTypes)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local FanMissionConfig = require(script.Parent.FanMissionConfig)
local FanNpc = require(script.Parent.FanNpc)
local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))

local GuiConfig = SharedConfig.FanMissionGui
local SceneNames = SharedConfig.FanScene

local FanMissionService = {}

local STATUS = { None = "none", Active = "active", Completed = "completed", Rewarded = "rewarded" }
local FAN_COUNT = #FanMissionConfig.FanUsernames

local promptLimiter = RateLimiter.new(FanMissionConfig.Cooldown)
local respondLimiter = RateLimiter.new(FanMissionConfig.Cooldown)

local states = {}      -- [userId] = الحالة المحفوظة
local offers = {}      -- [userId] = os.clock() وقت فتح الواجهة (في الذاكرة فقط)
local chasers = {}     -- [userId] = { [index] = { model, stop } }
local walkSamples = {} -- [userId] = { position, time }
local rewarding = {}   -- [userId] = true أثناء عرض نص المكافأة
local mainModel

------------------------------------------------------------------
-- الحالة والحفظ
------------------------------------------------------------------
local function defaultState()
	return {
		seenGui       = false,
		accepted      = false,
		declined      = false,
		declineCount  = 0,
		started       = false,
		startedAt     = nil,
		walkSeconds   = 0,
		defeated      = {},
		fansVanished  = false,
		completed     = false,
		completedAt   = nil,
		rewardClaimed = false,
		rewardGiven   = false,
		rewardAt      = nil,
	}
end

local function sanitize(saved)
	local state = defaultState()
	if type(saved) ~= "table" then
		return state
	end
	state.seenGui       = saved.seenGui == true
	state.accepted      = saved.accepted == true
	state.declined      = saved.declined == true
	state.declineCount  = math.clamp(math.floor(tonumber(saved.declineCount) or 0), 0, 1e6)
	state.started       = saved.started == true
	state.startedAt     = tonumber(saved.startedAt)
	local walk = tonumber(saved.walkSeconds) or 0
	if walk ~= walk then walk = 0 end
	state.walkSeconds   = math.clamp(walk, 0, FanMissionConfig.RequiredWalkSeconds)
	if type(saved.defeated) == "table" then
		local seen = {}
		for _, value in ipairs(saved.defeated) do
			local index = math.floor(tonumber(value) or 0)
			if index >= 1 and index <= FAN_COUNT and not seen[index] then
				seen[index] = true
				table.insert(state.defeated, index)
			end
		end
	end
	state.fansVanished  = saved.fansVanished == true
	state.completed     = saved.completed == true
	state.completedAt   = tonumber(saved.completedAt)
	state.rewardClaimed = saved.rewardClaimed == true
	state.rewardGiven   = saved.rewardGiven == true
	state.rewardAt      = tonumber(saved.rewardAt)

	-- تناسق الحالة (لا مكافأة بدون إكمال، ولا إكمال بدون قبول)
	if state.rewardGiven then
		state.rewardClaimed = true
	end
	if state.rewardClaimed then
		state.completed = true
	end
	if state.completed then
		state.accepted = true
		state.started = true
		state.fansVanished = true
	end
	if state.accepted then
		state.seenGui = true
		state.started = true
	end
	return state
end

local function serialize(state)
	return {
		seenGui       = state.seenGui,
		accepted      = state.accepted,
		declined      = state.declined,
		declineCount  = state.declineCount,
		started       = state.started,
		startedAt     = state.startedAt,
		walkSeconds   = math.floor(state.walkSeconds * 100 + 0.5) / 100,
		defeated      = table.clone(state.defeated),
		fansVanished  = state.fansVanished,
		completed     = state.completed,
		completedAt   = state.completedAt,
		rewardClaimed = state.rewardClaimed,
		rewardGiven   = state.rewardGiven,
		rewardAt      = state.rewardAt,
	}
end

local function getStatus(state)
	if state.rewardGiven then return STATUS.Rewarded end
	if state.completed then return STATUS.Completed end
	if state.accepted then return STATUS.Active end
	return STATUS.None
end

local function isDefeated(state, index)
	return table.find(state.defeated, index) ~= nil
end

-- خصائص على اللاعب للعرض عند العميل فقط (السيرفر لا يقرأها أبداً)
local function publish(player)
	local state = states[player.UserId]
	if not state or not player.Parent then return end
	player:SetAttribute(SceneNames.StatusAttribute, getStatus(state))
	player:SetAttribute("FanWalkSeconds", math.floor(state.walkSeconds))
	player:SetAttribute("FanDefeated", #state.defeated)
end

------------------------------------------------------------------
-- أدوات مساعدة
------------------------------------------------------------------
local partCache = {}

local function findInstance(name, className)
	local cached = partCache[name]
	if cached and cached.Parent and cached:IsDescendantOf(Workspace) then
		return cached
	end
	local found = Util.findWorkspaceDescendant(name, className)
	partCache[name] = found
	return found
end

local function isNearPrompt(player)
	local _, _, root = Util.getCharacterParts(player)
	if not root then return false end
	local position = Util.getInstancePosition(findInstance(FanMissionConfig.PromptPartName))
	if not position then return false end
	return (position - root.Position).Magnitude <= FanMissionConfig.MaxDistance
end

local function getRewardDef()
	return PalmTypes.get(FanMissionConfig.RewardPalmType)
end

local function getMainModel()
	if mainModel and mainModel.Parent and mainModel:IsDescendantOf(Workspace) then
		return mainModel
	end
	mainModel = findInstance(FanMissionConfig.MainModelName, "Model")
	return mainModel
end

------------------------------------------------------------------
-- شخصيات الملاحقة (لكل لاعب نسخته الخاصة)
------------------------------------------------------------------
local onFanDefeated

local function getChaseFolder(userId)
	return FanNpc.getSubFolder("Player_" .. userId)
end

local function despawnChasers(userId)
	local list = chasers[userId]
	chasers[userId] = nil
	if list then
		for _, entry in pairs(list) do
			entry.removing = true
			if entry.stop then entry.stop() end
			if entry.model and entry.model.Parent then
				entry.model:Destroy()
			end
		end
	end
	local folder = FanNpc.getRuntimeFolder():FindFirstChild("Player_" .. userId)
	if folder then
		folder:Destroy()
	end
end

-- هل الضرر من لاعب آخر؟ (علامة creator المعتادة في أسلحة Roblox)
local function getForeignAttacker(humanoid, ownerUserId)
	local tag = humanoid:FindFirstChild("creator")
	local attacker = tag and tag:IsA("ObjectValue") and tag.Value
	if attacker and attacker:IsA("Player") and attacker.UserId ~= ownerUserId then
		return attacker
	end
	return nil
end

local spawnChaser

local function getTargetRoot(player)
	return function()
		if not player.Parent then return nil end
		local _, _, root = Util.getCharacterParts(player)
		return root
	end
end

spawnChaser = function(player, index, position, lookAt)
	local userId = player.UserId
	local list = chasers[userId]
	if not list or list[index] then return end

	local entry = { removing = false }
	list[index] = entry -- حجز المكان قبل الانتظار (منع نسختين لنفس الشخصية)

	local model, humanoid = FanNpc.spawnChaser(index, position, lookAt, userId, getChaseFolder(userId))
	if chasers[userId] ~= list or entry.removing then
		if model then model:Destroy() end
		return
	end
	if not model then
		list[index] = nil
		return
	end
	entry.model = model

	-- حماية من ضرر لاعب آخر
	local lastHealth = humanoid.Health
	humanoid.HealthChanged:Connect(function(health)
		if health < lastHealth and health > 0 and getForeignAttacker(humanoid, userId) then
			humanoid.Health = lastHealth
			return
		end
		lastHealth = health
	end)

	local handled = false
	local function finish(byOwner)
		if handled then return end
		handled = true
		if entry.stop then entry.stop() end
		if entry.removing or chasers[userId] ~= list then return end
		list[index] = nil
		if byOwner then
			onFanDefeated(player, index, model)
		else
			-- لاعب آخر قتلها: لا تُحتسب، وتعود الشخصية
			if model.Parent then model:Destroy() end
			task.delay(1, function()
				local _, _, root = Util.getCharacterParts(player)
				local state = states[userId]
				if root and chasers[userId] == list and state and state.accepted and not state.completed then
					spawnChaser(player, index, root.Position + Vector3.new(math.random(-8, 8), 0, math.random(-8, 8)), root.Position)
				end
			end)
		end
	end

	humanoid.Died:Connect(function()
		finish(getForeignAttacker(humanoid, userId) == nil)
	end)
	-- سقوط خارج الخريطة أو حذف بأي طريقة أخرى = هزيمة
	model.Destroying:Connect(function()
		if not handled and not entry.removing and not entry.vanishing then
			finish(true)
		end
	end)

	entry.stop = FanNpc.startChase(model, index, getTargetRoot(player))
end

local function spawnRemaining(player, aroundPlayer)
	local state = states[player.UserId]
	if not state or not state.accepted or state.completed then return end
	if not chasers[player.UserId] then
		chasers[player.UserId] = {}
	end

	local ringPositions = FanNpc.getRingPositions(getMainModel())
	local _, _, root = Util.getCharacterParts(player)
	for index = 1, FAN_COUNT do
		if not isDefeated(state, index) and not chasers[player.UserId][index] then
			local position, lookAt
			if aroundPlayer and root then
				local angle = math.rad((index - 1) * (360 / FAN_COUNT))
				position = root.Position + Vector3.new(math.sin(angle), 0, math.cos(angle)) * FanMissionConfig.ResumeSpawnRadius
				lookAt = root.Position
			elseif ringPositions[index] then
				position = ringPositions[index]
				lookAt = root and root.Position or position + Vector3.new(0, 0, -1)
			elseif root then
				position = root.Position + Vector3.new(0, 0, FanMissionConfig.ResumeSpawnRadius)
				lookAt = root.Position
			end
			if position then
				task.spawn(spawnChaser, player, index, position, lookAt)
			end
		end
	end
end

-- اختفاء الشخصيات المتبقية واحدة تلو الأخرى
local function vanishChasers(player, state)
	local userId = player.UserId
	local list = chasers[userId]
	chasers[userId] = nil
	local order = {}
	if list then
		for index, entry in pairs(list) do
			entry.vanishing = true
			if entry.stop then entry.stop() end
			if entry.model then
				table.insert(order, { index = index, model = entry.model })
			end
		end
	end
	table.sort(order, function(a, b) return a.index < b.index end)

	task.spawn(function()
		for i, item in ipairs(order) do
			if i > 1 then
				task.wait(FanMissionConfig.VanishGap)
			end
			if item.model.Parent then
				item.model:SetAttribute("VanishTime", FanMissionConfig.VanishTime)
				FanNpc.vanish(item.model, FanMissionConfig.VanishTime)
			end
		end
		task.wait(FanMissionConfig.VanishTime)
		local folder = FanNpc.getRuntimeFolder():FindFirstChild("Player_" .. userId)
		if folder then folder:Destroy() end
		if states[userId] == state then
			state.fansVanished = true
			DataService.requestSave(player)
		end
	end)
end

------------------------------------------------------------------
-- الإكمال
------------------------------------------------------------------
local function completeMission(player, state, reason)
	if state.completed or not state.accepted then return end
	state.completed = true
	state.completedAt = os.time()
	walkSamples[player.UserId] = nil
	publish(player)
	vanishChasers(player, state)
	DataService.requestSave(player)
	local how = reason == "kills" and "هزمت الشخصيات الخمس" or "هربت من المعجبين"
	Remotes.notify(player, ("%s! ارجع إلى %s واضغط الزر لاستلام مكافأتك"):format(how, FanMissionConfig.MainModelName))
end

onFanDefeated = function(player, index, model)
	local state = states[player.UserId]
	if model and model.Parent then
		-- اختفاء خفيف للجثة
		model:SetAttribute("VanishTime", FanMissionConfig.VanishTime)
		FanNpc.vanish(model, FanMissionConfig.VanishTime + 1)
	end
	if not state or state.completed or not state.accepted or isDefeated(state, index) then
		return
	end
	table.insert(state.defeated, index)
	publish(player)
	DataService.requestSave(player)
	if #state.defeated >= FAN_COUNT then
		completeMission(player, state, "kills")
	else
		Remotes.notify(player, ("هزمت %d من %d"):format(#state.defeated, FAN_COUNT))
	end
end

------------------------------------------------------------------
-- قياس المشي الفعلي (السيرفر فقط)
------------------------------------------------------------------
local function sampleWalking(dt)
	for userId, state in pairs(states) do
		local player = Players:GetPlayerByUserId(userId)
		local list = chasers[userId]
		if player and state and state.accepted and not state.completed and DataService.isReady(player) then
			local _, humanoid, root = Util.getCharacterParts(player)
			if not root then
				walkSamples[userId] = nil -- ميت أو بدون شخصية: لا يُحسب شيء
			else
				local now = os.clock()
				local sample = walkSamples[userId]
				if sample and sample.root == root then
					local elapsed = now - sample.time
					local delta = root.Position - sample.position
					local flat = Vector3.new(delta.X, 0, delta.Z)
					local speed = elapsed > 0 and flat.Magnitude / elapsed or 0
					local onGround = humanoid.FloorMaterial ~= Enum.Material.Air
					local intends = humanoid.MoveDirection.Magnitude > 0.1
					if speed >= FanMissionConfig.WalkMinSpeed and speed <= FanMissionConfig.WalkMaxSpeed
						and onGround and intends and not humanoid.Sit then
						local before = math.floor(state.walkSeconds)
						state.walkSeconds = math.min(FanMissionConfig.RequiredWalkSeconds,
							state.walkSeconds + math.min(elapsed, dt * 2))
						if math.floor(state.walkSeconds) ~= before then
							publish(player)
							DataService.requestSave(player)
						end
						if state.walkSeconds >= FanMissionConfig.RequiredWalkSeconds then
							completeMission(player, state, "walk")
						end
					end
				end
				walkSamples[userId] = { root = root, position = root.Position, time = now }

				-- إعادة ظهور بعيدة: تنتقل الشخصيات البعيدة جداً قرب اللاعب
				if list and not state.completed and chasers[userId] == list then
					for index, entry in pairs(list) do
						local model = entry.model
						local fanRoot = model and model.Parent and model:FindFirstChild("HumanoidRootPart")
						if fanRoot and (fanRoot.Position - root.Position).Magnitude > FanMissionConfig.RelocateDistance then
							local angle = math.rad((index - 1) * (360 / FAN_COUNT))
							local position = root.Position + Vector3.new(math.sin(angle), 0, math.cos(angle)) * FanMissionConfig.ResumeSpawnRadius
							model:PivotTo(CFrame.lookAt(position + Vector3.new(0, 1, 0), Vector3.new(root.Position.X, position.Y + 1, root.Position.Z)))
						end
					end
				end
			end
		end
	end
end

------------------------------------------------------------------
-- المكافأة (بعد انتهاء نص MhmtMjNs2)
------------------------------------------------------------------
local function deliverReward(player, state)
	if state.rewardGiven or not state.completed or not state.rewardClaimed then
		return false
	end
	if states[player.UserId] ~= state or not player.Parent then
		return false
	end
	local rewardDef = getRewardDef()
	if not rewardDef or not InventoryService.hasTemplate(rewardDef.seedTool) then
		warn(("[FanMissionService] بذرة %s غير موجودة في ServerStorage"):format(rewardDef and rewardDef.seedTool or "?"))
		Remotes.notify(player, "المكافأة غير متاحة حالياً، اضغط الزر لاحقاً")
		return false
	end
	-- العلامة والأداة في نفس اللحظة، ويُحفظان معاً في نفس ملف البيانات
	state.rewardGiven = true
	state.rewardAt = os.time()
	if not InventoryService.giveTool(player, rewardDef.seedTool, FanMissionConfig.RewardAmount) then
		state.rewardGiven = false
		state.rewardAt = nil
		Remotes.notify(player, "تعذّر إعطاء المكافأة، اضغط الزر مرة أخرى")
		return false
	end
	publish(player)
	DataService.requestSave(player)
	Remotes.notify(player, ("حصلت على بذرة %s!"):format(rewardDef.seedTool))
	return true
end

local function startRewardSequence(player, state)
	local userId = player.UserId
	if rewarding[userId] then return end
	rewarding[userId] = true
	-- تسجيل الاستلام قبل عرض النص: الضغط مرة أخرى أو الخروج لا يكرر المكافأة
	state.rewardClaimed = true
	DataService.requestSave(player)
	Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.FanReward)
	task.delay(GuiConfig.RewardTypeTime + GuiConfig.RewardHold + GuiConfig.RewardFade, function()
		if rewarding[userId] then
			rewarding[userId] = nil
			deliverReward(player, state)
		end
	end)
end

------------------------------------------------------------------
-- زر Mj8Pro
------------------------------------------------------------------
local function onPrompt(player)
	if not promptLimiter:tryUse(player) then return end
	if not DataService.isReady(player) then
		Remotes.notify(player, "جاري تحميل بياناتك، انتظر لحظة")
		return
	end
	if not isNearPrompt(player) then return end
	local state = states[player.UserId]
	if not state then return end

	if state.rewardGiven then
		Remotes.notify(player, "استلمت مكافأة هذه المهمة من قبل")
		return
	end

	if state.completed then
		if rewarding[player.UserId] then return end
		if state.rewardClaimed then
			-- استلم سابقاً لكن خرج قبل وصول البذرة: تُعطى الآن بدون تكرار النص
			deliverReward(player, state)
		else
			startRewardSequence(player, state)
		end
		return
	end

	if state.accepted then
		if not chasers[player.UserId] then
			spawnRemaining(player, true)
		end
		Remotes.notify(player, ("المهمة نشطة: امشِ %d ثوانٍ (%d/%d) أو اهزم الشخصيات (%d/%d)"):format(
			FanMissionConfig.RequiredWalkSeconds, math.floor(state.walkSeconds), FanMissionConfig.RequiredWalkSeconds,
			#state.defeated, FAN_COUNT))
		return
	end

	-- لم يقبل بعد: فتح الواجهة (وتسجيل أن السيرفر فتحها لهذا اللاعب)
	offers[player.UserId] = os.clock()
	if not state.seenGui then
		state.seenGui = true
		DataService.requestSave(player)
	end
	Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.FanOffer)
end

------------------------------------------------------------------
-- الرد على الواجهة (MhmtMjZr1 / MhmtMjZr2)
------------------------------------------------------------------
local function onRespond(player, response)
	if type(response) ~= "string" then return end
	if response ~= RemoteNames.FanResponses.Accept and response ~= RemoteNames.FanResponses.Decline then
		return
	end
	if not respondLimiter:tryUse(player) then return end
	if not DataService.isReady(player) then return end

	local state = states[player.UserId]
	local openedAt = offers[player.UserId]
	-- لا يُقبل أي رد بدون واجهة فتحها السيرفر لهذا اللاعب نفسه
	if not state or not openedAt or os.clock() - openedAt > FanMissionConfig.OfferTimeout then
		return
	end
	offers[player.UserId] = nil

	if state.accepted then
		Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.FanClose)
		return
	end

	if response == RemoteNames.FanResponses.Decline then
		state.declined = true
		state.declineCount += 1
		DataService.requestSave(player)
		Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.FanClose)
		return
	end

	if not isNearPrompt(player) then
		Remotes.notify(player, "يجب أن تكون عند " .. FanMissionConfig.MainModelName)
		Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.FanClose)
		return
	end

	state.accepted = true
	state.started = true
	state.startedAt = os.time()
	state.walkSeconds = 0
	state.defeated = {}
	walkSamples[player.UserId] = nil
	publish(player)
	DataService.requestSave(player)

	Remotes.get(RemoteNames.OpenGui):FireClient(player, RemoteNames.GuiKinds.FanClose)
	spawnRemaining(player, false)
	Remotes.notify(player, ("المعجبون يلاحقونك! امشِ %d ثوانٍ أو اهزمهم"):format(FanMissionConfig.RequiredWalkSeconds))
end

------------------------------------------------------------------
-- أوامر الإدارة (من OwnerPanelService فقط بعد التحقق من الأونر)
------------------------------------------------------------------
function FanMissionService.getStatus(player)
	local state = states[player.UserId]
	if not state then return nil end
	local data = serialize(state)
	data.status = getStatus(state)
	data.defeatedCount = #state.defeated
	data.activeFans = 0
	for _ in pairs(chasers[player.UserId] or {}) do
		data.activeFans += 1
	end
	return data
end

function FanMissionService.adminReset(player)
	if not states[player.UserId] then return false end
	rewarding[player.UserId] = nil
	offers[player.UserId] = nil
	walkSamples[player.UserId] = nil
	despawnChasers(player.UserId)
	states[player.UserId] = defaultState()
	publish(player)
	DataService.requestSave(player)
	return true
end

function FanMissionService.adminComplete(player)
	local state = states[player.UserId]
	if not state then return false end
	if state.completed then return true end
	state.accepted = true
	state.started = true
	state.seenGui = true
	state.startedAt = state.startedAt or os.time()
	completeMission(player, state, "admin")
	return true
end

------------------------------------------------------------------
-- ربط الزر
------------------------------------------------------------------
local function bindPrompt(prompt)
	if not prompt:IsA("ProximityPrompt") or prompt:GetAttribute("PF_FanMissionBound") then
		return
	end
	prompt:SetAttribute("PF_FanMissionBound", true)
	prompt.Triggered:Connect(function(player)
		local ok, err = pcall(onPrompt, player)
		if not ok then
			warn("[FanMissionService] خطأ: " .. tostring(err))
		end
	end)
end

local function findPrompt()
	local part = findInstance(FanMissionConfig.PromptPartName)
	local prompt = part and part:FindFirstChild(FanMissionConfig.PromptName, true)
	if prompt then
		bindPrompt(prompt)
		return true
	end
	return false
end

local function buildSceneWhenReady()
	task.spawn(function()
		local model = getMainModel()
		local waited = 0
		while not model and waited < 60 do
			task.wait(2)
			waited += 2
			model = getMainModel()
		end
		if not model then
			warn(("[FanMissionService] الموديل %s غير موجود في Workspace (المشهد لن يظهر)"):format(FanMissionConfig.MainModelName))
			return
		end
		local ok, err = pcall(FanNpc.buildScene, model)
		if not ok then
			warn("[FanMissionService] تعذّر بناء المشهد: " .. tostring(err))
		end
	end)
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function FanMissionService.init()
	FanNpc.init()

	DataService.registerSection(FanMissionConfig.SaveSection, {
		setup = function(player, saved)
			states[player.UserId] = sanitize(saved)
			publish(player)
		end,
		getForSave = function(player)
			local state = states[player.UserId]
			return state and serialize(state) or nil
		end,
		cleanup = function(player)
			rewarding[player.UserId] = nil
			offers[player.UserId] = nil
			walkSamples[player.UserId] = nil
			despawnChasers(player.UserId)
			states[player.UserId] = nil
		end,
	})

	-- عند العودة: إكمال المهمة النشطة أو تسليم مكافأة معلّقة
	DataService.onPlayerReady(function(player)
		local state = states[player.UserId]
		if not state then return end
		task.wait(2) -- انتظار إعطاء الأدوات المحفوظة والشخصية
		if not player.Parent or states[player.UserId] ~= state then return end
		if state.completed then
			if state.rewardClaimed and not state.rewardGiven then
				deliverReward(player, state)
			end
			return
		end
		if state.accepted then
			local waited = 0
			while player.Parent and not Util.getCharacterParts(player) and waited < 20 do
				task.wait(0.5)
				waited += 0.5
			end
			if player.Parent and states[player.UserId] == state and not state.completed then
				spawnRemaining(player, true)
				Remotes.notify(player, "المعجبون ما زالوا يلاحقونك! أكمل المهمة")
			end
		end
	end)

	if not findPrompt() then
		warn(("[FanMissionService] لم يتم العثور على %s > %s، سيتم الربط عند إضافته"):format(
			FanMissionConfig.PromptPartName, FanMissionConfig.PromptName))
		local connection
		connection = Workspace.DescendantAdded:Connect(function(descendant)
			if descendant.Name == FanMissionConfig.PromptName or descendant.Name == FanMissionConfig.PromptPartName then
				task.defer(function()
					if connection and findPrompt() then
						connection:Disconnect()
						connection = nil
					end
				end)
			end
		end)
	end

	Remotes.get(RemoteNames.FanMissionRespond).OnServerEvent:Connect(function(player, response)
		local ok, err = pcall(onRespond, player, response)
		if not ok then
			warn("[FanMissionService] خطأ: " .. tostring(err))
		end
	end)

	-- حلقة واحدة خفيفة لكل اللاعبين النشطين فقط
	task.spawn(function()
		local interval = FanMissionConfig.WalkSampleInterval
		while true do
			task.wait(interval)
			local ok, err = pcall(sampleWalking, interval)
			if not ok then
				warn("[FanMissionService] خطأ في قياس المشي: " .. tostring(err))
			end
		end
	end)

	buildSceneWhenReady()

	Players.PlayerRemoving:Connect(function(player)
		promptLimiter:clear(player)
		respondLimiter:clear(player)
		offers[player.UserId] = nil
		walkSamples[player.UserId] = nil
		despawnChasers(player.UserId)
	end)
end

return FanMissionService
```

---

## 4. FanMissionClient (جديد)
📍 `StarterGui > MhmtMj8 > FanMissionClient` **(LocalScript)**

```lua
--[[
	FanMissionClient  (LocalScript)  ← جديد
	المكان: StarterGui > MhmtMj8 > FanMissionClient

	واجهة مهمة MhmtMj8 (عرض فقط؛ كل القرارات والمكافأة في السيرفر):
		• OpenGui "FanOffer"  → تظهر MhmtMjFrame، يُكتب MhmtMjNs1 حرفاً حرفاً،
		  وبعد اكتمال النص فقط يظهر MhmtMjZr1 و MhmtMjZr2 تدريجياً.
		• MhmtMjZr2 → إغلاق تدريجي + إبلاغ السيرفر بالرفض (لا بدء ولا مكافأة).
		• MhmtMjZr1 → إغلاق تدريجي + إبلاغ السيرفر بالقبول (السيرفر يتحقق ويبدأ الملاحقة).
		• OpenGui "FanClose"  → إغلاق تدريجي.
		• OpenGui "FanReward" → MhmtMjNs2 يُكتب حرفاً حرفاً، يبقى 7 ثوانٍ، ثم يختفي تدريجياً
		  (البذرة يعطيها السيرفر بعد انتهاء هذا الوقت، وليس هذا السكربت).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))
local UiAnim = require(SharedModules:WaitForChild("UiAnim"))

local remotesFolder = ReplicatedStorage:WaitForChild(RemoteNames.Folder)
local openGuiRemote = remotesFolder:WaitForChild(RemoteNames.OpenGui)
local respondRemote = remotesFolder:WaitForChild(RemoteNames.FanMissionRespond)

local Names = SharedConfig.FanMissionGui
local player = Players.LocalPlayer
local gui = script.Parent

local frame = gui:WaitForChild(Names.Frame)
local textLabel = frame:FindFirstChild(Names.Text, true) or frame:WaitForChild(Names.Text, 10)
local acceptButton = frame:FindFirstChild(Names.Accept, true) or frame:WaitForChild(Names.Accept, 10)
local declineButton = frame:FindFirstChild(Names.Decline, true) or frame:WaitForChild(Names.Decline, 10)
local rewardLabel = gui:FindFirstChild(Names.RewardText) or gui:WaitForChild(Names.RewardText, 10)

local buttons = {}
for _, b in ipairs({ acceptButton, declineButton }) do
	if b and b:IsA("GuiButton") then
		table.insert(buttons, b)
		UiAnim.remember(b)
	end
end
if #buttons < 2 then
	warn("[FanMissionClient] لم يتم العثور على MhmtMjZr1 أو MhmtMjZr2 داخل MhmtMjFrame")
end
if textLabel then
	UiAnim.remember(textLabel)
else
	warn("[FanMissionClient] لم يتم العثور على MhmtMjNs1 داخل MhmtMjFrame")
end
if rewardLabel then
	UiAnim.remember(rewardLabel)
else
	warn("[FanMissionClient] لم يتم العثور على MhmtMjNs2 داخل MhmtMj8")
end

local fullText = textLabel and textLabel.Text or ""
local rewardText = rewardLabel and rewardLabel.Text or ""
local animToken = 0
local rewardToken = 0
local closing = false
local lastSend = 0

------------------------------------------------------------------
-- واجهة العرض
------------------------------------------------------------------
local function resetVisuals()
	if textLabel then
		textLabel.MaxVisibleGraphemes = -1
		textLabel.Text = fullText
		UiAnim.restore(textLabel)
	end
	for _, b in ipairs(buttons) do
		UiAnim.restore(b)
		b.Visible = true
	end
end

local function playOpenAnimation()
	animToken += 1
	local token = animToken
	local function isCurrent()
		return token == animToken and frame.Visible and not closing
	end

	-- الأزرار مخفية تماماً حتى تكتمل كتابة النص
	for _, b in ipairs(buttons) do
		UiAnim.restore(b)
		UiAnim.setHidden(b)
		local position = UiAnim.getOriginalPosition(b)
		if position then
			b.Position = position + UDim2.fromOffset(0, Names.ButtonOffsetY)
		end
		b.Visible = false
	end

	if textLabel then
		UiAnim.restore(textLabel)
		if not UiAnim.typewrite(textLabel, fullText, { charDelay = Names.CharDelay, isCurrent = isCurrent }) then
			return
		end
	end

	for _, b in ipairs(buttons) do
		task.wait(Names.ButtonDelay)
		if not isCurrent() then return end
		b.Visible = true
		UiAnim.tween(b, Names.ButtonTime, false)
	end
end

local function open()
	if frame.Visible and not closing then
		return -- نافذة واحدة فقط
	end
	closing = false
	gui.Enabled = true
	frame.Visible = true
	task.spawn(playOpenAnimation)
end

local function close()
	if not frame.Visible or closing then return end
	closing = true
	animToken += 1
	UiAnim.fadeOutTree(frame, Names.CloseTime, function()
		closing = false
		resetVisuals()
	end)
end

-- الأزرار تعمل فقط بعد ظهورها (بعد اكتمال النص)
local function canPress(button)
	if not frame.Visible or closing or not button.Visible then return false end
	local now = os.clock()
	if now - lastSend < Names.ClientCooldown then return false end
	lastSend = now
	return true
end

if acceptButton and acceptButton:IsA("GuiButton") then
	acceptButton.Activated:Connect(function()
		if not canPress(acceptButton) then return end
		respondRemote:FireServer(RemoteNames.FanResponses.Accept)
		close()
	end)
end

if declineButton and declineButton:IsA("GuiButton") then
	declineButton.Activated:Connect(function()
		if not canPress(declineButton) then return end
		respondRemote:FireServer(RemoteNames.FanResponses.Decline)
		close()
	end)
end

------------------------------------------------------------------
-- نص المكافأة MhmtMjNs2
------------------------------------------------------------------
local function showReward()
	if not rewardLabel then return end
	rewardToken += 1
	local token = rewardToken
	local function isCurrent()
		return token == rewardToken and rewardLabel.Parent ~= nil
	end
	close()
	gui.Enabled = true
	UiAnim.restore(rewardLabel)
	rewardLabel.Visible = true
	if not UiAnim.typewrite(rewardLabel, rewardText, {
		totalTime = Names.RewardTypeTime, maxTime = Names.RewardTypeTime, isCurrent = isCurrent,
	}) then
		return
	end
	task.wait(Names.RewardHold)
	if not isCurrent() then return end
	UiAnim.fadeOutTree(rewardLabel, Names.RewardFade, function()
		if token == rewardToken then
			rewardLabel.MaxVisibleGraphemes = -1
			rewardLabel.Text = rewardText
			rewardLabel.Visible = false
		end
	end)
end

openGuiRemote.OnClientEvent:Connect(function(kind)
	if kind == RemoteNames.GuiKinds.FanOffer then
		open()
	elseif kind == RemoteNames.GuiKinds.FanClose then
		close()
	elseif kind == RemoteNames.GuiKinds.FanReward then
		task.spawn(showReward)
	end
end)

frame.Visible = false
resetVisuals()
if rewardLabel then
	rewardLabel.Visible = false
end

-- إغلاق تلقائي إذا ابتعد اللاعب كثيراً عن Mj8Part
task.spawn(function()
	local part
	while gui.Parent do
		task.wait(1)
		if frame.Visible and not closing then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not part or not part.Parent then
				part = Workspace:FindFirstChild(Names.PromptPart, true)
			end
			if root and part and part:IsA("BasePart") and (part.Position - root.Position).Magnitude > SharedConfig.AutoCloseDistance then
				close()
			end
		end
	end
end)
```

---

## 5. FanSceneClient (جديد)
📍 `StarterPlayer > StarterPlayerScripts > FanSceneClient` **(LocalScript)**

```lua
--[[
	FanSceneClient  (LocalScript)  ← جديد
	المكان: StarterPlayer > StarterPlayerScripts > FanSceneClient

	مؤثرات مشهد MhmtMj8 عند العميل فقط (عرض، لا يؤثر على أي قرار في السيرفر):
		• MhmtMj8 خائفة ومتوترة: نظرات قلقة يميناً ويساراً، رجفة خفيفة، انحناء بسيط،
		  أكتاف مرفوعة قليلاً، وتردد خفيف في الوقوف (غير مبالغ فيه). تعمل مع R6 و R15
		  عبر Motor6D، وفقط عندما تكون الكاميرا قريبة (توفير الأداء).
		• بعد قبول اللاعب للمهمة، شخصيات المشهد الثابت تختفي عنده فقط
		  (لأنها خرجت تلاحقه، وبعد الإكمال لا تعود أبداً)؛ باقي اللاعبين يرونها كما هي.
		• اختفاء تدريجي خفيف لأي شخصية عليها الخاصية Vanishing (يحذفها السيرفر بعده).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local SharedConfig = require(SharedModules:WaitForChild("SharedConfig"))

local Scene = SharedConfig.FanScene
local player = Players.LocalPlayer

------------------------------------------------------------------
-- أدوات
------------------------------------------------------------------
local function setLocalTransparency(model, value)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") or descendant:IsA("Decal") then
			descendant.LocalTransparencyModifier = value
		end
	end
end

------------------------------------------------------------------
-- 1) خوف MhmtMj8 (Motor6D C0)
------------------------------------------------------------------
local JOINTS = {
	neck      = { "Neck" },
	root      = { "RootJoint", "Root" },
	rShoulder = { "Right Shoulder", "RightShoulder" },
	lShoulder = { "Left Shoulder", "LeftShoulder" },
}

local mainModel
local joints = {}   -- [key] = { motor, original }
local fearActive = false

local function findMotor(model, names)
	for _, name in ipairs(names) do
		local motor = model:FindFirstChild(name, true)
		if motor and motor:IsA("Motor6D") then
			return motor
		end
	end
	return nil
end

local function bindMainModel(model)
	mainModel = model
	joints = {}
	for key, names in pairs(JOINTS) do
		local motor = findMotor(model, names)
		if motor then
			joints[key] = { motor = motor, original = motor.C0 }
		end
	end
end

local function restoreJoints()
	for _, joint in pairs(joints) do
		if joint.motor.Parent then
			joint.motor.C0 = joint.original
		end
	end
	fearActive = false
end

-- تدوير حول مكان المفصل نفسه (في فضاء الجزء الأب) مع إزاحة اختيارية
local function pose(joint, rotation, offset)
	if not joint or not joint.motor.Parent then return end
	local original = joint.original
	joint.motor.C0 = CFrame.new(original.Position + (offset or Vector3.zero)) * rotation * (original - original.Position)
end

local seed = math.random() * 100

local function updateFear(t)
	-- نظرات قلقة: التفات بطيء + التفاتة سريعة أحياناً (ضوضاء ناعمة)
	local glance = math.noise(t * 0.45, seed) * 0.9
	local yaw = math.sin(t * 0.8) * 0.25 + glance * 0.35
	local pitch = -0.1 + math.sin(t * 1.6) * 0.04
	pose(joints.neck, CFrame.Angles(pitch, yaw, math.sin(t * 9) * 0.01))

	-- رجفة خفيفة + انحناء بسيط + تردد (تمايل خفيف للأمام والخلف)
	local tremble = math.sin(t * 22) * 0.012 + math.sin(t * 31) * 0.008
	local hesitate = math.noise(t * 0.3, seed + 7) * 0.06
	local sway = math.sin(t * 1.2) * 0.03
	pose(joints.root, CFrame.Angles(-0.07 + hesitate, sway * 0.5, sway + tremble), Vector3.new(0, -0.05, 0))

	-- أكتاف مرفوعة قليلاً وترتجف
	local shoulderShake = math.sin(t * 26) * 0.015
	pose(joints.rShoulder, CFrame.Angles(0, 0, shoulderShake), Vector3.new(0, 0.08, 0))
	pose(joints.lShoulder, CFrame.Angles(0, 0, -shoulderShake), Vector3.new(0, 0.08, 0))
	fearActive = true
end

local function findMainModel()
	local model = Workspace:FindFirstChild(Scene.MainModel, true)
	if model and model:IsA("Model") and model:FindFirstChildOfClass("Humanoid") then
		return model
	end
	return nil
end

task.spawn(function()
	while not mainModel do
		local model = findMainModel()
		if model then
			bindMainModel(model)
			break
		end
		task.wait(3)
	end
end)

RunService.Heartbeat:Connect(function()
	if not mainModel then return end
	if not mainModel.Parent then
		mainModel = nil
		joints = {}
		task.spawn(function()
			while not mainModel do
				local model = findMainModel()
				if model then
					bindMainModel(model)
					break
				end
				task.wait(3)
			end
		end)
		return
	end
	local camera = Workspace.CurrentCamera
	local root = mainModel:FindFirstChild("HumanoidRootPart") or mainModel.PrimaryPart
	if not camera or not root then return end
	if (camera.CFrame.Position - root.Position).Magnitude <= Scene.FearMaxDistance then
		updateFear(os.clock())
	elseif fearActive then
		restoreJoints()
	end
end)

------------------------------------------------------------------
-- 2) إخفاء شخصيات المشهد عند اللاعب الذي قبل المهمة
------------------------------------------------------------------
local runtime = Workspace:WaitForChild(Scene.RuntimeFolder, 60)

local function shouldHideScene()
	local status = player:GetAttribute(Scene.StatusAttribute)
	return status ~= nil and status ~= "none"
end

local function applySceneModel(model, hidden)
	setLocalTransparency(model, hidden and 1 or 0)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			-- محلياً فقط: لا يصطدم اللاعب بشخصيات غير مرئية عنده
			if descendant:GetAttribute("PF_OrigCollide") == nil then
				descendant:SetAttribute("PF_OrigCollide", descendant.CanCollide)
			end
			descendant.CanCollide = (not hidden) and descendant:GetAttribute("PF_OrigCollide") == true
		elseif descendant:IsA("Humanoid") then
			descendant.DisplayDistanceType = hidden and Enum.HumanoidDisplayDistanceType.None
				or Enum.HumanoidDisplayDistanceType.Viewer
		end
	end
end

local function getSceneFolder()
	return runtime and runtime:FindFirstChild(Scene.SceneFolder)
end

local function refreshScene()
	local folder = getSceneFolder()
	if not folder then return end
	local hidden = shouldHideScene()
	for _, model in ipairs(folder:GetChildren()) do
		if model:IsA("Model") then
			applySceneModel(model, hidden)
		end
	end
end

player:GetAttributeChangedSignal(Scene.StatusAttribute):Connect(refreshScene)

------------------------------------------------------------------
-- 3) الاختفاء التدريجي (Vanishing)
------------------------------------------------------------------
local fading = {} -- [model] = { start, duration }
local fadeConnection

local function stepFades()
	local now = os.clock()
	local any = false
	for model, info in pairs(fading) do
		if not model.Parent then
			fading[model] = nil
		else
			any = true
			local alpha = math.clamp((now - info.start) / info.duration, 0, 1)
			setLocalTransparency(model, alpha)
			if alpha >= 1 then
				fading[model] = nil
			end
		end
	end
	if not any and fadeConnection then
		fadeConnection:Disconnect()
		fadeConnection = nil
	end
end

local function startFade(model)
	if fading[model] then return end
	local duration = tonumber(model:GetAttribute("VanishTime")) or 0.8
	fading[model] = { start = os.clock(), duration = math.max(duration, 0.05) }
	if not fadeConnection then
		fadeConnection = RunService.Heartbeat:Connect(stepFades)
	end
end

local function watchFan(model)
	if not model:IsA("Model") or model:GetAttribute("PF_FanWatched") then return end
	model:SetAttribute("PF_FanWatched", true)
	if model:GetAttribute("Vanishing") then
		startFade(model)
	end
	model:GetAttributeChangedSignal("Vanishing"):Connect(function()
		if model:GetAttribute("Vanishing") then
			startFade(model)
		end
	end)
end

if runtime then
	local pendingRefresh = false
	local function scheduleRefresh()
		if pendingRefresh then return end
		pendingRefresh = true
		task.delay(0.2, function()
			pendingRefresh = false
			refreshScene()
		end)
	end

	for _, folder in ipairs(runtime:GetChildren()) do
		for _, model in ipairs(folder:GetChildren()) do
			watchFan(model)
		end
	end
	runtime.DescendantAdded:Connect(function(descendant)
		local parent = descendant.Parent
		if descendant:IsA("Model") and parent and parent.Parent == runtime then
			watchFan(descendant)
		end
		-- أجزاء أو شخصيات جديدة في المشهد (يُبنى بعد دخول اللاعب أحياناً)
		local folder = getSceneFolder()
		if folder and descendant:IsDescendantOf(folder) then
			scheduleRefresh()
		end
	end)
	refreshScene()
else
	warn("[FanSceneClient] لم يتم العثور على Workspace > " .. Scene.RuntimeFolder)
end
```

---

## 6. DateMutations (معدّل)
📍 `ServerScriptService > Modules > DateMutations` **(ModuleScript)**

```lua
--[[
	DateMutations  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > DateMutations

	تطويرات التمر النادرة (إعدادات + منطق، السيرفر فقط):
		• Gold    (قولد) : احتمال 1%    ← سعر التمرة × 1.5  ← لون ذهبي + لمعان + ضوء خفيف.
		• Rainbow (رينبو): احتمال 0.5%  ← سعر التمرة × 5    ← ألوان قوس قزح تتغير بنعومة
		  (التلوين المستمر يتم عند العميل في MutationVisualClient حتى لا يضغط على السيرفر).
		• الباقي (98.5%) تمر عادي.

	القواعد:
		• التطوير يُحدَّد عشوائياً في السيرفر مرة واحدة عند إنشاء الحبة (roll)، ولا يتغير.
		• لا يمكن للحبة أن تحصل على تطويرين معاً.
		• يُحفظ مع الحبة في DataStore (الحقل m)، ومع الأداة في inventory بمفتاح خاص.
		• الأداة المطوّرة لها اسم خاص: "<اسم أداة التمر> (قولد)" / "(رينبو)"
		  وتُنسخ من قالب أداة التمر العادية (لا حاجة لأدوات جديدة في ServerStorage).
		• السعر يُحسب في السيرفر فقط: سعر النوع العشوائي × المضاعف.

	لإضافة تطوير جديد مستقبلاً: أضف جدولاً في DateMutations.Types وأضف اسمه في Order.
	لوحة الأونر تستطيع تغيير الاحتمالات أو إيقاف التطويرات مؤقتاً (للسيرفر الحالي فقط).
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PalmTypes = require(script.Parent.PalmTypes)
local SharedConfig = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("SharedConfig"))

local DateMutations = {}

-- اسم الخاصية على موديل التمر والأداة (للعرض عند العميل فقط؛ السيرفر يعتمد على بياناته)
DateMutations.Attribute = SharedConfig.Mutations.Attribute
DateMutations.RainbowTag = SharedConfig.Mutations.RainbowTag

-- ترتيب الفحص عند السحب العشوائي (الأندر أولاً)
DateMutations.Order = { "Rainbow", "Gold" }

DateMutations.Types = {
	Gold = {
		id          = "Gold",
		displayName = "قولد",
		chance      = 1,     -- نسبة مئوية (التحديث السابع: كانت 15)
		multiplier  = 1.5,
		toolSuffix  = " (قولد)",
		saveSuffix  = "_gold",  -- مفتاح الحفظ = مفتاح التمر + هذا (لا تغيّره بعد النشر)
		color       = Color3.fromRGB(255, 196, 40),
		material    = Enum.Material.Foil,
		reflectance = 0.15,
		sparkle     = { color = Color3.fromRGB(255, 225, 120), rate = 4 },
		light       = { color = Color3.fromRGB(255, 200, 80), brightness = 0.8, range = 5 },
	},
	Rainbow = {
		id          = "Rainbow",
		displayName = "رينبو",
		chance      = 0.5,   -- (التحديث السابع: كانت 5)
		multiplier  = 5,
		toolSuffix  = " (رينبو)",
		saveSuffix  = "_rainbow",
		color       = Color3.fromRGB(255, 80, 80), -- لون البداية فقط (العميل يغيّره باستمرار)
		material    = Enum.Material.SmoothPlastic,
		reflectance = 0.05,
		sparkle     = { rainbow = true, rate = 3 },
		light       = nil,
	},
}

-- حالة التشغيل (تتحكم بها لوحة الأونر للسيرفر الحالي فقط)
DateMutations.Enabled = true

local random = Random.new()

------------------------------------------------------------------
-- السحب العشوائي (السيرفر فقط)
------------------------------------------------------------------
function DateMutations.roll()
	if not DateMutations.Enabled then
		return nil
	end
	local value = random:NextNumber() * 100
	local cumulative = 0
	for _, id in ipairs(DateMutations.Order) do
		local def = DateMutations.Types[id]
		cumulative += math.max(0, def.chance)
		if value < cumulative then
			return id
		end
	end
	return nil
end

-- قيمة محفوظة → تطوير صالح أو nil (تمر عادي)
function DateMutations.sanitize(value)
	if type(value) == "string" and DateMutations.Types[value] then
		return value
	end
	return nil
end

function DateMutations.get(id)
	return id and DateMutations.Types[id] or nil
end

function DateMutations.getMultiplier(id)
	local def = DateMutations.get(id)
	return def and def.multiplier or 1
end

function DateMutations.getDisplayName(id)
	local def = DateMutations.get(id)
	return def and def.displayName or "عادي"
end

------------------------------------------------------------------
-- الاحتمالات (لوحة الأونر). المجموع لا يتجاوز 100%.
------------------------------------------------------------------
function DateMutations.setChance(id, percent)
	local def = DateMutations.Types[id]
	percent = tonumber(percent)
	if not def or not percent or percent ~= percent then
		return false, "قيمة غير صالحة"
	end
	percent = math.clamp(percent, 0, 100)
	local others = 0
	for otherId, other in pairs(DateMutations.Types) do
		if otherId ~= id then
			others += other.chance
		end
	end
	if others + percent > 100 then
		return false, "مجموع الاحتمالات لا يمكن أن يتجاوز 100%"
	end
	def.chance = percent
	return true
end

function DateMutations.setEnabled(enabled)
	DateMutations.Enabled = enabled == true
end

------------------------------------------------------------------
-- أسماء الأدوات ومفاتيح الحفظ
------------------------------------------------------------------
function DateMutations.getToolName(typeDef, id)
	local def = DateMutations.get(id)
	if not typeDef or type(typeDef.dateTool) ~= "string" then
		return nil
	end
	if not def then
		return typeDef.dateTool
	end
	return typeDef.dateTool .. def.toolSuffix
end

function DateMutations.getSaveKey(typeDef, id)
	local def = DateMutations.get(id)
	if not def then
		return typeDef.dateKey
	end
	return typeDef.dateKey .. def.saveSuffix
end

-- اسم أداة → نوع النخلة + التطوير (للبيع). يعيد nil إذا لم تكن أداة تمر.
local byToolName = {}
for _, typeDef in ipairs(PalmTypes.getPlantable()) do
	byToolName[typeDef.dateTool] = { def = typeDef, mutation = nil }
	for id in pairs(DateMutations.Types) do
		byToolName[DateMutations.getToolName(typeDef, id)] = { def = typeDef, mutation = id }
	end
end

function DateMutations.parseDateTool(toolName)
	local entry = byToolName[toolName]
	if entry then
		return entry.def, entry.mutation
	end
	return nil, nil
end

------------------------------------------------------------------
-- المظهر (يُطبَّق في السيرفر على موديل التمر في العالم وعلى الأداة)
------------------------------------------------------------------
local function isVisiblePart(part)
	return part:IsA("BasePart") and part.Transparency < 1
end

local function makeSparkle(parent, settings)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "PF_MutationSparkle"
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Rate = settings.rate or 3
	emitter.Lifetime = NumberRange.new(0.6, 1)
	emitter.Speed = NumberRange.new(0.3, 0.8)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	if settings.rainbow then
		emitter.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
			ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 80)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 255, 120)),
			ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 160, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 90, 255)),
		})
	else
		emitter.Color = ColorSequence.new(settings.color)
	end
	emitter.Parent = parent
	return emitter
end

-- root: موديل التمر أو الأداة. يغيّر النسخة فقط (وليس القالب في ServerStorage).
function DateMutations.applyVisual(root, id)
	local def = DateMutations.get(id)
	if not root or not def then
		return
	end
	root:SetAttribute(DateMutations.Attribute, def.id)

	local largest, largestSize = nil, -1
	for _, descendant in ipairs(root:GetDescendants()) do
		if isVisiblePart(descendant) then
			descendant.Color = def.color
			descendant.Material = def.material
			descendant.Reflectance = def.reflectance
			if descendant:IsA("MeshPart") then
				-- النسيج يغطي اللون، فنزيله حتى يظهر لون التطوير
				descendant.TextureID = ""
			end
			local size = descendant.Size.X * descendant.Size.Y * descendant.Size.Z
			if size > largestSize then
				largest, largestSize = descendant, size
			end
		elseif descendant:IsA("SpecialMesh") then
			descendant.TextureId = ""
		elseif descendant:IsA("SurfaceAppearance") then
			descendant:Destroy()
		end
	end

	if largest then
		if def.sparkle then
			makeSparkle(largest, def.sparkle)
		end
		if def.light then
			local light = Instance.new("PointLight")
			light.Name = "PF_MutationLight"
			light.Color = def.light.color
			light.Brightness = def.light.brightness
			light.Range = def.light.range
			light.Shadows = false
			light.Parent = largest
		end
	end

	if def.id == "Rainbow" then
		CollectionService:AddTag(root, DateMutations.RainbowTag)
	end

	if root:IsA("Tool") then
		root.ToolTip = ("%s ×%s"):format(def.displayName, tostring(def.multiplier))
	end
end

return DateMutations
```

---

## 7. PalmTypes (معدّل)
📍 `ServerScriptService > Modules > PalmTypes` **(ModuleScript)**

```lua
--[[
	PalmTypes  (ModuleScript)
	المكان: ServerScriptService > Modules > PalmTypes

	المصدر الوحيد لأنواع النخيل. كل نوع يحدد:
		id               معرّف ثابت يُحفظ في DataStore (لا تغيّره بعد النشر)
		displayName      الاسم الظاهر
		seedTool         اسم أداة البذرة في ServerStorage
		dateTool         اسم أداة التمر في ServerStorage
		palmModel        موديل النخلة في ServerStorage
		dateStages       موديلات مراحل التمر الثلاث بالترتيب
		growthTime       مدة نمو النخلة بالكامل (min / max بالثواني)
		dateStageTime    مدة الانتقال بين كل مرحلة تمر وأخرى (min / max)
		newDateTime      الانتظار بعد نضج حبة (أو جمعها) قبل ظهور حبة جديدة بالمرحلة الأولى
		firstDateDelay   الانتظار بعد اكتمال النخلة قبل أول حبة
		maxDates         الحد الأقصى لحبات التمر في نفس الوقت
		dateAttachParts  أسماء البارتات التي يظهر عليها التمر (nil = القائمة الافتراضية)
		sellPrice        سعر بيع حبة التمر (min / max، عدد صحيح عشوائي لكل حبة)
		seedKey/dateKey  مفاتيح الحفظ داخل inventory (لا تغيّرها بعد النشر)

	نوع "غير مكتمل": إذا لم تُحدَّد palmModel أو dateStages أو dateTool يبقى النوع
	موجوداً (بذرته تُعطى وتُحفظ)، لكن لا يمكن زراعته حتى تُكتب أسماء عناصره.

	لإضافة نوع جديد مستقبلاً: أضف جدولاً جديداً في PalmTypes.List فقط
	(ثم أضفه للمتجر من ShopConfig إن أردت بيعه). لا حاجة لتعديل أي نظام آخر.

	أوقات التحديث الخامس:
		• الأصيلة: النخلة 60-70 ث، التمر بالكامل 30 ث = 10 ث حتى تظهر الحبة (newDateTime)
		  + 10 ث من المرحلة 1 إلى 2 + 10 ث من المرحلة 2 إلى 3.
		• باقي الأنواع: أوقات النخلة ومراحل التمر = الأوقات السابقة × 0.8 (أقل بـ 20%).
	أسعار البيع = الأسعار السابقة × 1.05 مقرّبة لأقرب عدد صحيح.
]]

local PalmTypes = {}

-- النوع المستخدم للبيانات القديمة التي لا تحتوي نوعاً (قبل التحديث الرابع)
PalmTypes.DefaultTypeId = "Asil"

-- أماكن ظهور التمر الافتراضية (تُستخدم لأي نوع لا يحدد قائمته الخاصة)
PalmTypes.DefaultDateAttachParts = {
	"221", "168", "196", "170", "153", "181", "182", "210",
	"129", "158", "211", "160", "186", "189", "161", "166",
}

PalmTypes.List = {
	{
		id             = "Asil",
		displayName    = "النخلة الأصيلة",
		seedTool       = "النخلة الاصيلة",
		dateTool       = "تمر نخلة الاصيل",
		palmModel      = "Palm1",
		dateStages     = { "Palm11", "Palm12", "Palm13" },
		growthTime     = { min = 60,  max = 70 },   -- كان 90-120
		dateStageTime  = { min = 10,  max = 10 },   -- كان 20-30
		newDateTime    = { min = 10,  max = 10 },   -- كان 30-40 (حتى يكون التمر بالكامل 30 ث)
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 11,  max = 16 },   -- كان 12-17 (-5% التحديث السابع)
		seedKey        = "saplings", -- نفس مفتاح النسخ السابقة (توافق مع البيانات القديمة)
		dateKey        = "dates",    -- نفس مفتاح النسخ السابقة
	},
	{
		id             = "Nafud",
		displayName    = "نخلة النفود",
		seedTool       = "نخلة النفود",
		dateTool       = "تمر نخلة النفود",
		palmModel      = "Palm2",
		dateStages     = { "Palm21", "Palm22", "Palm23" },
		growthTime     = { min = 128, max = 144 },  -- كان 160-180 (-20%)
		dateStageTime  = { min = 36,  max = 40 },   -- كان 45-50 (-20%)
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 32,  max = 53 },   -- كان 34-56 (-5% التحديث السابع)
		seedKey        = "seed_Nafud",
		dateKey        = "dates_Nafud",
	},
	{
		id             = "Shamikha",
		displayName    = "النخلة الشامخة",
		seedTool       = "النخلة الشامخة",
		dateTool       = "تمر النخلة الشامخة",
		palmModel      = "Palm3",
		dateStages     = { "Palm31", "Palm32", "Palm33" },
		growthTime     = { min = 200, max = 240 },  -- كان 250-300 (-20%)
		dateStageTime  = { min = 48,  max = 56 },   -- كان 60-70 (-20%)
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 158, max = 210 },  -- كان 166-221 (-5% التحديث السابع)
		seedKey        = "seed_Shamikha",
		dateKey        = "dates_Shamikha",
	},
	{
		id             = "Wadiah",
		displayName    = "نخلة الوديعة",
		seedTool       = "نخلة الوديعة",
		dateTool       = "تمر نخلة الوديعة",
		palmModel      = "Palm4",
		dateStages     = { "Palm41", "Palm42", "Palm43" },
		growthTime     = { min = 520, max = 640 },  -- كان 650-800 (-20%)
		dateStageTime  = { min = 64,  max = 80 },   -- كان 80-100 (-20%)
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 733, max = 1310 }, -- كان 772-1379 (-5% التحديث السابع)
		seedKey        = "seed_Wadiah",
		dateKey        = "dates_Wadiah",
	},
	{
		id             = "Tibr",
		displayName    = "نخلة التبر",
		seedTool       = "نخلة التبر",
		dateTool       = "تمر نخلة التبر",
		palmModel      = "Palm5",
		dateStages     = { "Palm51", "Palm52", "Palm53" },
		growthTime     = { min = 1200, max = 1600 }, -- كان 1500-2000 (-20%)
		dateStageTime  = { min = 96,  max = 104 },   -- كان 120-130 (-20%)
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		dateAttachParts = nil,
		sellPrice      = { min = 3666, max = 7856 }, -- كان 3859-8269 (-5% التحديث السابع)
		seedKey        = "seed_Tibr",
		dateKey        = "dates_Tibr",
	},
	{
		-- النوع السادس: نخلة العود (مكافأة المهمة السرية، لا تُباع في المتجر).
		-- أداة التمر "تمر نخلة العود": إذا لم تكن موجودة في ServerStorage تُستخدم أداة
		-- "تمر نخلة التبر" كقالب وتُعطى باسم "تمر نخلة العود" (Config.ToolTemplateAliases).
		-- أماكن التمر: القائمة الخاصة أدناه (التحديث السابع). إذا لم يوجد أي بارت منها
		-- داخل Palm6 يختار DateService تلقائياً البارتات المرقمة في أعلى النخلة.
		id             = "Oud",
		displayName    = "نخلة العود",
		seedTool       = "نخلة العود",
		dateTool       = "تمر نخلة العود",
		palmModel      = "Palm6",
		dateStages     = { "Palm61", "Palm62", "Palm63" },
		growthTime     = { min = 1500, max = 1800 }, -- 25 - 30 دقيقة (أعلى نوع)
		dateStageTime  = { min = 100, max = 120 },
		newDateTime    = { min = 30,  max = 40 },
		firstDateDelay = 7,
		maxDates       = 5,
		-- أماكن تمر نخلة العود فقط (أرقام البارتات داخل Palm6)
		dateAttachParts = {
			"729", "798", "658", "727", "656", "654", "795", "722",
			"653", "650", "721", "718", "649", "716", "787", "647",
		},
		sellPrice      = { min = 8978, max = 14963 }, -- كان 9450-15750 (-5% التحديث السابع)
		seedKey        = "seed_Oud",
		dateKey        = "dates_Oud",
	},
}

------------------------------------------------------------------
-- الفهارس (تُبنى مرة واحدة)
------------------------------------------------------------------
local byId, bySeedTool, byDateTool = {}, {}, {}

local function isRange(range)
	return type(range) == "table" and type(range.min) == "number" and type(range.max) == "number"
end

-- هل النوع مكتمل ويمكن زراعته؟
function PalmTypes.isPlantable(def)
	return def ~= nil
		and type(def.palmModel) == "string"
		and type(def.dateStages) == "table" and #def.dateStages >= 1
		and type(def.dateTool) == "string"
		and isRange(def.growthTime)
		and isRange(def.dateStageTime)
		and isRange(def.newDateTime)
		and isRange(def.sellPrice)
end

for order, def in ipairs(PalmTypes.List) do
	def.order = order
	assert(not byId[def.id], "[PalmTypes] معرّف مكرر: " .. tostring(def.id))
	assert(type(def.seedTool) == "string", "[PalmTypes] لا توجد بذرة للنوع " .. tostring(def.id))
	byId[def.id] = def
	bySeedTool[def.seedTool] = def
	if PalmTypes.isPlantable(def) then
		byDateTool[def.dateTool] = def
	end
end

------------------------------------------------------------------
-- واجهة الاستخدام
------------------------------------------------------------------
function PalmTypes.get(typeId)
	return byId[typeId]
end

function PalmTypes.getDefault()
	return byId[PalmTypes.DefaultTypeId] or PalmTypes.List[1]
end

-- النوع من معرّف محفوظ (أي قيمة غير معروفة أو نوع غير مكتمل تعود للنوع الافتراضي)
function PalmTypes.resolve(typeId)
	local def = type(typeId) == "string" and byId[typeId] or nil
	if def and PalmTypes.isPlantable(def) then
		return def
	end
	return PalmTypes.getDefault()
end

function PalmTypes.getBySeedTool(toolName)
	return bySeedTool[toolName]
end

function PalmTypes.getByDateTool(toolName)
	return byDateTool[toolName]
end

-- الأنواع المكتملة فقط (للأنظمة التي تحتاج الموديلات والأوقات)
function PalmTypes.getPlantable()
	local list = {}
	for _, def in ipairs(PalmTypes.List) do
		if PalmTypes.isPlantable(def) then
			table.insert(list, def)
		end
	end
	return list
end

function PalmTypes.getAttachParts(def)
	return def.dateAttachParts or PalmTypes.DefaultDateAttachParts
end

function PalmTypes.getFinalStage(def)
	return #def.dateStages
end

function PalmTypes.randomIn(range)
	return range.min + math.random() * (range.max - range.min)
end

return PalmTypes
```

---

## 8. OwnerConfig (معدّل)
📍 `ServerScriptService > Modules > OwnerConfig` **(ModuleScript)**

```lua
--[[
	OwnerConfig  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > OwnerConfig

	إعدادات لوحة تحكم الأونر وصلاحياتها (السيرفر فقط، لا يصل للاعبين):
		• OwnerUsernames : اسم حساب الأونر. السيرفر يحوّله إلى UserId الحقيقي من Roblox
		  (Players:GetUserIdFromNameAsync) عند التشغيل، والتحقق في كل طلب يتم بالـ UserId فقط.
		• OwnerUserIds   : UserId ثابت (اختياري). إذا كتبته هنا يُعتمد مباشرة بدون أي بحث،
		  وهو الأفضل لأنه لا يتأثر بتغيير اسم الحساب.
		• Sections : أقسام اللوحة والأوامر. الواجهة تُبنى تلقائياً من هذا الجدول،
		  وكل أمر له دالة تنفيذ بنفس الاسم في OwnerPanelService (Handlers).

	لإضافة صلاحية جديدة مستقبلاً:
		1) أضف عنصراً في القسم المناسب هنا (id, title, params ...).
		2) أضف دالة بنفس الـ id في Handlers داخل OwnerPanelService.
	لا حاجة لتعديل الواجهة.

	أنواع الحقول (params.type):
		"players"  لاعب من القائمة أو "جميع اللاعبين" (أو UserId مكتوب يدوياً)
		"player"   لاعب واحد من القائمة (أو UserId مكتوب يدوياً)
		"palmType" نوع نخلة/بذرة       "shopItem" بذرة من المتجر
		"number"   رقم (min / max / integer)      "bool" تشغيل / إيقاف
	sensitive = true : تأكيد قبل التنفيذ (في الواجهة، والسيرفر يرفض الطلب بدون تأكيد).
]]

local OwnerConfig = {}

OwnerConfig.OwnerUsernames = { "poxacot" }
OwnerConfig.OwnerUserIds = {}

-- الحماية
OwnerConfig.RateLimit = { maxRequests = 10, window = 5 } -- أقصى 10 طلبات كل 5 ثوانٍ
OwnerConfig.DefaultActionCooldown = 0.75                 -- منع تنفيذ نفس الأمر مرتين بالخطأ
OwnerConfig.ResolveRetryDelay = 30                       -- إعادة محاولة معرفة UserId إذا فشلت

-- السجل
OwnerConfig.Log = {
	StoreName   = "PalmFarmAdminLog_v1", -- DataStore خاص بسجل العمليات
	Key         = "log",
	MaxEntries  = 300,  -- آخر 300 عملية محفوظة
	FlushInterval = 30, -- حفظ السجل كل 30 ثانية (إذا كانت هناك عمليات جديدة)
}

-- واجهة اللوحة (يُنسخ LocalScript من ServerStorage للأونر فقط)
OwnerConfig.ClientScriptName = "OwnerPanelClient" -- LocalScript داخل ServerStorage
OwnerConfig.ScreenGuiName    = "OwnerPanelGui"

OwnerConfig.Sections = {
	{
		id = "players", title = "إدارة اللاعبين",
		actions = {
			{ id = "listPlayers", title = "عرض اللاعبين في السيرفر", params = {} },
			{ id = "giveSeed", title = "إعطاء بذور", params = {
				{ name = "target", type = "players", label = "اللاعب" },
				{ name = "palmType", type = "palmType", label = "نوع البذرة" },
				{ name = "amount", type = "number", label = "الكمية", min = 1, max = 100, integer = true, default = 1 },
			} },
			{ id = "giveMoney", title = "إعطاء فلوس", params = {
				{ name = "target", type = "players", label = "اللاعب" },
				{ name = "amount", type = "number", label = "المبلغ", min = 1, max = 1e12, integer = true, default = 1000 },
			} },
			{ id = "takeMoney", title = "خصم فلوس", sensitive = true, params = {
				{ name = "target", type = "player", label = "اللاعب" },
				{ name = "amount", type = "number", label = "المبلغ", min = 1, max = 1e15, integer = true, default = 1000 },
			} },
			{ id = "multiplyMoney", title = "مضاعفة أموال لاعب / الجميع", sensitive = true, params = {
				{ name = "target", type = "players", label = "اللاعب" },
				{ name = "factor", type = "number", label = "المضاعف", min = 2, max = 10, integer = true, default = 2 },
			} },
		},
	},
	{
		id = "shop", title = "إدارة المتجر",
		actions = {
			{ id = "shopState", title = "عرض المخزون الحالي", params = {} },
			{ id = "shopRestock", title = "تجديد المخزون فوراً", params = {} },
			{ id = "shopReset", title = "إعادة تعيين المخزون (تصفير)", sensitive = true, params = {} },
			{ id = "shopFillAll", title = "جعل كل البذور متوفرة", params = {} },
			{ id = "shopSetStock", title = "تحديد مخزون بذرة", params = {
				{ name = "item", type = "shopItem", label = "البذرة" },
				{ name = "amount", type = "number", label = "الكمية", min = 0, max = 9999, integer = true, default = 5 },
			} },
			{ id = "shopAddStock", title = "إضافة كمية للمخزون", params = {
				{ name = "item", type = "shopItem", label = "البذرة" },
				{ name = "amount", type = "number", label = "الكمية", min = 1, max = 9999, integer = true, default = 5 },
			} },
			{ id = "shopSetChance", title = "احتمال ظهور بذرة (%)", params = {
				{ name = "item", type = "shopItem", label = "البذرة" },
				{ name = "chance", type = "number", label = "الاحتمال %", min = 0, max = 100, default = 50 },
			} },
			{ id = "shopSetNextRestock", title = "وقت التجديد القادم", params = {
				{ name = "seconds", type = "number", label = "بعد (ثانية)", min = 1, max = 86400, integer = true, default = 60 },
			} },
		},
	},
	{
		id = "boost", title = "مضاعفة الأموال",
		actions = {
			{ id = "boostStatus", title = "حالة المضاعف", params = {} },
			{ id = "boostStart", title = "تشغيل مضاعف ×2 للأموال", params = {
				{ name = "minutes", type = "number", label = "المدة (دقيقة)", min = 1, max = 1440, integer = true, default = 30 },
			} },
			{ id = "boostStop", title = "إيقاف المضاعف", params = {} },
		},
	},
	{
		id = "palms", title = "النخيل والبذور",
		actions = {
			{ id = "giveOudSeeds", title = "إعطاء بذور العود", params = {
				{ name = "target", type = "players", label = "اللاعب" },
				{ name = "amount", type = "number", label = "الكمية", min = 1, max = 100, integer = true, default = 1 },
			} },
			{ id = "listPalms", title = "عرض نخلات لاعب", params = {
				{ name = "target", type = "player", label = "اللاعب" },
			} },
			{ id = "removePalm", title = "حذف نخلة لاعب", sensitive = true, params = {
				{ name = "target", type = "player", label = "اللاعب" },
				{ name = "plantId", type = "number", label = "رقم النخلة", min = 1, max = 1e9, integer = true, default = 1 },
			} },
			{ id = "setGrowthSpeed", title = "سرعة نمو النخيل والتمر", params = {
				{ name = "speed", type = "number", label = "السرعة (1 = طبيعي)", min = 0.25, max = 20, default = 1 },
			} },
			{ id = "mutationStatus", title = "حالة تطويرات التمر", params = {} },
			{ id = "setMutationChances", title = "احتمالات قولد ورينبو (%)", params = {
				{ name = "gold", type = "number", label = "قولد %", min = 0, max = 100, default = 1 },
				{ name = "rainbow", type = "number", label = "رينبو %", min = 0, max = 100, default = 0.5 },
			} },
			{ id = "setMutationsEnabled", title = "تشغيل / إيقاف التطويرات", params = {
				{ name = "enabled", type = "bool", label = "مفعّلة", default = true },
			} },
		},
	},
	{
		id = "missions", title = "إدارة المهام",
		actions = {
			{ id = "missionStatus", title = "حالة المهمة السرية", params = {
				{ name = "target", type = "player", label = "اللاعب" },
			} },
			{ id = "missionReset", title = "إعادة تعيين المهمة", sensitive = true, params = {
				{ name = "target", type = "player", label = "اللاعب" },
			} },
			{ id = "missionComplete", title = "إكمال المهمة", sensitive = true, params = {
				{ name = "target", type = "player", label = "اللاعب" },
				{ name = "giveReward", type = "bool", label = "إعطاء المكافأة", default = true },
			} },
			{ id = "missionGiveReward", title = "إعطاء مكافأة المهمة", params = {
				{ name = "target", type = "player", label = "اللاعب" },
				{ name = "amount", type = "number", label = "عدد البذور", min = 1, max = 100, integer = true, default = 1 },
			} },
			{ id = "fanMissionStatus", title = "حالة مهمة MhmtMj8", params = {
				{ name = "target", type = "player", label = "اللاعب" },
			} },
			{ id = "fanMissionReset", title = "إعادة تعيين مهمة MhmtMj8", sensitive = true, params = {
				{ name = "target", type = "player", label = "اللاعب" },
			} },
			{ id = "fanMissionComplete", title = "إكمال مهمة MhmtMj8 (يستلم البذرة من الزر)", sensitive = true, params = {
				{ name = "target", type = "player", label = "اللاعب" },
			} },
		},
	},
	{
		id = "general", title = "الإدارة العامة",
		actions = {
			{ id = "viewLogs", title = "سجل العمليات الإدارية", params = {
				{ name = "count", type = "number", label = "عدد العمليات", min = 5, max = 100, integer = true, default = 25 },
			} },
		},
	},
}

return OwnerConfig
```

---

## 9. OwnerPanelService (معدّل)
📍 `ServerScriptService > Modules > OwnerPanelService` **(ModuleScript)**

```lua
--[[
	OwnerPanelService  (ModuleScript)  ← جديد
	المكان: ServerScriptService > Modules > OwnerPanelService

	لوحة تحكم الأونر (الصلاحيات والإعدادات في OwnerConfig):
		• الأونر = UserId الحقيقي لحساب poxacot (يُحسب من Roblox عند التشغيل، أو من
		  OwnerConfig.OwnerUserIds إن كُتب). لا يُعتمد على الاسم في التحقق.
		• واجهة اللوحة (LocalScript "OwnerPanelClient" داخل ServerStorage) تُنسخ إلى
		  PlayerGui الخاص بالأونر فقط، فلا تصل لأي لاعب آخر ولا يرى زر فتحها.
		• كل الأوامر عبر RemoteFunction "OwnerRequest"، والسيرفر في كل طلب:
			1) يتحقق أن UserId هو الأونر، ويرفض أي لاعب آخر (ويسجّل المحاولة).
			2) Rate Limiting عام + تهدئة لكل أمر (منع التكرار بالخطأ).
			3) يتحقق من كل قيمة (النوع، الحدود، اللاعب موجود وبياناته محمّلة).
			4) الأوامر الحساسة تُرفض بدون تأكيد صريح.
			5) ينفّذ عبر أنظمة اللعبة الحالية (MoneyService, InventoryService, ShopService ...)
			6) يسجّل العملية في سجل خاص (DataStore) مع اسم الأونر واللاعب والوقت.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local OwnerConfig = require(script.Parent.OwnerConfig)
local Remotes = require(script.Parent.Remotes)
local PalmTypes = require(script.Parent.PalmTypes)
local DateMutations = require(script.Parent.DateMutations)
local LiveSettings = require(script.Parent.LiveSettings)
local MissionConfig = require(script.Parent.MissionConfig)
local PlantRegistry = require(script.Parent.PlantRegistry)
local DataService = require(script.Parent.DataService)
local MoneyService = require(script.Parent.MoneyService)
local InventoryService = require(script.Parent.InventoryService)
local ShopService = require(script.Parent.ShopService)
local ShovelService = require(script.Parent.ShovelService)
local SecretMissionService = require(script.Parent.SecretMissionService)
local FanMissionService = require(script.Parent.FanMissionService)
local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local RemoteNames = require(SharedModules:WaitForChild("RemoteNames"))
local NumberFormat = require(SharedModules:WaitForChild("NumberFormat"))

local OwnerPanelService = {}

local ownerIds = {}         -- [userId] = true
local unresolved = {}       -- أسماء لم يُعرف UserId لها بعد
local requestTimes = {}     -- [userId] = { os.clock() ... } (Rate Limiting)
local actionTimes = {}      -- [userId] = { [actionId] = os.clock() }
local deniedLogged = {}     -- [userId] = آخر وقت تسجيل محاولة مرفوضة

local actionsById = {}
for _, section in ipairs(OwnerConfig.Sections) do
	for _, action in ipairs(section.actions) do
		actionsById[action.id] = action
	end
end

------------------------------------------------------------------
-- معرفة الأونر (UserId فقط)
------------------------------------------------------------------
for _, id in ipairs(OwnerConfig.OwnerUserIds) do
	if type(id) == "number" and id > 0 then
		ownerIds[id] = true
	end
end
for _, name in ipairs(OwnerConfig.OwnerUsernames) do
	table.insert(unresolved, name)
end

function OwnerPanelService.isOwner(player)
	return player ~= nil and ownerIds[player.UserId] == true
end

------------------------------------------------------------------
-- سجل العمليات
------------------------------------------------------------------
local logEntries = {}   -- الأحدث في النهاية
local pendingLog = {}   -- عمليات لم تُحفظ في DataStore بعد
local logStore

local function addLog(owner, actionId, targetText, details)
	local entry = {
		t       = os.time(),
		owner   = owner and owner.Name or "?",
		ownerId = owner and owner.UserId or 0,
		action  = actionId,
		target  = targetText or "-",
		details = details or "",
	}
	table.insert(logEntries, entry)
	while #logEntries > OwnerConfig.Log.MaxEntries do
		table.remove(logEntries, 1)
	end
	table.insert(pendingLog, entry)
	print(("[OwnerPanel] %s → %s | %s | %s"):format(entry.owner, actionId, entry.target, entry.details))
end

local function flushLog()
	if not logStore or #pendingLog == 0 then
		return
	end
	local batch = pendingLog
	pendingLog = {}
	local ok, err = pcall(function()
		logStore:UpdateAsync(OwnerConfig.Log.Key, function(old)
			local list = type(old) == "table" and old or {}
			for _, entry in ipairs(batch) do
				table.insert(list, entry)
			end
			while #list > OwnerConfig.Log.MaxEntries do
				table.remove(list, 1)
			end
			return list
		end)
	end)
	if not ok then
		warn("[OwnerPanel] فشل حفظ السجل: " .. tostring(err))
		-- نعيدها للمحاولة القادمة
		for index = #batch, 1, -1 do
			table.insert(pendingLog, 1, batch[index])
		end
	end
end

local function loadLog()
	local ok, result = pcall(function()
		return logStore:GetAsync(OwnerConfig.Log.Key)
	end)
	if ok and type(result) == "table" then
		local merged = {}
		for _, entry in ipairs(result) do
			if type(entry) == "table" then
				table.insert(merged, entry)
			end
		end
		for _, entry in ipairs(logEntries) do
			table.insert(merged, entry)
		end
		logEntries = merged
		while #logEntries > OwnerConfig.Log.MaxEntries do
			table.remove(logEntries, 1)
		end
	elseif not ok then
		warn("[OwnerPanel] تعذّر تحميل السجل: " .. tostring(result))
	end
end

------------------------------------------------------------------
-- أدوات مساعدة
------------------------------------------------------------------
local function fmt(n)
	return NumberFormat.abbreviate(n)
end

local function formatDuration(seconds)
	seconds = math.max(0, math.floor(seconds))
	local h = math.floor(seconds / 3600)
	local m = math.floor((seconds % 3600) / 60)
	local s = seconds % 60
	if h > 0 then
		return ("%d:%02d:%02d"):format(h, m, s)
	end
	return ("%d:%02d"):format(m, s)
end

local function playerLabel(player)
	return ("%s (%d)"):format(player.Name, player.UserId)
end

local function targetsLabel(list, isAll)
	if isAll then
		return ("جميع اللاعبين (%d)"):format(#list)
	end
	local names = {}
	for _, player in ipairs(list) do
		table.insert(names, playerLabel(player))
	end
	return table.concat(names, ", ")
end

local function readyPlayer(userId)
	local player = Players:GetPlayerByUserId(userId)
	if player and DataService.isReady(player) then
		return player
	end
	return nil
end

local missionStatusNames = { none = "لم تبدأ", active = "نشطة", completed = "مكتملة" }

------------------------------------------------------------------
-- التحقق من القيم القادمة من الواجهة (لا نثق بأي قيمة)
------------------------------------------------------------------
local function validateParam(spec, value)
	local kind = spec.type
	if kind == "players" or kind == "player" then
		if kind == "players" and value == "all" then
			local list = {}
			for _, player in ipairs(Players:GetPlayers()) do
				if DataService.isReady(player) then
					table.insert(list, player)
				end
			end
			if #list == 0 then
				return nil, "لا يوجد لاعبون جاهزون"
			end
			return { list = list, all = true }
		end
		local userId = tonumber(value)
		if not userId or userId ~= userId or userId % 1 ~= 0 or userId <= 0 then
			return nil, "اختر لاعباً صحيحاً (" .. spec.label .. ")"
		end
		local player = readyPlayer(userId)
		if not player then
			return nil, "اللاعب غير موجود في السيرفر أو بياناته غير محمّلة"
		end
		if kind == "player" then
			return player
		end
		return { list = { player }, all = false }

	elseif kind == "palmType" then
		local def = type(value) == "string" and PalmTypes.get(value) or nil
		if not def then
			return nil, "نوع البذرة غير صالح"
		end
		return def

	elseif kind == "shopItem" then
		local index = tonumber(value)
		local valid = false
		for _, option in ipairs(ShopService.getItemOptions()) do
			if option.value == index then valid = true end
		end
		if not valid then
			return nil, "البذرة غير صالحة"
		end
		return index

	elseif kind == "number" then
		local number = tonumber(value)
		if not number or number ~= number or number == math.huge or number == -math.huge then
			return nil, spec.label .. ": أدخل رقماً صحيحاً"
		end
		if spec.integer and number % 1 ~= 0 then
			return nil, spec.label .. ": يجب أن يكون عدداً صحيحاً"
		end
		if (spec.min and number < spec.min) or (spec.max and number > spec.max) then
			return nil, ("%s: يجب أن يكون بين %s و %s"):format(spec.label, tostring(spec.min), tostring(spec.max))
		end
		return number

	elseif kind == "bool" then
		if type(value) ~= "boolean" then
			return nil, spec.label .. ": قيمة غير صالحة"
		end
		return value
	end
	return nil, "نوع حقل غير معروف"
end

------------------------------------------------------------------
-- تنفيذ الأوامر
-- كل دالة: (owner, p) → ok, message, text(اختياري), logTarget, logDetails
-- readOnly = true: أوامر عرض فقط (لا تُسجَّل)
------------------------------------------------------------------
local Handlers = {}
local ReadOnly = {
	listPlayers = true, shopState = true, boostStatus = true, mutationStatus = true,
	listPalms = true, missionStatus = true, viewLogs = true, fanMissionStatus = true,
}

-- إدارة اللاعبين ---------------------------------------------------
Handlers.listPlayers = function()
	local lines = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local status = SecretMissionService.getStatus(player)
		table.insert(lines, ("• %s — UserId %d — فلوس %s — نخلات %d — المهمة: %s%s"):format(
			player.Name, player.UserId, fmt(MoneyService.get(player)),
			PlantRegistry.countPlayerPlants(player.UserId),
			status and (missionStatusNames[status.status] or status.status) or "-",
			DataService.isReady(player) and "" or " (يتم التحميل)"))
	end
	return true, ("اللاعبون في السيرفر: %d"):format(#lines), table.concat(lines, "\n")
end

Handlers.giveSeed = function(_, p)
	local def = p.palmType
	if not InventoryService.hasTemplate(def.seedTool) then
		return false, ("البذرة %s غير موجودة في ServerStorage"):format(def.seedTool)
	end
	local given = 0
	for _, player in ipairs(p.target.list) do
		if InventoryService.giveTool(player, def.seedTool, p.amount) then
			given += 1
			DataService.requestSave(player)
		end
	end
	return given > 0, ("تم إعطاء %d × %s إلى %d لاعب"):format(p.amount, def.seedTool, given), nil,
		targetsLabel(p.target.list, p.target.all), ("%s × %d"):format(def.seedTool, p.amount)
end

Handlers.giveMoney = function(_, p)
	local given = 0
	for _, player in ipairs(p.target.list) do
		-- إضافة مباشرة: أوامر الإدارة لا يطبَّق عليها مضاعف الأموال
		if MoneyService.add(player, p.amount) then
			given += 1
			DataService.requestSave(player)
		end
	end
	return given > 0, ("تم إعطاء %s فلوس إلى %d لاعب"):format(fmt(p.amount), given), nil,
		targetsLabel(p.target.list, p.target.all), fmt(p.amount)
end

Handlers.takeMoney = function(_, p)
	local ok, balance, taken = MoneyService.remove(p.target, p.amount)
	if not ok then
		return false, "تعذّر الخصم"
	end
	DataService.requestSave(p.target)
	return true, ("تم خصم %s من %s (الرصيد الآن %s)"):format(fmt(taken), p.target.Name, fmt(balance)), nil,
		playerLabel(p.target), fmt(taken)
end

Handlers.multiplyMoney = function(_, p)
	local count = 0
	for _, player in ipairs(p.target.list) do
		local balance = MoneyService.get(player)
		local extra = math.min(balance * (p.factor - 1), 1e15)
		if extra >= 1 and MoneyService.add(player, math.floor(extra)) then
			count += 1
			DataService.requestSave(player)
		end
	end
	return true, ("تمت مضاعفة أموال %d لاعب ×%d"):format(count, p.factor), nil,
		targetsLabel(p.target.list, p.target.all), "×" .. p.factor
end

-- المتجر ----------------------------------------------------------
local function shopText()
	local state = ShopService.getState()
	local lines = { ("التجديد القادم بعد: %s"):format(formatDuration(state.nextRestock)) }
	for _, item in ipairs(state.items) do
		table.insert(lines, ("%d) %s — المخزون %d %s — السعر %s — الاحتمال %s%%"):format(
			item.index, item.name, item.stock, item.available and "" or "(غير متوفر)",
			fmt(item.price), tostring(item.chance)))
	end
	return table.concat(lines, "\n")
end

Handlers.shopState = function()
	return true, "المخزون الحالي", shopText()
end

Handlers.shopRestock = function()
	ShopService.restock()
	return true, "تم تجديد المخزون (يظهر الإشعار لكل اللاعبين)", shopText(), "المتجر", "تجديد فوري"
end

Handlers.shopReset = function()
	ShopService.resetStock()
	return true, "تم تصفير مخزون المتجر", shopText(), "المتجر", "تصفير المخزون"
end

Handlers.shopFillAll = function()
	ShopService.fillAll()
	return true, "كل البذور متوفرة الآن", shopText(), "المتجر", "كل البذور متوفرة"
end

Handlers.shopSetStock = function(_, p)
	ShopService.setStock(p.item, p.amount)
	return true, "تم تحديد المخزون", shopText(), "المتجر", ("بذرة %d = %d"):format(p.item, p.amount)
end

Handlers.shopAddStock = function(_, p)
	ShopService.addStock(p.item, p.amount)
	return true, "تمت إضافة الكمية", shopText(), "المتجر", ("بذرة %d + %d"):format(p.item, p.amount)
end

Handlers.shopSetChance = function(_, p)
	ShopService.setChance(p.item, p.chance)
	return true, "تم تغيير الاحتمال (يُطبَّق من التجديد القادم)", shopText(), "المتجر", ("احتمال بذرة %d = %s%%"):format(p.item, tostring(p.chance))
end

Handlers.shopSetNextRestock = function(_, p)
	ShopService.setNextRestockIn(p.seconds)
	return true, ("التجديد القادم بعد %s"):format(formatDuration(p.seconds)), shopText(), "المتجر", ("التجديد بعد %d ث"):format(p.seconds)
end

-- مضاعف الأموال ---------------------------------------------------
local function boostText()
	local info = LiveSettings.getBoostInfo()
	if info.active then
		return ("المضاعف مفعّل ×%s — المتبقي %s"):format(tostring(info.multiplier), formatDuration(info.remaining))
	end
	return "المضاعف متوقف"
end

Handlers.boostStatus = function()
	return true, boostText()
end

Handlers.boostStart = function(_, p)
	LiveSettings.startMoneyBoost(p.minutes, LiveSettings.BoostMultiplier)
	return true, boostText(), nil, "كل السيرفر", ("×%d لمدة %d دقيقة"):format(LiveSettings.BoostMultiplier, p.minutes)
end

Handlers.boostStop = function()
	local wasActive = LiveSettings.stopMoneyBoost()
	return true, wasActive and "تم إيقاف المضاعف" or "المضاعف متوقف بالفعل", nil, "كل السيرفر", "إيقاف المضاعف"
end

-- النخيل والبذور --------------------------------------------------
Handlers.giveOudSeeds = function(owner, p)
	p.palmType = PalmTypes.get(MissionConfig.RewardPalmType)
	if not p.palmType then
		return false, "نوع نخلة العود غير موجود"
	end
	return Handlers.giveSeed(owner, p)
end

local stateNames = { soil = "تربة", growing = "تنمو", complete = "مكتملة" }

Handlers.listPalms = function(_, p)
	local plants = {}
	for _, plant in pairs(PlantRegistry.getPlayerPlants(p.target.UserId)) do
		if plant.alive and not plant.removing then
			table.insert(plants, plant)
		end
	end
	table.sort(plants, function(a, b) return a.id < b.id end)
	local lines = {}
	for _, plant in ipairs(plants) do
		local def = plant.typeDef or PalmTypes.getDefault()
		local mutated = 0
		for _, date in pairs(plant.dates or {}) do
			if date.mutation and not date.collected then mutated += 1 end
		end
		table.insert(lines, ("رقم %d — %s — %s — التمر %d (مطوّر %d)"):format(
			plant.id, def.displayName, stateNames[plant.state] or tostring(plant.state), plant.dateCount or 0, mutated))
	end
	return true, ("نخلات %s: %d"):format(p.target.Name, #plants), #lines > 0 and table.concat(lines, "\n") or "لا توجد نخلات"
end

Handlers.removePalm = function(_, p)
	local ok, message = ShovelService.adminRemovePalm(p.target.UserId, p.plantId)
	return ok, message, nil, playerLabel(p.target), ("نخلة رقم %d"):format(p.plantId)
end

Handlers.setGrowthSpeed = function(_, p)
	local _, speed = LiveSettings.setGrowthSpeed(p.speed)
	return true, ("سرعة النمو الآن ×%s (تُطبَّق على المؤقتات الجديدة)"):format(tostring(speed)), nil, "كل السيرفر", "سرعة ×" .. tostring(speed)
end

local function mutationText()
	local gold, rainbow = DateMutations.Types.Gold, DateMutations.Types.Rainbow
	return table.concat({
		("التطويرات: %s"):format(DateMutations.Enabled and "مفعّلة" or "متوقفة"),
		("قولد: %s%% — السعر ×%s"):format(tostring(gold.chance), tostring(gold.multiplier)),
		("رينبو: %s%% — السعر ×%s"):format(tostring(rainbow.chance), tostring(rainbow.multiplier)),
		("سرعة النمو: ×%s"):format(tostring(LiveSettings.getGrowthSpeed())),
	}, "\n")
end

Handlers.mutationStatus = function()
	return true, "حالة التطويرات", mutationText()
end

Handlers.setMutationChances = function(_, p)
	if p.gold + p.rainbow > 100 then
		return false, "مجموع الاحتمالين لا يمكن أن يتجاوز 100%"
	end
	-- نصفّر أولاً حتى لا يرفض فحص المجموع الترتيب الجديد
	DateMutations.setChance("Gold", 0)
	DateMutations.setChance("Rainbow", 0)
	DateMutations.setChance("Gold", p.gold)
	DateMutations.setChance("Rainbow", p.rainbow)
	return true, "تم تغيير الاحتمالات", mutationText(), "كل السيرفر", ("قولد %s%% / رينبو %s%%"):format(tostring(p.gold), tostring(p.rainbow))
end

Handlers.setMutationsEnabled = function(_, p)
	DateMutations.setEnabled(p.enabled)
	return true, p.enabled and "تم تشغيل التطويرات" or "تم إيقاف التطويرات مؤقتاً", mutationText(), "كل السيرفر", p.enabled and "تشغيل" or "إيقاف"
end

-- المهام ----------------------------------------------------------
local function missionText(player)
	local status = SecretMissionService.getStatus(player)
	if not status then
		return "بيانات المهمة غير محمّلة"
	end
	local function yes(v) return v and "نعم" or "لا" end
	return table.concat({
		("الحالة: %s"):format(missionStatusNames[status.status] or status.status),
		("دفع المبلغ: %s"):format(yes(status.paid)),
		("التقط العود: %s"):format(yes(status.oudPickedUp)),
		("يملك العود الآن: %s"):format(yes(status.ownsOud)),
		("استلم المكافأة: %s"):format(yes(status.rewardGiven)),
	}, "\n")
end

Handlers.missionStatus = function(_, p)
	return true, "المهمة السرية: " .. p.target.Name, missionText(p.target)
end

Handlers.missionReset = function(_, p)
	local ok = SecretMissionService.adminReset(p.target)
	return ok, ok and "تمت إعادة تعيين المهمة" or "تعذّرت إعادة التعيين", ok and missionText(p.target) or nil,
		playerLabel(p.target), "إعادة تعيين المهمة"
end

Handlers.missionComplete = function(_, p)
	local ok, rewarded = SecretMissionService.adminComplete(p.target, p.giveReward)
	if not ok then
		return false, tostring(rewarded)
	end
	return true, rewarded and "تم إكمال المهمة وإعطاء المكافأة" or "تم إكمال المهمة", missionText(p.target),
		playerLabel(p.target), rewarded and "إكمال + مكافأة" or "إكمال"
end

Handlers.missionGiveReward = function(_, p)
	local ok = SecretMissionService.adminGiveReward(p.target, p.amount)
	return ok, ok and ("تم إعطاء %d بذرة مكافأة"):format(p.amount) or "بذرة المكافأة غير موجودة في ServerStorage", nil,
		playerLabel(p.target), ("مكافأة × %d"):format(p.amount)
end

-- مهمة MhmtMj8 ------------------------------------------------------
local fanStatusNames = { none = "لم يقبلها", active = "نشطة", completed = "مكتملة (لم يستلم)", rewarded = "استلم المكافأة" }

local function fanMissionText(player)
	local status = FanMissionService.getStatus(player)
	if not status then
		return "بيانات المهمة غير محمّلة"
	end
	local function yes(v) return v and "نعم" or "لا" end
	return table.concat({
		("الحالة: %s"):format(fanStatusNames[status.status] or status.status),
		("شاهد الواجهة: %s"):format(yes(status.seenGui)),
		("قبل: %s  |  رفض: %s (%d مرة)"):format(yes(status.accepted), yes(status.declined), status.declineCount or 0),
		("ثواني المشي: %.1f"):format(status.walkSeconds or 0),
		("الشخصيات المهزومة: %d  |  الملاحقة الآن: %d"):format(status.defeatedCount or 0, status.activeFans or 0),
		("مكتملة: %s  |  اختفت الشخصيات: %s"):format(yes(status.completed), yes(status.fansVanished)),
		("ضغط للاستلام: %s  |  استلم البذرة: %s"):format(yes(status.rewardClaimed), yes(status.rewardGiven)),
	}, "\n")
end

Handlers.fanMissionStatus = function(_, p)
	return true, "مهمة MhmtMj8: " .. p.target.Name, fanMissionText(p.target)
end

Handlers.fanMissionReset = function(_, p)
	local ok = FanMissionService.adminReset(p.target)
	return ok, ok and "تمت إعادة تعيين مهمة MhmtMj8" or "تعذّرت إعادة التعيين", ok and fanMissionText(p.target) or nil,
		playerLabel(p.target), "إعادة تعيين مهمة MhmtMj8"
end

Handlers.fanMissionComplete = function(_, p)
	local ok = FanMissionService.adminComplete(p.target)
	return ok, ok and "تم إكمال مهمة MhmtMj8 (يستلم البذرة من Mj8Pro)" or "بيانات اللاعب غير محمّلة",
		ok and fanMissionText(p.target) or nil, playerLabel(p.target), "إكمال مهمة MhmtMj8"
end

-- الإدارة العامة ----------------------------------------------------
Handlers.viewLogs = function(_, p)
	local lines = {}
	local first = math.max(1, #logEntries - p.count + 1)
	for index = #logEntries, first, -1 do
		local e = logEntries[index]
		table.insert(lines, ("[%s] %s → %s | %s | %s"):format(
			os.date("!%Y-%m-%d %H:%M", tonumber(e.t) or 0), tostring(e.owner), tostring(e.action),
			tostring(e.target), tostring(e.details)))
	end
	return true, ("آخر %d عملية (التوقيت UTC)"):format(#lines), #lines > 0 and table.concat(lines, "\n") or "السجل فارغ"
end

------------------------------------------------------------------
-- تعريف الواجهة (تُبنى تلقائياً عند الأونر من OwnerConfig)
------------------------------------------------------------------
local function buildDefinitions()
	local palmOptions = {}
	for _, def in ipairs(PalmTypes.List) do
		table.insert(palmOptions, { value = def.id, label = def.displayName })
	end
	local shopOptions = ShopService.getItemOptions()

	local sections = {}
	for _, section in ipairs(OwnerConfig.Sections) do
		local actions = {}
		for _, action in ipairs(section.actions) do
			if Handlers[action.id] then
				local params = {}
				for _, spec in ipairs(action.params or {}) do
					local copy = {
						name = spec.name, type = spec.type, label = spec.label,
						min = spec.min, max = spec.max, integer = spec.integer, default = spec.default,
					}
					if spec.type == "palmType" then
						copy.options = palmOptions
					elseif spec.type == "shopItem" then
						copy.options = shopOptions
					end
					table.insert(params, copy)
				end
				table.insert(actions, { id = action.id, title = action.title, sensitive = action.sensitive == true, params = params })
			else
				warn(("[OwnerPanel] الأمر %s لا يملك دالة تنفيذ في OwnerPanelService"):format(action.id))
			end
		end
		table.insert(sections, { id = section.id, title = section.title, actions = actions })
	end
	return { sections = sections }
end

------------------------------------------------------------------
-- الحماية: Rate Limiting وتهدئة كل أمر
------------------------------------------------------------------
local function passRateLimit(player)
	local now = os.clock()
	local list = requestTimes[player.UserId] or {}
	local fresh = {}
	for _, t in ipairs(list) do
		if now - t < OwnerConfig.RateLimit.window then
			table.insert(fresh, t)
		end
	end
	if #fresh >= OwnerConfig.RateLimit.maxRequests then
		requestTimes[player.UserId] = fresh
		return false
	end
	table.insert(fresh, now)
	requestTimes[player.UserId] = fresh
	return true
end

local function passActionCooldown(player, actionId)
	local now = os.clock()
	local times = actionTimes[player.UserId]
	if not times then
		times = {}
		actionTimes[player.UserId] = times
	end
	local last = times[actionId]
	local cooldown = (actionsById[actionId] and actionsById[actionId].cooldown) or OwnerConfig.DefaultActionCooldown
	if last and now - last < cooldown then
		return false
	end
	times[actionId] = now
	return true
end

------------------------------------------------------------------
-- استقبال الطلب
------------------------------------------------------------------
local function handleRequest(player, request)
	-- 1) الأونر فقط (UserId)
	if not OwnerPanelService.isOwner(player) then
		local now = os.clock()
		if not deniedLogged[player.UserId] or now - deniedLogged[player.UserId] > 10 then
			deniedLogged[player.UserId] = now
			addLog(player, "DENIED", playerLabel(player), "محاولة استخدام لوحة الأونر من غير الأونر")
		end
		return { ok = false, message = "غير مصرح" }
	end

	-- 2) Rate Limiting
	if not passRateLimit(player) then
		return { ok = false, message = "طلبات كثيرة، انتظر لحظة" }
	end

	-- 3) شكل الطلب
	if type(request) ~= "table" or type(request.action) ~= "string" or #request.action > 40 then
		return { ok = false, message = "طلب غير صالح" }
	end

	if request.action == "getDefinitions" then
		return { ok = true, data = buildDefinitions() }
	end

	local action = actionsById[request.action]
	local handler = Handlers[request.action]
	if not action or not handler then
		return { ok = false, message = "أمر غير معروف" }
	end

	-- 4) الأوامر الحساسة تحتاج تأكيداً صريحاً
	if action.sensitive and request.confirm ~= true then
		return { ok = false, message = "هذا الأمر يحتاج تأكيداً" }
	end

	-- 5) منع تكرار نفس الأمر بالخطأ
	if not passActionCooldown(player, action.id) then
		return { ok = false, message = "تم تنفيذ هذا الأمر للتو، انتظر لحظة" }
	end

	-- 6) التحقق من كل القيم
	local rawParams = type(request.params) == "table" and request.params or {}
	local params = {}
	for _, spec in ipairs(action.params or {}) do
		local value, err = validateParam(spec, rawParams[spec.name])
		if value == nil then
			return { ok = false, message = err or "قيمة غير صالحة" }
		end
		params[spec.name] = value
	end

	-- 7) التنفيذ
	local ok, success, message, text, logTarget, logDetails = pcall(handler, player, params)
	if not ok then
		warn("[OwnerPanel] خطأ في " .. action.id .. ": " .. tostring(success))
		return { ok = false, message = "حدث خطأ أثناء التنفيذ" }
	end

	-- 8) السجل (الأوامر التي تغيّر شيئاً فقط)
	if success and not ReadOnly[action.id] then
		addLog(player, action.id, logTarget, logDetails)
	end

	return { ok = success == true, message = message, text = text }
end

------------------------------------------------------------------
-- إعطاء الواجهة للأونر فقط
------------------------------------------------------------------
local function givePanel(player)
	if not OwnerPanelService.isOwner(player) then
		return
	end
	local playerGui = player:WaitForChild("PlayerGui", 30)
	if not playerGui or playerGui:FindFirstChild(OwnerConfig.ScreenGuiName) then
		return
	end
	local template = ServerStorage:FindFirstChild(OwnerConfig.ClientScriptName)
	if not template or not template:IsA("LocalScript") then
		warn(("[OwnerPanel] LocalScript %s غير موجود في ServerStorage"):format(OwnerConfig.ClientScriptName))
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = OwnerConfig.ScreenGuiName
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 50
	local clientScript = template:Clone()
	clientScript.Disabled = false
	clientScript.Parent = gui
	gui.Parent = playerGui
end

local function resolveOwners()
	while #unresolved > 0 do
		local remaining = {}
		for _, name in ipairs(unresolved) do
			local ok, userId = pcall(function()
				return Players:GetUserIdFromNameAsync(name)
			end)
			if ok and type(userId) == "number" and userId > 0 then
				ownerIds[userId] = true
				print(("[OwnerPanel] الأونر %s = UserId %d"):format(name, userId))
				local online = Players:GetPlayerByUserId(userId)
				if online then
					task.spawn(givePanel, online)
				end
			else
				warn(("[OwnerPanel] تعذّر معرفة UserId للحساب %s: %s"):format(name, tostring(userId)))
				table.insert(remaining, name)
			end
		end
		unresolved = remaining
		if #unresolved > 0 then
			task.wait(OwnerConfig.ResolveRetryDelay)
		end
	end
end

------------------------------------------------------------------
-- التهيئة
------------------------------------------------------------------
function OwnerPanelService.init()
	Remotes.get(RemoteNames.OwnerRequest).OnServerInvoke = function(player, request)
		local ok, result = pcall(handleRequest, player, request)
		if not ok then
			warn("[OwnerPanel] خطأ: " .. tostring(result))
			return { ok = false, message = "حدث خطأ" }
		end
		return result
	end

	Players.PlayerAdded:Connect(givePanel)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(givePanel, player)
	end
	task.spawn(resolveOwners)

	-- مزامنة حالة المضاعف: إشعار لكل اللاعبين
	LiveSettings.onChanged(function(event)
		local message
		if event == "boostStarted" then
			local info = LiveSettings.getBoostInfo()
			message = ("🔥 مضاعف الأموال ×%s مفعّل لمدة %s!"):format(tostring(info.multiplier), formatDuration(info.remaining))
		elseif event == "boostEnded" then
			message = "انتهى مضاعف الأموال"
		end
		if message then
			for _, player in ipairs(Players:GetPlayers()) do
				Remotes.notify(player, message)
			end
		end
	end)

	-- سجل العمليات في DataStore
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore(OwnerConfig.Log.StoreName)
	end)
	if ok then
		logStore = store
		task.spawn(loadLog)
		task.spawn(function()
			while true do
				task.wait(OwnerConfig.Log.FlushInterval)
				flushLog()
			end
		end)
		game:BindToClose(function()
			flushLog()
		end)
	else
		warn("[OwnerPanel] DataStore غير متاح، السجل سيبقى في الذاكرة فقط: " .. tostring(store))
	end

	Players.PlayerRemoving:Connect(function(player)
		requestTimes[player.UserId] = nil
		actionTimes[player.UserId] = nil
		deniedLogged[player.UserId] = nil
	end)
end

return OwnerPanelService
```

---

## 10. Remotes (معدّل)
📍 `ServerScriptService > Modules > Remotes` **(ModuleScript)**

```lua
--[[
	Remotes  (ModuleScript)
	المكان: ServerScriptService > Modules > Remotes

	ينشئ مجلد RemoteEvents داخل ReplicatedStorage وكل الأحداث المطلوبة
	تلقائياً عند بدء السيرفر، فلا حاجة لإنشائها يدوياً في الاستوديو.

	الاستخدام من السيرفر:  Remotes.get(RemoteNames.PlantSapling)
	الاستخدام من العميل:   يبحث عن المجلد ثم الحدث بـ WaitForChild
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage:WaitForChild("SharedModules"):WaitForChild("RemoteNames"))

local Remotes = {}

local folder
local cache = {}

local function ensureEvent(name)
	local existing = folder:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		cache[name] = existing
		return existing
	end
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = folder
	cache[name] = event
	return event
end

-- RemoteFunction (يُستخدم للوحة الأونر فقط: العميل يطلب والسيرفر يرد بعد التحقق)
local function ensureFunction(name)
	local existing = folder:FindFirstChild(name)
	if existing and existing:IsA("RemoteFunction") then
		cache[name] = existing
		return existing
	end
	local remote = Instance.new("RemoteFunction")
	remote.Name = name
	remote.Parent = folder
	cache[name] = remote
	return remote
end

function Remotes.init()
	if folder then
		return folder
	end

	folder = ReplicatedStorage:FindFirstChild(RemoteNames.Folder)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = RemoteNames.Folder
		folder.Parent = ReplicatedStorage
	end

	ensureEvent(RemoteNames.PlantSapling)
	ensureEvent(RemoteNames.RequestTeleport)
	ensureEvent(RemoteNames.RemovePalm)
	ensureEvent(RemoteNames.BuySeed)
	ensureEvent(RemoteNames.SellDates)
	ensureEvent(RemoteNames.StartMission)
	ensureEvent(RemoteNames.FarmAssigned)
	ensureEvent(RemoteNames.Notify)
	ensureEvent(RemoteNames.OpenGui)
	ensureEvent(RemoteNames.BuyTeleport)
	ensureEvent(RemoteNames.FanMissionRespond)
	ensureFunction(RemoteNames.OwnerRequest)

	return folder
end

function Remotes.get(name)
	assert(folder, "Remotes.init() لم يتم تنفيذه بعد")
	local event = cache[name] or folder:FindFirstChild(name)
	assert(event, "RemoteEvent غير موجود: " .. tostring(name))
	cache[name] = event
	return event
end

-- إرسال رسالة قصيرة للاعب (نجاح أو سبب الرفض)
function Remotes.notify(player, message)
	if not player or not player.Parent then
		return
	end
	Remotes.get(RemoteNames.Notify):FireClient(player, message)
end

return Remotes
```

---

## 11. RemoteNames (معدّل)
📍 `ReplicatedStorage > SharedModules > RemoteNames` **(ModuleScript)**

```lua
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
```

---

## 12. SharedConfig (معدّل)
📍 `ReplicatedStorage > SharedModules > SharedConfig` **(ModuleScript)**

```lua
--[[
	SharedConfig  (ModuleScript)
	المكان: ReplicatedStorage > SharedModules > SharedConfig

	إعدادات يحتاجها العميل والسيرفر معاً.
	ملاحظة مهمة: القيم الحساسة (الأوقات، المسافات، الحدود، الأسعار) موجودة في
	ServerScriptService > Modules (Config / PalmTypes / ShopConfig) ويتم التحقق منها في السيرفر.
	القيم هنا للواجهة فقط ولا يُعتمد عليها في الحماية.
]]

local SharedConfig = {}

-- أسماء الواجهة الموجودة في StarterGui (لا تُغيّر)
SharedConfig.Gui = {
	ScreenGui = "TleGui",
	Frame     = "TleFrame",
	FarmButton = "MzrTle",
	ShopButton = "BayTle",
	SellButton = "SellTle",
}

-- واجهة المتجر
SharedConfig.ShopGui = {
	ScreenGui    = "ShopGui",
	Frame        = "ImageFrame",
	CloseButton  = "CloseShop",
	List         = "NojlFrame",
	Timer        = "GtReShop",
	ItemCount    = 5,          -- BayTle1..5 و Stock1..5
	ButtonPrefix = "BayTle",
	StockPrefix  = "Stock",
	PromptPart   = "BayPat",   -- للإغلاق التلقائي عند الابتعاد فقط
}

-- واجهة الفلوس
SharedConfig.MoneyGui = {
	ScreenGui = "MonyGui",
	Frame     = "MonyFrame",
	Text      = "MonyText",
}

-- واجهة البيع
SharedConfig.SellGui = {
	ScreenGui  = "SellItemTm",
	Frame      = "SellFrame",
	SellAll    = "SellZr1",
	SellHeld   = "SellZr2",
	Close      = "SellZr3",
	Text       = "SellNs",
	PromptName = "SellGui2",  -- للإغلاق التلقائي عند الابتعاد فقط
}

-- نصوص المتجر
SharedConfig.ShopText = {
	StockFormat   = "المخزون: %d",
	OutOfStock    = "نفد المخزون",
	Unavailable   = "غير متوفر",
	TimerFormat   = "%d:%02d", -- 5:00 ثم 4:59 ...
}

-- مجلد حالة المتجر الموحدة داخل ReplicatedStorage (ينشئه السيرفر، العميل يقرأ فقط)
SharedConfig.ShopStateFolder = "PalmShopState"

-- خاصية الرصيد على اللاعب (يضبطها السيرفر فقط)
SharedConfig.MoneyAttribute = "Money"

-- خاصية على الأدوات التي يعطيها السيرفر: "Seed" للبذور، "Date" للتمر
SharedConfig.ToolKindAttribute = "PF_Kind"

-- اسم أداة الزراعة الأولى (نفس الاسم الموجود في ServerStorage)
SharedConfig.SaplingToolName = "النخلة الاصيلة"

-- اسم أداة المجرفة (نفس الاسم الموجود في ServerStorage)
SharedConfig.ShovelToolName = "المجرفة"

-- مجلد النخلات المزروعة في Workspace (ينشئه السيرفر)
SharedConfig.RuntimeFolderName = "PalmFarmRuntime"

-- إعدادات واجهة المجرفة (للعرض فقط، الحماية في السيرفر)
SharedConfig.ShovelClientCooldown = 0.3
SharedConfig.ShovelRayDistance    = 500
SharedConfig.ShovelHitboxColor    = Color3.fromRGB(255, 40, 40) -- لون تحديد النخلة (Highlight)
SharedConfig.ShovelHighlightFillTransparency    = 0.45
SharedConfig.ShovelHighlightOutlineTransparency = 0
SharedConfig.ShovelHighlightAlwaysOnTop         = false -- true = يظهر التحديد حتى خلف الجدران

-- تهدئة من جهة العميل فقط لتقليل الطلبات (الحماية الحقيقية في السيرفر)
SharedConfig.ClientTeleportCooldown = 0.5 -- كولداون أزرار MzrTle و BayTle و SellTle
SharedConfig.ClientPlantCooldown    = 1.5
SharedConfig.ClientBuyCooldown      = 0.4
SharedConfig.ClientSellCooldown     = 0.6

-- إغلاق واجهة المتجر/البيع تلقائياً إذا ابتعد اللاعب (0 = بدون إغلاق تلقائي)
SharedConfig.AutoCloseDistance = 35

-- أنميشن واجهة البيع
SharedConfig.SellAnimation = {
	WordDelay      = 0.12, -- بين كل كلمة وأخرى
	TextFadeTime   = 0.25,
	ButtonDelay    = 0.12, -- بين ظهور كل زر وآخر
	ButtonTime     = 0.3,
	ButtonOffsetY  = 12,   -- الأزرار تصعد هذه المسافة (بكسل) أثناء ظهورها
}

------------------------------------------------------------------
-- التحديث الخامس
------------------------------------------------------------------

-- نافذة تأكيد حذف النخلة بالمجرفة
SharedConfig.ShovelConfirmGui = {
	ScreenGui = "MgaGui",
	Frame     = "MgaFrame",
	Confirm   = "MgaButt1", -- تأكيد الحذف
	Cancel    = "MgaButt2", -- إلغاء
}

-- واجهة المهمة السرية
SharedConfig.MissionGui = {
	ScreenGui    = "SecrQw",
	Frame        = "SecrFrame",
	StartButton  = "SecrZr1",  -- بدء المهمة (السيرفر يتحقق ويخصم 150,000)
	CloseButton  = "SecrZr2",  -- إغلاق فقط
	Text         = "SecrNs",   -- نص المهمة (يُكتب حرفاً حرفاً)
	StartedLabel = "SecrNsQw", -- إشعار بدء المهمة
	PromptPart   = "MhmtPart", -- للإغلاق التلقائي عند الابتعاد فقط
}

-- أنميشن واجهة المهمة
SharedConfig.MissionAnimation = {
	CharDelay       = 0.035, -- بين كل حرف وآخر (SecrNs)
	NotifyCharDelay = 0.04,  -- بين كل حرف وآخر (SecrNsQw)
	NotifyHold      = 7,     -- يبقى الإشعار 7 ثوانٍ بعد اكتمال الكتابة
	NotifyFadeTime  = 0.6,   -- ثم يختفي تدريجياً
	ButtonDelay     = 0.12,  -- بين ظهور كل زر وآخر
	ButtonTime      = 0.3,
	ButtonOffsetY   = 12,
}

-- مجلد عوود المهمة في Workspace (ينشئه السيرفر؛ كل لاعب يرى عوده فقط)
SharedConfig.MissionRuntimeFolderName = "SecretMissionRuntime"
SharedConfig.ClientMissionCooldown    = 1

-- زر إخفاء نخلات اللاعبين الآخرين (محلي فقط، لا يُحفظ ولا يغيّر العالم)
SharedConfig.HideOthersToggle = {
	ScreenGui   = "TleGui",
	Button      = "AfaAln11",
	TextShown   = "إخفاء نخلات الآخرين",
	TextHidden  = "إظهار نخلات الآخرين",
	ColorShown  = Color3.fromRGB(60, 140, 70),  -- النخلات ظاهرة
	ColorHidden = Color3.fromRGB(170, 55, 55),  -- النخلات مخفية
	Attribute   = "PF_HideOthers",              -- خاصية محلية على اللاعب (عند العميل فقط)
}

-- عداد وقت النمو: يتبع مؤشر الماوس (كمبيوتر) أو إصبع اللاعب (جوال/تابلت)
SharedConfig.GrowthTimer = {
	MaxDistance     = 120,  -- أقصى مسافة بين الكاميرا والهدف
	TouchHoldTime   = 1.5,  -- الجوال: يبقى العداد لحظة بعد رفع الإصبع ثم يختفي
	UpdateInterval  = 1,    -- تحديث النص كل ثانية
	RaycastInterval = 0.1,  -- فحص ما تحت المؤشر 10 مرات في الثانية (خفيف)
	CursorOffset    = Vector2.new(18, -12), -- مكان النص بجانب المؤشر
	TouchOffset     = Vector2.new(0, -70),  -- فوق الإصبع حتى لا يغطيه
	PalmFormat      = "اكتمال النخلة: %s",
	DateNextFormat  = "التمر %d/%d%s — المرحلة التالية: %s",
	DateRipeFormat  = "التمر %d/%d%s — جاهز للجمع بعد: %s",
	TextColor       = Color3.fromRGB(255, 255, 255),
	StrokeColor     = Color3.fromRGB(0, 0, 0),
	BackColor       = Color3.fromRGB(25, 25, 25),
	BackTransparency = 0.3,
}

------------------------------------------------------------------
-- التحديث السادس
------------------------------------------------------------------

-- تطويرات التمر (المظهر عند العميل فقط؛ النوع والسعر يحددهما السيرفر)
SharedConfig.Mutations = {
	Attribute          = "PF_Mutation", -- "Gold" / "Rainbow" على موديل التمر والأداة
	RainbowTag         = "PF_Rainbow",  -- CollectionService: كل ما يجب تلوينه بألوان قوس قزح
	RainbowCycle       = 7,     -- ثوانٍ لدورة ألوان كاملة (بطيء وناعم)
	RainbowUpdateRate  = 20,    -- تحديثات في الثانية
	RainbowMaxDistance = 220,   -- لا تُلوَّن التمور البعيدة عن الكاميرا (توفير الأداء)
	Labels = { Gold = " (قولد)", Rainbow = " (رينبو)" },
}

-- حالة اللعبة المشتركة (مضاعف الأموال وسرعة النمو) داخل ReplicatedStorage
SharedConfig.GameStateFolder = "PalmGameState"

-- إشعار تجديد المتجر (StarterGui > ShopGui > ShopRes)
SharedConfig.ShopRestockNotice = {
	Label    = "ShopRes",
	SoundId  = "rbxassetid://115037290162561",
	TypeTime = 2,    -- كتابة النص كاملاً خلال ثانيتين
	HoldTime = 5,    -- يبقى 5 ثوانٍ
	FadeTime = 0.6,  -- ثم يختفي تدريجياً
}

-- واجهة شراء ميزة الانتقال (StarterGui > JzrGui)
SharedConfig.TeleportGui = {
	ScreenGui = "JzrGui",
	Frame     = "JzrFrame",
	Buy       = "JzrButt1", -- الدفع (السيرفر يتحقق ويخصم)
	Close     = "JzrButt2", -- إغلاق فقط
	Text      = "JzrText",
	PromptPart = "TleProPart1", -- للإغلاق التلقائي عند الابتعاد فقط
	CharDelay     = 0.035,
	ButtonDelay   = 0.12,
	ButtonTime    = 0.3,
	ButtonOffsetY = 12,
	CloseTime     = 0.3,   -- اختفاء الفريم تدريجياً
	ClientCooldown = 1,
}

------------------------------------------------------------------
-- التحديث السابع: مهمة MhmtMj8 (التصوير والملاحقة)
------------------------------------------------------------------
SharedConfig.FanMissionGui = {
	ScreenGui   = "MhmtMj8",
	Frame       = "MhmtMjFrame",
	Accept      = "MhmtMjZr1",  -- قبول المهمة
	Decline     = "MhmtMjZr2",  -- رفض المهمة
	Text        = "MhmtMjNs1",  -- نص المهمة (حرفاً حرفاً)
	RewardText  = "MhmtMjNs2",  -- نص المكافأة (داخل ScreenGui مباشرة)
	PromptPart  = "Mj8Part",    -- للإغلاق التلقائي عند الابتعاد فقط
	CharDelay     = 0.035,
	ButtonDelay   = 0.12,
	ButtonTime    = 0.3,
	ButtonOffsetY = 12,
	CloseTime     = 0.3,
	ClientCooldown = 1,
	-- نص المكافأة: السيرفر يعطي البذرة بعد (RewardTypeTime + RewardHold + RewardFade)
	RewardTypeTime = 3,
	RewardHold     = 7,
	RewardFade     = 0.6,
}

-- المشهد (MhmtMj8 والشخصيات الخمس)
SharedConfig.FanScene = {
	MainModel      = "MhmtMj8",          -- الشخصية الخائفة في Workspace
	RuntimeFolder  = "FanSceneRuntime",  -- ينشئه السيرفر في Workspace
	SceneFolder    = "Scene",            -- الحلقة الثابتة حول MhmtMj8
	OwnerAttribute = "OwnerUserId",      -- على شخصيات الملاحقة (صاحب المهمة)
	StatusAttribute = "FanMission",      -- على اللاعب: none / active / completed / claimed
	FearMaxDistance = 140,               -- أنميشن الخوف يعمل فقط إذا كانت الكاميرا قريبة
}

return SharedConfig
```

---

## 13. PalmFarmBootstrap (معدّل)
📍 `ServerScriptService > PalmFarmBootstrap` **(Script)**

```lua
--[[
	PalmFarmBootstrap  (Script - عادي وليس ModuleScript)
	المكان: ServerScriptService > PalmFarmBootstrap

	نقطة تشغيل واحدة لكل أنظمة السيرفر.
	كل نظام موجود في ModuleScript مستقل داخل ServerScriptService > Modules،
	وهذا السكربت يتولى الترتيب الصحيح للتهيئة فقط:

		1) Remotes   : إنشاء مجلد RemoteEvents والأحداث داخل ReplicatedStorage
		2) Runtime   : إنشاء مجلد الأشياء المؤقتة في Workspace
		3) FarmService : توزيع المزارع
		4) TeleportService : أزرار الانتقال
		5) DateService / PalmGrowthService : النمو
		6) PlantingService : الزراعة
		7) HarvestService : جمع التمر (طيران التمر نحو اللاعب)
		7.5) ShovelService : حذف النخيل بالمجرفة
		8) InventoryService : حفظ واسترجاع الأدوات والبذور
		8.1) MoneyService : الفلوس
		8.2) ShopService : متجر البذور والمخزون الموحّد
		8.3) SellService : بيع التمر
		8.4) SecretMissionService : المهمة السرية (العود الضايع ← بذرة نخلة العود)
		8.5) PromptTeleportService : أزرار الانتقال TlePro1 (مدفوع) و TlePro2 (مجاني)
		8.55) FanMissionService : مهمة MhmtMj8 (المشهد، الملاحقة، بذرة نخلة النفود)
		8.6) OwnerPanelService : لوحة تحكم الأونر (UserId فقط)
	0) LiveSettings (أول نظام): سرعة النمو ومضاعف الأموال المشترك
		9) DataService : الحفظ في DataStore واسترجاع تقدّم اللاعب

	أنواع النخيل في PalmTypes، وإعدادات المتجر في ShopConfig، وإعدادات المهمة السرية
	في MissionConfig، وتطويرات التمر في DateMutations، والانتقال في PromptTeleportConfig،
	وصلاحيات الأونر في OwnerConfig، ومهمة MhmtMj8 في FanMissionConfig (ModuleScripts بدون init).

	لإضافة نظام جديد مستقبلاً: أنشئ ModuleScript داخل Modules يحتوي دالة init()
	ثم أضف سطراً واحداً في القائمة أدناه. لا حاجة لتعديل أي نظام آخر.
]]

local ServerScriptService = game:GetService("ServerScriptService")
local Modules = ServerScriptService:WaitForChild("Modules")

-- بذرة عشوائية مختلفة لكل سيرفر
math.randomseed(os.clock() * 1e6 % 2 ^ 31)

local Remotes = require(Modules:WaitForChild("Remotes"))
local Runtime = require(Modules:WaitForChild("Runtime"))

-- يجب أن تُنشأ الـ RemoteEvents ومجلدات التشغيل قبل أي نظام آخر
Remotes.init()
Runtime.init()

local systems = {
	{ name = "LiveSettings",      module = require(Modules:WaitForChild("LiveSettings")) },
	{ name = "FarmService",       module = require(Modules:WaitForChild("FarmService")) },
	{ name = "TeleportService",   module = require(Modules:WaitForChild("TeleportService")) },
	{ name = "DateService",       module = require(Modules:WaitForChild("DateService")) },
	{ name = "PalmGrowthService", module = require(Modules:WaitForChild("PalmGrowthService")) },
	{ name = "PlantingService",   module = require(Modules:WaitForChild("PlantingService")) },
	{ name = "HarvestService",    module = require(Modules:WaitForChild("HarvestService")) },
	{ name = "ShovelService",     module = require(Modules:WaitForChild("ShovelService")) },
	{ name = "InventoryService",  module = require(Modules:WaitForChild("InventoryService")) },
	{ name = "MoneyService",      module = require(Modules:WaitForChild("MoneyService")) },
	{ name = "ShopService",       module = require(Modules:WaitForChild("ShopService")) },
	{ name = "SellService",       module = require(Modules:WaitForChild("SellService")) },
	-- قبل DataService حتى يُسجَّل قسم حفظ المهمة قبل تحميل أي لاعب
	{ name = "SecretMissionService", module = require(Modules:WaitForChild("SecretMissionService")) },
	{ name = "PromptTeleportService", module = require(Modules:WaitForChild("PromptTeleportService")) },
	-- قبل DataService حتى يُسجَّل قسم حفظ مهمة MhmtMj8 قبل تحميل أي لاعب
	{ name = "FanMissionService", module = require(Modules:WaitForChild("FanMissionService")) },
	{ name = "OwnerPanelService", module = require(Modules:WaitForChild("OwnerPanelService")) },
	-- DataService آخر نظام: يحمّل البيانات ثم يسترجع النخلات والأدوات
	{ name = "DataService",       module = require(Modules:WaitForChild("DataService")) },
}

for _, system in ipairs(systems) do
	if type(system.module.init) == "function" then
		local ok, err = pcall(system.module.init)
		if ok then
			print(("[PalmFarm] تم تشغيل %s"):format(system.name))
		else
			warn(("[PalmFarm] فشل تشغيل %s: %s"):format(system.name, tostring(err)))
		end
	end
end

print("[PalmFarm] النظام جاهز")
```

---

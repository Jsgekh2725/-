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

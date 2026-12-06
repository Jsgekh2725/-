--!nonstrict
--[[
	MapValidator: automatic Phase 1 checks that run inside Roblox (Studio Play mode
	or the Command Bar). Prints a PASS/FAIL report to Output.

	Location : ServerStorage > MapTools > MapValidator   (ModuleScript)

	Command Bar (edit mode works, Play mode is closer to the real game):
		require(game.ServerStorage.MapTools.MapValidator).Run()

	Checks
	  1. The blockout exists and every layout element was created.
	  2. Every checkpoint stands on a solid floor with head room.
	  3. Every doorway is physically clear (no collidable part inside the opening).
	  4. The holes in the ground (staircase pit, well, trapdoor) are open.
	  5. MapQueries.ZoneAt agrees with the zone of every puzzle and checkpoint.
	  6. Player pathfinding succeeds between every pair of consecutive critical-path points
	     (this proves that the whole story route is connected and walkable).
	  7. Monster pathfinding (bigger agent) succeeds between its patrol nodes in the
	     school and the shelter (doors wide enough, no stuck spots).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PathfindingService = game:GetService("PathfindingService")

local MapLayout = require(ReplicatedStorage.Configuration.MapLayout)
local MapQueries = require(ReplicatedStorage.SharedModules.MapQueries)

local MapValidator = {}

local PLAYER_AGENT = { AgentRadius = 2, AgentHeight = 5.5, AgentCanJump = true, AgentCanClimb = true, WaypointSpacing = 6 }
local MONSTER_AGENT = { AgentRadius = 2, AgentHeight = 7.5, AgentCanJump = false, AgentCanClimb = false, WaypointSpacing = 6 }

local function v3(t)
	return Vector3.new(t[1], t[2], t[3])
end

local function solidOnly(): RaycastParams
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = {}
	rp.RespectCanCollide = true
	return rp
end

local function charactersFolderFilter(): { Instance }
	local list = {}
	for _, plr in ipairs(game:GetService("Players"):GetPlayers()) do
		if plr.Character then
			table.insert(list, plr.Character)
		end
	end
	return list
end

local function computePath(agent, from: Vector3, to: Vector3)
	local path = PathfindingService:CreatePath(agent)
	local ok, err = pcall(function()
		path:ComputeAsync(from, to)
	end)
	if not ok then
		return false, "error: " .. tostring(err)
	end
	if path.Status ~= Enum.PathStatus.Success then
		return false, path.Status.Name
	end
	local wps = path:GetWaypoints()
	local last = wps[#wps]
	if last and (last.Position - to).Magnitude > 8 then
		return false, string.format("ends %.0f studs from target", (last.Position - to).Magnitude)
	end
	return true, string.format("%d waypoints", #wps)
end

function MapValidator.Run(options)
	options = options or {}
	local results = { pass = 0, fail = 0, lines = {} }
	local function check(ok: boolean, name: string, detail: string?)
		if ok then
			results.pass += 1
		else
			results.fail += 1
		end
		local line = string.format("%s  %s%s", ok and "PASS" or "FAIL", name, detail and ("  (" .. detail .. ")") or "")
		table.insert(results.lines, line)
		if not ok then
			warn("[MapValidator] " .. line)
		end
	end

	print("[MapValidator] ===== THE LAST CALL: Phase 1 map validation =====")

	-- 1. presence --------------------------------------------------------------
	check(workspace:GetAttribute("TLC_MapVersion") ~= nil, "blockout built", tostring(workspace:GetAttribute("TLC_MapVersion")))
	local map = workspace:FindFirstChild("Map")
	if not map then
		check(false, "Workspace.Map exists")
		return results
	end
	local missing = {}
	local function expect(root: Instance?, name: string)
		if not root or not root:FindFirstChild(name, true) then
			table.insert(missing, name)
		end
	end
	for _, s in ipairs(MapLayout.Spaces) do
		expect(map, s.id)
	end
	for _, t in ipairs(MapLayout.Tunnels) do
		expect(map, t.id)
	end
	for _, c in ipairs(MapLayout.Connections) do
		expect(workspace:FindFirstChild("Interactables"), c.id)
	end
	for _, d in ipairs(MapLayout.FreeDoors) do
		expect(workspace:FindFirstChild("Interactables"), d.id)
	end
	for _, p in ipairs(MapLayout.Puzzles) do
		expect(workspace:FindFirstChild("Interactables"), p.id)
	end
	for _, c in ipairs(MapLayout.Checkpoints) do
		expect(workspace:FindFirstChild("Triggers"), c.id)
	end
	for _, c in ipairs(MapLayout.Cinematics) do
		expect(workspace:FindFirstChild("CinematicPoints"), c.id)
	end
	for _, m in ipairs(MapLayout.MonsterPoints) do
		expect(workspace:FindFirstChild("Monster"), m.id)
	end
	check(#missing == 0, "all layout elements created", #missing > 0 and table.concat(missing, ", ") or nil)

	local rp = solidOnly()
	rp.FilterDescendantsInstances = charactersFolderFilter()

	-- 2. checkpoints on solid floor ------------------------------------------------
	for _, c in ipairs(MapLayout.Checkpoints) do
		local pos = v3(c.pos)
		local down = workspace:Raycast(pos, Vector3.new(0, -8, 0), rp)
		local up = workspace:Raycast(pos, Vector3.new(0, 4, 0), rp)
		check(down ~= nil and up == nil, "checkpoint " .. c.id .. " has floor and head room",
			down and string.format("floor at Y=%.1f", down.Position.Y) or "no floor below")
	end

	-- 3. doorways clear ---------------------------------------------------------------
	local doors = workspace:FindFirstChild("Interactables") and workspace.Interactables:FindFirstChild("Doors")
	if doors then
		local op = OverlapParams.new()
		op.RespectCanCollide = true
		op.FilterType = Enum.RaycastFilterType.Exclude
		op.FilterDescendantsInstances = charactersFolderFilter()
		local blocked = {}
		local count = 0
		for _, d in ipairs(doors:GetChildren()) do
			if d:IsA("BasePart") and not d:GetAttribute("Horizontal") then
				count += 1
				local s = d.Size
				local probe = Vector3.new(math.max(s.X - 0.4, 0.2), math.max(s.Y - 1, 0.2), math.max(s.Z - 0.4, 0.2))
				local hits = workspace:GetPartBoundsInBox(d.CFrame, probe, op)
				local names = {}
				for _, h in ipairs(hits) do
					if h.CanCollide and h ~= d then
						table.insert(names, h:GetFullName())
					end
				end
				if #names > 0 then
					table.insert(blocked, d.Name .. " <- " .. table.concat(names, ", "))
				end
			end
		end
		check(#blocked == 0, string.format("%d doorways physically open", count),
			#blocked > 0 and table.concat(blocked, " | ") or nil)
	else
		check(false, "Interactables.Doors exists")
	end

	-- 4. holes in the ground ------------------------------------------------------------
	local holes = {
		{ "staircase pit", Vector3.new(32, 10, -94), -2 },
		{ "well shaft", Vector3.new(-25, 10, -28), -30 },
		{ "storeroom trapdoor", Vector3.new(-94, 10, 131), -10 },
	}
	for _, h in ipairs(holes) do
		local hit = workspace:Raycast(h[2], Vector3.new(0, -80, 0), rp)
		check(hit ~= nil and hit.Position.Y < h[3], "hole open: " .. h[1],
			hit and string.format("first floor below at Y=%.1f", hit.Position.Y) or "nothing below")
	end

	-- 5. zone queries ----------------------------------------------------------------
	local wrong = {}
	for _, p in ipairs(MapLayout.Puzzles) do
		if MapQueries.ZoneAt(v3(p.pos)) ~= p.zone then
			table.insert(wrong, p.id)
		end
	end
	for _, c in ipairs(MapLayout.Checkpoints) do
		if MapQueries.ZoneAt(v3(c.pos)) ~= c.zone then
			table.insert(wrong, c.id)
		end
	end
	check(#wrong == 0, "ZoneAt matches every puzzle and checkpoint", #wrong > 0 and table.concat(wrong, ", ") or nil)

	-- 6. player route pathfinding ---------------------------------------------------------
	if options.skipPathfinding ~= true then
		local cp = MapLayout.CriticalPath
		local failed = 0
		for i = 2, #cp do
			local a, b = cp[i - 1], cp[i]
			local ok, detail = computePath(PLAYER_AGENT, v3(a.pos), v3(b.pos))
			if not ok then
				failed += 1
			end
			check(ok, string.format("route %02d: %s -> %s", i - 1, a.name, b.name), detail)
			task.wait()
		end

		-- 7. monster pathfinding between patrol nodes (per area, in order, closing the loop)
		local groups = {}
		for _, m in ipairs(MapLayout.MonsterPoints) do
			if m.type == "patrol" then
				groups[m.zone] = groups[m.zone] or {}
				table.insert(groups[m.zone], m)
			end
		end
		for zone, nodes in pairs(groups) do
			for i = 1, #nodes do
				local a, b = nodes[i], nodes[i % #nodes + 1]
				local from, to = v3(a.pos) + Vector3.new(0, 3, 0), v3(b.pos) + Vector3.new(0, 3, 0)
				local ok, detail = computePath(MONSTER_AGENT, from, to)
				check(ok, string.format("monster zone %d: %s -> %s", zone, a.id, b.id), detail)
				task.wait()
			end
		end
	end

	print(string.format("[MapValidator] result: %d passed, %d failed", results.pass, results.fail))
	if options.verbose ~= false then
		for _, line in ipairs(results.lines) do
			print("  " .. line)
		end
	end
	workspace:SetAttribute("TLC_ValidationResult", string.format("%d pass / %d fail", results.pass, results.fail))
	return results
end

return MapValidator

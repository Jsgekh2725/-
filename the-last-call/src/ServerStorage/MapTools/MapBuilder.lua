--!nonstrict
--[[
	MapBuilder: THE LAST CALL / آخر نداء, Phase 1 greybox (blockout) builder.

	Builds the whole map from ReplicatedStorage.Configuration.MapLayout:
	ground (with holes), roads, massing blocks, courtyard walls, every room
	(walls with door/window openings, floors, ceilings), slabs, ramps, sloped
	tunnels, ladders, invisible boundaries, and the markers used by later
	phases (doors, puzzles, checkpoints, monster points, cinematic cameras,
	zone volumes).

	Location : ServerStorage > MapTools > MapBuilder   (ModuleScript)

	Use from the Studio Command Bar (edit mode, the result is saved with the place):
		require(game.ServerStorage.MapTools.MapBuilder).Build()
	Remove only what this builder created (anything you added by hand is kept):
		require(game.ServerStorage.MapTools.MapBuilder).Clear()
	Hide or show the debug markers and labels:
		require(game.ServerStorage.MapTools.MapBuilder).SetDebugVisible(false)

	Every instance the builder creates has the attribute TLC_Blockout = true.
	Clear() and a rebuild only delete instances with that attribute.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Lighting = game:GetService("Lighting")

local MapLayout = require(ReplicatedStorage:WaitForChild("Configuration"):WaitForChild("MapLayout"))

local MapBuilder = {}

local TAG = "TLC_Blockout"
local T = MapLayout.WallThickness
local GAP = MapLayout.Gap

-- Debug markers are semi-transparent while testing and fully invisible when hidden.
local DEBUG_TRANSPARENCY = {
	Door = 0.75,
	Puzzle = 0.25,
	Checkpoint = 0.35,
	MonsterSpawn = 0.2,
	MonsterObserve = 0.45,
	MonsterPatrol = 0.5,
	Cinematic = 0.35,
	Trigger = 0.93,
	Boundary = 0.85,
	WorkLight = 1,
}

local DOOR_COLORS = {
	doorway = Color3.fromRGB(217, 210, 195),
	wood = Color3.fromRGB(192, 138, 79),
	metal = Color3.fromRGB(154, 164, 173),
	steel = Color3.fromRGB(201, 75, 75),
	electronic = Color3.fromRGB(79, 179, 217),
	sealed = Color3.fromRGB(176, 127, 214),
	locked = Color3.fromRGB(201, 75, 75),
	hatch = Color3.fromRGB(224, 184, 74),
	gate = Color3.fromRGB(224, 184, 74),
	blastdoor = Color3.fromRGB(154, 164, 173),
}

-- Zone id -> folder path inside Workspace.Map
local ZONE_FOLDERS = {
	[1] = { "Village", "Entrance" },
	[2] = { "Village", "MainStreet" },
	[3] = { "FamilyHouse" },
	[4] = { "School" },
	[5] = { "Village", "Square" },
	[6] = { "Village", "Well" },
	[7] = { "UndergroundShelter", "Shelter" },
	[8] = { "UndergroundShelter", "MonitoringRoom" },
	[9] = { "UndergroundShelter", "MemoryCorridor" },
	[10] = { "FamilyHouse", "NouraRoom" },
	[11] = { "Village", "FarewellHill" },
}

---------------------------------------------------------------------------- helpers

local function hex(s: string): Color3
	return Color3.fromHex(s)
end

local function material(name: string?): Enum.Material
	if not name then
		return Enum.Material.SmoothPlastic
	end
	local ok, value = pcall(function()
		return Enum.Material[name]
	end)
	if ok and value then
		return value
	end
	warn("[MapBuilder] unknown material '" .. tostring(name) .. "', using SmoothPlastic")
	return Enum.Material.SmoothPlastic
end

local function tag(inst: Instance)
	inst:SetAttribute(TAG, true)
	return inst
end

local function getFolder(parent: Instance, name: string): Instance
	local f = parent:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent
	end
	return f
end

local function getPath(root: Instance, path: { string }): Instance
	local node = root
	for _, name in ipairs(path) do
		node = getFolder(node, name)
	end
	return node
end

local stats = { parts = 0, markers = 0, warnings = 0 }

local function newPart(className: string, parent: Instance, name: string): BasePart
	local p = Instance.new(className)
	p.Name = name
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	tag(p)
	p.Parent = parent
	stats.parts += 1
	return p
end

-- Axis-aligned box from two corners. Returns nil for degenerate boxes.
local function box(parent, name, x0, y0, z0, x1, y1, z1, mat, color)
	local sx, sy, sz = x1 - x0, y1 - y0, z1 - z0
	if sx <= 0.01 or sy <= 0.01 or sz <= 0.01 then
		return nil
	end
	local p = newPart("Part", parent, name)
	p.Size = Vector3.new(sx, sy, sz)
	p.CFrame = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	p.Material = material(mat)
	p.Color = color or Color3.fromRGB(150, 150, 150)
	return p
end

-- Marker: non-colliding, non-queryable debug part that later phases read.
local function marker(parent, name, kind, size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?)
	local p = newPart("Part", parent, name)
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.Neon
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = DEBUG_TRANSPARENCY[kind] or 0.5
	if shape then
		p.Shape = shape
	end
	p:SetAttribute("TLC_MarkerKind", kind)
	stats.markers += 1
	return p
end

local function label(parent: Instance, text: string, position: Vector3, color: Color3?, maxDistance: number?)
	local anchor = newPart("Part", parent, "Label")
	anchor.Size = Vector3.new(0.4, 0.4, 0.4)
	anchor.CFrame = CFrame.new(position)
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor:SetAttribute("TLC_MarkerKind", "Label")
	local gui = Instance.new("BillboardGui")
	gui.Name = "LabelGui"
	gui.Size = UDim2.fromOffset(220, 48)
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.MaxDistance = maxDistance or 140
	gui.Adornee = anchor
	gui.Parent = anchor
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = color or Color3.fromRGB(240, 232, 220)
	t.TextStrokeTransparency = 0.3
	t.Parent = gui
	return anchor
end

-- Split a rectangle into solid rectangles that avoid the given holes.
local function subtractHoles(rect, holes)
	if not holes or #holes == 0 then
		return { rect }
	end
	local xs, zs = { rect.x0, rect.x1 }, { rect.z0, rect.z1 }
	local clipped = {}
	for _, h in ipairs(holes) do
		local hx0, hx1 = math.max(h.x0, rect.x0), math.min(h.x1, rect.x1)
		local hz0, hz1 = math.max(h.z0, rect.z0), math.min(h.z1, rect.z1)
		if hx0 < hx1 and hz0 < hz1 then
			table.insert(clipped, { x0 = hx0, x1 = hx1, z0 = hz0, z1 = hz1 })
			table.insert(xs, hx0)
			table.insert(xs, hx1)
			table.insert(zs, hz0)
			table.insert(zs, hz1)
		end
	end
	local function uniqueSorted(t)
		table.sort(t)
		local out = {}
		for _, v in ipairs(t) do
			if #out == 0 or math.abs(out[#out] - v) > 1e-6 then
				table.insert(out, v)
			end
		end
		return out
	end
	xs, zs = uniqueSorted(xs), uniqueSorted(zs)
	local function inHole(x, z)
		for _, h in ipairs(clipped) do
			if x > h.x0 and x < h.x1 and z > h.z0 and z < h.z1 then
				return true
			end
		end
		return false
	end
	local result, open = {}, {}
	for j = 1, #zs - 1 do
		local zA, zB = zs[j], zs[j + 1]
		local cz = (zA + zB) / 2
		local runs, runStart = {}, nil
		for i = 1, #xs - 1 do
			local solid = not inHole((xs[i] + xs[i + 1]) / 2, cz)
			if solid and runStart == nil then
				runStart = xs[i]
			elseif not solid and runStart ~= nil then
				table.insert(runs, { runStart, xs[i] })
				runStart = nil
			end
		end
		if runStart ~= nil then
			table.insert(runs, { runStart, xs[#xs] })
		end
		local nextOpen = {}
		for _, r in ipairs(runs) do
			local key = tostring(r[1]) .. ":" .. tostring(r[2])
			local cur = open[key]
			if cur then
				cur.z1 = zB
			else
				cur = { x0 = r[1], x1 = r[2], z0 = zA, z1 = zB }
				table.insert(result, cur)
			end
			nextOpen[key] = cur
		end
		open = nextOpen
	end
	return result
end

local function slab(parent, name, rect, holes, yBottom, yTop, mat, color)
	for i, r in ipairs(subtractHoles(rect, holes)) do
		box(parent, name .. "_" .. i, r.x0, yBottom, r.z0, r.x1, yTop, r.z1, mat, color)
	end
end

-- One wall with openings. inner=true: the wall sits OUTSIDE rect (rooms);
-- inner=false: the wall sits INSIDE rect (courtyard rings, parapets).
local function wallSegments(rect, side, y0, y1, openings, inner)
	local a0, a1, c0, c1
	if side == "N" or side == "S" then
		if inner then
			a0, a1 = rect.x0 - T, rect.x1 + T
			if side == "N" then c0, c1 = rect.z0 - T, rect.z0 else c0, c1 = rect.z1, rect.z1 + T end
		else
			a0, a1 = rect.x0, rect.x1
			if side == "N" then c0, c1 = rect.z0, rect.z0 + T else c0, c1 = rect.z1 - T, rect.z1 end
		end
	else
		if inner then
			a0, a1 = rect.z0, rect.z1
			if side == "W" then c0, c1 = rect.x0 - T, rect.x0 else c0, c1 = rect.x1, rect.x1 + T end
		else
			a0, a1 = rect.z0 + T, rect.z1 - T
			if side == "W" then c0, c1 = rect.x0, rect.x0 + T else c0, c1 = rect.x1 - T, rect.x1 end
		end
	end
	local ops = table.clone(openings)
	table.sort(ops, function(a, b)
		return a.at < b.at
	end)
	local pieces, cursor = {}, a0
	for _, o in ipairs(ops) do
		local o0, o1 = o.at - o.width / 2, o.at + o.width / 2
		if o0 > cursor then
			table.insert(pieces, { cursor, y0, o0, y1 })
		end
		local sill = o.sill or 0
		local top = y0 + sill + o.height
		if top < y1 then
			table.insert(pieces, { o0, top, o1, y1 })
		end
		if sill > 0 then
			table.insert(pieces, { o0, y0, o1, y0 + sill })
		end
		cursor = math.max(cursor, o1)
	end
	if cursor < a1 then
		table.insert(pieces, { cursor, y0, a1, y1 })
	end
	local boxes = {}
	for _, pc in ipairs(pieces) do
		if side == "N" or side == "S" then
			table.insert(boxes, { pc[1], pc[2], c0, pc[3], pc[4], c1 })
		else
			table.insert(boxes, { c0, pc[2], pc[1], c1, pc[4], pc[3] })
		end
	end
	return boxes, c0, c1
end

-- Which sides two spaces share (they must be exactly GAP apart).
local function sharedSide(ra, rb)
	if ra.x1 + GAP == rb.x0 then return "E", "W" end
	if ra.x0 - GAP == rb.x1 then return "W", "E" end
	if ra.z1 + GAP == rb.z0 then return "S", "N" end
	if ra.z0 - GAP == rb.z1 then return "N", "S" end
	return nil, nil
end

local function zoneFolder(mapRoot: Instance, zoneId: number): Instance
	return getPath(mapRoot, ZONE_FOLDERS[zoneId] or { "Village" })
end

local function zoneColor(zoneId: number): Color3
	for _, z in ipairs(MapLayout.Zones) do
		if z.id == zoneId then
			return hex(z.color)
		end
	end
	return Color3.fromRGB(150, 150, 150)
end

local function v3(t)
	return Vector3.new(t[1], t[2], t[3])
end

-- Sloped slab whose top surface (or bottom, for ceilings) passes through two points.
local function rampPart(parent, name, axis, a0, y0, a1, y1, c0, c1, thickness, mat, color, isCeiling)
	local cMid = (c0 + c1) / 2
	local A, B
	if axis == "z" then
		A, B = Vector3.new(cMid, y0, a0), Vector3.new(cMid, y1, a1)
	else
		A, B = Vector3.new(a0, y0, cMid), Vector3.new(a1, y1, cMid)
	end
	local length = (B - A).Magnitude
	local offset = isCeiling and thickness / 2 or -thickness / 2
	local p = newPart("Part", parent, name)
	p.Size = Vector3.new(c1 - c0, thickness, length)
	p.CFrame = CFrame.lookAt((A + B) / 2, B) * CFrame.new(0, offset, 0)
	p.Material = material(mat)
	p.Color = color
	return p
end

local function workLight(parent, name, position: Vector3, range: number?)
	local p = newPart("Part", parent, name)
	p.Size = Vector3.new(0.5, 0.5, 0.5)
	p.CFrame = CFrame.new(position)
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p:SetAttribute("TLC_MarkerKind", "WorkLight")
	local light = Instance.new("PointLight")
	light.Range = range or 34
	light.Brightness = 0.9
	light.Shadows = false
	light.Color = Color3.fromRGB(255, 236, 210)
	light.Parent = p
	return p
end

---------------------------------------------------------------------------- build steps

local function buildGround(mapRoot)
	local g = MapLayout.Ground
	local folder = getPath(mapRoot, { "Village", "Ground" })
	slab(folder, "Ground", g.rect, g.holes, g.top - g.thickness, g.top, g.material, hex(g.color))
	for _, s in ipairs(MapLayout.Surfaces) do
		local f = getFolder(zoneFolder(mapRoot, s.zone), "Surfaces")
		box(f, s.id, s.rect.x0, g.top, s.rect.z0, s.rect.x1, g.top + 0.2, s.rect.z1, s.material, hex(s.color))
	end
end

local function buildBlocks(mapRoot)
	for _, b in ipairs(MapLayout.Blocks) do
		local f = getFolder(zoneFolder(mapRoot, b.zone), "Blocks")
		local r = b.rect
		local p = box(f, b.id, r.x0, b.y0, r.z0, r.x1, b.y1, r.z1, b.material, hex(b.color))
		if p and b.ar then
			p:SetAttribute("NameAr", b.ar)
			label(getFolder(mapRoot, "Labels"), b.ar, Vector3.new((r.x0 + r.x1) / 2, b.y1 + 3, (r.z0 + r.z1) / 2), nil, 120)
		end
	end
end

local function doorMarker(doorsFolder, def, x0, y0, z0, x1, y1, z1, extra)
	local kind = def.kind or "doorway"
	local color = DOOR_COLORS[kind] or DOOR_COLORS.doorway
	if def.lock and kind ~= "electronic" and kind ~= "sealed" then
		color = DOOR_COLORS.locked
	end
	local m = marker(doorsFolder, def.id, "Door",
		Vector3.new(x1 - x0, y1 - y0, z1 - z0),
		CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), color)
	m:SetAttribute("DoorId", def.id)
	m:SetAttribute("DoorKind", kind)
	m:SetAttribute("Lock", def.lock or "")
	m:SetAttribute("Width", def.width)
	m:SetAttribute("Height", def.height)
	for k, v in pairs(extra or {}) do
		m:SetAttribute(k, v)
	end
	return m
end

local function buildRings(mapRoot, doorsFolder)
	for _, ring in ipairs(MapLayout.Rings) do
		local f = getFolder(zoneFolder(mapRoot, ring.zone), "Walls")
		local y0, y1 = ring.y, ring.y + ring.height
		for _, side in ipairs({ "N", "S", "E", "W" }) do
			local ops = {}
			for _, o in ipairs(ring.openings) do
				if o.side == side then
					table.insert(ops, o)
				end
			end
			local boxes, c0, c1 = wallSegments(ring.rect, side, y0, y1, ops, false)
			for i, bx in ipairs(boxes) do
				box(f, ring.id .. "_" .. side .. i, bx[1], bx[2], bx[3], bx[4], bx[5], bx[6], ring.material, hex(ring.color))
			end
			for _, o in ipairs(ops) do
				local a0, a1 = o.at - o.width / 2, o.at + o.width / 2
				if side == "N" or side == "S" then
					doorMarker(doorsFolder, o, a0, y0, c0 - 0.5, a1, y0 + o.height, c1 + 0.5, { Ring = ring.id, Side = side })
				else
					doorMarker(doorsFolder, o, c0 - 0.5, y0, a0, c1 + 0.5, y0 + o.height, a1, { Ring = ring.id, Side = side })
				end
			end
		end
	end
end

local function buildFreeDoors(doorsFolder)
	for _, d in ipairs(MapLayout.FreeDoors or {}) do
		local b = d.box
		doorMarker(doorsFolder, d, b[1], b[2], b[3], b[4], b[5], b[6], { Horizontal = d.kind == "hatch" })
	end
end

local function buildSpaces(mapRoot, doorsFolder)
	local byId = {}
	local openingsBySpace = {}
	for _, s in ipairs(MapLayout.Spaces) do
		byId[s.id] = s
		openingsBySpace[s.id] = { N = {}, S = {}, E = {}, W = {} }
	end

	-- door openings between two spaces
	for _, c in ipairs(MapLayout.Connections) do
		local a, b = byId[c.a], byId[c.b]
		if not a or not b then
			warn("[MapBuilder] connection " .. c.id .. " references a missing space")
			stats.warnings += 1
			continue
		end
		local sa, sb = sharedSide(a.rect, b.rect)
		if not sa then
			warn("[MapBuilder] connection " .. c.id .. ": spaces are not " .. GAP .. " studs apart")
			stats.warnings += 1
			continue
		end
		table.insert(openingsBySpace[a.id][sa], c)
		table.insert(openingsBySpace[b.id][sb], c)
		-- marker filling the gap between the two walls (plus the walls themselves)
		local y0, y1 = a.level, a.level + c.height
		local a0, a1 = c.at - c.width / 2, c.at + c.width / 2
		local r = a.rect
		if sa == "E" then
			doorMarker(doorsFolder, c, r.x1, y0, a0, r.x1 + GAP, y1, a1, { SpaceA = a.id, SpaceB = b.id })
		elseif sa == "W" then
			doorMarker(doorsFolder, c, r.x0 - GAP, y0, a0, r.x0, y1, a1, { SpaceA = a.id, SpaceB = b.id })
		elseif sa == "S" then
			doorMarker(doorsFolder, c, a0, y0, r.z1, a1, y1, r.z1 + GAP, { SpaceA = a.id, SpaceB = b.id })
		else
			doorMarker(doorsFolder, c, a0, y0, r.z0 - GAP, a1, y1, r.z0, { SpaceA = a.id, SpaceB = b.id })
		end
	end

	-- openings to the outside (doors and windows)
	for _, o in ipairs(MapLayout.Openings) do
		local s = byId[o.space]
		if not s then
			warn("[MapBuilder] opening " .. o.id .. " references a missing space")
			stats.warnings += 1
			continue
		end
		table.insert(openingsBySpace[s.id][o.side], o)
		if o.kind ~= "window" then
			local y0, y1 = s.level + (o.sill or 0), s.level + (o.sill or 0) + o.height
			local a0, a1 = o.at - o.width / 2, o.at + o.width / 2
			local r = s.rect
			if o.side == "E" then
				doorMarker(doorsFolder, o, r.x1, y0, a0, r.x1 + T, y1, a1, { SpaceA = s.id })
			elseif o.side == "W" then
				doorMarker(doorsFolder, o, r.x0 - T, y0, a0, r.x0, y1, a1, { SpaceA = s.id })
			elseif o.side == "S" then
				doorMarker(doorsFolder, o, a0, y0, r.z1, a1, y1, r.z1 + T, { SpaceA = s.id })
			else
				doorMarker(doorsFolder, o, a0, y0, r.z0 - T, a1, y1, r.z0, { SpaceA = s.id })
			end
		end
	end

	local labels = getFolder(mapRoot, "Labels")
	for _, s in ipairs(MapLayout.Spaces) do
		local zf = zoneFolder(mapRoot, s.zone)
		local model = Instance.new("Model")
		model.Name = s.id
		model:SetAttribute("NameAr", s.ar)
		model:SetAttribute("NameEn", s.en)
		model:SetAttribute("Zone", s.zone)
		tag(model)
		model.Parent = zf

		local r = s.rect
		local outer = { x0 = r.x0 - T, z0 = r.z0 - T, x1 = r.x1 + T, z1 = r.z1 + T }
		local underground = s.level < 0
		local wallColor = underground and Color3.fromRGB(92, 94, 98) or Color3.fromRGB(166, 138, 104)
		local wallMat = underground and "Concrete" or "Slate"
		local tint = zoneColor(s.zone)

		if s.floor then
			slab(model, "Floor", outer, s.floorHoles, s.level - 2, s.level,
				underground and "Concrete" or "WoodPlanks", tint:Lerp(Color3.fromRGB(60, 60, 60), 0.45))
		end
		if s.ceiling then
			box(model, "Ceiling", outer.x0, s.level + s.height, outer.z0, outer.x1, s.level + s.height + 1, outer.z1,
				underground and "Concrete" or "Slate", wallColor:Lerp(Color3.new(0, 0, 0), 0.25))
		end
		for _, side in ipairs({ "N", "S", "E", "W" }) do
			local boxes = wallSegments(r, side, s.level, s.level + s.height, openingsBySpace[s.id][side], true)
			for i, bx in ipairs(boxes) do
				box(model, "Wall_" .. side .. i, bx[1], bx[2], bx[3], bx[4], bx[5], bx[6], wallMat, wallColor)
			end
		end
		-- thin coloured strip on the floor so each zone is readable in the greybox
		if not s.floor and s.level >= 0 then
			box(model, "ZoneTint", r.x0 + 0.5, s.level, r.z0 + 0.5, r.x1 - 0.5, s.level + 0.05, r.z0 + 1.5, "SmoothPlastic", tint)
		end
		if s.light then
			workLight(model, "WorkLight", Vector3.new((r.x0 + r.x1) / 2, s.level + math.min(s.height, 12) - 1.5, (r.z0 + r.z1) / 2),
				math.max(30, math.min(60, math.max(r.x1 - r.x0, r.z1 - r.z0))))
		end
		label(labels, s.ar .. "\n" .. s.en,
			Vector3.new((r.x0 + r.x1) / 2, s.level + math.min(s.height, 12) - 3, (r.z0 + r.z1) / 2), nil, 90)
	end
end

local function buildSlabs(mapRoot)
	for _, s in ipairs(MapLayout.Slabs) do
		local f = getFolder(zoneFolder(mapRoot, s.zone), "Slabs")
		slab(f, s.id, s.rect, s.holes, s.top - s.thickness, s.top, s.material, hex(s.color))
	end
end

local function buildRamps(mapRoot)
	for _, rp in ipairs(MapLayout.Ramps) do
		local f = getFolder(zoneFolder(mapRoot, rp.zone), "Ramps")
		rampPart(f, rp.id, rp.axis, rp.a0, rp.y0, rp.a1, rp.y1, rp.c0, rp.c1, rp.thickness, rp.material, hex(rp.color), false)
	end
end

local function buildTunnels(mapRoot)
	for _, t in ipairs(MapLayout.Tunnels) do
		local zf = zoneFolder(mapRoot, t.zone)
		local model = Instance.new("Model")
		model.Name = t.id
		model:SetAttribute("NameAr", t.ar)
		model:SetAttribute("NameEn", t.en)
		model:SetAttribute("Zone", t.zone)
		tag(model)
		model.Parent = zf
		local color = hex(t.color)

		rampPart(model, "Floor", t.axis, t.a0, t.y0, t.a1, t.y1, t.c0, t.c1, 1, t.material, color, false)

		-- ceiling from ceil_from to the far end, `height` above the floor line
		local function yAt(a)
			return t.y0 + (t.y1 - t.y0) * ((a - t.a0) / (t.a1 - t.a0))
		end
		local cf = t.ceil_from
		rampPart(model, "Ceiling", t.axis, cf, yAt(cf) + t.height, t.a1, t.y1 + t.height,
			t.c0 - T, t.c1 + T, 1, t.material, color:Lerp(Color3.new(0, 0, 0), 0.3), true)

		for i, w in ipairs(t.walls) do
			local a0, a1 = math.min(w[1], w[2]), math.max(w[1], w[2])
			if t.axis == "z" then
				box(model, "WallW_" .. i, t.c0 - T, w[3], a0, t.c0, w[4], a1, t.material, color)
				box(model, "WallE_" .. i, t.c1, w[3], a0, t.c1 + T, w[4], a1, t.material, color)
			else
				box(model, "WallN_" .. i, a0, w[3], t.c0 - T, a1, w[4], t.c0, t.material, color)
				box(model, "WallS_" .. i, a0, w[3], t.c1, a1, w[4], t.c1 + T, t.material, color)
			end
		end

		if t.light then
			local len = math.abs(t.a1 - t.a0)
			local n = math.max(1, math.floor(len / 60))
			local cMid = (t.c0 + t.c1) / 2
			for k = 1, n do
				local a = t.a0 + (t.a1 - t.a0) * ((k - 0.5) / n)
				local y = yAt(a) + t.height - 2
				local pos = t.axis == "z" and Vector3.new(cMid, y, a) or Vector3.new(a, y, cMid)
				workLight(model, "WorkLight" .. k, pos, 40)
			end
		end
		local midA = (t.a0 + t.a1) / 2
		local cMid = (t.c0 + t.c1) / 2
		local lp = t.axis == "z" and Vector3.new(cMid, yAt(midA) + 6, midA) or Vector3.new(midA, yAt(midA) + 6, cMid)
		label(getFolder(mapRoot, "Labels"), t.ar .. "\n" .. t.en, lp, nil, 120)
	end
end

local function buildTrusses(mapRoot)
	for _, tr in ipairs(MapLayout.Trusses) do
		local f = getFolder(zoneFolder(mapRoot, tr.zone), "Ladders")
		local p = newPart("TrussPart", f, tr.id)
		p.Size = Vector3.new(2, tr.height, 2)
		p.CFrame = CFrame.new(tr.x, tr.y0 + tr.height / 2, tr.z)
		p.Color = Color3.fromRGB(110, 96, 74)
		p.Material = Enum.Material.Metal
	end
end

local function buildBoundaries(mapRoot)
	local f = getFolder(mapRoot, "Boundaries")
	for _, b in ipairs(MapLayout.Boundaries) do
		local r = b.rect
		local p = box(f, b.id, r.x0, b.y0, r.z0, r.x1, b.y1, r.z1, "ForceField", Color3.fromRGB(224, 85, 85))
		if p then
			p.CanQuery = false -- the camera ignores it
			p.CastShadow = false
			p.Transparency = DEBUG_TRANSPARENCY.Boundary
			p:SetAttribute("TLC_MarkerKind", "Boundary")
		end
	end
end

local function buildSpawn(mapRoot)
	local cp = MapLayout.Checkpoints[1]
	local pos, look = v3(cp.pos), v3(cp.look)
	local f = zoneFolder(mapRoot, cp.zone)
	local spawn = newPart("SpawnLocation", f, "TLC_Spawn")
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.lookAt(Vector3.new(pos.X, 0.7, pos.Z), Vector3.new(look.X, 0.7, look.Z))
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 0.6
	spawn.CanCollide = false
	spawn.Color = Color3.fromRGB(76, 175, 80)
	spawn.Material = Enum.Material.SmoothPlastic
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
end

local function buildMarkers()
	-- puzzles / interactables
	local puzzles = getPath(workspace, { "Interactables", "Puzzles" })
	for _, p in ipairs(MapLayout.Puzzles) do
		local m = marker(puzzles, p.id, "Puzzle", Vector3.new(1.6, 1.6, 1.6), CFrame.new(v3(p.pos)),
			Color3.fromRGB(242, 201, 76), Enum.PartType.Ball)
		m:SetAttribute("PuzzleId", p.id)
		m:SetAttribute("Zone", p.zone)
		m:SetAttribute("NameAr", p.ar)
		label(m.Parent, p.id .. "\n" .. p.ar, v3(p.pos) + Vector3.new(0, 2.6, 0), Color3.fromRGB(255, 226, 140), 60)
	end

	-- checkpoints
	local cps = getPath(workspace, { "Triggers", "Checkpoints" })
	for i, c in ipairs(MapLayout.Checkpoints) do
		local pos, look = v3(c.pos), v3(c.look)
		local m = marker(cps, c.id, "Checkpoint", Vector3.new(4, 0.4, 4),
			CFrame.lookAt(pos - Vector3.new(0, 2.6, 0), Vector3.new(look.X, pos.Y - 2.6, look.Z)),
			Color3.fromRGB(76, 175, 80))
		m:SetAttribute("CheckpointIndex", i)
		m:SetAttribute("Zone", c.zone)
		m:SetAttribute("NameAr", c.ar)
		label(cps, string.format("CP%02d %s", i, c.ar), pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(150, 230, 150), 80)
	end

	-- monster points
	for _, mp in ipairs(MapLayout.MonsterPoints) do
		local folderName = mp.type == "spawn" and "SpawnPoints" or (mp.type == "observe" and "ObservePoints" or "PatrolNodes")
		local f = getPath(workspace, { "Monster", folderName })
		local kind = mp.type == "spawn" and "MonsterSpawn" or (mp.type == "observe" and "MonsterObserve" or "MonsterPatrol")
		local pos = v3(mp.pos)
		local size = mp.type == "patrol" and Vector3.new(1, 1, 1) or Vector3.new(2.5, 7.5, 2.5)
		local cf = CFrame.new(pos + Vector3.new(0, size.Y / 2, 0))
		local m = marker(f, mp.id, kind, size, cf, Color3.fromRGB(217, 59, 59))
		m:SetAttribute("PointType", mp.type)
		m:SetAttribute("Zone", mp.zone)
		if mp.ar then
			m:SetAttribute("NameAr", mp.ar)
		end
	end

	-- cinematic cameras
	local cams = getFolder(workspace, "CinematicPoints")
	for _, c in ipairs(MapLayout.Cinematics) do
		local m = marker(cams, c.id, "Cinematic", Vector3.new(1.2, 1.2, 2.4),
			CFrame.lookAt(v3(c.pos), v3(c.look)), Color3.fromRGB(167, 123, 214))
		m:SetAttribute("Zone", c.zone)
		m:SetAttribute("NameAr", c.ar)
		m:SetAttribute("LookAt", v3(c.look))
	end

	-- zone volumes
	local zones = getPath(workspace, { "Triggers", "Zones" })
	for i, tr in ipairs(MapLayout.Triggers) do
		local b = tr.box
		local m = marker(zones, string.format("Zone%02d_%d", tr.zone, i), "Trigger",
			Vector3.new(b[4] - b[1], b[5] - b[2], b[6] - b[3]),
			CFrame.new((b[1] + b[4]) / 2, (b[2] + b[5]) / 2, (b[3] + b[6]) / 2), zoneColor(tr.zone))
		m.Material = Enum.Material.ForceField
		m:SetAttribute("Zone", tr.zone)
		m:SetAttribute("Priority", tr.priority)
	end
end

local function finalRoomAnchor(mapRoot)
	-- Phase 2 fills this with the "night of 2008" prop set for Noura's room (finale).
	local final = getFolder(mapRoot, "FinalRoom")
	local model = Instance.new("Model")
	model.Name = "NouraRoom_FinalState"
	model:SetAttribute("Description", "Phase 2: props for Noura's room as it was in 2008 (shown during the finale only)")
	model:SetAttribute("SourceSpace", "H_NouraRoom")
	tag(model)
	model.Parent = final
end

---------------------------------------------------------------------------- public API

function MapBuilder.Clear(): number
	local roots = { "Map", "Interactables", "Triggers", "CinematicPoints", "Monster" }
	local victims = {}
	for _, name in ipairs(roots) do
		local root = workspace:FindFirstChild(name)
		if root then
			for _, d in ipairs(root:GetDescendants()) do
				if d:GetAttribute(TAG) then
					table.insert(victims, d)
				end
			end
		end
	end
	for _, v in ipairs(victims) do
		if v.Parent then
			v:Destroy()
		end
	end
	workspace:SetAttribute("TLC_MapVersion", nil)
	return #victims
end

function MapBuilder.SetDebugVisible(visible: boolean)
	for _, name in ipairs({ "Map", "Interactables", "Triggers", "CinematicPoints", "Monster" }) do
		local root = workspace:FindFirstChild(name)
		if root then
			for _, d in ipairs(root:GetDescendants()) do
				local kind = d:GetAttribute("TLC_MarkerKind")
				if kind and d:IsA("BasePart") then
					if kind == "Label" then
						local gui = d:FindFirstChildOfClass("BillboardGui")
						if gui then
							gui.Enabled = visible
						end
					elseif kind ~= "WorkLight" then
						d.Transparency = visible and (DEBUG_TRANSPARENCY[kind] or 0.5) or 1
					end
				end
			end
		end
	end
	workspace:SetAttribute("TLC_DebugVisible", visible)
end

function MapBuilder.SetWorkLights(enabled: boolean)
	local map = workspace:FindFirstChild("Map")
	if not map then
		return
	end
	for _, d in ipairs(map:GetDescendants()) do
		if d:IsA("PointLight") and d.Parent and d.Parent:GetAttribute("TLC_MarkerKind") == "WorkLight" then
			d.Enabled = enabled
		end
	end
end

-- Neutral night lighting so the greybox is readable. Phase 7 replaces it with the real presets.
function MapBuilder.ApplyBlockoutLighting()
	Lighting.ClockTime = 21
	Lighting.Brightness = 1.2
	Lighting.Ambient = Color3.fromRGB(70, 70, 80)
	Lighting.OutdoorAmbient = Color3.fromRGB(105, 105, 120)
	Lighting.FogColor = Color3.fromRGB(30, 32, 40)
	Lighting.FogStart = 150
	Lighting.FogEnd = 900
	Lighting.GlobalShadows = true
end

export type BuildOptions = {
	debugVisible: boolean?,
	workLights: boolean?,
	removeTemplateBaseplate: boolean?,
	blockoutLighting: boolean?,
}

function MapBuilder.Build(options: BuildOptions?)
	options = options or {}
	local t0 = os.clock()
	stats = { parts = 0, markers = 0, warnings = 0 }

	local removed = MapBuilder.Clear()

	-- The default template Baseplate sits at Y = 0 and would cover the stair pit, the well
	-- and the trapdoor. Move it to ServerStorage (reversible) instead of deleting it.
	if options.removeTemplateBaseplate ~= false then
		local bp = workspace:FindFirstChild("Baseplate")
		if bp and bp:IsA("BasePart") then
			bp.Parent = ServerStorage
			warn("[MapBuilder] moved Workspace.Baseplate to ServerStorage (it would cover the holes in the ground)")
		end
	end
	for _, d in ipairs(workspace:GetChildren()) do
		if d:IsA("SpawnLocation") and not d:GetAttribute(TAG) then
			warn("[MapBuilder] another SpawnLocation exists at Workspace." .. d.Name .. "; disable it so players start at CP01")
			stats.warnings += 1
		end
	end

	local mapRoot = getFolder(workspace, "Map")
	for _, path in pairs(ZONE_FOLDERS) do
		getPath(mapRoot, path)
	end
	getFolder(mapRoot, "FinalRoom")
	for _, name in ipairs({ "NPCs", "Monster", "Triggers", "Interactables", "CinematicPoints" }) do
		getFolder(workspace, name)
	end
	local doorsFolder = getPath(workspace, { "Interactables", "Doors" })

	buildGround(mapRoot)
	buildBlocks(mapRoot)
	buildRings(mapRoot, doorsFolder)
	buildSpaces(mapRoot, doorsFolder)
	buildFreeDoors(doorsFolder)
	buildSlabs(mapRoot)
	buildRamps(mapRoot)
	buildTunnels(mapRoot)
	buildTrusses(mapRoot)
	buildBoundaries(mapRoot)
	buildSpawn(mapRoot)
	buildMarkers()
	finalRoomAnchor(mapRoot)

	if options.debugVisible == false then
		MapBuilder.SetDebugVisible(false)
	else
		workspace:SetAttribute("TLC_DebugVisible", true)
	end
	if options.workLights == false then
		MapBuilder.SetWorkLights(false)
	end
	if options.blockoutLighting ~= false then
		MapBuilder.ApplyBlockoutLighting()
	end

	workspace:SetAttribute("TLC_MapVersion", "phase1-blockout")
	local elapsed = os.clock() - t0
	print(string.format(
		"[MapBuilder] THE LAST CALL blockout built: %d parts (%d markers), %d old parts removed, %d warnings, %.2fs",
		stats.parts, stats.markers, removed, stats.warnings, elapsed))
	return table.clone(stats)
end

return MapBuilder

--!nonstrict
--[[
	MapQueries: read-only helpers over MapLayout, shared by server and client.

	Location : ReplicatedStorage > SharedModules > MapQueries   (ModuleScript)

	MapQueries.ZoneAt(position)          -> zoneId?, zoneDef?   (highest-priority trigger box wins)
	MapQueries.GetZone(zoneId)           -> zoneDef?
	MapQueries.GetCheckpointCFrame(key)  -> CFrame?  (key = index 1..8 or id such as "CP05_Shelter")
	MapQueries.GetPuzzle(id)             -> puzzleDef?
	MapQueries.GetCinematic(id)          -> cameraCFrame?, def?
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MapLayout = require(ReplicatedStorage:WaitForChild("Configuration"):WaitForChild("MapLayout"))

local MapQueries = {}

local zonesById = {}
for _, z in ipairs(MapLayout.Zones) do
	zonesById[z.id] = z
end

local puzzlesById = {}
for _, p in ipairs(MapLayout.Puzzles) do
	puzzlesById[p.id] = p
end

local cinematicsById = {}
for _, c in ipairs(MapLayout.Cinematics) do
	cinematicsById[c.id] = c
end

local function v3(t)
	return Vector3.new(t[1], t[2], t[3])
end

function MapQueries.GetZone(zoneId: number)
	return zonesById[zoneId]
end

function MapQueries.ZoneAt(position: Vector3)
	local best, bestPriority = nil, -math.huge
	for _, tr in ipairs(MapLayout.Triggers) do
		local b = tr.box
		if position.X >= b[1] and position.X <= b[4]
			and position.Y >= b[2] and position.Y <= b[5]
			and position.Z >= b[3] and position.Z <= b[6]
			and tr.priority > bestPriority then
			best, bestPriority = tr.zone, tr.priority
		end
	end
	return best, best and zonesById[best] or nil
end

function MapQueries.GetCheckpointCFrame(key): CFrame?
	local cp
	if typeof(key) == "number" then
		cp = MapLayout.Checkpoints[key]
	else
		for _, c in ipairs(MapLayout.Checkpoints) do
			if c.id == key then
				cp = c
				break
			end
		end
	end
	if not cp then
		return nil
	end
	local pos, look = v3(cp.pos), v3(cp.look)
	return CFrame.lookAt(pos, Vector3.new(look.X, pos.Y, look.Z))
end

function MapQueries.GetPuzzle(id: string)
	return puzzlesById[id]
end

function MapQueries.GetCinematic(id: string)
	local c = cinematicsById[id]
	if not c then
		return nil, nil
	end
	return CFrame.lookAt(v3(c.pos), v3(c.look)), c
end

MapQueries.Layout = MapLayout

return MapQueries

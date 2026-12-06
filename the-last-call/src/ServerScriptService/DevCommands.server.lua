--!nonstrict
--[[
	DevCommands: chat commands for testing the map (Phase 1).
	Location : ServerScriptService > DevCommands   (Script)

	Enabled in Studio. In a live server they work only for DevConfig.DevCommandUserIds.

	/cp <1-8>        teleport to a checkpoint  (e.g. /cp 5 = shelter main hall)
	/tp <id>         teleport next to a puzzle marker (e.g. /tp P24 or /tp P24_FatherTape)
	/cam <id>        teleport to a cinematic camera point (e.g. /cam C09)
	/zone            print the zone you are standing in
	/debug on|off    show or hide markers, labels, zone volumes and boundaries
	/lights on|off   underground work lights
	/validate        run MapValidator (results in the server Output)
	/where           print your position
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local DevConfig = require(ReplicatedStorage.Configuration.DevConfig)
local MapQueries = require(ReplicatedStorage.SharedModules.MapQueries)
local MapBuilder = require(ServerStorage.MapTools.MapBuilder)
local MapValidator = require(ServerStorage.MapTools.MapValidator)

local Layout = MapQueries.Layout

local function allowed(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	return table.find(DevConfig.DevCommandUserIds, player.UserId) ~= nil
end

local function root(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") or nil
end

local function teleport(player: Player, cf: CFrame)
	local character = player.Character
	if character then
		character:PivotTo(cf)
	end
end

local function findByPrefix(list, key: string)
	key = string.upper(key)
	for _, item in ipairs(list) do
		local id = string.upper(item.id)
		if id == key or string.sub(id, 1, #key + 1) == key .. "_" then
			return item
		end
	end
	return nil
end

local validating = false

local function run(player: Player, text: string)
	if not allowed(player) then
		return
	end
	local args = string.split(string.gsub(text, "^%s+", ""), " ")
	local cmd = string.lower(args[1] or "")
	local arg = args[2]

	if cmd == "/cp" then
		local n = tonumber(arg)
		local cf = n and MapQueries.GetCheckpointCFrame(n)
		if cf then
			teleport(player, cf)
			print(string.format("[Dev] %s -> %s", player.Name, Layout.Checkpoints[n].id))
		else
			print("[Dev] usage: /cp 1-" .. #Layout.Checkpoints)
		end
	elseif cmd == "/tp" and arg then
		local p = findByPrefix(Layout.Puzzles, arg)
		if p then
			local pos = Vector3.new(p.pos[1], p.pos[2], p.pos[3])
			-- stand 3 studs away, at floor height + 3
			teleport(player, CFrame.new(pos + Vector3.new(0, 1.5, 0) + Vector3.new(2.5, 0, 0), pos))
			print("[Dev] " .. player.Name .. " -> " .. p.id .. "  " .. p.ar)
		else
			print("[Dev] unknown puzzle id " .. arg)
		end
	elseif cmd == "/cam" and arg then
		local c = findByPrefix(Layout.Cinematics, arg)
		if c then
			local cf = MapQueries.GetCinematic(c.id)
			teleport(player, cf)
			print("[Dev] " .. player.Name .. " -> camera " .. c.id .. "  " .. c.ar)
		else
			print("[Dev] unknown camera id " .. arg)
		end
	elseif cmd == "/zone" then
		local r = root(player)
		if r then
			local id, def = MapQueries.ZoneAt(r.Position)
			print(string.format("[Dev] %s is in zone %s: %s / %s", player.Name, tostring(id),
				def and def.ar or "-", def and def.en or "outside every zone"))
		end
	elseif cmd == "/where" then
		local r = root(player)
		if r then
			local p = r.Position
			print(string.format("[Dev] %s at (%.1f, %.1f, %.1f)", player.Name, p.X, p.Y, p.Z))
		end
	elseif cmd == "/debug" then
		MapBuilder.SetDebugVisible(arg ~= "off")
		print("[Dev] debug markers " .. (arg ~= "off" and "on" or "off"))
	elseif cmd == "/lights" then
		MapBuilder.SetWorkLights(arg ~= "off")
		print("[Dev] work lights " .. (arg ~= "off" and "on" or "off"))
	elseif cmd == "/validate" then
		if validating then
			print("[Dev] validation already running")
			return
		end
		validating = true
		task.spawn(function()
			MapValidator.Run()
			validating = false
		end)
	end
end

-- A message can arrive both through Player.Chatted and through a TextChatCommand; run it once.
local lastSeen = {}
local function handle(player: Player, text: string)
	if string.sub(text, 1, 1) ~= "/" then
		return
	end
	local key = player.UserId .. "|" .. text
	local now = os.clock()
	if lastSeen[key] and now - lastSeen[key] < 0.5 then
		return
	end
	lastSeen[key] = now
	run(player, text)
end

Players.PlayerAdded:Connect(function(player)
	player.Chatted:Connect(function(message)
		handle(player, message)
	end)
end)
for _, player in ipairs(Players:GetPlayers()) do
	player.Chatted:Connect(function(message)
		handle(player, message)
	end)
end

-- TextChatService: register the commands so the chat does not post them as messages.
if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
	local folder = TextChatService:FindFirstChild("TextChatCommands") or Instance.new("Folder")
	folder.Name = "TextChatCommands"
	folder.Parent = TextChatService
	for _, alias in ipairs({ "/cp", "/tp", "/cam", "/zone", "/where", "/debug", "/lights", "/validate" }) do
		local command = Instance.new("TextChatCommand")
		command.Name = "TLC_" .. string.sub(alias, 2)
		command.PrimaryAlias = alias
		command.Parent = folder
		command.Triggered:Connect(function(source: TextSource, unfilteredText: string)
			local player = Players:GetPlayerByUserId(source.UserId)
			if player then
				handle(player, unfilteredText)
			end
		end)
	end
end

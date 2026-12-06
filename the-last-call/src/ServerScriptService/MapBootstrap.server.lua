--!nonstrict
--[[
	MapBootstrap: makes sure the Phase 1 blockout exists when the game starts.

	Location : ServerScriptService > MapBootstrap   (Script)

	- If the map was baked in edit mode (Command Bar Build), nothing is rebuilt.
	- Otherwise, when DevConfig.BuildBlockoutAtRuntimeIfMissing is true, it builds the map
	  at server start and respawns anyone who loaded before it was ready.
	- Applies the debug visibility and work-light switches from DevConfig.
	- In Studio, runs MapValidator in the background (DevConfig.RunMapValidationOnPlay).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DevConfig = require(ReplicatedStorage.Configuration.DevConfig)
local MapBuilder = require(ServerStorage.MapTools.MapBuilder)
local MapValidator = require(ServerStorage.MapTools.MapValidator)

local builtNow = false
if workspace:GetAttribute("TLC_MapVersion") == nil then
	if DevConfig.BuildBlockoutAtRuntimeIfMissing then
		MapBuilder.Build({
			debugVisible = DevConfig.ShowDebugMarkers,
			workLights = DevConfig.WorkLights,
			blockoutLighting = DevConfig.BlockoutLighting,
		})
		builtNow = true
	else
		warn("[MapBootstrap] No map found. Build it with: require(game.ServerStorage.MapTools.MapBuilder).Build()")
	end
else
	MapBuilder.SetDebugVisible(DevConfig.ShowDebugMarkers)
	MapBuilder.SetWorkLights(DevConfig.WorkLights)
	if DevConfig.BlockoutLighting then
		MapBuilder.ApplyBlockoutLighting()
	end
end

-- Characters that spawned before the runtime build would have fallen through the world.
if builtNow then
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			task.spawn(function()
				player:LoadCharacter()
			end)
		end
	end
end

if RunService:IsStudio() and DevConfig.RunMapValidationOnPlay and workspace:GetAttribute("TLC_MapVersion") then
	task.delay(2, function()
		MapValidator.Run()
	end)
end

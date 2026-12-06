--!strict
--[[
	DevConfig: development switches for testing the blockout (Phase 1).
	Location : ReplicatedStorage > Configuration > DevConfig   (ModuleScript)

	Before publishing: set ShowDebugMarkers = false, WorkLights = false,
	RunMapValidationOnPlay = false and BuildBlockoutAtRuntimeIfMissing = false.
]]

return {
	-- If the map was not baked into the place (Command Bar Build), build it when the server starts.
	BuildBlockoutAtRuntimeIfMissing = true,

	-- Neon markers, zone volumes, boundaries and floating labels.
	ShowDebugMarkers = true,

	-- Temporary lights underground so testers can see the greybox (Phase 7 replaces them).
	WorkLights = true,

	-- Neutral night lighting for the greybox (Phase 7 replaces it with the real presets).
	BlockoutLighting = true,

	-- Run MapValidator automatically in Studio Play mode and print the report to Output.
	RunMapValidationOnPlay = true,

	-- Chat commands (/cp, /zone, /tp, /debug, /lights, /validate). Always on in Studio;
	-- in a live server only for these UserIds.
	DevCommandUserIds = {} :: { number },
}

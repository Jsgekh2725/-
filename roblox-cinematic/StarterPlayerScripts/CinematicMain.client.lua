--[[
	CinematicMain (LocalScript)
	المكان: StarterPlayer > StarterPlayerScripts > CinematicMain

	يشغّل السينمائية كاملة: poxacot ضد mohmmedda
	المشاهد 1-8 بالترتيب، وبعد النهاية اضغط R لإعادة التشغيل.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local mods = ReplicatedStorage:WaitForChild("CinematicModules")
local Config = require(mods:WaitForChild("Config"))
local Util = require(mods:WaitForChild("Util"))
local Rig = require(mods:WaitForChild("Rig"))
local Characters = require(mods:WaitForChild("Characters"))
local MonsterRobux = require(mods:WaitForChild("MonsterRobux"))
local MonsterTree = require(mods:WaitForChild("MonsterTree"))
local VFX = require(mods:WaitForChild("VFX"))
local Env = require(mods:WaitForChild("Environment"))
local Cam = require(mods:WaitForChild("CameraDirector"))
local UI = require(mods:WaitForChild("UI"))
local ScenesA = require(mods:WaitForChild("ScenesA"))
local ScenesB = require(mods:WaitForChild("ScenesB"))

local player = Players.LocalPlayer
local running = false
local finished = false
local current = nil

-- تثبيت شخصية اللاعب أثناء العرض (حتى ما يطيح أو يتحرك)
local function freezePlayer(on)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.Anchored = on
	end
end

local function cleanup()
	if not current then
		return
	end
	Util.reset()
	if current.music then
		current.music:Destroy()
	end
	if current.world then
		current.world:Destroy()
	end
	VFX.clear()
	if VFX.folder then
		VFX.folder:Destroy()
		VFX.folder = nil
	end
	Env.destroy()
	Env.restoreLighting()
	Cam.stop()
	UI.destroy()
	freezePlayer(false)
	current = nil
end

local function run()
	if running then
		return
	end
	running = true
	finished = false

	UI.init()
	freezePlayer(true)
	local O = Config.ArenaOrigin
	Env.setupLighting()
	Env.build(O)
	VFX.init(workspace, O.Y)
	local world = Instance.new("Folder")
	world.Name = "CinematicActors"
	world.Parent = workspace
	Cam.start(Env)
	Cam.cut(CFrame.lookAt(O + Vector3.new(80, 50, 80), O), 50)

	local ctx = {
		U = Util, Cam = Cam, UI = UI, VFX = VFX, Env = Env, Rig = Rig,
		Chars = Characters, MR = MonsterRobux, MT = MonsterTree, Config = Config,
		O = O, gy = O.Y, world = world, s = {},
	}
	current = { world = world }

	ctx.P = Characters.create("poxacot", world)
	ctx.M = Characters.create("mohmmedda", world)
	ctx.P:setCF(CFrame.new(O + Vector3.new(0, 0, 18)))
	ctx.M:setCF(CFrame.new(O + Vector3.new(0, 0, -18)))

	current.music = Util.sound("Music", { looped = true })
	task.wait(Config.StartDelay)

	local scenes = {
		ScenesA.scene1, ScenesA.scene2, ScenesA.scene3, ScenesA.scene4,
		ScenesB.scene5, ScenesB.scene6, ScenesB.scene7, ScenesB.scene8,
	}
	local ok, err = pcall(function()
		for _, scene in ipairs(scenes) do
			scene(ctx)
		end
	end)
	if not ok then
		warn("[Cinematic] خطأ أثناء التشغيل: " .. tostring(err))
	end

	UI.showReplay(true)
	finished = true
	running = false
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Config.ReplayKey and finished and not running then
		cleanup()
		task.wait(0.3)
		task.spawn(run)
	end
end)

if Config.AutoStart then
	-- ننتظر شخصية اللاعب تتحمل
	if not player.Character then
		player.CharacterAdded:Wait()
	end
	task.wait(1)
	task.spawn(run)
end

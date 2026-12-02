--[[
	Runtime  (ModuleScript)
	المكان: ServerScriptService > Modules > Runtime

	يدير مجلدات الأشياء المؤقتة داخل Workspace:
		Workspace > PalmFarmRuntime > Player_<UserId>
	كل ما يُنشأ أثناء اللعب (تربة، نخلات، تمر) يوضع داخل مجلد اللاعب،
	وبهذا يصبح التنظيف عند خروجه عملية واحدة بسيطة.
]]

local Workspace = game:GetService("Workspace")
local Config = require(script.Parent.Config)

local Runtime = {}

local rootFolder

function Runtime.init()
	rootFolder = Workspace:FindFirstChild(Config.RuntimeFolderName)
	if not rootFolder then
		rootFolder = Instance.new("Folder")
		rootFolder.Name = Config.RuntimeFolderName
		rootFolder.Parent = Workspace
	end
	return rootFolder
end

function Runtime.getRoot()
	if not rootFolder then
		Runtime.init()
	end
	return rootFolder
end

function Runtime.getPlayerFolder(player)
	local root = Runtime.getRoot()
	local name = "Player_" .. tostring(player.UserId)
	local folder = root:FindFirstChild(name)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = name
		folder:SetAttribute("OwnerUserId", player.UserId)
		folder.Parent = root
	end
	return folder
end

function Runtime.clearPlayer(player)
	local root = Runtime.getRoot()
	local folder = root:FindFirstChild("Player_" .. tostring(player.UserId))
	if folder then
		folder:Destroy()
	end
end

return Runtime

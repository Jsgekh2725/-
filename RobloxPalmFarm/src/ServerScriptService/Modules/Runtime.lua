--[[
	Runtime  (ModuleScript)
	المكان: ServerScriptService > Modules > Runtime

	يدير مجلدات الأشياء المؤقتة داخل Workspace:
		Workspace > PalmFarmRuntime > Player_<UserId> > Plant_<Id>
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

-- مجلد خاص بكل نخلة (يُستخدم عند الزراعة وعند الاسترجاع من الحفظ)
function Runtime.createPlantContainer(player, plantId)
	local parent = Runtime.getPlayerFolder(player)
	local name = "Plant_" .. tostring(plantId)
	local existing = parent:FindFirstChild(name)
	if existing then
		return existing
	end
	local container = Instance.new("Folder")
	container.Name = name
	container:SetAttribute("OwnerUserId", player.UserId)
	container:SetAttribute("PlantId", plantId)
	container.Parent = parent
	return container
end

function Runtime.clearPlayer(player)
	local root = Runtime.getRoot()
	local folder = root:FindFirstChild("Player_" .. tostring(player.UserId))
	if folder then
		folder:Destroy()
	end
end

return Runtime

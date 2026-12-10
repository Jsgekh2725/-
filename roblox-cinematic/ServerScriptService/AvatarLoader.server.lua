--[[
	AvatarLoader (Script)
	المكان: ServerScriptService > AvatarLoader

	يحمّل الأفاتار الحقيقي لـ poxacot و mohmmedda كـ R6
	ويحطهم في ReplicatedStorage > CinematicAvatars عشان السينمائية تستخدمهم.
	لو فشل التحميل (اسم غلط / بدون إنترنت) → السينمائية تبني شخصيات R6 بديلة تلقائياً.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("CinematicModules"):WaitForChild("Config"))

local folder = ReplicatedStorage:FindFirstChild("CinematicAvatars")
if folder then
	folder:Destroy()
end
folder = Instance.new("Folder")
folder.Name = "CinematicAvatars"
folder:SetAttribute("Done", false)
folder.Parent = ReplicatedStorage

local function load(username)
	local userId = Players:GetUserIdFromNameAsync(username)
	local desc = Players:GetHumanoidDescriptionFromUserId(userId)
	local model = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R6)
	model.Name = username
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true -- عشان ما يطيح وهو بالـ ReplicatedStorage
		end
	end
	model.Parent = folder
end

if Config.UseRealAvatars then
	for _, def in pairs(Config.Players) do
		local ok, err = pcall(load, def.Username)
		if ok then
			print("[Cinematic] تم تحميل أفاتار " .. def.Username)
		else
			warn("[Cinematic] تعذر تحميل أفاتار " .. def.Username .. " → بنستخدم شخصية بديلة. (" .. tostring(err) .. ")")
		end
	end
end

folder:SetAttribute("Done", true)

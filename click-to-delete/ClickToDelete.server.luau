--!strict
-- Decides if a click is allowed, then deletes the object for everyone.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- If ClickToDelete is still loading and code tries to use it before it's there, the script crashes.
local folder = ReplicatedStorage:WaitForChild("ClickToDelete")
local Config = require(folder.Config)
local deleteRemote = folder.DeleteObject :: RemoteEvent

local deletedAt: { [Player]: number } = {}

-- `object` comes from the player's computer, so it could be anything.
deleteRemote.OnServerEvent:Connect(function(player: Player, object: unknown)
	if typeof(object) ~= "Instance" or not object:IsDescendantOf(workspace) then
		return
	end
	local now = os.clock()
	if now - (deletedAt[player] or 0) < Config.Cooldown or not Config.canDelete(player.Character, object) then
		return
	end
	deletedAt[player] = now

	-- Swapping the tag stops a second click, and tells every player's computer to play the animation.
	object:RemoveTag("Deletable")
	object:AddTag("Deleting")
	for _, part in object:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanQuery = false
		end
	end
	task.delay(Config.FadeTime + 0.5, object.Destroy, object) -- the extra time is for players with lag
end)

Players.PlayerRemoving:Connect(function(player)
	deletedAt[player] = nil
end)

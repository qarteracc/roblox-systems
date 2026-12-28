--!strict
-- Makes every player's pet follow them, and spins the coins.
-- Each computer moves the pets itself, so they look smooth and the server has less to do.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local pets = ReplicatedStorage:WaitForChild("PetShop"):WaitForChild("Pets")

local SPOT = CFrame.new(4, 0, 3) -- to the right and a bit behind
local FOLLOW_SPEED = 6
local HOP_HEIGHT = 0.8

local following: { [Player]: { Model: Model, Position: Vector3 } } = {}

local function removePet(player: Player)
	if following[player] then
		following[player].Model:Destroy()
		following[player] = nil
	end
end

local function movePet(player: Player, deltaTime: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local name = player:GetAttribute("Equipped")
	local source = name and pets:FindFirstChild(name)
	if following[player] and following[player].Model.Name ~= name then
		removePet(player)
	end
	if not root or not source then
		removePet(player)
		return
	end

	local goal = (root.CFrame * SPOT).Position
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character :: any }
	local ground = workspace:Raycast(goal, Vector3.yAxis * -20, params)
	goal = if ground then ground.Position else goal - Vector3.yAxis * 3

	if not following[player] then
		local model = source:Clone()
		model.Parent = workspace
		following[player] = { Model = model, Position = goal }
	end
	local pet = following[player]
	pet.Position = pet.Position:Lerp(goal, 1 - math.exp(-FOLLOW_SPEED * deltaTime))

	-- It looks where it's going, or where the player looks once it has caught up.
	local toGoal = (goal - pet.Position) * Vector3.new(1, 0, 1)
	local moving = toGoal.Magnitude > 0.5
	local direction = if moving then toGoal else root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local turned =
		pet.Model:GetPivot().Rotation:Lerp(CFrame.lookAt(Vector3.zero, direction), math.min(deltaTime * 10, 1))
	local hop = if moving then math.abs(math.sin(os.clock() * 10)) * HOP_HEIGHT else 0
	pet.Model:PivotTo(turned + pet.Position + Vector3.yAxis * hop)
end

RunService.PreRender:Connect(function(deltaTime)
	for _, player in Players:GetPlayers() do
		movePet(player, deltaTime)
	end
	for _, coin in CollectionService:GetTagged("Coin") do
		if coin:IsDescendantOf(workspace) then
			coin.CFrame = CFrame.new(coin.Position) * CFrame.Angles(0, os.clock() * 2, 0)
		end
	end
end)

Players.PlayerRemoving:Connect(removePet)

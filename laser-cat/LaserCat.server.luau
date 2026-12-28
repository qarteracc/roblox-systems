--!strict
-- Gets the laser dot from the players, walks the cat there around the walls and plays his purr.

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = ReplicatedStorage:WaitForChild("LaserCat")
local Config = require(folder.Config)
local aimRemote = folder.Aim :: UnreliableRemoteEvent

local cat = workspace:WaitForChild("FatFloppa") :: any
local root = cat.HumanoidRootPart :: BasePart
local body = cat.Body :: BasePart
local humanoid = cat.Humanoid :: Humanoid
humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) -- hitting a wall fast can't trip him
humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
root:SetNetworkOwner(nil) -- or the nearest player's computer would move him

local purr = Instance.new("Sound")
purr.Name = "Purr"
purr.SoundId = Config.PurrSound
purr.Looped = true
purr.Volume = 3
purr.PlaybackSpeed = 1.25
purr.RollOffMode = Enum.RollOffMode.InverseTapered -- louder the closer you are
purr.RollOffMinDistance = 12
purr.RollOffMaxDistance = 150
purr.Parent = root

-- Purrs are so deep that small speakers can't play them, so boost the higher part.
local equalizer = Instance.new("EqualizerSoundEffect")
equalizer.LowGain = -6
equalizer.MidGain = 10
equalizer.HighGain = 5
equalizer.Parent = purr
purr:Play()

-- He walks through players, or he gets stuck on them.
PhysicsService:RegisterCollisionGroup("Cat")
PhysicsService:RegisterCollisionGroup("Players")
PhysicsService:CollisionGroupSetCollidable("Cat", "Players", false)
root.CollisionGroup = "Cat"

local function setPlayersGroup(thing: Instance)
	if thing:IsA("BasePart") then
		thing.CollisionGroup = "Players"
	end
end

local function addCharacter(character: Model)
	for _, thing in character:GetDescendants() do
		setPlayersGroup(thing)
	end
	character.DescendantAdded:Connect(setPlayersGroup)
end

local function addPlayer(player: Player)
	player.CharacterAdded:Connect(addCharacter)
	if player.Character then
		addCharacter(player.Character)
	end
end

Players.PlayerAdded:Connect(addPlayer)
for _, player in Players:GetPlayers() do
	addPlayer(player)
end

local leader: Player? -- whose laser he follows
local dot = Vector3.zero
local dotTime = 0

local function laserIsOn(): boolean
	return os.clock() - dotTime < 0.5
end

-- `point` comes from the player's computer, so it could be anything.
aimRemote.OnServerEvent:Connect(function(player: Player, point: unknown)
	local tool = player.Character and player.Character:FindFirstChild("Laser Pointer") :: any
	if not tool or typeof(point) ~= "Vector3" then
		return
	end
	local inRange = (point - tool.Handle.Position).Magnitude <= Config.LaserRange
	if not inRange then
		return
	end
	tool.Handle.Light.EndPoint.WorldPosition = point -- so other players see it too

	-- With two lasers he stays with the first one until it turns off.
	if player == leader or not laserIsOn() then
		leader = player
		dot = point
		dotTime = os.clock()
	end
end)

-- The dot can be up on a wall, so find the floor under it.
local function floorUnder(point: Vector3): Vector3
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params:AddToFilter(cat)
	for _, player in Players:GetPlayers() do
		if player.Character then
			params:AddToFilter(player.Character)
		end
	end
	local hit = workspace:Raycast(point + Vector3.yAxis, Vector3.yAxis * -500, params)
	return if hit then hit.Position else point
end

local path = PathfindingService:CreatePath({
	AgentRadius = Config.CatRadius,
	AgentHeight = Config.CatHeight,
	AgentCanJump = false,
})
local waypoints: { PathWaypoint } = {}
local nextWaypoint = 1
local pathGoal: Vector3?

path.Blocked:Connect(function()
	pathGoal = nil -- something moved in the way, so make a new path
end)

local function flatDistance(a: Vector3, b: Vector3): number
	return ((a - b) * Vector3.new(1, 0, 1)).Magnitude
end

local function findPath(goal: Vector3)
	pathGoal = goal
	local feet = root.Position - Vector3.yAxis * (root.Size.Y / 2 + humanoid.HipHeight)
	local worked = pcall(path.ComputeAsync, path, feet, goal)
	if worked and path.Status == Enum.PathStatus.Success then
		waypoints = path:GetWaypoints()
		-- He kept running while the path was made, so skip the part he already ran.
		local closest = 1
		for index = 2, math.min(#waypoints, 6) do
			local position = waypoints[index].Position
			if flatDistance(position, root.Position) < flatDistance(waypoints[closest].Position, root.Position) then
				closest = index
			end
		end
		nextWaypoint = closest + 1
	else
		waypoints = {} -- he can't get there, so he waits
	end
end

local function chaseLaser()
	if not laserIsOn() then
		waypoints = {}
		pathGoal = nil
		return
	end
	local goal = floorUnder(dot)
	if not pathGoal or (goal - pathGoal).Magnitude > Config.RepathDistance then
		findPath(goal)
	end
end

local speed = Config.StartSpeed

local function run(deltaTime: number)
	local waypoint = waypoints[nextWaypoint]
	while waypoint do
		local isLast = nextWaypoint == #waypoints
		local reached = flatDistance(waypoint.Position, root.Position) <= (if isLast then Config.StopDistance else 4)
		-- At full speed he can miss a point, so running past it counts too, or he circles back for it.
		local pathDirection = waypoint.Position - waypoints[nextWaypoint - 1].Position
		local ranPast = not isLast and pathDirection:Dot(root.Position - waypoint.Position) > 0
		if not (reached or ranPast) then
			break
		end
		nextWaypoint += 1
		waypoint = waypoints[nextWaypoint]
	end
	if not waypoint then
		speed = Config.StartSpeed
		humanoid:Move(Vector3.zero)
		return
	end

	local distanceLeft = flatDistance(waypoint.Position, root.Position)
	for index = nextWaypoint, #waypoints - 1 do
		distanceLeft += flatDistance(waypoints[index].Position, waypoints[index + 1].Position)
	end
	-- The fastest he can go and still stop in time.
	local brakeSpeed = math.sqrt(2 * Config.Braking * distanceLeft)
	speed = math.min(speed + Config.Acceleration * deltaTime, Config.TopSpeed, brakeSpeed)
	humanoid.WalkSpeed = speed
	humanoid:Move(((waypoint.Position - root.Position) * Vector3.new(1, 0, 1)).Unit)
end

local softOnly = OverlapParams.new()
softOnly.FilterType = Enum.RaycastFilterType.Include

local function checkSoftThings()
	softOnly.FilterDescendantsInstances = CollectionService:GetTagged("Soft")
	local touching = workspace:GetPartBoundsInBox(body.CFrame, body.Size + Vector3.one, softOnly)
	cat:SetAttribute("OnSoftThing", #touching > 0) -- every player's computer shakes him
end

-- Finding a path takes a moment, so it runs next to the steering below.
task.spawn(function()
	while true do
		chaseLaser()
		task.wait(Config.RepathTime)
	end
end)

while true do
	run(task.wait())
	checkSoftThings()
end

--!strict
-- Points your laser at the mouse, and makes the cat waddle and shake.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local folder = ReplicatedStorage:WaitForChild("LaserCat")
local Config = require(folder:WaitForChild("Config"))
local aimRemote = folder:WaitForChild("Aim") :: UnreliableRemoteEvent

local player = Players.LocalPlayer

local function findDot(character: Model, hand: Vector3): Vector3?
	local mouse = UserInputService:GetMouseLocation()
	local ray = workspace.CurrentCamera:ViewportPointToRay(mouse.X, mouse.Y)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	if hit and (hit.Position - hand).Magnitude < Config.LaserRange then
		return hit.Position + hit.Normal * 0.1
	end
	return nil
end

local lastSent = 0

RunService.PreRender:Connect(function()
	local character = player.Character
	local tool = character and character:FindFirstChild("Laser Pointer") :: any
	if not character or not tool then
		return
	end
	local light = tool.Handle.Light
	local dot = findDot(character, tool.Handle.Position)
	light.Laser.Enabled = dot ~= nil
	light.EndPoint.Dot.Enabled = dot ~= nil
	if dot then
		light.EndPoint.WorldPosition = dot
		if os.clock() - lastSent > 1 / Config.SendRate then
			lastSent = os.clock()
			aimRemote:FireServer(dot)
		end
	end
end)

local cat = workspace:WaitForChild("FatFloppa")
local root = cat:WaitForChild("HumanoidRootPart") :: BasePart
local wobble = root:WaitForChild("Wobble") :: Weld
local still = wobble.C0
local steps = 0

RunService.PreRender:Connect(function(deltaTime)
	local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	local effort = math.min(speed / Config.StartSpeed, 1)
	steps += math.min(speed, 45) * deltaTime * 0.6 -- faster than this just looks like a blur
	local waddle = CFrame.new(0, math.abs(math.sin(steps)) * 0.5 * effort, 0)
		* CFrame.Angles(0, 0, math.sin(steps) * 0.12 * effort)

	local shake = CFrame.identity
	if cat:GetAttribute("OnSoftThing") then
		local function random(): number
			return (math.random() * 2 - 1) * Config.PurrShake
		end
		shake = CFrame.new(random(), random(), random())
	end
	wobble.C0 = waddle * shake * still
end)

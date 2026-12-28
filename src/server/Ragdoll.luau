--!strict
-- Makes an R6 character go limp for a moment, then stand up again.

local Players = game:GetService("Players")

local Ragdoll = {}

local LIMBS = { "Left Arm", "Right Arm", "Left Leg", "Right Leg" }

local function goLimp(character: Model): { Instance }
	local made: { Instance } = {}
	local torso = character:FindFirstChild("Torso") :: BasePart?
	if not torso then
		return made
	end
	for _, motor in torso:GetChildren() do
		if not motor:IsA("Motor6D") or not motor.Part0 or not motor.Part1 then
			continue
		end
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.CFrame, b.CFrame = motor.C0, motor.C1
		a.Parent, b.Parent = motor.Part0, motor.Part1

		local socket = Instance.new("BallSocketConstraint")
		socket.Attachment0, socket.Attachment1 = a, b
		socket.LimitsEnabled = true
		socket.UpperAngle = if motor.Name == "Neck" then 25 else 70
		socket.TwistLimitsEnabled = true
		socket.TwistLowerAngle, socket.TwistUpperAngle = -45, 45
		socket.Parent = torso
		motor.Enabled = false
		table.insert(made, a)
		table.insert(made, b)
		table.insert(made, socket)
	end

	-- Roblox keeps R6 arms and legs from touching anything, so they'd sink into the floor without these.
	for _, name in LIMBS do
		local limb = character:FindFirstChild(name) :: BasePart?
		if limb then
			local shell = Instance.new("Part")
			shell.Name = "RagdollShell"
			shell.Size = limb.Size * Vector3.new(0.7, 0.85, 0.7)
			shell.CFrame = limb.CFrame
			shell.Transparency = 1
			shell.Massless = true
			shell.CanQuery = false
			shell.CanTouch = false
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = shell, limb
			weld.Parent = shell
			local ignore = Instance.new("NoCollisionConstraint")
			ignore.Part0, ignore.Part1 = shell, torso
			ignore.Parent = shell
			shell.Parent = character
			table.insert(made, shell)
		end
	end
	return made
end

-- A nearby player's computer takes over loose body parts, and then the server can't stand a dummy back up.
local function keepOnServer(character: Model)
	if Players:GetPlayerFromCharacter(character) then
		return
	end
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			part:SetNetworkOwner(nil)
		end
	end
end

-- Waits until the character is back on its feet.
function Ragdoll.run(character: Model, humanoid: Humanoid, seconds: number)
	character:SetAttribute("Ragdolled", true)
	humanoid.RequiresNeck = false -- the neck joint is switched off below, and that would normally kill
	humanoid.PlatformStand = true
	local made = goLimp(character)
	keepOnServer(character)
	task.wait(seconds)

	if humanoid.Health > 0 then
		for _, item in made do
			item:Destroy()
		end
		for _, motor in character:GetDescendants() do
			if motor:IsA("Motor6D") then
				motor.Enabled = true
			end
		end
		humanoid.PlatformStand = false
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) -- players' own computers do this for themselves
	end
	character:SetAttribute("Ragdolled", false)
end

return Ragdoll

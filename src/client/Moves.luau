--!strict
-- Moves your own character for the dashes and the downslam. It runs on your computer, so it feels instant.

local RunService = game:GetService("RunService")

local Moves = {}

local FLAT = Vector3.new(1, 0, 1)
local STOP_DISTANCE = 4 -- the front dash ends this many studs before someone, so it doesn't run through them
local BRAKE_DISTANCE = 16 -- and starts slowing down this many studs before them
local BRAKED_SPEED = 0.45 -- the share of the speed left when it arrives
local PUSH_OFF = 0.1 -- seconds the front dash needs to reach full speed
local SLAM_HANG = 0.2 -- seconds spent turning over in the air
local SLAM_FALL = 0.14 -- seconds from there to the floor

local stopCurrent: (() -> ())? = nil

function Moves.stop()
	if stopCurrent then
		stopCurrent()
	end
end

-- Calls step every frame until it returns false, or until something else interrupts the move.
local function begin(made: { Instance }, step: (number) -> boolean, finish: (interrupted: boolean) -> ())
	Moves.stop()
	local started = os.clock()
	local connection: RBXScriptConnection
	local function stop(interrupted: boolean)
		stopCurrent = nil
		connection:Disconnect()
		for _, item in made do
			item:Destroy()
		end
		finish(interrupted)
	end
	connection = RunService.PreSimulation:Connect(function()
		if not step(os.clock() - started) then
			stop(false)
		end
	end)
	stopCurrent = function()
		stop(true)
	end
end

-- How many studs until the closest person straight ahead, or a huge number if nobody is near.
local function distanceAhead(character: Model, root: BasePart): number
	local params = OverlapParams.new()
	params.FilterDescendantsInstances = { character }
	local closest = math.huge
	local box = root.CFrame * CFrame.new(0, 0, -BRAKE_DISTANCE / 2)
	for _, part in workspace:GetPartBoundsInBox(box, Vector3.new(4, 4, BRAKE_DISTANCE), params) do
		local model = part:FindFirstAncestorOfClass("Model")
		local other = model and model:FindFirstChildOfClass("Humanoid")
		if model and other and other.RootPart and not model:GetAttribute("Ragdolled") then
			closest = math.min(closest, ((other.RootPart.Position - root.Position) * FLAT).Magnitude)
		end
	end
	return closest
end

function Moves.dash(
	character: Model,
	root: BasePart,
	humanoid: Humanoid,
	direction: string,
	info: { speed: number, time: number, finish: number, skid: number },
	track: AnimationTrack?
)
	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local mover = Instance.new("LinearVelocity")
	mover.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	mover.PrimaryTangentAxis = Vector3.xAxis
	mover.SecondaryTangentAxis = Vector3.zAxis
	mover.ForceLimitsEnabled = false
	mover.Attachment0 = attachment
	local turner = Instance.new("AlignOrientation")
	turner.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turner.Attachment0 = attachment
	turner.Responsiveness = 100
	turner.MaxTorque = math.huge

	-- You always face where the camera looks. The front dash also steers with it.
	local function getHeading(): (Vector3, Vector3)
		local camera = workspace.CurrentCamera.CFrame
		local forward = (camera.LookVector * FLAT).Unit
		if direction == "Front" then
			return forward, forward
		elseif direction == "Back" then
			return forward, -forward
		end
		return forward, camera.RightVector * (if direction == "Right" then 1 else -1)
	end
	local _, fixed = getHeading()
	local punchedBefore = character:GetAttribute("LastPunchAt")

	local function step(elapsed: number): boolean
		if elapsed >= info.time + info.skid or not root.Parent or humanoid.Health <= 0 then
			return false
		end
		local facing, heading = getHeading()
		if direction ~= "Front" then
			heading = fixed
		end
		local speed = info.speed * (1 - (1 - info.finish) * elapsed / info.time)
		local distance = if direction == "Front" then distanceAhead(character, root) else math.huge
		if elapsed > info.time then
			-- Someone just out of reach: keep the last bit of speed, so the slowing down never makes you miss.
			local left = if distance < BRAKE_DISTANCE then 1 else 1 - (elapsed - info.time) / info.skid
			speed = info.speed * info.finish * left
		end
		if direction == "Front" then
			speed *= math.min(0.3 + 0.7 * elapsed / PUSH_OFF, 1)
			local near = math.clamp((distance - STOP_DISTANCE) / (BRAKE_DISTANCE - STOP_DISTANCE), 0, 1)
			speed *= BRAKED_SPEED + (1 - BRAKED_SPEED) * near
			local arrived = near == 0
			if arrived then
				speed = 0
			end
			-- The server lands the punch a little early. Keep gliding under it until you are close.
			if character:GetAttribute("LastPunchAt") ~= punchedBefore then
				if track and track.IsPlaying then
					track:Stop(0.05)
				end
				if arrived or distance == math.huge then
					return false
				end
			end
		end
		mover.PlaneVelocity = Vector2.new(heading.X, heading.Z) * speed
		turner.CFrame = CFrame.lookAlong(Vector3.zero, facing)
		return true
	end

	begin({ attachment, mover, turner }, step, function(interrupted)
		humanoid.AutoRotate = true
		-- Otherwise the animation stands back up by itself.
		if track and interrupted then
			track:Stop(0.1)
		end
	end)
	humanoid.AutoRotate = false
	step(0)
	mover.Parent, turner.Parent = root, root
	if track then
		track:Play(0.05)
	end
end

function Moves.slam(character: Model, root: BasePart)
	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local mover = Instance.new("LinearVelocity")
	mover.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	mover.LineDirection = Vector3.yAxis
	mover.LineVelocity = 8
	mover.ForceLimitsEnabled = false
	mover.Attachment0 = attachment
	mover.Parent = root

	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	local falling = false
	begin({ attachment, mover }, function(elapsed)
		if elapsed > SLAM_HANG and not falling then
			falling = true
			local floor = workspace:Raycast(root.Position, Vector3.yAxis * -40, params)
			local drop = if floor then root.Position.Y - floor.Position.Y - 3 else 20
			mover.LineVelocity = -drop / SLAM_FALL
		end
		return elapsed < SLAM_HANG + SLAM_FALL and root.Parent ~= nil
	end, function() end)
end

return Moves

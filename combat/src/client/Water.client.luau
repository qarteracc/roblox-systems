--!strict
-- Moves the waterfall on each player's own screen: streaks fall, foam bobs, ripples ride down the stream.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local WATER_Y = -0.96
local STREAM_RADIUS = 160
local STREAM_FROM, STREAM_TO = 0.12, 1.12 -- angles around the arena, in radians

local restingFoam: { [BasePart]: CFrame } = {}

local function number(part: Instance, name: string): number
	return part:GetAttribute(name) :: number
end

RunService.Heartbeat:Connect(function()
	local now = os.clock()

	for _, item in CollectionService:GetTagged("FallingWater") do
		local part = item :: BasePart
		local top, bottom, long = number(part, "Top"), number(part, "Bottom"), number(part, "Long")
		local head = top - (now * number(part, "Speed") + number(part, "Phase")) % (top - bottom + long)
		-- Cut the streak off at the lip and at the pool.
		local upper, lower = math.min(top, head + long), math.max(bottom, head)
		local position = part.Position
		part.Size = Vector3.new(part.Size.X, math.max(0.05, upper - lower), part.Size.Z)
		part.CFrame = CFrame.new(position.X, (upper + lower) / 2, position.Z)
	end

	for _, item in CollectionService:GetTagged("BobbingFoam") do
		local part = item :: BasePart
		local rest = restingFoam[part] or part.CFrame
		restingFoam[part] = rest
		part.CFrame = rest * CFrame.new(0, 0.45 * math.sin(now * 5 + number(part, "Phase")), 0)
	end

	for _, item in CollectionService:GetTagged("StreamRipple") do
		local part = item :: BasePart
		local along = (number(part, "Phase") + now * 0.035) % 1
		local angle = STREAM_FROM + along * (STREAM_TO - STREAM_FROM)
		local radius = STREAM_RADIUS + number(part, "Offset")
		part.CFrame = CFrame.new(math.cos(angle) * radius, WATER_Y, math.sin(angle) * radius)
			* CFrame.Angles(0, math.pi / 2 - angle, 0)
		part.Transparency = 1 - math.clamp(math.min(along, 1 - along) * 8, 0, 1)
	end
end)

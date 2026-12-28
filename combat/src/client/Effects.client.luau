--!strict
-- Draws the hits, slams and dashes and plays their sounds. The server says what happened and where.
-- Nothing here changes the fight, it is only for looks.

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CombatConfig"))
local effectRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Effect") :: RemoteEvent

local WHITE = Color3.new(1, 1, 1)
local FLAT_ON_FLOOR = CFrame.Angles(math.pi / 2, 0, 0)
local FAR_AWAY = 250 -- studs. Nobody can see an effect further than this

-- All from Pro Sound Effects, a Roblox partner whose Creator Store sounds are free to use in Roblox games.
-- start skips the quiet beginning, so the sound lands exactly on the hit.
local Sounds = {
	Punch = { ids = { 9120419803, 9120419946 }, volume = 1.1, start = 0.03 }, -- Video Game Effects 11, 13: Kicks and Punches
	Block = { ids = { 9120419532, 9120419535 }, volume = 2, start = 0.03 }, -- Video Game Effects 8, 10: Kicks and Punches
	Swing = { ids = { 9125496398, 9119711209, 9119711583 }, volume = 1.4, start = 0 }, -- Dowel Swish, Swish Thin 8, 14
	Rock = { ids = { 9118617342 }, volume = 0.7, start = 0.07 }, -- Rock Impact Large Hit Scrape
	Boom = { ids = { 9114036511 }, volume = 0.8, start = 0.13 }, -- Deep Impacts 7
	Dash = { ids = { 9114161959 }, volume = 2.2, start = 0 }, -- a fast swish
}

local folder = Instance.new("Folder")
folder.Name = "Effects"
folder.Parent = workspace

local function tween(item: Instance, seconds: number, goal: { [string]: any })
	TweenService:Create(item, TweenInfo.new(seconds, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), goal):Play()
end

local function anchorAt(cframe: CFrame, seconds: number): Attachment
	local attachment = Instance.new("Attachment")
	attachment.CFrame = cframe
	attachment.Parent = workspace.Terrain
	Debris:AddItem(attachment, seconds)
	return attachment
end

local function play(name: string, position: Vector3, pitch: number?)
	local info = (Sounds :: any)[name]
	local sound = Instance.new("Sound")
	sound.SoundId = `rbxassetid://{info.ids[math.random(#info.ids)]}`
	sound.Volume = info.volume
	sound.PlaybackSpeed = (pitch or 1) * (0.93 + math.random() * 0.14)
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance, sound.RollOffMaxDistance = 18, 140
	sound.Parent = anchorAt(CFrame.new(position), 3)
	sound.TimePosition = info.start
	sound:Play()
end

-- A thin white ring that grows and fades. A smaller angle makes it a crescent.
local function ring(cframe: CFrame, from: number, to: number, width: number, seconds: number, angle: number?)
	local shape = Instance.new("CylinderHandleAdornment")
	shape.Adornee = workspace.Terrain
	shape.CFrame = cframe
	shape.Color3 = WHITE
	shape.Height = 0.05
	shape.Angle = angle or 360
	shape.Radius, shape.InnerRadius = from, math.max(from - width, 0)
	shape.Transparency = 0
	shape.Parent = folder
	tween(shape, seconds, { Radius = to, InnerRadius = to - width * 0.3 })
	-- Fades evenly, so the ring is still bright while it is growing.
	TweenService:Create(shape, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
	Debris:AddItem(shape, seconds)
end

type Burst = {
	texture: string,
	count: number,
	size: NumberSequence,
	speed: NumberRange,
	life: NumberRange,
	color: Color3,
	transparency: number,
	spread: number,
	drag: number?,
	inFront: number?, -- studs to draw it closer to the camera
	glow: number?,
}

-- Throws particles out along the direction the cframe looks.
local function burst(cframe: CFrame, info: Burst)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Texture = info.texture
	emitter.Size = info.size
	emitter.Speed = info.speed
	emitter.Lifetime = info.life
	emitter.Color = ColorSequence.new(info.color)
	emitter.Transparency = NumberSequence.new(info.transparency, 1)
	emitter.SpreadAngle = Vector2.one * info.spread
	emitter.Drag = info.drag or 6
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.ZOffset = info.inFront or 0
	emitter.LightEmission = info.glow or 0
	emitter.EmissionDirection = Enum.NormalId.Front
	emitter.Parent = anchorAt(cframe, info.life.Max + 0.5)
	emitter:Emit(info.count)
end

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

-- Drawn by art/vfx/make_textures.py
local GLINT = "rbxassetid://112393000830976"

task.spawn(function()
	local decal = Instance.new("Decal")
	decal.Texture = GLINT
	ContentProvider:PreloadAsync({ decal })
end)

-- One clean star that flashes and shrinks away, inside a thin ring that opens up.
local function glint(cframe: CFrame, size: number)
	burst(cframe, {
		texture = GLINT,
		count = 1,
		size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, size * 0.6),
			NumberSequenceKeypoint.new(0.3, size),
			NumberSequenceKeypoint.new(1, 0),
		}),
		speed = NumberRange.new(0.1),
		life = NumberRange.new(0.16),
		color = WHITE,
		transparency = 0,
		spread = 0,
		glow = 0.3,
		inFront = 1.5,
	})
	ring(cframe, size * 0.1, size * 0.45, size * 0.05, 0.22)
end

local function dust(cframe: CFrame, count: number, size: number, speed: number)
	burst(cframe, {
		texture = SMOKE,
		count = count,
		size = NumberSequence.new(size, size * 2.2),
		speed = NumberRange.new(speed * 0.4, speed),
		life = NumberRange.new(0.5, 0.9),
		color = Color3.fromRGB(70, 66, 72),
		transparency = 0.45,
		spread = 180,
	})
end

local function block(size: number, cframe: CFrame, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Size = Vector3.new(1, 0.7, 0.8) * size
	part.CFrame = cframe
	part.Color, part.Material = color, material
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Parent = folder
	return part
end

-- Little pieces of whatever floor is there, thrown into the air.
local function chunks(position: Vector3, count: number, size: number, speed: number, floor: RaycastResult?)
	if not floor then
		return
	end
	local color = if floor.Instance:IsA("Terrain")
		then workspace.Terrain:GetMaterialColor(floor.Material)
		else floor.Instance.Color
	for _ = 1, count do
		local turn = CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		local piece = block(size * (0.5 + math.random()), CFrame.new(position) * turn, color, floor.Material)
		local angle = math.random() * math.pi * 2
		local out = Vector3.new(math.cos(angle), 1 + math.random() * 1.5, math.sin(angle))
		piece.AssemblyLinearVelocity = out * speed * (0.6 + math.random() * 0.6)
		piece.AssemblyAngularVelocity = out * 12
		Debris:AddItem(piece, 1.2)
	end
end

local function findFloor(position: Vector3): RaycastResult?
	local params = RaycastParams.new()
	-- Skip the fighters, so the ground is what gets found.
	local ignore: { Instance } = { folder }
	for _, model in workspace:GetChildren() do
		if model:FindFirstChildOfClass("Humanoid") then
			table.insert(ignore, model)
		end
	end
	params.FilterDescendantsInstances = ignore
	return workspace:Raycast(position + Vector3.yAxis, Vector3.yAxis * -12, params)
end

local Draw: { [string]: (cframe: CFrame, ...any) -> () } = {}

function Draw.Swing(cframe)
	play("Swing", cframe.Position)
end

function Draw.Hit(cframe)
	play("Punch", cframe.Position)
	glint(cframe, 4.5)
	chunks(cframe.Position, 3, 0.25, 14, findFloor(cframe.Position))
end

function Draw.HeavyHit(cframe)
	play("Punch", cframe.Position, 0.8)
	play("Boom", cframe.Position, 1.3)
	glint(cframe, 6.5)
	chunks(cframe.Position, 7, 0.4, 22, findFloor(cframe.Position))
end

function Draw.Block(cframe)
	play("Block", cframe.Position)
	ring(cframe, 0.4, 2.2, 0.3, 0.2)
end

function Draw.Slam(cframe)
	local position = cframe.Position
	local flat = CFrame.new(position + Vector3.yAxis * 0.15) * FLAT_ON_FLOOR
	play("Rock", position)
	play("Boom", position, 0.9)
	ring(flat, 1, 15, 2, 0.45)
	for i = 1, 3 do
		local spin = CFrame.Angles(0, 0, i * 2.1)
		ring(flat * spin * CFrame.new(0, 0, -0.4 * i), 2, 8 + i * 2, 1.6, 0.35, 110)
	end
	dust(CFrame.new(position + Vector3.yAxis), 16, 2, 26)

	local floor = findFloor(position)
	chunks(position + Vector3.yAxis, 14, 0.8, 26, floor)
	if not floor then
		return
	end
	-- Broken ground: a circle of blocks tilted away from the middle, which sinks back after a moment.
	local color = if floor.Instance:IsA("Terrain")
		then workspace.Terrain:GetMaterialColor(floor.Material)
		else floor.Instance.Color
	for i = 1, 11 do
		local around = CFrame.new(position) * CFrame.Angles(0, i / 11 * math.pi * 2, 0)
		local size = 1.8 + math.random() * 0.9
		local up = around * CFrame.new(0, 0.1, -4.6) * CFrame.Angles(0.6, math.random() * 0.4, 0)
		local piece = block(size, up - Vector3.yAxis * 1.5, color, floor.Material)
		piece.Anchored = true
		tween(piece, 0.12, { CFrame = up })
		task.delay(2, tween, piece, 1.2, { CFrame = up - Vector3.yAxis * 2.5 })
		Debris:AddItem(piece, 3.2)
	end
end

-- One thin white line behind each hand and foot.
local function lines(character: Model, seconds: number)
	for _, name in { "Right Arm", "Left Arm", "Right Leg", "Left Leg" } do
		local limb = character:FindFirstChild(name)
		if not limb then
			continue
		end
		local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
		top.Position, bottom.Position = Vector3.new(0, -0.9, 0), Vector3.new(0, -1.06, 0)
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = top, bottom
		trail.FaceCamera = true
		trail.Lifetime = 0.22
		trail.LightEmission = 0.4
		trail.Transparency = NumberSequence.new(0, 1)
		trail.WidthScale = NumberSequence.new(1, 0)
		for _, item in { top, bottom, trail } :: { Instance } do
			item.Parent = limb
			Debris:AddItem(item, seconds + 0.3)
		end
		task.delay(seconds, function()
			trail.Enabled = false
		end)
	end
end

-- A see-through copy of the character that stays where it was and fades.
local function ghost(character: Model)
	for _, part in character:GetDescendants() do
		if not part:IsA("BasePart") or part.Transparency >= 1 then
			continue
		end
		local copy = part:Clone()
		for _, child in copy:GetChildren() do
			if not child:IsA("DataModelMesh") then
				child:Destroy()
			end
		end
		copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.CastShadow = true, false, false, false, false
		copy.Transparency = 0.6
		copy.Parent = folder
		TweenService:Create(copy, TweenInfo.new(0.3, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
		Debris:AddItem(copy, 0.3)
	end
end

function Draw.Dash(cframe, character: Model, direction: string)
	play("Dash", cframe.Position, 0.8)
	local seconds = (Config.Dashes :: any)[direction].time * 0.8 -- off before the body turns, or the lines tangle
	lines(character, seconds)
	for _ = 1, 3 do
		if not character.Parent then
			return
		end
		ghost(character)
		task.wait(seconds / 4)
	end
end

-- The mark a foot leaves: a flat rounded square with a smaller one inside, close to the colour of the floor.
local function footstep(foot: BasePart)
	local floor = findFloor(foot.Position)
	if not floor then
		return
	end
	local color = if floor.Instance:IsA("Terrain")
		then workspace.Terrain:GetMaterialColor(floor.Material)
		else floor.Instance.Color
	-- Lighter than a dark floor, darker than a bright one, so it always shows.
	local _, _, brightness = color:ToHSV()
	local tint = if brightness > 0.75 then Color3.new(0.35, 0.3, 0.25) else WHITE
	local ahead = foot.CFrame.LookVector
	local flat = ahead - floor.Normal * ahead:Dot(floor.Normal)
	if flat.Magnitude < 0.01 then
		return
	end

	local mark = Instance.new("Part")
	mark.Anchored, mark.CanCollide, mark.CanQuery, mark.CanTouch, mark.CastShadow = true, false, false, false, false
	mark.Transparency = 1
	mark.Size = Vector3.new(0.8, 0.05, 0.8)
	mark.CFrame = CFrame.lookAlong(floor.Position + floor.Normal * 0.05, flat, floor.Normal)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.CanvasSize = Vector2.new(100, 100)
	gui.LightInfluence = 1
	gui.Parent = mark
	local fade = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for i, size in { 1, 0.45 } do
		local square = Instance.new("Frame")
		square.AnchorPoint, square.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		square.Size = UDim2.fromScale(size, size)
		square.BackgroundColor3 = color:Lerp(tint, 0.2 * i)
		square.BackgroundTransparency = 0.15
		square.BorderSizePixel = 0
		square.ZIndex = i
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.28, 0)
		corner.Parent = square
		square.Parent = gui
		TweenService:Create(square, fade, { BackgroundTransparency = 1 }):Play()
	end
	mark.Parent = folder
	tween(mark, 0.2, { Size = Vector3.new(1.4, 0.05, 1.4) })
	Debris:AddItem(mark, 0.2)
end

-- One thin white line of wind next to a runner. It slides back past them and fades.
local function windLine(root: BasePart)
	local angle = math.random() * math.pi * 2
	local out = Vector3.new(math.cos(angle), 0, math.sin(angle)) * (2.5 + math.random() * 3.5)
	local start = out + Vector3.new(0, -2 + math.random() * 4, 0)
	local front, back = Instance.new("Attachment"), Instance.new("Attachment")
	front.Position, back.Position = start - Vector3.zAxis * 3, start - Vector3.zAxis * 2
	local line = Instance.new("Beam")
	line.Attachment0, line.Attachment1 = front, back
	line.FaceCamera = true
	line.Width0, line.Width1 = 0.08, 0.08
	line.Segments = 8 -- the see-through ends need points in between
	line.Color = ColorSequence.new(WHITE)
	line.LightEmission = 0.4
	line.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.4, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	for _, item in { front, back, line } :: { Instance } do
		item.Parent = root
		Debris:AddItem(item, 0.35)
	end
	local slide = TweenInfo.new(0.35, Enum.EasingStyle.Linear)
	TweenService:Create(back, slide, { Position = start + Vector3.zAxis * 5 }):Play()
	TweenService:Create(front, slide, { Position = start }):Play()
end

local function isNear(position: Vector3): boolean
	return (workspace.CurrentCamera.CFrame.Position - position).Magnitude < 100
end

-- The walk and run animations carry a "Step" marker on the frame each foot lands.
local function watchSteps(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	local animator = humanoid and humanoid:WaitForChild("Animator", 10) :: Animator?
	if not animator then
		return
	end
	-- Weak, because other players' tracks are made new every time and should not pile up here.
	local watched: { [AnimationTrack]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	animator.AnimationPlayed:Connect(function(track)
		if watched[track] then
			return -- the same track plays again every time you set off
		end
		watched[track] = true
		track:GetMarkerReachedSignal("Step"):Connect(function(name: string)
			local foot = character:FindFirstChild(name)
			if foot and foot:IsA("BasePart") and track.WeightCurrent > 0.5 and isNear(foot.Position) then
				footstep(foot)
			end
		end)
	end)
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(watchSteps)
	if player.Character then
		watchSteps(player.Character)
	end
end

Players.PlayerAdded:Connect(watchPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(watchPlayer, player)
end

task.spawn(function()
	while true do
		task.wait(0.13)
		for _, player in Players:GetPlayers() do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and isNear(root.Position) then
				local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
				if speed > (Config.WalkSpeed + Config.RunSpeed) / 2 and math.random() < 0.7 then
					windLine(root)
				end
			end
		end
	end
end)

effectRemote.OnClientEvent:Connect(function(kind: string, cframe: CFrame, ...: any)
	local draw = Draw[kind]
	if draw and (workspace.CurrentCamera.CFrame.Position - cframe.Position).Magnitude < FAR_AWAY then
		draw(cframe, ...)
	end
end)

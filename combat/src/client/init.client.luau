--!strict
-- Reads the player's buttons, asks the server to punch, block or dash, and plays the animations.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("CombatConfig"))
local Rules = require(Shared:WaitForChild("CombatRules"))
local MoveRules = require(Shared:WaitForChild("MoveRules"))
local Moves = require(script:WaitForChild("Moves"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local punchRemote = Remotes:WaitForChild("Punch") :: RemoteEvent
local blockRemote = Remotes:WaitForChild("Block") :: RemoteEvent
local dashRemote = Remotes:WaitForChild("Dash") :: RemoteEvent
local runRemote = Remotes:WaitForChild("Run") :: RemoteEvent

local DOUBLE_TAP = 0.3 -- seconds between two taps of W to start running

local player = Players.LocalPlayer

local context = Instance.new("InputContext")
context.Name = "CombatContext"

-- shortcut: keyboard, mouse and gamepad only, add on-screen buttons before showing it on phones
local function addAction(name: string, keys: { Enum.KeyCode }): InputAction
	local action = Instance.new("InputAction")
	action.Name = name
	for _, key in keys do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
	end
	action.Parent = context
	return action
end

local punch = addAction("Punch", { Enum.KeyCode.MouseLeftButton, Enum.KeyCode.ButtonR2 })
local block = addAction("Block", { Enum.KeyCode.F, Enum.KeyCode.ButtonL2 })
local dash = addAction("Dash", { Enum.KeyCode.Q, Enum.KeyCode.ButtonX })
local forward = addAction("Forward", { Enum.KeyCode.W })
local sprint = addAction("Sprint", { Enum.KeyCode.ButtonL3 })
context.Parent = ReplicatedStorage

-- Running lasts until you stand still, or go sideways or backwards in shift lock.
local isRunning = false
local ranAt, tappedAt = 0, 0

local function setRunning(wantsToRun: boolean)
	if wantsToRun ~= isRunning then
		isRunning = wantsToRun
		ranAt = os.clock()
		runRemote:FireServer(wantsToRun)
	end
end

forward.Pressed:Connect(function()
	if os.clock() - tappedAt < DOUBLE_TAP then
		setRunning(true)
	end
	tappedAt = os.clock()
end)

sprint.Pressed:Connect(function()
	setRunning(true)
end)

-- The server keeps punching for as long as the button is held.
punch.StateChanged:Connect(function(isHeld: boolean)
	punchRemote:FireServer(isHeld)
end)

block.StateChanged:Connect(function(isHeld: boolean)
	blockRemote:FireServer(isHeld)
end)

local dashTracks: { [string]: AnimationTrack } = {}
local dashReadyAt: { [string]: number } = {}

dash.Pressed:Connect(function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not character or not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	local now = workspace:GetServerTimeNow()
	local stunnedUntil = (character:GetAttribute("StunnedUntil") :: number?) or 0
	if
		not Rules.canAct(now, stunnedUntil)
		or character:GetAttribute("Ragdolled")
		or character:GetAttribute("Blocking")
	then
		return
	end

	local camera = workspace.CurrentCamera.CFrame
	local steer = humanoid.MoveDirection
	local forward = (camera.LookVector * Vector3.new(1, 0, 1)).Unit
	local direction = MoveRules.dashDirection(steer:Dot(camera.RightVector), steer:Dot(forward))
	local info = (Config.Dashes :: any)[direction]
	if now < (dashReadyAt[info.cooldownGroup] or 0) then
		return
	end
	dashReadyAt[info.cooldownGroup] = now + info.cooldown

	dashRemote:FireServer(direction)
	Moves.dash(character, root, humanoid, direction, info, dashTracks[direction])
end)

-- The server picks the attack and writes it on the character. Playing it here shows it to everyone,
-- because Roblox copies a player's own animations to the other players.
local function animate(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	local animator = humanoid:WaitForChild("Animator") :: Animator

	-- Otherwise a knockdown can leave you tripping over forever. The ragdoll does all the falling here.
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)

	local function load(id: string, priority: Enum.AnimationPriority): AnimationTrack
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local track = animator:LoadAnimation(animation)
		track.Priority = priority
		return track
	end

	local attacks = table.clone(Config.Punches)
	table.insert(attacks, Config.Downslam)
	table.insert(attacks, Config.DashPunch)
	local tracks: { [string]: AnimationTrack } = {}
	local speeds: { [string]: number } = {}
	for _, attack in attacks do
		tracks[attack.name] = load(attack.animationId, Enum.AnimationPriority.Action)
		-- Lines the hit in the animation up with the moment the server lands it.
		speeds[attack.name] = if attack.windup > 0 then attack.animationHit / attack.windup else 1
	end
	for direction, info in Config.Dashes :: any do
		dashTracks[direction] = load(info.animationId, Enum.AnimationPriority.Action)
	end

	local function stopAttacks()
		for _, track in tracks do
			track:Stop(0.05)
		end
	end

	character:GetAttributeChangedSignal("LastPunchAt"):Connect(function()
		local name = character:GetAttribute("Attack") :: string
		if name ~= Config.DashPunch.name then -- the front dash ends itself once it is close enough
			Moves.stop()
		end
		stopAttacks()
		if tracks[name] then
			tracks[name]:Play(0.05, 1, speeds[name])
		end
		if name == Config.Downslam.name then
			Moves.slam(character, root)
		end
	end)
	-- Getting hit cancels everything. A missed finisher stuns you as well, but that swing should still play out.
	character:GetAttributeChangedSignal("StunnedUntil"):Connect(function()
		Moves.stop()
		local swungAt = (character:GetAttribute("LastPunchAt") :: number?) or 0
		local attack = character:GetAttribute("Attack")
		local isFinisher = attack == Config.Punches[#Config.Punches].name or attack == Config.Downslam.name
		if not isFinisher or workspace:GetServerTimeNow() - swungAt > 0.6 then
			stopAttacks()
		end
	end)
	character:GetAttributeChangedSignal("Ragdolled"):Connect(function()
		if character:GetAttribute("Ragdolled") then
			Moves.stop()
			stopAttacks()
		else
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)

	-- The arms always guard. The stance only shows while you stand still, so your legs can walk.
	local blockArms = load(Config.Animations.BlockArms, Enum.AnimationPriority.Action)
	local blockStance = load(Config.Animations.BlockStance, Enum.AnimationPriority.Idle)
	blockArms.Looped, blockStance.Looped = true, true

	local function setPlaying(track: AnimationTrack, shouldPlay: boolean, fade: number)
		if shouldPlay and not track.IsPlaying then
			track:Play(fade)
		elseif not shouldPlay and track.IsPlaying then
			track:Stop(fade)
		end
	end

	local walk = load(Config.Animations.Walk, Enum.AnimationPriority.Movement)
	local run = load(Config.Animations.Run, Enum.AnimationPriority.Movement)
	walk.Looped, run.Looped = true, true
	isRunning = false -- a new character starts out walking
	local connection = RunService.Heartbeat:Connect(function()
		-- The short wait is there because the steering arrives a moment after the key.
		if isRunning and os.clock() - ranAt > 0.2 then
			local steer = humanoid.MoveDirection
			local isShiftLocked = UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
			if steer.Magnitude == 0 or not MoveRules.canRun(isShiftLocked, steer.Unit:Dot(root.CFrame.LookVector)) then
				setRunning(false)
			end
		end
		local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		local moving = humanoid:GetState() == Enum.HumanoidStateType.Running and speed > 1
		local fast = speed > (Config.WalkSpeed + Config.RunSpeed) / 2
		local blocking = character:GetAttribute("Blocking") == true
		setPlaying(walk, moving and not fast, 0.15)
		setPlaying(run, moving and fast, 0.15)
		setPlaying(blockArms, blocking, 0.08)
		setPlaying(blockStance, blocking and speed < 1, 0.1)
		walk:AdjustSpeed(math.clamp(speed / Config.WalkSpeed, 0.6, 1.3))
		run:AdjustSpeed(math.min(speed / Config.RunSpeed, 1.3))
	end)
	character.Destroying:Once(function()
		connection:Disconnect()
	end)
end

player.CharacterAdded:Connect(animate)
if player.Character then
	animate(player.Character)
end

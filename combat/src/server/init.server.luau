--!strict
-- The server decides every hit. Players only ask to punch, block or dash.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.CombatConfig)
local MoveRules = require(ReplicatedStorage.Shared.MoveRules)
local Rules = require(ReplicatedStorage.Shared.CombatRules)
local Dummies = require(script.Dummies)
local Ragdoll = require(script.Ragdoll)

local Remotes = ReplicatedStorage.Remotes

-- A clock the players' computers can read too, so they know when a stun ends.
local function clock(): number
	return workspace:GetServerTimeNow()
end

-- Fight state is kept in attributes on the character, so you can watch it live in the Properties window.
local function getNumber(character: Model, name: string): number
	return (character:GetAttribute(name) :: number?) or 0
end

local function canAct(character: Model): boolean
	return Rules.canAct(clock(), getNumber(character, "StunnedUntil")) and not character:GetAttribute("Ragdolled")
end

local function getLivingParts(character: Model?): (Humanoid?, BasePart?)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if humanoid and humanoid.Health > 0 and root then
		return humanoid, root
	end
	return nil, nil
end

local function refreshSpeed(character: Model)
	local humanoid = getLivingParts(character)
	if not humanoid then
		return
	end
	local free = canAct(character)
	if not free then
		humanoid.WalkSpeed = Config.StunWalkSpeed
	elseif character:GetAttribute("Blocking") then
		humanoid.WalkSpeed = Config.BlockWalkSpeed
	elseif clock() < getNumber(character, "AttackingUntil") then
		humanoid.WalkSpeed = Config.AttackWalkSpeed
	else
		humanoid.WalkSpeed = if character:GetAttribute("Running") then Config.RunSpeed else Config.WalkSpeed
	end
	humanoid.JumpHeight = if free then Config.JumpHeight else 0
end

-- The extra moment makes sure the time has really passed when the speed is worked out again.
local function refreshSpeedAfter(character: Model, seconds: number)
	refreshSpeed(character)
	task.delay(seconds + 0.02, refreshSpeed, character)
end

local function stun(character: Model, seconds: number)
	character:SetAttribute("StunnedUntil", math.max(getNumber(character, "StunnedUntil"), clock() + seconds))
	character:SetAttribute("Blocking", false)
	refreshSpeedAfter(character, seconds)
end

local function knockDown(character: Model, humanoid: Humanoid, seconds: number)
	character:SetAttribute("Blocking", false)
	task.spawn(function()
		Ragdoll.run(character, humanoid, seconds)
		refreshSpeed(character)
	end)
end

-- Each player's own computer moves their character, so setting its speed here would do nothing. A LinearVelocity works.
-- It also tips them over backwards, or a limp body can stay balanced on its feet.
local function push(root: BasePart, direction: Vector3, speed: number)
	local attachment = Instance.new("Attachment")
	local mover = Instance.new("LinearVelocity")
	mover.Attachment0 = attachment
	mover.ForceLimitsEnabled = false
	mover.VectorVelocity = (direction + Vector3.yAxis / 2) * speed
	mover.Parent = attachment
	local tipper = Instance.new("AngularVelocity")
	tipper.Attachment0 = attachment
	tipper.MaxTorque = math.huge
	tipper.AngularVelocity = Vector3.yAxis:Cross(direction) * 7
	tipper.Parent = attachment
	attachment.Parent = root
	Debris:AddItem(attachment, 0.2)
end

-- Played by the server, so it works on players and on the dummy.
local hurtTracks: { [Animator]: AnimationTrack } = setmetatable({}, { __mode = "k" }) :: any
local function flinch(humanoid: Humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	local track: AnimationTrack? = hurtTracks[animator]
	if not track then
		local animation = Instance.new("Animation")
		animation.AnimationId = Config.Animations.Hurt
		local loaded = animator:LoadAnimation(animation)
		loaded.Priority = Enum.AnimationPriority.Action2
		hurtTracks[animator] = loaded
		track = loaded
	end
	if track then
		track:Play(0.03)
	end
end

local function showTrail(character: Model, attack: Config.Attack)
	local limb = character:FindFirstChild(attack.limb)
	if not limb then
		return
	end
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, 0.3, 0)
	top.Parent = limb
	local tip = Instance.new("Attachment")
	tip.Position = Vector3.new(0, -1, 0)
	tip.Parent = limb

	local trail = Instance.new("Trail")
	trail.Attachment0 = top
	trail.Attachment1 = tip
	trail.Color = ColorSequence.new(Color3.new(0, 0, 0))
	trail.Transparency = NumberSequence.new(0, 1)
	trail.Lifetime = 0.25
	trail.Parent = limb
	for _, item in { top, tip, trail } :: { Instance } do
		Debris:AddItem(item, attack.windup + 0.25)
	end
end

local function hit(attackerRoot: BasePart, target: Model, attack: Config.Attack)
	local humanoid, root = getLivingParts(target)
	if not humanoid or not root then
		return
	end

	local facing = root.CFrame.LookVector:Dot(attackerRoot.Position - root.Position)
	local blocked = Rules.isBlocked(target:GetAttribute("Blocking") == true, facing)
	humanoid:TakeDamage(if blocked then attack.damage * Config.BlockedDamageScale else attack.damage)

	-- The effect sits a stud in front of the target, where the fist lands. A dashing attacker still looks far away here.
	local gap = (attackerRoot.Position - root.Position).Magnitude
	local contact = root.Position:Lerp(attackerRoot.Position, 1 / math.max(gap, 4)) + Vector3.yAxis * 0.5
	local look = attackerRoot.CFrame.LookVector
	local kind = if blocked then "Block" elseif attack.ragdoll > 0 then "HeavyHit" else "Hit"
	Remotes.Effect:FireAllClients(kind, CFrame.lookAlong(contact, look))
	if blocked then
		return
	end

	if attack.stun > 0 then
		stun(target, attack.stun)
		flinch(humanoid)
	end
	if attack.ragdoll > 0 then
		knockDown(target, humanoid, attack.ragdoll)
	end
	if attack.knockback > 0 then
		push(root, look, attack.knockback)
	end
end

-- People already on the floor can't be hit, so nobody gets stuck in an endless combo.
local function findTargets(attacker: Model, box: CFrame, size: Vector3): { Model }
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { attacker }

	local targets: { Model } = {}
	for _, part in workspace:GetPartBoundsInBox(box, size, params) do
		local model = part:FindFirstAncestorOfClass("Model")
		if
			model
			and model:FindFirstChildOfClass("Humanoid")
			and not model:GetAttribute("Ragdolled")
			and not table.find(targets, model)
		then
			table.insert(targets, model)
		end
	end
	return targets
end

local function findTargetsAhead(attacker: Model, root: BasePart, extraReach: number?): { Model }
	local size = Config.HitboxSize
	local reach = size + (extraReach or 0)
	return findTargets(attacker, root.CFrame * CFrame.new(0, 0, -reach / 2), Vector3.new(size, size, reach))
end

local function floorBelow(character: Model, root: BasePart): Vector3?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local result = workspace:Raycast(root.Position, Vector3.yAxis * -30, params)
	return if result then result.Position else nil
end

local function startAttack(character: Model, attack: Config.Attack)
	local now = clock()
	character:SetAttribute("Attack", attack.name)
	character:SetAttribute("ReadyAt", now + attack.recovery)
	character:SetAttribute("AttackingUntil", now + attack.recovery)
	character:SetAttribute("LastPunchAt", now) -- last, because players' computers start the animation when this changes
	refreshSpeedAfter(character, attack.recovery)
	showTrail(character, attack)
	local _, root = getLivingParts(character)
	if root then
		Remotes.Effect:FireAllClients("Swing", root.CFrame, character)
	end
end

-- Runs the moment the attack should land.
local function finishAttack(character: Model, attack: Config.Attack)
	-- Things can change during the windup: being hit, or dying, cancels the attack.
	local _, root = getLivingParts(character)
	if not root or not canAct(character) then
		return
	end

	local targets
	if attack == Config.Downslam then
		local floor = floorBelow(character, root) or root.Position
		local size = Config.DownslamHitboxSize
		local middle = CFrame.new(floor) * root.CFrame.Rotation * CFrame.new(0, 2, -2)
		targets = findTargets(character, middle, Vector3.new(size, 8, size))
		Remotes.Effect:FireAllClients("Slam", CFrame.new(floor) * root.CFrame.Rotation * CFrame.new(0, 0, -2))
	else
		targets = findTargetsAhead(character, root)
	end

	for _, target in targets do
		hit(root, target, attack)
	end

	if #targets == 0 then
		if attack.missLag > 0 then
			stun(character, attack.missLag)
		end
	elseif attack.missLag > 0 then
		-- Landing the finisher lets you walk away almost at once.
		character:SetAttribute("AttackingUntil", clock() + 0.25)
		refreshSpeedAfter(character, 0.25)
	end
end

local function tryPunch(character: Model?): boolean
	local humanoid, root = getLivingParts(character)
	if not character or not humanoid or not root then
		return false
	end
	local now = clock()
	if now < getNumber(character, "ReadyAt") or character:GetAttribute("Blocking") or not canAct(character) then
		return false
	end

	local step = Rules.nextComboStep(getNumber(character, "ComboStep"), now - getNumber(character, "LastPunchAt"))
	local floor = floorBelow(character, root)
	local height = if floor then root.Position.Y - floor.Y - 3 else math.huge -- an R6 root is 3 studs above its feet
	local attack = if MoveRules.isDownslam(step, #Config.Punches, height) then Config.Downslam else Config.Punches[step]
	character:SetAttribute("ComboStep", step)
	startAttack(character, attack)
	task.delay(attack.windup, finishAttack, character, attack)
	return true
end

-- Holding the button keeps punching. A quick click still gives exactly one punch, even if it came a little early.
local held: { [Player]: boolean } = {}
local clickedAt: { [Player]: number } = {}
local punching: { [Player]: boolean } = {}

Remotes.Punch.OnServerEvent:Connect(function(player: Player, isHeld: unknown)
	if typeof(isHeld) ~= "boolean" then
		return
	end
	held[player] = isHeld
	if not isHeld then
		return
	end
	clickedAt[player] = clock()
	if punching[player] then
		return
	end

	punching[player] = true
	while player.Parent and (held[player] or clock() - (clickedAt[player] or 0) < Config.ClickBufferSeconds) do
		if tryPunch(player.Character) then
			clickedAt[player] = nil
		end
		task.wait()
	end
	punching[player] = nil
end)

Players.PlayerRemoving:Connect(function(player: Player)
	held[player], clickedAt[player] = nil, nil
end)

Remotes.Block.OnServerEvent:Connect(function(player: Player, wantsToBlock: unknown)
	local character = player.Character
	if not character or typeof(wantsToBlock) ~= "boolean" then
		return
	end
	if wantsToBlock and not canAct(character) then
		return
	end
	character:SetAttribute("Blocking", wantsToBlock)
	refreshSpeed(character)
end)

Remotes.Run.OnServerEvent:Connect(function(player: Player, wantsToRun: unknown)
	local character = player.Character
	if character and typeof(wantsToRun) == "boolean" then
		character:SetAttribute("Running", wantsToRun)
		refreshSpeed(character)
	end
end)

-- The player's own computer does the moving, so a dash feels instant. The server checks the cooldown and lands the hit.
Remotes.Dash.OnServerEvent:Connect(function(player: Player, direction: unknown)
	local dash = if typeof(direction) == "string" then (Config.Dashes :: any)[direction] else nil
	local character = player.Character
	local humanoid, root = getLivingParts(character)
	if not dash or not character or not humanoid or not root or not canAct(character) then
		return
	end
	local now = clock()
	local readyName = `{dash.cooldownGroup}DashReadyAt`
	if now < getNumber(character, readyName) or character:GetAttribute("Blocking") then
		return
	end
	character:SetAttribute(readyName, now + dash.cooldown - 0.2) -- a little early, to forgive a laggy connection
	Remotes.Effect:FireAllClients("Dash", root.CFrame, character, direction)

	if direction ~= "Front" then
		return
	end
	local targets: { Model } = {}
	while clock() - now < dash.time + dash.skid and #targets == 0 do
		task.wait()
		if not root.Parent or humanoid.Health <= 0 or not canAct(character) then
			return
		end
		if getNumber(character, "LastPunchAt") > now then
			return -- they punched out of the dash
		end
		-- The server sees a fast player where they were a tenth of a second ago, so look that much further ahead.
		local speed = math.min(root.AssemblyLinearVelocity.Magnitude, dash.speed)
		targets = findTargetsAhead(character, root, speed * 0.1)
	end
	if #targets == 0 then
		return -- reached nobody, so it just skids to a stop
	end
	character:SetAttribute("ComboStep", 0) -- the next click starts a fresh combo
	startAttack(character, Config.DashPunch)
	for _, target in targets do
		hit(root, target, Config.DashPunch)
	end
end)

local function onCharacter(character: Model)
	character:WaitForChild("Humanoid")
	refreshSpeed(character)
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end

Dummies.spawnAll()

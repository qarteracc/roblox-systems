--!strict
-- Every number that changes how the combat feels. All times are in seconds.
-- The timings and damage were measured from recordings of The Strongest Battlegrounds.

export type Attack = {
	name: string,
	damage: number, -- out of 100 health
	windup: number, -- click to hit
	recovery: number, -- click to next allowed punch
	stun: number, -- how long the target can't move after being hit
	ragdoll: number, -- how long the target lies on the floor. 0 means it stays standing
	knockback: number, -- how fast the target is thrown, in studs per second
	missLag: number, -- how long YOU are stuck if it hits nobody
	limb: string, -- the body part that hits. It leaves the black trail
	animationId: string, -- leave it empty and the attack has no animation
	animationHit: number, -- the moment inside the animation where the hit lands
}

local Punches: { Attack } = {
	{
		name = "Right Punch",
		damage = 3,
		windup = 0.16,
		recovery = 0.45,
		stun = 0.75,
		ragdoll = 0,
		knockback = 0,
		missLag = 0,
		limb = "Right Arm",
		animationId = "rbxassetid://126191898722906",
		animationHit = 0.2,
	},
	{
		name = "Left Punch",
		damage = 3,
		windup = 0.16,
		recovery = 0.45,
		stun = 0.75,
		ragdoll = 0,
		knockback = 0,
		missLag = 0,
		limb = "Left Arm",
		animationId = "rbxassetid://75053856446127",
		animationHit = 0.18,
	},
	{
		name = "Jump Swing",
		damage = 4,
		windup = 0.18,
		recovery = 0.5,
		stun = 0.85,
		ragdoll = 0,
		knockback = 0,
		missLag = 0,
		limb = "Right Arm",
		animationId = "rbxassetid://103342260897274",
		animationHit = 0.23,
	},
	{
		name = "Spin Kick",
		damage = 4,
		windup = 0.22,
		recovery = 1.0,
		stun = 0,
		ragdoll = 1.8,
		knockback = 55,
		missLag = 0.8,
		limb = "Left Leg",
		animationId = "rbxassetid://113875162905167",
		animationHit = 0.25,
	},
}

return {
	Punches = Punches,

	-- Do three punches, jump, and click in the air.
	Downslam = {
		name = "Downslam",
		damage = 4,
		windup = 0.36,
		recovery = 1.2,
		stun = 0,
		ragdoll = 2,
		knockback = 14,
		missLag = 0.8,
		limb = "Right Leg",
		animationId = "rbxassetid://95297914965377",
		animationHit = 0.32,
	} :: Attack,

	-- What the main dash does when it reaches someone.
	DashPunch = {
		name = "Dash Punch",
		damage = 4,
		windup = 0,
		recovery = 0.35,
		stun = 0.75,
		ragdoll = 0,
		knockback = 0,
		missLag = 0,
		limb = "Right Arm",
		animationId = "rbxassetid://101346615580128",
		animationHit = 0.07,
	} :: Attack,

	-- speed: studs per second at the start. It slows down over the time until only the finish share is left.
	-- skid: seconds spent braking after that.
	-- Front and back share one cooldown, and so do left and right.
	Dashes = {
		Front = {
			speed = 84,
			time = 0.8,
			finish = 0.35,
			skid = 0.3,
			cooldown = 5,
			cooldownGroup = "Main",
			animationId = "rbxassetid://73990488868452",
		},
		Back = {
			speed = 160,
			time = 0.5,
			finish = 0,
			skid = 0,
			cooldown = 5,
			cooldownGroup = "Main",
			animationId = "rbxassetid://119910137537949",
		},
		Left = {
			speed = 150,
			time = 0.38,
			finish = 0,
			skid = 0,
			cooldown = 2,
			cooldownGroup = "Side",
			animationId = "rbxassetid://88266273206434",
		},
		Right = {
			speed = 150,
			time = 0.38,
			finish = 0,
			skid = 0,
			cooldown = 2,
			cooldownGroup = "Side",
			animationId = "rbxassetid://85884876215825",
		},
	},

	Animations = {
		Walk = "rbxassetid://115121738754371",
		Run = "rbxassetid://111183503736261",
		BlockArms = "rbxassetid://91681070046151",
		BlockStance = "rbxassetid://102796096937621",
		Hurt = "rbxassetid://115362028092684",
	},

	-- Wait longer than this between punches and the combo starts over.
	ComboResetSeconds = 1.2,

	-- A click this long before you are ready still counts, so fast clicking never feels ignored.
	ClickBufferSeconds = 0.25,

	-- The hitbox is a box this many studs wide, starting at the attacker and reaching forward.
	HitboxSize = 6,

	-- The downslam also hits around you.
	DownslamHitboxSize = 11,

	-- A blocked punch deals this share of its damage and doesn't stun.
	BlockedDamageScale = 0.2,

	WalkSpeed = 14,
	RunSpeed = 24, -- tap W twice. Recordings of TSB measure 22 to 25
	AttackWalkSpeed = 9,
	BlockWalkSpeed = 8,
	StunWalkSpeed = 0,
	JumpHeight = 7.2,
}

--!strict
-- Every number you might want to change.

return {
	LaserRange = 250, -- studs from your hand
	SendRate = 15, -- laser updates per second

	StartSpeed = 25,
	TopSpeed = 130,
	Acceleration = 80, -- how much speed he gains every second
	Braking = 250, -- how hard he slows down before the dot
	CatRadius = 5, -- how much space he needs next to walls
	CatHeight = 9,
	StopDistance = 4.5, -- he stops when the dot is at his nose

	RepathTime = 0.15, -- seconds between new paths
	RepathDistance = 2, -- the dot has to move this far first

	PurrSound = "rbxassetid://112421421889283",
	PurrShake = 0.07, -- studs
}

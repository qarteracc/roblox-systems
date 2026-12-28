--!strict
-- Small rules for the downslam and the dashes. Kept apart from CombatRules, which is the owner's own work.

local MoveRules = {}

local AIRBORNE_HEIGHT = 1.5 -- studs between the feet and the floor

-- Jumping before the last punch of the combo turns it into a downslam.
function MoveRules.isDownslam(comboStep: number, lastStep: number, heightAboveFloor: number): boolean
	return comboStep == lastStep and heightAboveFloor > AIRBORNE_HEIGHT
end

-- right and forward say where the player is steering, from -1 to 1. Not steering at all dashes forward.
function MoveRules.dashDirection(right: number, forward: number): string
	if math.abs(right) > math.abs(forward) then
		return if right > 0 then "Right" else "Left"
	end
	return if forward < 0 then "Back" else "Front"
end

-- Shift lock keeps you facing the camera, so running only works forwards (or diagonally). Without it you can run anywhere.
-- forward says how much of your movement goes the way you face, from -1 to 1.
function MoveRules.canRun(isShiftLocked: boolean, forward: number): boolean
	return not isShiftLocked or forward > 0.5
end

return MoveRules

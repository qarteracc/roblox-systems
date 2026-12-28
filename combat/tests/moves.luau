--!strict
-- Checks the downslam and dash rules, and that the combo numbers make sense. Run it with: lune run tests/moves

local process = require("@lune/process")
local Config = require("../src/shared/CombatConfig")
local Rules = require("../src/shared/MoveRules")

local failed = 0
local function check(what: string, got: unknown, expected: unknown)
	if got == expected then
		print(`  ok    {what}`)
	else
		failed += 1
		print(`  FAIL  {what}: expected {expected}, got {got}`)
	end
end

check("last punch in the air is a downslam", Rules.isDownslam(4, 4, 5), true)
check("last punch on the ground is not", Rules.isDownslam(4, 4, 0), false)
check("an earlier punch in the air is not", Rules.isDownslam(2, 4, 5), false)
check("not steering dashes forward", Rules.dashDirection(0, 0), "Front")
check("W dashes forward", Rules.dashDirection(0, 1), "Front")
check("S dashes back", Rules.dashDirection(0, -1), "Back")
check("A dashes left", Rules.dashDirection(-1, 0), "Left")
check("D dashes right", Rules.dashDirection(1, 0), "Right")

check("shift lock: W keeps running", Rules.canRun(true, 1), true)
check("shift lock: W and D together keeps running", Rules.canRun(true, 0.7), true)
check("shift lock: A or D walks", Rules.canRun(true, 0), false)
check("shift lock: S walks", Rules.canRun(true, -1), false)
check("no shift lock: S keeps running", Rules.canRun(false, -1), true)

-- The stun has to outlast the wait for the next hit, or the target can walk out of the combo.
for step = 1, #Config.Punches - 1 do
	local punch, nextPunch = Config.Punches[step], Config.Punches[step + 1]
	local untilNextHit = punch.recovery - punch.windup + nextPunch.windup
	check(`{punch.name} holds the target until {nextPunch.name}`, punch.stun > untilNextHit, true)
end
local third = Config.Punches[#Config.Punches - 1]
check(
	"the combo holds long enough for a downslam",
	third.stun > third.recovery - third.windup + Config.Downslam.windup,
	true
)

print(if failed == 0 then "\nAll done!" else `\n{failed} left to fix.`)
process.exit(if failed == 0 then 0 else 1)

--!strict
-- Checks the three functions in CombatRules. Run it with: lune run tests/rules

local process = require("@lune/process")
local Config = require("../src/shared/CombatConfig")
local Rules = require("../src/shared/CombatRules")

local last = #Config.Punches
local reset = Config.ComboResetSeconds
local failed = 0

local function check(what: string, got: unknown, expected: unknown)
	if got == expected then
		print(`  ok    {what}`)
	else
		failed += 1
		print(`  FAIL  {what}: expected {expected}, got {got}`)
	end
end

print("Task 1: combo")
check("first punch ever is 1", Rules.nextComboStep(0, 999), 1)
check("1 goes to 2", Rules.nextComboStep(1, 0.4), 2)
check("2 goes to 3", Rules.nextComboStep(2, 0.4), 3)
check("reaches the last punch", Rules.nextComboStep(last - 1, 0.4), last)
check("the last punch goes back to 1", Rules.nextComboStep(last, 0.4), 1)
check("exactly on the time limit still continues", Rules.nextComboStep(1, reset), 2)
check("too slow starts over", Rules.nextComboStep(2, reset + 0.01), 1)

print("Task 2: stun")
check("never stunned can act", Rules.canAct(10, 0), true)
check("still stunned can't act", Rules.canAct(10, 10.5), false)
check("the moment the stun ends, can act", Rules.canAct(10, 10), true)

print("Task 3: block")
check("blocking and facing the attacker", Rules.isBlocked(true, 1), true)
check("blocking but hit from behind", Rules.isBlocked(true, -1), false)
check("blocking but hit from the side", Rules.isBlocked(true, 0), false)
check("facing the attacker but not blocking", Rules.isBlocked(false, 1), false)

print(if failed == 0 then "\nAll done!" else `\n{failed} left to fix.`)
process.exit(if failed == 0 then 0 else 1)

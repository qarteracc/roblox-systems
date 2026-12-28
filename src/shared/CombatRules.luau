--!strict
-- The rules of the fight. The server calls these.

local Config = require("./CombatConfig")

local CombatRules = {}

function CombatRules.nextComboStep(lastStep: number, secondsSinceLastPunch: number): number
	--if puncher takes too long, then restart his punch to the first
	if secondsSinceLastPunch > Config.ComboResetSeconds then
		return 1
	end
	-- if he threw 4 punches already get bakc to punch 1
	if lastStep >= #Config.Punches then
		return 1
	end
	--otherwise throw current punch +1
	return lastStep + 1
end

function CombatRules.canAct(now: number, stunnedUntil: number): boolean
	-- if current time server is equal to stunned time server then return true
	return now >= stunnedUntil
end

function CombatRules.isBlocked(isBlocking: boolean, facing: number): boolean
	--return true to blocking if theyre blocking and if the attack coems form the front
	return isBlocking and facing > 0
end

return CombatRules

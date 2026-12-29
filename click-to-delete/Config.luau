--!strict
-- Settings you can change. only Models with the "Deletable" tag can be deleted.

local Config = {}

Config.Range = 300 -- how far away you can delete from (studs)
Config.Cooldown = 0.1 -- cooldown between two deletes (seconds)

Config.RiseHeight = 30 -- studs it rises before didapearing conpletly
Config.RiseTime = 0.5 -- seconds the rise takes
Config.FadeTime = 1 -- seconds until it is fully gone

Config.SoundId = "rbxassetid://9119227893" -- whoosh by Pro Sound Effects, from the Creator Store

-- Checks if a player can delete an object. Client runs canDelete first then thr server runs it after
-- ? used because player could be respawning therefore their body wouldnt exist (nil)
function Config.canDelete(character: Model?, object: Instance): boolean
-- Used instance for ovject because we might click on a part like the duck's nose but the full thing is a model
	if not character or not object:IsA("Model") or not object:HasTag("Deletable") then
		return false
	end
	return (character:GetPivot().Position - object:GetPivot().Position).Magnitude <= Config.Range
end

return Config

--!strict
-- Every number you might want to change.

local Config = {}

-- Each name must match a model in the Pets folder. The shop sorts them by price.
Config.Pets = {
	Chick = 30,
	Frog = 60,
	Plant = 120,
	Penguin = 250,
	Fox = 500,
	Dragon = 1000,
} :: { [string]: number }

Config.CoinValue = 10 -- coins you get for each one you pick up
Config.CoinCount = 40 -- how many are on the map at once
Config.CoinArea = 100 -- how far from the middle they can appear, in studs

return Config

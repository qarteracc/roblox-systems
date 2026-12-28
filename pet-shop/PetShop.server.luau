--!strict
-- Hands out coins, and checks every buy and equip.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = ReplicatedStorage:WaitForChild("PetShop")
local Config = require(folder.Config)
local ShopRules = require(folder.ShopRules)
local PlayerData = require(script.PlayerData)

-- Players can read attributes but can't change them on the server, so the menu uses these.
local function show(player: Player, data: PlayerData.Data)
	player:SetAttribute("Coins", data.Coins)
	player:SetAttribute("Equipped", data.Equipped)
	for name in data.Pets do
		player:SetAttribute("Owns" .. name, true)
	end
end

local function onJoin(player: Player)
	local data = PlayerData.load(player)
	if data then
		show(player, data)
	end
end

Players.PlayerAdded:Connect(onJoin)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end
Players.PlayerRemoving:Connect(PlayerData.leave)

-- `name` comes from the player's computer, so it could be anything.
folder.Buy.OnServerEvent:Connect(function(player: Player, name: unknown)
	local data = PlayerData.get(player)
	local price = if typeof(name) == "string" then Config.Pets[name] else nil
	if not data or not price then
		return
	end
	local pet = name :: string
	if ShopRules.canBuy(data.Coins, price, data.Pets[pet] == true) then
		data.Coins -= price
		data.Pets[pet] = true
		show(player, data)
	end
end)

folder.Equip.OnServerEvent:Connect(function(player: Player, name: unknown)
	local data = PlayerData.get(player)
	if not data or typeof(name) ~= "string" or not data.Pets[name] then
		return
	end
	data.Equipped = if data.Equipped == name then nil else name -- pressing it again puts the pet away
	show(player, data)
end)

local function moveCoin(coin: BasePart)
	local area = Config.CoinArea
	coin.Position = Vector3.new(math.random(-area, area), 3, math.random(-area, area))
end

for _ = 1, Config.CoinCount do
	local coin = folder.Coin:Clone()
	moveCoin(coin)
	coin.Parent = workspace
	coin.Touched:Connect(function(part: BasePart)
		local player = Players:GetPlayerFromCharacter(part.Parent :: Model)
		local data = player and PlayerData.get(player)
		-- The distance check stops cheaters from touching coins that are far away.
		if player and data and (part.Position - coin.Position).Magnitude < 15 then
			moveCoin(coin)
			data.Coins += Config.CoinValue
			show(player, data)
		end
	end)
end

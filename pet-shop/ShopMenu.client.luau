--!strict
-- Fills in the shop menu and keeps it up to date.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = ReplicatedStorage:WaitForChild("PetShop")
local Config = require(folder:WaitForChild("Config"))
local ShopRules = require(folder:WaitForChild("ShopRules"))
local pictures = folder:WaitForChild("Pictures") -- simpler copies of the pets, because menus can't show the detailed ones

local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui"):WaitForChild("PetShop") :: any
local window = gui:WaitForChild("Window")

local GREEN = Color3.fromRGB(62, 190, 98)
local BLUE = Color3.fromRGB(64, 140, 240)
local GREY = Color3.fromRGB(95, 99, 125)

local cards: { [string]: any } = {}
local showingMyPets = false

local function refresh()
	local coins = player:GetAttribute("Coins") or 0
	local equipped = player:GetAttribute("Equipped")
	local petsOwned = 0

	for name, card in cards do
		local owned = player:GetAttribute("Owns" .. name) == true
		local button = card.Button
		if name == equipped then
			button.Text = "Unequip"
			button.BackgroundColor3 = GREY
		elseif owned then
			button.Text = "Equip"
			button.BackgroundColor3 = BLUE
		else
			button.Text = `{Config.Pets[name]} coins`
			button.BackgroundColor3 = if ShopRules.canBuy(coins, Config.Pets[name], owned) then GREEN else GREY
		end
		card.Visible = owned or not showingMyPets
		petsOwned += if owned then 1 else 0
	end

	gui.Coins.Amount.Text = tostring(coins)
	window.ShopTab.BackgroundColor3 = if showingMyPets then GREY else BLUE
	window.PetsTab.BackgroundColor3 = if showingMyPets then BLUE else GREY
	window.Empty.Visible = showingMyPets and petsOwned == 0
end

local function makeCard(name: string, price: number)
	local card = folder.Card:Clone()
	card.Name = name
	card.LayoutOrder = price
	card.Title.Text = name

	-- A camera in front of a copy of the pet makes the picture.
	local pet = pictures:WaitForChild(name):Clone()
	pet.Parent = card.Picture
	local center, size = pet:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame =
		CFrame.lookAt(center.Position + Vector3.new(-0.5, 0.25, -1).Unit * size.Magnitude * 1.6, center.Position)
	camera.Parent = card.Picture
	card.Picture.CurrentCamera = camera

	card.Button.Activated:Connect(function()
		local owned = player:GetAttribute("Owns" .. name)
		local remote = if owned then folder.Equip else folder.Buy
		remote:FireServer(name)
	end)
	card.Parent = window.Grid
	cards[name] = card
end

for name, price in Config.Pets do
	makeCard(name, price)
end

gui.OpenButton.Activated:Connect(function()
	window.Visible = not window.Visible
end)
window.CloseButton.Activated:Connect(function()
	window.Visible = false
end)
window.ShopTab.Activated:Connect(function()
	showingMyPets = false
	refresh()
end)
window.PetsTab.Activated:Connect(function()
	showingMyPets = true
	refresh()
end)

-- Makes the window smaller on small screens.
local function fitScreen()
	local space = gui.AbsoluteSize - Vector2.new(24, 24)
	local size = window.Size
	window.Scale.Scale = math.min(1, space.X / size.X.Offset, space.Y / size.Y.Offset)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitScreen)
fitScreen()

local lastCoins = player:GetAttribute("Coins")
player.AttributeChanged:Connect(function()
	local coins = player:GetAttribute("Coins")
	if lastCoins and coins > lastCoins then
		gui.CoinSound:Play()
	elseif lastCoins and coins < lastCoins then
		gui.BuySound:Play()
	end
	lastCoins = coins
	refresh()
end)
refresh()

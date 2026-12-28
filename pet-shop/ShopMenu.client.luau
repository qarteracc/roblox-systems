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

local GREEN = Color3.fromRGB(36, 104, 76)
local DARK = Color3.fromRGB(20, 0, 0)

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
			button.BackgroundColor3 = DARK
			card.Info.Text = "Following you"
		elseif owned then
			button.Text = "Equip"
			button.BackgroundColor3 = GREEN
			card.Info.Text = "Owned"
		else
			button.Text = "Buy"
			button.BackgroundColor3 = if ShopRules.canBuy(coins, Config.Pets[name], owned) then GREEN else DARK
			card.Info.Text = "Not owned"
		end
		card.Price.Visible = not owned
		card.Visible = owned or not showingMyPets
		petsOwned += if owned then 1 else 0
	end

	gui.Side.Coins.Amount.Text = tostring(coins)
	window.ShopTab.TextTransparency = if showingMyPets then 0.5 else 0
	window.PetsTab.TextTransparency = if showingMyPets then 0 else 0.5
	window.Empty.Visible = showingMyPets and petsOwned == 0
end

local function makeCard(name: string, price: number)
	local card = folder.Card:Clone()
	card.Name = name
	card.LayoutOrder = price
	card.Title.Text = name
	card.Price.Amount.Text = tostring(price)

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
	card.Parent = window.List
	cards[name] = card
end

for name, price in Config.Pets do
	makeCard(name, price)
end

local function open(myPets: boolean)
	showingMyPets = myPets
	window.Visible = true
	refresh()
end

-- The buttons on the left also close the menu if it's already on that page.
gui.Side.ShopButton.Activated:Connect(function()
	if window.Visible and not showingMyPets then
		window.Visible = false
	else
		open(false)
	end
end)
gui.Side.PetsButton.Activated:Connect(function()
	if window.Visible and showingMyPets then
		window.Visible = false
	else
		open(true)
	end
end)
window.CloseButton.Activated:Connect(function()
	window.Visible = false
end)
window.ShopTab.Activated:Connect(function()
	open(false)
end)
window.PetsTab.Activated:Connect(function()
	open(true)
end)

-- On small screens everything shrinks a bit, then the window gets shorter and you scroll more.
local WIDTH, HEIGHT = 860, 540
local CLOSE_HEIGHT = 56 -- the X sits above the window
local SMALLEST = 0.7 -- any smaller and the text is hard to read

local function fitScreen()
	local space = gui.AbsoluteSize - Vector2.new(24, 24)
	local scale = math.min(1, space.X / WIDTH, math.max(space.Y / (HEIGHT + CLOSE_HEIGHT), SMALLEST))
	window.Scale.Scale = scale
	gui.Side.Scale.Scale = scale
	window.Size = UDim2.fromOffset(WIDTH, math.min(HEIGHT, space.Y / scale - CLOSE_HEIGHT))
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

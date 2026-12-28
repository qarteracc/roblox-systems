--!strict
-- The buying rule. The server uses it to allow a purchase, and the menu uses it to color the button.

local ShopRules = {}

-- coins: how many coins the player has
-- price: what the pet costs
-- alreadyOwns: true if the player already has this pet
function ShopRules.canBuy(coins: number, price: number, alreadyOwns: boolean): boolean
	if coins >= price and not alreadyOwns then
		return true
	else
		return false
	end
end

return ShopRules

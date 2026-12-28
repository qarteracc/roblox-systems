--!strict
-- Checks the buying rule. Run it with: lune run tests/rules

local canBuy = require("../ShopRules").canBuy

assert(canBuy(100, 60, false), "more than enough coins")
assert(canBuy(60, 60, false), "exactly enough coins")
assert(not canBuy(59, 60, false), "one coin short")
assert(not canBuy(9999, 60, true), "already owns it")
assert(not canBuy(0, 60, true), "no coins and already owns it")

print("All done!")

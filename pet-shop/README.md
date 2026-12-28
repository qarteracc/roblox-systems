# Pet shop

Collect coins, buy pets, and the one you equip follows you around. Your coins and pets are still there when you come back.

![The shop menu](pet-shop.jpg)

## How it works

- The server gives out the coins and uses its own prices. The menu only asks to buy, so cheaters can't change the price or their coins.
- Each save is locked to one server at a time, so nobody can copy coins or pets by switching servers fast.
- If a save doesn't load, you get a message and have to join again. Starting you at zero could erase your real save.
- Coins show up in random spots, and move to a new one when you pick them up.
- Your pet walks beside you, turns to where it's going and hops along. Every player's computer moves the pets itself, so they stay smooth.

| File | Does |
| --- | --- |
| [Config](Config.luau) | pet prices and coin numbers |
| [ShopRules](ShopRules.luau) | decides if you can buy a pet |
| [server](PetShop.server.luau) | coins, buying and equipping |
| [PlayerData](PlayerData.luau) | loading and saving |
| [ShopMenu](ShopMenu.client.luau) | the shop and My pets menu |
| [PetFollow](PetFollow.client.luau) | pets following and coins spinning |

These are only the scripts. The menu, the pets and the coin are in my Studio place, so it won't run from this folder alone.

`lune run tests/rules` checks the buying rule.

## Credits

From the Roblox Creator Store:

- Pets: Stylized Simulator Pets Mega Pack by coyote_hybridd
- Coin: Low Poly Coin Gold Roblox by Script Shack
- Icons: Shopping cart icon by PrincessPandaBlox and Backpack by D00MGG
- Sounds: Coin Pickup SFX and Cash Register Purchase SFX by sfxmint

The look of the menu is based on the game Pressure.

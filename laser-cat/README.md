# Laser cat

Point a laser and a fat cat runs to the dot. He finds his way around walls, and you can hear him purr when he's close.

![The cat at the laser dot](laser-cat.jpg)

## How it works

- Your computer finds where the mouse points and sends the dot to the server 15 times a second.
- The server checks that you're holding the laser and that the dot is in range. Then it moves the cat, so everyone sees him in the same place.
- Roblox's PathfindingService finds the way around walls. When the dot moves, he gets a new path without stopping.
- He speeds up the longer he runs, and brakes in time to stop at the dot.
- At full speed he can miss a turning point. Running past it counts too, so he doesn't circle back.
- With two lasers, he follows the first one until it turns off.
- He purrs all the time, and it gets louder as he comes closer. On soft things he shakes too.

| File | Does |
| --- | --- |
| [Config](Config.luau) | every number: speed, braking, laser range, shaking |
| [server](LaserCat.server.luau) | checks the laser, finds the path, moves the cat and plays the purr |
| [client](LaserCat.client.luau) | points the laser, and makes the cat waddle and shake |

These are only the scripts. The cat, the laser and the map are in my Studio place, so it won't run from this folder alone.

To make something soft, give it the tag `Soft`. He can't climb, so if you point at the top of a wall he waits.

## Credits

From the Roblox Creator Store:

- Cat: put together from Kotost by Seek_87354371, Floppa Rig (Raise a Floppa) by Its_CoolDoge and the tail of a cat by matros_303
- Laser: Laser Pointer by 82_O7
- Map: Brick wall section by gloryhawk662mailer, Cat Bed Raise a Floppa by elpelotocinito7777, Pink Fur Rug by yuanicals and really big pillow by Bubblegum11111may
- Sound: Purring Cat by DistrokidOfficial

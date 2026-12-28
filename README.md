# Battlegrounds combat

R6 combat system for Roblox, in the style of The Strongest Battlegrounds. Still working on it.

![Downslam on the dummy](docs/downslam.jpg)

## What's in it

- 4 hit combo, you can click or hold
- Downslam: do 3 punches, jump, then punch in the air
- Front, back and side dashes. The front dash punches if it reaches someone
- Block, but only from the front
- Stun, knockback and ragdoll
- Sprint and shift lock

## Controls

| Key | Does |
| --- | --- |
| Left click | Punch |
| F | Block |
| Q + W/A/S/D | Dash |
| W twice | Sprint |
| Left Shift | Shift lock |

## How it works

The server decides every hit. The player only asks to punch, block or dash, and the server checks if they're allowed to. So a cheater can't just tell the game "I hit him".

Effects, sounds and dash movement run on the player's side, so they feel instant.

| File | Does |
| --- | --- |
| [CombatRules](src/shared/CombatRules.luau) | which punch is next, when you can act, when a block works |
| [CombatConfig](src/shared/CombatConfig.luau) | every number: damage, stun, speed, cooldowns |
| [server](src/server/init.server.luau) | hits, damage, stun, knockback |
| [Ragdoll](src/server/Ragdoll.luau) | going limp and getting back up |
| [client](src/client/init.client.luau) | keys and animations |
| [Moves](src/client/Moves.luau) | dash and downslam movement |
| [Effects](src/client/Effects.client.luau) | hit effects and sounds |

Tests run with [Lune](https://github.com/lune-org/lune): `lune run tests/rules` and `lune run tests/moves`.

## Other systems

- [Click to delete](click-to-delete): point at anything, click it, and it floats away.

## Credits

- The animations are based on The Strongest Battlegrounds and other clips, remade in Blender. The block and hurt animations come from an animation pack.
- Sounds are from Pro Sound Effects on the Roblox Creator Store.

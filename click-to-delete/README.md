# Click to delete

Point at something and it turns red. Click it and it shoots up and fades away.

![The house floating away](../docs/click-to-delete.jpg)

## How it works

- Your computer finds what's under the mouse and sends the click to the server.
- The server checks that the object can be deleted, that you're close enough and that you're not spamming. Then it deletes it for everyone.
- Every player's computer plays the animation itself, so it stays smooth.

| File | Does |
| --- | --- |
| [Config](Config.luau) | every number: range, cooldown, jump height, fade time |
| [server](ClickToDelete.server.luau) | checks the click and deletes the object |
| [client](ClickToDelete.client.luau) | red outline, circle, sound and the animation |

## Use it

Sync it with [Rojo](https://rojo.space), then give any Model the tag `Deletable`.

It works with a mouse, not on phones yet. It hides the chat and the player list, because they block clicks.

## Credits

- The models in the picture are free models from the Roblox Creator Store. They're not in this folder.
- The sound is from Pro Sound Effects on the Roblox Creator Store.

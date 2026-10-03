# RolePing

A radial wheel for roleplay: emotes, voice emotes, custom `/e` emotes and chat
languages one key away, without digging through menus.

Supports **World of Warcraft retail** (Midnight) and **WoW: Forever**.

## How it works

1. Hold the wheel key: the wheel opens under the mouse cursor.
2. Point the mouse towards a sector. The direction is what matters, not the distance.
3. Release the key: the action is performed. Release over the center to cancel.

A quick tap keeps the wheel open instead; then left click a sector, or right click,
press Escape or the key again to close it.

## Sector types

| Type | What it does |
| --- | --- |
| Emote | Text and animation emotes (`/bow`, `/dance`, `/kneel`...). |
| Voice emote | Spoken emotes (`/hello`, `/thank`, `/cheer`, `/charge`...). |
| Custom emote | Sends your own text as `/e`. `%t` is replaced by your target's name. |
| Language | Switches the chat language to a given language, or cycles through the ones you know. |

The wheel holds 4 to 12 sectors, laid out from the top, clockwise.

## Options

`/rp` (or Game Menu → Options → AddOns → RolePing):

- **Wheel key**: left click and press a key or an extra mouse button; right click clears it.
  The key also appears in the game's key bindings menu under *RolePing*.
- **Wheel size**, **show labels** and **aim emotes at my target**.
- **Sectors**: type, action, optional label and icon (click the icon), reorder, add or remove.
- **Addon language**: game language, English or Spanish.

## Commands

| Command | Description |
| --- | --- |
| `/rp` | Open the options. |
| `/rp open` | Open the wheel under the cursor. |
| `/rp reset` | Restore the default wheel. |
| `/rp help` | List the commands. |

## Development

```powershell
# Link the working copy into every installed WoW flavor (no admin rights needed)
./tools/link-wow.ps1

# Build RolePing-<version>.zip, ready to share
./tools/package.ps1
```

## License

MIT

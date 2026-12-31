# Theatrics

The addon that was called RolePing until 0.2.1. Its folder keeps that name, so nobody loses the wheel they made.

A radial wheel for roleplay: emotes, voice emotes, custom `/e` emotes and chat
languages one key away, without digging through menus.

Supports **World of Warcraft retail** (Midnight) and **WoW: Forever**. It is on
[CurseForge](https://www.curseforge.com/wow/addons/theatrics).

## How it works

1. Hold the wheel key: the wheel opens under the mouse cursor.
2. Point the mouse towards a sector. The direction is what matters, not the distance.
3. Release the key: the action is performed. Release over the center to cancel.

A quick tap keeps the wheel open instead; then left click a sector, or right click or
press Escape to close it. Holding the key again over the open wheel works like step 3.

## Sector types

| Type | What it does |
| --- | --- |
| Emote | Text and animation emotes (`/bow`, `/dance`, `/kneel`...). |
| Voice emote | Spoken emotes (`/hello`, `/thank`, `/cheer`, `/charge`...). |
| Custom emote | Sends your own text as `/e`. `%t` is replaced by your target's name. |
| Command | Runs one line as if typed in the chat: `/mountspecial`, `/s For the Alliance!`, `/e dusts off`... |
| Macro | Runs one of your account or character macros line by line, with its icon. |
| Language | Switches the chat language to a given language, or opens a picker with every language you speak (the current one checked). |

The wheel holds 4 to 12 sectors, laid out from the top, clockwise.

## Making your wheel

`/rp`, or Theatrics in the addons menu of the minimap, opens a window with your wheel. The same is in Game Menu →
Options → AddOns → Theatrics → Wheel:

- Click a sector to change it: its type, its action, its icon and its name. Actions are found by typing a part of their
  name, with or without accents.
- Drag a sector onto another one to swap them. Click the center to add one.
- For a custom emote, the window shows the text that others will read.
- **Wheel of the account** or **only for this character**: every character shares the wheel of the account until you
  give one its own. It starts as a copy, and it is kept if you go back to the one of the account.
- **Undo** takes back each change, one by one, until you log out. Restoring the wheel asks first.

Commands and macros run what any addon may run. Protected commands (`/cast`, `/use`,
`/target`, `/click`...) only work from action buttons, so they are skipped with a warning.

## Taking your wheel to another game

Retail and WoW: Forever save their data apart, so the wheel goes from one to the other as a text. In the third tab of
the window of `/rp`:

1. Click the text of your wheel and press Ctrl+C. It can take the options too: the look, the size and the icons.
2. In the other game, open the same tab and paste it in the lower box. You see that wheel beside it, and nothing changes
   yet.
3. **Use this wheel** puts it in the place of yours. Undo takes it back, with the options.

The same text gives your wheel to somebody else. When it has commands, the window says them before you use it. A macro
goes with its name only, so it has to exist in the other game. The key is not in the text, because the game keeps it.

## Options

`/rp options`, or the second tab of the window, puts them beside your wheel, which shows each change. They are also in
Game Menu → Options → AddOns → Theatrics:

- **Wheel key**: click it and press a key or an extra mouse button, then confirm; the
  confirmation warns when the key is already used by another action.
  The key also appears in the game's key bindings menu under *Theatrics*.
  On the first login the wheel is bound to **Ctrl-E**, unless that key is already in use:
  then nothing is changed and a chat message asks you to pick one.
- **Wheel size**, **show icons**, **show labels** and **aim emotes at my target**.
- **Remember the chat language**: the game resets it to your default language on login, /reload and some loading screens; Theatrics restores the last one per character. With totalRP3 loaded both addons share the same language.
- **Icons**: the ones of the game, or a set of theatre masks made with AI. Round with soft edges, round with a border,
  or square.
- **Look of the wheel**: Forever, with worn metal and leather, like the game, or light, without a disc behind the icons.
- **Details in the center**: who an emote goes to, or the exact text that will be sent.
- **Opening**: the wheel grows, unfolds or only appears.
- **Addon language**: game language, English, Spanish, French, German, Portuguese or Italian.

## Commands

| Command | Description |
| --- | --- |
| `/rp` | Make your wheel. |
| `/rp options` | Open the options. |
| `/rp open` | Open the wheel under the cursor. |
| `/rp reset` | Restore the options and the wheel that this character uses. |
| `/rp help` | List the commands. |

## Development

How to take part is in [CONTRIBUTING.md](CONTRIBUTING.md). The checks need [Node.js](https://nodejs.org), the version in
`.nvmrc`.

```powershell
# Once after cloning: turn on the git hooks and install the formatter and the linter
./tools/setup.ps1

# Everything the push checks: linter, format, translations, TOC, version and tests
npm run check

# Format the Lua code
npm run format

# Link the working copy into every installed WoW flavor (no admin rights needed)
./tools/link-wow.ps1
```

How a version is published is in [docs/RELEASING.md](docs/RELEASING.md).

## License

The icons in `Media/Icons`, the masks and the one of the addon, are images made with AI (Gemini) for it. The masks are
only seen by who chooses them in the options. The wheel is drawn by the formulas of `tools/art`.

GNU Lesser General Public License v3.0 (LGPL-3.0). See [LICENSE](LICENSE) for the LGPL terms and [COPYING](COPYING) for the GNU GPL v3 they build on.

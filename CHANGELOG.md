# Changelog

All notable changes to RolePing are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [0.2.0] - 2026-10-03

### Added

- **Command sectors**: run one line as if typed in the chat (`/mountspecial`,
  `/s For the Alliance!`, `/e dusts off`...).
- **Macro sectors**: run one of your account or character macros line by line, with its
  icon. Protected commands (`/cast`, `/use`, `/target`...) are skipped with a warning.
- The mount special emote in the emote catalog.
- **Language picker**: the language sector opens a sub-wheel with every language the
  character speaks, the current one checked.
- **Remember the chat language**: the last language is restored per character after
  login, /reload and loading screens. With totalRP3 loaded both addons share it.
- Option to hide the wheel icons; sectors then show their label alone, larger.
- The wheel key asks for confirmation and warns when the key is used by another action.
- On the first login the wheel is bound to **Ctrl-E**, unless that key is already in use.

### Changed

- The language sector no longer cycles through languages; saved cycle sectors are
  migrated to the picker.
- Pressing the key over a wheel left open by a tap now holds it, so releasing picks a
  sector or closes the wheel.

### Fixed

- An error in the options panel from the hidden sector rows.

## [0.1.0] - 2026-10-03

First release.

### Added

- Radial wheel that opens under the cursor: hold the key, aim, release. A quick tap
  keeps it open for clicking.
- Emote, voice emote, custom `/e` emote and chat language sectors, 4 to 12 per wheel.
- Options panel with key capture, wheel size, icons and labels, aiming emotes at the
  target and a sector editor (type, action, label, icon, order).
- The wheel key in the game's key bindings menu.
- `/rp`, `/rp open`, `/rp reset` and `/rp help`.
- English and Spanish localization.
- Support for World of Warcraft retail (Midnight) and WoW: Forever.

[0.2.0]: https://github.com/enylrad/RolePing/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/enylrad/RolePing/releases/tag/v0.1.0

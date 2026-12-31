# Changelog

All notable changes to Theatrics, called RolePing until 0.2.1, are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [0.2.1] - 2026-10-05

### Changed

- RolePing is now free software under the LGPL-3.0 license.

## [0.2.1] - 2026-10-05 (Español)

### Cambiado

- RolePing es ahora software libre, con la licencia LGPL-3.0.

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

## [0.2.0] - 2026-10-03 (Español)

### Añadido

- **Sectores de comando**: ejecutan una línea como si la escribieras en el chat
  (`/mountspecial`, `/s ¡Por la Alianza!`, `/e se sacude el polvo`...).
- **Sectores de macro**: ejecutan una de tus macros de cuenta o de personaje línea a
  línea, con su icono. Los comandos protegidos (`/cast`, `/use`, `/target`...) se saltan
  con un aviso.
- El emote especial de montura en el catálogo de emotes.
- **Selector de idioma**: el sector de idioma abre una subrueda con todos los idiomas que
  habla el personaje, con el actual marcado.
- **Recordar el idioma del chat**: el último idioma se restaura por personaje al
  conectar, tras /reload y en las pantallas de carga. Con totalRP3 cargado, ambos addons
  lo comparten.
- Opción para ocultar los iconos de la rueda; los sectores muestran entonces solo su
  etiqueta, más grande.
- La tecla de la rueda pide confirmación y avisa si ya la usa otra acción.
- Al conectar por primera vez, la rueda se asigna a **Ctrl-E**, salvo que esa tecla ya
  esté en uso.

### Cambiado

- El sector de idioma ya no va pasando de un idioma a otro; los sectores guardados de ese
  tipo se convierten al selector.
- Pulsar la tecla sobre una rueda que quedó abierta con una pulsación rápida la mantiene,
  así que al soltar se elige un sector o se cierra la rueda.

### Corregido

- Un error en el panel de opciones causado por las filas de sectores ocultas.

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

## [0.1.0] - 2026-10-03 (Español)

Primera versión.

### Añadido

- Rueda radial que se abre bajo el cursor: mantén la tecla, apunta y suelta. Una
  pulsación rápida la deja abierta para elegir con un clic.
- Sectores de emote, emote de voz, emote personalizado `/e` e idioma del chat, de 4 a 12
  por rueda.
- Panel de opciones con captura de tecla, tamaño de la rueda, iconos y etiquetas, emotes
  dirigidos al objetivo y un editor de sectores (tipo, acción, etiqueta, icono y orden).
- La tecla de la rueda en el menú de asignación de teclas del juego.
- `/rp`, `/rp open`, `/rp reset` y `/rp help`.
- Traducción al inglés y al español.
- Soporte para World of Warcraft retail (Midnight) y WoW: Forever.

[0.2.1]: https://github.com/enylrad/Theatrics/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/enylrad/Theatrics/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/enylrad/Theatrics/releases/tag/v0.1.0

# Changelog

All notable changes to Theatrics, called RolePing until 0.2.1, are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [1.0.0] - 2026-12-31

**RolePing is now called Theatrics.** It is the same addon: your wheel and your key are still there, and `/rp` is still
its command. `/theatrics` works too.

New:

- **The wheel is new.** It opens and closes softly, and its center tells who an emote goes to, or the exact text that
  will be sent.
- **Three looks** to choose from, three ways to open, and three shapes for the icons.
- **Theatre masks** as icons, if you prefer them to the ones of the game. They were made with AI, and you only see them
  if you choose them.
- **`/rp` opens a window where you make your wheel**, with the wheel itself: click a sector to change it, drag it onto
  another one to swap them, and click the center to add one. Look for an emote by its name and choose its icon from all
  the ones of the game.
- **Undo**, as many times as you need.
- **Each character can have its own wheel**, or share the one of the account.
- **Import and export**: copy your wheel as a text and paste it in the other game, or give it to a friend. You see a
  wheel, and the commands that it has, before you use it.
- The options are beside the wheel, which shows each change, and also in the options of the game.
- In French, German, Portuguese and Italian too.

Changed:

- `/rp` opened the options. They are in `/rp options` now, or in the second tab of the window.
- The key of the wheel is asked for in a window of its own, where it can also be removed.
- Restoring the wheel asks first, and can be undone.

Fixed:

- A quick tap near the edge of the screen could choose an emote by mistake.
- Your own emote with `%t` could fail when the game hides the name of your target.
- A long name with accents could end in a broken letter.

## [1.0.0] - 2026-12-31 (Español)

**RolePing se llama ahora Theatrics.** Es el mismo addon: tu rueda y tu tecla siguen ahí, y `/rp` sigue siendo su
comando. También puedes usar `/theatrics`.

Nuevo:

- **La rueda es nueva.** Se abre y se cierra con suavidad, y el centro dice a quién va un emote, o el texto exacto que se
  va a enviar.
- **Tres aspectos** para elegir, tres formas de abrirse y tres formas para los iconos.
- **Máscaras de teatro** como iconos, si las prefieres a los del juego. Se hicieron con IA, y solo las ves si las eliges.
- **`/rp` abre una ventana donde preparas tu rueda**, con la propia rueda: haz clic en un sector para cambiarlo,
  arrástralo sobre otro para intercambiarlos y haz clic en el centro para añadir uno. Busca un emote por su nombre y
  elige su icono entre todos los del juego.
- **Deshacer**, todas las veces que quieras.
- **Cada personaje puede tener su propia rueda**, o compartir la de la cuenta.
- **Importar y exportar**: copia tu rueda como un texto y pégala en el otro juego, o dásela a alguien. Ves la rueda, y los
  comandos que lleva, antes de usarla.
- Las opciones están junto a la rueda, que enseña cada cambio, y también en las opciones del juego.
- También en francés, alemán, portugués e italiano.

Cambiado:

- `/rp` abría las opciones. Ahora están en `/rp options`, o en la segunda pestaña de la ventana.
- La tecla de la rueda se pide en su propia ventana, donde también se puede quitar.
- Restaurar la rueda pregunta antes, y se puede deshacer.

Arreglado:

- Una pulsación rápida cerca del borde de la pantalla podía elegir un emote sin querer.
- Un emote propio con `%t` podía fallar cuando el juego oculta el nombre de tu objetivo.
- Un nombre largo con tildes podía acabar en una letra rota.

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

[1.0.0]: https://github.com/enylrad/Theatrics/compare/v0.2.1...v1.0.0
[0.2.1]: https://github.com/enylrad/Theatrics/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/enylrad/Theatrics/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/enylrad/Theatrics/releases/tag/v0.1.0

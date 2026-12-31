---
paths:
  - "Locales/**"
  - "*.toc"
  - "CHANGELOG.md"
---

# Texts

- **Every text a player sees** is a key in `Locales/enUS.lua` and in the file of every other language, with the same key
  in the same place. No text for people is written in `Core/` or `UI/`, apart from the words of the slash command.
- **Keys** are in upper case with the area first (`KEY_`, `OPT_`). A family built at run time (`"EMOTE_" .. token`)
  has one key for each value, and a new value adds its key in every language.
- **The same values in every language**: a text that takes `%d` in English takes `%d` in the others. `%%` is a percent
  sign. There are no plural forms, so a text with a count reads well for one and for many.
- **Spanish is the one of Spain, with the words of the official client.** esMX uses the same texts. What the game
  already translates, such as the name of a class, a zone or a dungeon, is used as the game gives it.
- **French, German, Portuguese and Italian** also use the words of the official client, and talk to the player as it
  does: "vous", "Ihr", "você" and "tu". Italian takes them from Retail, since the client of Forever has every text in
  English there (seen in 1.60.1). Where a language needs an article before a zone, the text goes around it: "Zone : %s".
- **What stands alone begins with a capital letter**, such as a state or where somebody is: "On the way".
- **Comments and keys are in English**, also in the files of the other languages. Only the values are translated, and
  the `Notes-` and `Category-` lines of each language in the TOC, which change with the English ones.
- **`npm run check:locales`** refuses a text that is missing in a language, one that takes other values, one the code
  asks for and is not defined, and one nobody shows.

## Release notes

`CHANGELOG.md` is what CurseForge shows to players as the notes of each version.

- **Written for the player**: what they will notice, and which fault was fixed, told as what they saw. Nothing
  technical: no file, API, refactor, tool or check. Work a player cannot notice is left out.
- **Always in English and in Spanish**: one entry `## [version] - date` and one `## [version] - date (Español)`.

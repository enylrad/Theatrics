# Roadmap

What is still to be done, and only that. A pull request that finishes something here takes it out, and what the owner
wants for later is added. What is done is told in the [changelog](../CHANGELOG.md).

Whatever changes how something looks or moves needs a prototype that the owner approves before it is coded. The one of
the wheel and the one of its editor were approved on 2026-12-31, and what follows is what the owner chose.

## 0.3.0

Each step is a pull request, or a few.

1. **A wheel for each character.** The one of the account stays as the default, and a character can have its own, which
   starts as a copy. Nobody loses the wheel they have.
2. **How the wheel looks.** Three looks to choose from: bronze, the one of the game, and a light one without a disc.
3. **How the wheel moves.** It grows, unfolds or only appears, as the player chooses. The speed is always the same, and
   it is not an option.
4. **What the center tells**: the action, who it goes to, the text that will be sent and the language in use.
5. **The edge of the screen.** Nothing is chosen until the mouse moves. It is a fault that is fixed, not an option.
6. **The general options**, with the controls of the game itself.
7. **The editor of the sectors, on the wheel itself**: click a sector to change it beside the wheel, and drag it to move
   it. It replaces the list of rows.
8. **Looking for an emote** by its name, and choosing an icon from a grid. Restoring the wheel asks first.
9. **12.1.7 in the TOC** (`120107`), after trying the addon on it.

## Before publishing

- **The repository goes public**: the history is looked through for data of people, and the owner confirms right before.
  Then the rulesets are applied, the CI is required, and Dependabot is turned on, as in XPLedger.
- **The page of CurseForge**, with its description in `docs/CURSEFORGE.md`. The owner sees it before it is saved.

## At the end

- **Own icons for the most common emotes.** The owner makes them with Gemini, from the descriptions that are written for
  it: one style, one size, and good on the three looks.

## Languages

- **Somebody who speaks them has to review French, German, Portuguese and Italian.** They were written with the words of
  the client, and nobody has read them in the game.

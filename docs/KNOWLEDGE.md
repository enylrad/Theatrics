# What we know of the game

What the game answered, and how good the proof is, so that nothing is tried twice. **Look here before asking the owner
to try something**, and in the `docs/KNOWLEDGE.md` of the other addons of the owner: what one learned serves all.

## How it is written

| Proof | It means |
| --- | --- |
| `Solid` | Seen in the game several times and with more than one character, or in two ways that agree |
| `Once` | Seen in the game one time, or with a single character |
| `Read` | It is in the source or in the tables of the client, and nobody has seen it work |
| `Told` | A guide or another source says it, or the code said it before this page and nobody noted how it was tried |
| `Guess` | We suppose it, and it is still to be tried |

- The answer to something that was tried goes here in the pull request that uses it: the fact, the proof, how it was
  tried (the date, the game, its build, how many times, the level and the class) and what it does not cover. **What does
  not work is noted too.**
- A fact is asked again only if its proof is not enough for what will be built on it, or if the client changed.
- No names of players, characters or accounts.

"Source" is [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source), read on 2026-12-31 in the branches `live`
(Retail) and `forever`. "Tables" are the ones of the client in [wago.tools](https://wago.tools).

## The client

| Fact | Proof | How it was tried | Not covered |
| --- | --- | --- | --- |
| Forever says that it is the mainline project, with a build of 1.x | `Told` | `Core/Compat.lua` tells it apart by that | |
| Both games have the same documented functions for emotes, chat messages and names of units | `Read` | Source: `ChatInfoDocumentation.lua` and `UnitDocumentation.lua` say the same in both branches | How each one answers |

## Emotes and chat

| Fact | Proof | How it was tried | Not covered |
| --- | --- | --- | --- |
| `C_ChatInfo.PerformEmote` takes the token, the target and if the error of moving is hidden, tells if it worked, and has restrictions | `Read` | Source | Which restrictions, and when |
| `UnitName` can be a secret value, so it cannot be put inside a text without looking first | `Read` | Source: `SecretWhenUnitNameIdentityRestricted`, in both branches | When it happens |
| An addon cannot run a protected command, such as `/cast`, `/use` or `/target`. `IsSecureCmd` tells which ones are | `Told` | The code | |
| The words of a language for each emote are its commands, `EMOTE<n>_CMD<m>` | `Read` | Tables: `GlobalStrings` of Retail | The ones of Forever |

## Chat languages

| Fact | Proof | How it was tried | Not covered |
| --- | --- | --- | --- |
| The client forgets the chat language on login, on `/reload` and after some loading screens | `Told` | The code | Which loading screens |
| Changing it during an encounter can lock the chat | `Told` | The code, which refuses to do it | If it still happens |

## The wheel

| Fact | Proof | How it was tried | Not covered |
| --- | --- | --- | --- |
| A mask can be turned with `SetRotation`, so two halves of a disc cut any sector out of an image | `Read` | Source: a mask has the functions of a texture in both branches, and another addon does it on the beta of Classic | How its edge looks, and both of our games |
| Near the edge of the screen the wheel moves to fit and the cursor is no longer at its center, so a quick tap can choose a sector | `Guess` | Read in `UI/Wheel.lua`: the frame is clamped to the screen. Nothing is chosen now until the mouse moves | Everything: it has to be seen in the game |

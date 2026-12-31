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
| Forever has no emote called `READ` or `MOUNTSPECIAL`. Every other one that the addon offers is in both games | `Read` | Tables: `EmotesText` of Retail 12.1.7.71586 and Forever 1.60.1.71619 | What `PerformEmote` does with them there |

## Chat languages

| Fact | Proof | How it was tried | Not covered |
| --- | --- | --- | --- |
| The client forgets the chat language on login, on `/reload` and after some loading screens | `Told` | The code | Which loading screens |
| Changing it during an encounter can lock the chat | `Told` | The code, which refuses to do it | If it still happens |

## The wheel

| Fact | Proof | How it was tried | Not covered |
| --- | --- | --- | --- |
| A mask can be turned with `SetRotation`, so two halves of a disc cut any sector out of an image | `Read` | Source: a mask has the functions of a texture in both branches, and another addon does it on the beta of Classic | How its edge looks, and both of our games |
| The client reads an image of an addon in its own format (BLP2 with DXT1), with reduced versions, eight times smaller than a plain TGA | `Once` | The owner saw the icons of `Media/Icons`, written so, in Retail 12.1.7.71586 on 2026-12-31 | Forever |
| Near the edge of the screen the wheel moves to fit and the cursor is no longer at its center, so a quick tap can choose a sector | `Guess` | Read in `UI/Wheel.lua`: the frame is clamped to the screen. Nothing is chosen now until the mouse moves | Everything: it has to be seen in the game |

## The window

| Fact | Proof | How it was tried | Not covered |
| --- | --- | --- | --- |
| The frame, the plaque (`UI-Character-Info-Title`) and the side tab have the same names in both games, and each game draws its own. The plaque is about 200 wide: stretched to 560, its ornaments look wrong, most of all in Retail | `Once` | Seen by the owner on 2026-12-31 in Retail 12.1.7.71586 and in Forever, whose build was not noted. The window does not use the plaque any more | |
| `UI-Character-Info-General-BG` (the leather) and `UI-Character-Info-ScrollLine` are only in Forever. An atlas that a client does not have is drawn as nothing, without an error | `Once` | The window was transparent in Retail 12.1.7.71586 on 2026-12-31. The table `UiTextureAtlasMember` of that build does not have them, and the one of 1.60.2.71567 has them with `-c60` at the end | |
| The source of Retail holds the files of Forever too, in the `Camelot` folders, so finding a name there does not say that Retail has it. The table `UiTextureAtlasMember` of the build does | `Solid` | The leather is only named in `Camelot/CharacterFrame.xml` of the branch `live` | |
| A grid of the game (`CreateScrollBoxListGridView`) takes plain buttons once it is told the size of its cells, and only makes the ones that are seen | `Read` | Source: `ScrollBoxListView.lua` and `ScrollBoxBiaxalView.lua` say the same in both branches | How fast it is with every icon of the game |
| The text of a button in the page of the options can be a function, and an event can refresh it | `Read` | Source: `Blizzard_SettingControls.lua` says the same in both branches | |
| A page of the options can hold a frame of an addon under its own page (`RegisterCanvasLayoutSubcategory`). The game gives it its place each time it is shown, 665 by 602, and no title | `Read` | Source: `Blizzard_SettingsPanel.lua` and `.xml` say the same in both branches | How it looks, in both games |
| A text box of several lines goes on under its place when its text is longer, and `SetClipsChildren` on its parent hides the rest. Ctrl+C takes all that `HighlightText` chose, also what is not seen | `Guess` | Only that both exist was read: `SimpleEditBoxAPIDocumentation.lua` and `SimpleFrameAPIDocumentation.lua` have both in the two branches | How it looks with the text of a wheel of twelve sectors, and that all of it is copied and pasted, in both games |

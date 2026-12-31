# Theatrics

Theatrics is an addon for World of Warcraft, for Retail and for WoW: Forever. A key opens a wheel under the cursor with
emotes, voice emotes, own emotes, commands, macros and chat languages, and the player chooses one by its direction. It
is made for roleplay, so what it sends is what the player chose and nothing else. It never takes a key that is in use
and never loses the wheel somebody made.

This file is about Theatrics. The rules that hold in any repository of the owner (working together, code, git) are in
`.claude/rules/general/`. Claude Code loads both; with another assistant, read them.

## Where things are

Read what the task needs, not everything.

| To | Read |
| --- | --- |
| Write Lua | [.claude/rules/lua.md](.claude/rules/lua.md) |
| Write or translate a text or the release notes | [.claude/rules/texts.md](.claude/rules/texts.md) |
| Write a test, or know what is checked where | [.claude/rules/tests.md](.claude/rules/tests.md) |
| Know what loads, and in which order | [RolePing.toc](RolePing.toc) |
| Follow the process, run the checks, try a change in the game, open a pull request | [docs/WORKFLOW.md](docs/WORKFLOW.md) |
| Know what the game answered already, before asking the owner to try it, or note what was learned | [docs/KNOWLEDGE.md](docs/KNOWLEDGE.md) |
| Know what is still to be done and what the owner chose, or note something for later | [docs/ROADMAP.md](docs/ROADMAP.md) |
| Publish a version, or handle a secret | [docs/RELEASING.md](docs/RELEASING.md) |

Claude Code loads `lua.md` and `texts.md` on its own when a task touches Lua, a text or the changelog.

## What is particular here

- **The addon was called RolePing until 0.2.1, and its folder still is.** The game keeps what each player saved, and the
  key of the wheel, under the names of the folder, the saved variables and the binding: with others, everybody who has
  the addon loses them. What a player reads says Theatrics.
- Branches start from `develop`: `feature/<name>`, `fix/<topic>`, `docs/<topic>`, `build/<topic>`, `test/<topic>` or
  `release/<version>`. `master` holds released versions only.
- Pull requests into `develop` are always squashed; releases reach `master` with a merge commit.
- **The repository is private until 1.0.0 is ready.** Until then the hooks are the check: the CI runs only for a release
  and by hand, and the rulesets of `.github/rulesets/` are not applied.
- **A `v*` tag publishes.** Pushing one uploads the addon to CurseForge within seconds, and it cannot be taken back.
  Never create or push a tag unless the owner says so, after trying the build in the game.
- **The game runs nowhere but in the game.** The tests run `Core/` against a made-up API. `npm run check` is every
  check there is. After that the owner tries the change, and the game loads the checked-out branch through the links of
  `tools/link-wow.ps1`: `/reload`, with `/console scriptErrors 1`. Say what to try and on which of the two games. Never
  say a change was verified in the game.
- **Nothing of another addon enters the repository**, neither code nor data, unless its license allows it here (LGPL-3)
  and is kept beside it. totalRP3 is only called, through the functions it offers.
- **There are no previews.** Where the general rules ask for a preview of a screen, here the owner looks at it in the
  game. Screenshots are welcome when the interface changes, with made-up names, and no pull request waits for them.
- The product speaks English, Spanish (the one of Spain), French, German, Portuguese (the one of Brazil) and Italian.
  The release notes and the page of CurseForge are only in English and Spanish.
- `gh` acts as the account of the owner, in the same call: `GH_TOKEN=$(gh auth token -u enylrad) gh …` in Git Bash, or
  `$env:GH_TOKEN = gh auth token -u enylrad; gh …` in PowerShell.

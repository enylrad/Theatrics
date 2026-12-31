# Workflow

How a change goes from an idea to `develop`, so that the last one is as good as the first. What holds in any repository
of the owner is in [git.md](../.claude/rules/general/git.md); this is what is particular here.

## The cycle of a change

1. **Decide.** A fix or a tool change needs nothing first. Something a player will see differently, such as a window or
   how the wheel opens, is shown to the owner before it is coded: a drawing for how it looks, and a page that can be
   touched for how it moves.
2. **Build**, on a branch from `develop`: the logic in `Core/` with its test, then what is saved, then what `UI/` shows.
   A fixed fault starts with the test that shows it.
3. **Self-check.** `npm run check`, and the whole diff read again as if somebody else had written it.
4. **Try it in the game.** Only the owner can: say what to try, and on which of the two games. What it teaches of the
   game is noted in [KNOWLEDGE.md](KNOWLEDGE.md). See below.
5. **Open the pull request**, with the documents updated in it, once no other is open.
6. **Correct** with new commits. **The owner approves and merges, always.**

## Checks

| Moment | What is checked |
| --- | --- |
| Claude runs a command | It does not skip the hooks, rewrite pushed history, push to the main branches, approve or merge |
| `git commit` | The branch, the message, and that the staged Lua is formatted and passes the linter |
| `git push` | The branch, that nothing is left uncommitted, and `npm run check` |
| Pull request (`.github/workflows/ci.yml`) | All of it again on a clean machine, with its title, and that the addon packages as a release would |

`npm run check` runs, in order: the linter (luacheck), the formatter (StyLua), the texts, the TOC, the version, the
tests of the tools and the tests of `Core/`. Each one says the file and what is wrong. `npm run format` formats the code.

The art of the wheel, in `Media/`, is drawn by `tools/art/wheel.mjs` with the measures of `UI/Theme.lua`. After changing
either, run `npm run art`. A check says if an image is old.

`./tools/setup.ps1` prepares a clone once: the hooks, the tools of npm and the linter.

## Trying it in the game

Nothing here can run the game, so no check replaces this.

- `./tools/link-wow.ps1 -WowRoot "<World of Warcraft folder>"` links the clone into every installed game. The game then
  loads **the branch that is checked out**: do not switch branches while trying one.
- `/reload` loads a change. If a file that is new in the TOC does not load, restart the game. `/console scriptErrors 1`
  shows the errors of Lua.
- Retail and Forever share the interface and most of the API. What touches `Core/Compat.lua` or `UI/` goes through both.
- `/rp open` opens the wheel without its key, `/rp` the window where it is made and `/rp options` the options.
- To try exactly what would be published, download the `RolePing` artifact of the pull request's CI run and unpack it
  into `Interface\AddOns`, in place of the link.

## Pull requests

- **`develop` only takes squash merges**, and the title of the pull request is the commit that stays. **`master` only
  takes the merge commit of a release**: see [RELEASING.md](RELEASING.md).
- **One at a time**: `gh pr list --state open` says if there is another, and a non-empty list means stop. The pull
  requests Dependabot opens count too: it opens at most one for the actions and one for the npm tools, each with all
  its updates together.
- **About 400 lines written by hand.** Translations of texts already counted, generated files and a formatting pass do
  not count.
- **Screenshots are recommended, not required**, when a change shows in the interface, with made-up names. A pull request
  is not held back for lacking them. They are kept outside the repository.
- **Never `gh pr create --fill`**: the description is the template, filled in. It is a draft while it isn't ready.
- **What is published under the owner's name has no em dashes.**

## Commits

- **Types:** `feat`, `fix`, `refactor`, `perf`, `docs`, `test`, `build`, `ci`, `chore`, `revert`.
- **Scope**, optional: a module or an area, such as `wheel`, `actions` or `release`.
- **Summary:** in lower case, imperative ("add", not "added"), no final period, 72 characters at most with the type and
  the scope.
- **Body**, optional: what changed and why, in plain technical prose. No attribution lines.

```
feat(wheel): tell who the emote goes to
fix(actions): name someone when the game hides the target
chore(release): 1.0.0
```

## Documents

| Document | When it changes |
| --- | --- |
| `CLAUDE.md` and `.claude/rules` | A rule was missing, or is not needed any more |
| `README.md` | What the addon does, or how to work on it, changes |
| `docs/CURSEFORGE.md` | What the addon does changes. It is the description of the addon on CurseForge |
| `CHANGELOG.md` | In the pull request of each release: see [RELEASING.md](RELEASING.md) |
| `CONTRIBUTING.md` | How to take part changes |
| `docs/KNOWLEDGE.md` | The game answered something |
| `docs/ROADMAP.md` | Something is finished, or is left for later |
| `docs/WORKFLOW.md` | Something in the process failed |
| `docs/RELEASING.md` | How to publish changes |
| `.github/rulesets` | With the ruleset on GitHub, in the same change |

`.claude/rules/general/` names nothing of this repository, so it can be copied as it is to any other of the owner. A new
rule goes there only if it would be true with another language and another product.

# Writing tests

**A test is useful if it fails when the behavior breaks.** Coverage only says that the code ran.

Nothing here can run the game. A test loads the Lua of the addon outside it, with the API of the game replaced by
made-up answers. No coverage figure is asked for: no tool measures it without a native Lua.

`npm run test:core` runs every `tests/*_test.lua` in Lua 5.1, each test in a new one, once as Retail and once as
Forever. A file starts with `local suite = ...` and gets from it `test`, `equal`, `load` (the addon, before any event),
`login` (with the saved variables given) and `game`, which is `tests/game.lua`: the client, its events and its timers.
When `Core/` starts using another API of the game, its answer is added there as the client gives it. An error inside a
module or a handler does not stop the addon, but it fails the test, unless the test expects it and takes it with
`game.takeErrors()`. `tests/messages.test.mjs` runs with them, and only reads the code: every message it names is in
`ns.MESSAGES`, and every message there is used.

`UI/` is only loaded in a file that starts with `suite.useInterface()`, which puts there `tests/widgets.lua`: widgets
that draw nothing, a mouse and a clock. A method that UI/ starts using is added there after reading in the source of the
client that it exists.

| What | How it is checked |
| --- | --- |
| Logic in `Core/`: sectors, actions, languages, the key | A test, through the interface of its module |
| What is saved: defaults and migrations | A test that loads data as an earlier version saved it |
| What the wheel does with the key and the mouse | A test with `suite.useInterface()` |
| How `UI/` looks, and how the game answers | In the game, by the owner. Say on which of the two |
| Texts, the TOC and the version | `npm run check` |

- Test what a player or another module would notice, not how it is done inside: rewriting the code without changing what
  it does breaks no test.
- Write the expected value by hand. Calculating it with the same code proves nothing.
- Include what is awkward: nothing yet, a value the game gives as nil or as a secret, the same event twice, a macro or a
  language that no longer exists.
- Replace only what is outside: the API of the game and the clock.
- A fixed fault in `Core/` starts with the test that shows it.
- Moving logic to `UI/` to avoid a test, or a test that checks nothing, is cheating.

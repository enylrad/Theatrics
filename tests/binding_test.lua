local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

local COMMAND, DEFAULT_KEY = "ROLEPING_WHEEL", "CTRL-E"

test("the first login binds the default key and tells it", function()
    suite.login()
    equal(game.bindings, { [DEFAULT_KEY] = COMMAND })
    equal({ game.savedBindings, #game.chat }, { 1, 1 })
end)

test("a key that is in use is never taken", function()
    game.bindings[DEFAULT_KEY] = "OTHER"
    suite.login()
    equal(game.bindings, { [DEFAULT_KEY] = "OTHER" })
    equal(#game.chat, 1)
end)

test("the default key is offered once: who clears it is only reminded", function()
    suite.login({ defaultKeyTried = true })
    equal(game.bindings, {})
    equal(#game.chat, 1)
end)

test("a player with a key is told nothing", function()
    game.bindings["F5"] = COMMAND
    suite.login()
    equal(game.bindings, { F5 = COMMAND })
    equal(game.chat, {})
end)

test("a new key replaces the ones before", function()
    game.bindings["F5"], game.bindings["F6"] = COMMAND, COMMAND
    equal(suite.login().Binding:Bind("F7"), true)
    equal(game.bindings, { F7 = COMMAND })
end)

test("keys do not change in combat", function()
    game.bindings["F5"] = COMMAND
    local binding = suite.login().Binding
    game.inCombat = true
    equal({ binding:Bind("F7"), binding:Clear() }, { false, false })
    equal(game.bindings, { F5 = COMMAND })
end)

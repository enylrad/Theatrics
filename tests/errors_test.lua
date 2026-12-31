local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

local function Break()
    error("broken on purpose")
end

--- The game was told about one error, the one of Break.
local function ExpectReported()
    local errors = game.takeErrors()
    equal(#errors, 1, "errors told to the game")
    equal(errors[1]:match("errors_test%.lua:%d+: (.*)"), "broken on purpose")
end

--- Logs in with one more module at the end, and with the start of `brokenName` broken. Returns if it was started.
local function StartsAfter(brokenName)
    local ns = suite.load()
    local hasStarted = false
    ns:NewModule("After").OnInitialize = function()
        hasStarted = true
    end
    ns[brokenName].OnInitialize = Break
    game.fire("ADDON_LOADED", "RolePing")
    return hasStarted
end

test("a module that fails to start does not stop the next ones", function()
    equal(StartsAfter("Languages"), true)
    ExpectReported()
end)

test("nothing else starts without the saved data", function()
    equal(StartsAfter("Database"), false)
    ExpectReported()
end)

test("a handler that fails does not stop the next ones of the same event", function()
    local ns = suite.login()
    local received
    ns:RegisterEvent("PLAYER_DEAD", Break)
    ns:RegisterEvent("PLAYER_DEAD", function(event, ...)
        received = { event, ... }
    end)
    game.fire("PLAYER_DEAD", 1, nil, 3)
    equal(received, { "PLAYER_DEAD", 1, nil, 3 })
    ExpectReported()
end)

test("a handler that fails does not stop the next ones of the same message", function()
    local ns = suite.login()
    local received
    ns:RegisterMessage(ns.MESSAGES.SETTINGS_CHANGED, Break)
    ns:RegisterMessage(ns.MESSAGES.SETTINGS_CHANGED, function(message)
        received = message
    end)
    ns:SendMessage(ns.MESSAGES.SETTINGS_CHANGED)
    equal(received, ns.MESSAGES.SETTINGS_CHANGED)
    ExpectReported()
end)

test("a message that does not exist is an error", function()
    local ns = suite.load()
    equal(
        pcall(function()
            return ns.MESSAGES.NOTHING
        end),
        false
    )
end)

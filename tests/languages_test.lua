local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

local COMMON, DWARVISH, UNKNOWN = 7, 6, 99
local SAVED = { defaultKeyTried = true }

--- The language that each chat window speaks.
local function Spoken()
    return { _G.ChatFrame1EditBox.languageID, _G.ChatFrame2EditBox.languageID }
end

test("choosing a language changes every chat window and is remembered", function()
    local ns = suite.login(SAVED)
    equal(ns.Languages:Set(DWARVISH), true)
    equal(Spoken(), { DWARVISH, DWARVISH })
    equal(_G.RolePingCharDB.languageID, DWARVISH)
end)

test("the language of the last session comes back", function()
    suite.login(SAVED, { languageID = DWARVISH })
    equal(Spoken(), { DWARVISH, DWARVISH })
end)

test("it does not come back if the player did not want it", function()
    suite.login({ settings = { rememberLanguage = false } }, { languageID = DWARVISH })
    equal(Spoken(), { COMMON, COMMON })
end)

test("a language that the character no longer speaks is left alone", function()
    suite.login(SAVED, { languageID = UNKNOWN })
    equal(Spoken(), { COMMON, COMMON })
end)

test("a language chosen outside the addon is remembered too", function()
    suite.login(SAVED)
    _G.ChatFrame1EditBox.languageID = DWARVISH
    game.fire("PLAYER_LOGOUT")
    equal(_G.RolePingCharDB.languageID, DWARVISH)
end)

test("the language does not change during a fight in an instance", function()
    local ns = suite.login(SAVED)
    game.inCombat, game.instanceType = true, "party"
    equal(ns.Languages:Set(DWARVISH), false)
    equal(Spoken(), { COMMON, COMMON })
    game.instanceType = "none"
    equal(ns.Languages:Set(DWARVISH), true, "out of an instance")
end)

test("totalRP3 changes the language when it is loaded", function()
    local asked
    _G.AddOn_TotalRP3 = {
        Languages = {
            setLanguageByID = function(id)
                asked = id
            end,
        },
    }
    suite.login(SAVED).Languages:Set(DWARVISH)
    equal(asked, DWARVISH)
end)

test("totalRP3 restores the language when it is set to do so", function()
    _G.TRP3_API = {
        configuration = {
            getValue = function()
                return true
            end,
        },
    }
    suite.login(SAVED, { languageID = DWARVISH })
    equal(Spoken(), { COMMON, COMMON })
end)

local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

--- What 0.2.1 saves of a player with a wheel of their own making.
local function SavedAccount()
    return {
        schema = 1,
        defaultKeyTried = true,
        settings = {
            slots = {
                { type = "emote", value = "KNEEL", label = "Down" },
                { type = "custom", value = "waves at %t." },
                { type = "macro", value = "Hello" },
                { type = "emote", value = "SLEEP" },
            },
        },
    }
end

local WHEEL = SavedAccount().settings.slots

test("who comes from 0.2.1 keeps their wheel in every character", function()
    local ns = suite.login(SavedAccount(), { languageID = 7 })
    equal(ns.Database:HasOwnSlots(), false)
    equal(ns.Database:GetSlots(), WHEEL)
end)

test("the wheel of a character starts as a copy, and its changes stay in it", function()
    local ns = suite.login(SavedAccount())
    ns.Database:SetOwnSlots(true)
    equal(ns.Database:GetSlots(), WHEEL)
    ns.Database:GetSlots()[1].value = "ROAR"
    equal(ns.settings.slots, WHEEL, "the one of the account")
end)

test("another character still has the wheel of the account", function()
    local ns = suite.login(SavedAccount())
    ns.Database:SetOwnSlots(true)
    ns.Database:GetSlots()[1].value = "ROAR"
    equal(suite.login(ns.db, {}).Database:GetSlots(), WHEEL)
end)

test("the wheel of a character is there in the next session", function()
    local ns = suite.login(SavedAccount())
    ns.Database:SetOwnSlots(true)
    ns.Database:GetSlots()[1].value = "ROAR"
    equal(suite.login(ns.db, ns.charDB).Database:GetSlots()[1].value, "ROAR")
end)

test("going back to the wheel of the account does not lose the other one", function()
    local database = suite.login(SavedAccount()).Database
    database:SetOwnSlots(true)
    database:GetSlots()[1].value = "ROAR"
    database:SetOwnSlots(false)
    equal(database:GetSlots(), WHEEL)
    database:SetOwnSlots(true)
    equal(database:GetSlots()[1].value, "ROAR")
end)

test("restoring the wheel of a character leaves the one of the account", function()
    local ns = suite.login(SavedAccount())
    ns.Database:SetOwnSlots(true)
    ns.Database:Reset()
    equal(ns.Database:GetSlots(), ns.Database:GetDefaultSlots())
    equal(ns.settings.slots, WHEEL, "the one of the account")
end)

test("a damaged wheel of a character gives way to the one of the account", function()
    local ns = suite.login(SavedAccount(), { hasOwnSlots = true, slots = "damaged" })
    equal(ns.Database:GetSlots(), WHEEL)
    ns.Database:SetOwnSlots(true)
    equal(ns.Database:GetSlots(), WHEEL, "and it can start again")
end)

test("the interface is told when the wheel changes", function()
    local ns = suite.login(SavedAccount())
    local count = 0
    ns:RegisterMessage(ns.MESSAGES.SETTINGS_CHANGED, function()
        count = count + 1
    end)
    ns.Database:SetOwnSlots(true)
    equal(count, 1)
    equal(game.takeErrors(), {})
end)

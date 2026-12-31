local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

local DEFAULT_SLOT_COUNT = 8

--- What 0.2.1 saves for a player who changed everything.
local function SavedBy021()
    return {
        schema = 1,
        defaultKeyTried = true,
        settings = {
            locale = "esES",
            scale = 1.2,
            useTarget = false,
            showIcons = false,
            showLabels = true,
            rememberLanguage = false,
            slots = {
                { type = "emote", value = "KNEEL", label = "Down", icon = "INV_Misc_Book_09" },
                { type = "custom", value = "waves at %t." },
                { type = "macro", value = "Hello" },
                { type = "language", value = 6 },
            },
        },
    }
end

test("a new player gets the default wheel and options", function()
    local settings = suite.login().settings
    equal(#settings.slots, DEFAULT_SLOT_COUNT)
    equal(settings.slots[1], { type = "emote", value = "WAVE" })
    equal({ settings.locale, settings.scale, settings.useTarget }, { "auto", 1, true })
end)

test("what 0.2.1 saved is kept as it was", function()
    local expected = SavedBy021().settings
    expected.look, expected.opening, expected.showDetails = "forever", "grow", true -- they came later
    expected.iconSet, expected.iconShape = "game", "soft"
    equal(suite.login(SavedBy021()).settings, expected)
end)

test("an option that did not exist yet gets its default, and the others stay", function()
    local saved = SavedBy021()
    saved.settings.rememberLanguage = nil
    local settings = suite.login(saved).settings
    equal({ settings.rememberLanguage, settings.scale }, { true, 1.2 })
end)

test("the sector of 0.1.0 that went from language to language opens the picker", function()
    local saved = SavedBy021()
    saved.settings.slots[4].value = "cycle"
    equal(suite.login(saved).settings.slots[4], { type = "language", value = "choose" })
end)

test("a change of the saved data is made once", function()
    local ns = suite.login(SavedBy021())
    equal(ns.db.schema, suite.login().db.schema, "the version of old data and of new data")
    ns.settings.slots[4].value = "cycle"
    equal(suite.login(ns.db).settings.slots[4].value, "cycle")
end)

test("data of a later version is not taken back", function()
    local saved = SavedBy021()
    saved.schema = 1000
    equal(suite.login(saved).db.schema, 1000)
end)

test("a wheel with too few sectors is replaced by the default one", function()
    local saved = SavedBy021()
    saved.settings.slots = { { type = "emote", value = "BOW" } }
    equal(#suite.login(saved).settings.slots, DEFAULT_SLOT_COUNT)
end)

for _, case in ipairs({
    { what = "saved variables", saved = "damaged" },
    { what = "options", saved = { settings = 5 } },
    { what = "wheel", saved = { settings = { slots = "damaged" } } },
}) do
    test("damaged " .. case.what .. " are replaced by the default ones", function()
        equal(#suite.login(case.saved).settings.slots, DEFAULT_SLOT_COUNT)
    end)
end

test("restoring brings back everything but the language of the addon", function()
    local ns = suite.login(SavedBy021())
    game.chat = {}
    _G.SlashCmdList.ROLEPING("reset")
    local settings = ns.settings
    equal({ settings.locale, settings.scale, #settings.slots }, { "esES", 1, DEFAULT_SLOT_COUNT })
    equal(settings, _G.RolePingDB.settings, "what is saved")
    equal(#game.chat, 1)
end)

test("changing a sector does not change the default wheel", function()
    local ns = suite.login()
    ns.settings.slots[1].value = "ROAR"
    equal(ns.Database:GetDefaultSlots()[1].value, "WAVE")
end)

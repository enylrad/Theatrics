local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

local SAVED = { defaultKeyTried = true }

--- Logs in and returns the actions, with nothing in the chat.
local function LoadActions()
    local ns = suite.login(SAVED)
    game.chat = {}
    return ns.Actions, ns
end

local function RunCustom(text)
    LoadActions():Run({ type = "custom", value = text })
    return game.said[1]
end

test("an emote goes to the target of the player, or to nobody if they chose so", function()
    local actions, ns = LoadActions()
    actions:Run({ type = "emote", value = "BOW" })
    ns.settings.useTarget = false
    actions:Run({ type = "voice", value = "HELLO" })
    equal(game.emotes, { { token = "BOW" }, { token = "HELLO", target = "none" } })
end)

test("a custom emote names the target", function()
    game.target = "Tester"
    equal(RunCustom("waves at %t. Hello, %t!"), { text = "waves at Tester. Hello, Tester!", chatType = "EMOTE" })
end)

test("a custom emote without a target names someone", function()
    equal(RunCustom("waves at %t.").text, "waves at someone.")
end)

test("a custom emote names someone when the game hides who the target is", function()
    game.target = game.SECRET
    equal(RunCustom("waves at %t.").text, "waves at someone.")
end)

test("an empty custom emote sends nothing", function()
    equal(RunCustom(""), nil)
end)

test("a command runs as typed, and what the player was writing stays", function()
    local actions = LoadActions()
    _G.ChatFrame1EditBox:SetText("half a sentence")
    actions:Run({ type = "command", value = "/mountspecial" })
    equal(game.typed, { "/mountspecial" })
    equal(_G.ChatFrame1EditBox:GetText(), "half a sentence")
end)

test("a macro runs line by line, and tells once what only a button may run", function()
    game.macros = { { name = "Greet", icon = 5, body = "#showtooltip\n/wave\n\n/cast Fireball\n/use Apple\nHello" } }
    LoadActions():Run({ type = "macro", value = "Greet" })
    equal(game.typed, { "/wave", "Hello" })
    equal(#game.chat, 1)
    assert(game.chat[1]:find("/cast, /use", 1, true), game.chat[1])
end)

test("a macro that was deleted is told", function()
    LoadActions():Run({ type = "macro", value = "Gone" })
    equal(#game.chat, 1)
    assert(game.chat[1]:find("Gone", 1, true), game.chat[1])
end)

test("a sector shows its own name, or the one of what it does", function()
    local actions = LoadActions()
    equal(actions:GetLabel({ type = "emote", value = "BOW", label = "Greetings" }), "Greetings")
    equal(actions:GetLabel({ type = "emote", value = "BOW", label = "" }), "Bow")
    equal(actions:GetLabel({ type = "language", value = 6 }), "Dwarvish")
    equal(actions:GetLabel({ type = "language", value = 99 }), "Unknown language")
    equal(actions:GetLabel({ type = "custom", value = "" }), "(empty)")
end)

test("a long text of the player is cut between letters", function()
    local actions = LoadActions()
    equal(
        actions:GetLabel({ type = "custom", value = "ñññññññññññññññññ!" }),
        "ñññññññññññññññññ!"
    )
    equal(actions:GetLabel({ type = "custom", value = "saluda con pasión a todos" }), "saluda con pasió...")
end)

test("the sector that opens the picker shows the language in use", function()
    equal(LoadActions():GetLabel({ type = "language", value = "choose" }), "Common")
end)

test("an icon that the client does not have is a question mark", function()
    game.missingTextures["Interface\\Icons\\Nothing"] = true
    local actions = LoadActions()
    equal(
        actions:GetIcon({ type = "emote", value = "BOW", icon = "Nothing" }),
        "Interface\\Icons\\INV_Misc_QuestionMark"
    )
end)

local MASKS = "Interface\\AddOns\\RolePing\\Media\\Icons\\"

test("each action has the icon of the game, or its mask if the player wants those", function()
    local actions, ns = LoadActions()
    equal(actions:GetIcon({ type = "emote", value = "PONDER" }), "Interface\\Icons\\INV_Misc_Book_09")
    ns.settings.iconSet = "masks"
    equal(actions:GetIcon({ type = "emote", value = "PONDER" }), MASKS .. "PONDER")
    equal(actions:GetIcon({ type = "voice", value = "HELLO" }), MASKS .. "GREET")
    equal(actions:GetIcon({ type = "custom", value = "smiles." }), MASKS .. "CUSTOM")
end)

test("only who wants the masks is offered them", function()
    local actions, ns = LoadActions()
    local function OffersMasks()
        return table.concat(actions:GetCatalogIcons(), " "):find("mask:", 1, true) ~= nil
    end
    equal(OffersMasks(), false)
    ns.settings.iconSet = "masks"
    equal(OffersMasks(), true)
end)

test("a mask that was chosen stays with the icons of the game, and one that is gone is a question mark", function()
    local actions = LoadActions()
    equal(actions:GetIcon({ type = "emote", value = "BOW", icon = "mask:KNEEL" }), MASKS .. "KNEEL")
    equal(
        actions:GetIcon({ type = "emote", value = "BOW", icon = "mask:GONE" }),
        "Interface\\Icons\\INV_Misc_QuestionMark"
    )
end)

test("a macro shows its own icon", function()
    game.macros = { { name = "Greet", icon = 5, body = "/wave" } }
    equal(LoadActions():GetIcon({ type = "macro", value = "Greet" }), 5)
end)

test("every emote and voice of the catalog has a name", function()
    local actions = LoadActions()
    for slotType, catalog in pairs({ emote = actions.EMOTES, voice = actions.VOICES }) do
        for _, entry in ipairs(catalog) do
            local name = actions:GetValueLabel(slotType, entry[1])
            assert(not name:find("_", 1, true), name .. " has no text")
        end
    end
end)

test("the picker has the languages of the character, with the current one marked", function()
    equal(LoadActions():GetLanguageSlots(), {
        { type = "language", value = 7, label = "Common", current = true },
        { type = "language", value = 6, label = "Dwarvish", current = false },
    })
end)

test("a sector tells who its emote would go to", function()
    local actions, ns = LoadActions()
    local function Tell()
        local told = actions:Describe({ type = "emote", value = "BOW" })
        return { told.detail, told.hasTarget }
    end
    equal(Tell(), { "no target", false })
    game.target = "Thalia"
    equal(Tell(), { "to Thalia", true })
    game.target = game.SECRET
    equal(Tell(), { "to your target", true }, "with a name that the game hides")
    ns.settings.useTarget = false
    equal(Tell(), { "no target", false }, "when the player does not aim")
end)

test("a custom emote and a command tell the text that they send", function()
    local actions = LoadActions()
    game.target = "Thalia"
    local custom = { type = "custom", value = "bows to %t.", label = "Bow" }
    equal(actions:Describe(custom), { kind = "Custom emote", said = "bows to Thalia." })
    actions:Run(custom)
    equal(game.said[1].text, "bows to Thalia.")
    equal(actions:Describe({ type = "command", value = "/dance" }), { kind = "Command", said = "/dance" })
    equal(actions:Describe({ type = "custom", value = "" }), { kind = "Custom emote", name = "(empty)" })
end)

test("a language tells if it is the one in use", function()
    local actions = LoadActions()
    equal(
        actions:Describe({ type = "language", value = "choose" }),
        { kind = "Language", name = "Choose language", detail = "Speaking: Common" }
    )
    local slots = actions:GetLanguageSlots()
    equal(actions:Describe(slots[1]).detail, "you speak it now")
    equal(actions:Describe(slots[2]).detail, nil)
end)

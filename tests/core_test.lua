local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

test("the flavor of the game is recognized", function()
    equal(suite.load().Compat.flavor, game.flavor)
end)

test("the texts follow the language of the client", function()
    game.locale = "esMX"
    equal(suite.load().L["WHEEL_CANCEL"], "Cancelar")
end)

test("a client in a language without texts reads English", function()
    game.locale = "koKR"
    equal(suite.load().L["WHEEL_CANCEL"], "Cancel")
end)

test("the language that the player chose goes before the one of the client", function()
    local ns = suite.login({ settings = { locale = "esES" } })
    equal(ns.L["WHEEL_CANCEL"], "Cancelar")
    equal(_G.BINDING_NAME_ROLEPING_WHEEL, "Abrir la rueda (mantener)")
end)

test("the commands open the window, the options and the wheel, and help with anything else", function()
    local ns = suite.login({ defaultKeyTried = true })
    game.chat = {}
    local opened = {}
    ns.Window = {
        Open = function()
            opened[#opened + 1] = "window"
        end,
        OpenOptions = function()
            opened[#opened + 1] = "options"
        end,
    }
    ns.Wheel = {
        Open = function(_, sticky)
            opened[#opened + 1] = sticky and "wheel that stays"
        end,
    }
    _G.SlashCmdList.ROLEPING("")
    _G.SlashCmdList.ROLEPING("options")
    _G.SlashCmdList.ROLEPING(" OPEN ")
    _G.RolePing_OnAddonCompartmentClick()
    equal(opened, { "window", "options", "wheel that stays", "window" })
    _G.SlashCmdList.ROLEPING("whatever")
    equal(#game.chat, 6)
end)

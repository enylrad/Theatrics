local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

suite.useInterface()

local COMMAND = "ROLEPING_WHEEL"

local function Login(settings)
    return suite.login({ defaultKeyTried = true, settings = settings })
end

--- Returns the line of the page that says something.
local function FindLine(text)
    for _, line in ipairs(game.page) do
        if line.text == text then
            return line
        end
    end
    error("no line says " .. text, 2)
end

test("each option of the page reads and changes the one of the addon", function()
    local ns = Login()
    local expected = {
        ["Wheel size"] = { "scale", 130, 1.3 },
        ["Look of the wheel"] = { "look", "light", "light" },
        ["Icons"] = { "iconSet", "masks", "masks" },
        ["Shape of the icons"] = { "iconShape", "square", "square" },
        ["Opening"] = { "opening", "fade", "fade" },
        ["Show icons"] = { "showIcons", false, false },
        ["Show labels"] = { "showLabels", false, false },
        ["Tell in the center what will happen"] = { "showDetails", false, false },
        ["Aim emotes at my target"] = { "useTarget", false, false },
        ["Remember the chat language"] = { "rememberLanguage", false, false },
        ["Addon language"] = { "locale", "esES", "esES" },
    }
    for text, case in pairs(expected) do
        local name, shown, kept = unpack(case)
        local setting = FindLine(text).setting
        equal(setting.get(), setting.default, text .. ", for a new player")
        setting.set(shown)
        equal(ns.settings[name], kept, text)
        equal(setting.get(), shown, text)
    end
end)

test("the page says which version it is", function()
    Login()
    equal(FindLine("Addon 4.5.6").kind, "header")
end)

test("every choice of a list has its name", function()
    Login()
    for _, line in ipairs(game.page) do
        for _, choice in ipairs(line.kind == "dropdown" and line.options() or {}) do
            assert(not choice.label:find("_", 1, true), choice.label .. " has no text")
        end
    end
end)

test("another language changes the addon now, and offers to load the page again", function()
    local ns = Login()
    local language = FindLine("Addon language").setting
    language.set("esES")
    equal(ns.L["WHEEL_CANCEL"], "Cancelar")
    equal(game.popup.button1, "Recargar ahora")
    language.set("enUS")
    equal(game.popup, nil, "the language that the page has")
end)

test("the page says the key, and takes another one after asking", function()
    local ns = Login()
    local line = FindLine("Wheel key")
    equal(line.describe(), "Not bound")
    line.click()
    game.modifiers.CTRL = true
    game.pressKey(ns.KeyPrompt.frame, "LCTRL")
    game.pressKey(ns.KeyPrompt.frame, "G")
    equal(game.bindings, {}, "nothing changes until the player says yes")
    game.popup.OnAccept()
    equal(game.bindings, { ["CTRL-G"] = COMMAND })
end)

test("the page opens the one of the wheel, and the window opens the page", function()
    local ns = Login()
    FindLine("What the wheel has").click()
    equal(game.openedPage, "RolePing > Wheel")
    equal(ns.Window:IsOpen(), false)
    ns.Window:Open()
    ns.Window.optionsTab.scripts.OnMouseUp(ns.Window.optionsTab, "LeftButton", true)
    equal(ns.Window:IsOpen(), false)
    equal(game.openedPage, "RolePing")
end)

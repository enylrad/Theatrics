local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

suite.useInterface()

local COMMAND = "ROLEPING_WHEEL"

local function Login()
    return suite.login({ defaultKeyTried = true })
end

test("a key is taken after asking, with what is held beside it", function()
    local ns = Login()
    ns.KeyPrompt:Open()
    game.modifiers.CTRL = true
    game.pressKey(ns.KeyPrompt.frame, "LCTRL")
    game.pressKey(ns.KeyPrompt.frame, "G")
    equal(game.bindings, {}, "nothing changes until the player says yes")
    game.popup.OnAccept()
    equal(game.bindings, { ["CTRL-G"] = COMMAND })
end)

test("a key that is in use is told before it is taken", function()
    local ns = Login()
    game.bindings.G = "JUMP"
    ns.KeyPrompt:Open()
    game.pressKey(ns.KeyPrompt.frame, "G")
    assert(game.popup.said:find("JUMP", 1, true), "it says what the key does")
    equal(game.popup.showAlert, true)
end)

test("the key is an extra button of the mouse too, and Escape changes nothing", function()
    local ns = Login()
    ns.KeyPrompt:Open()
    game.click(ns.KeyPrompt.frame, "Button4")
    game.popup.OnAccept()
    equal(game.bindings, { BUTTON4 = COMMAND })
    ns.KeyPrompt:Open()
    game.pressKey(ns.KeyPrompt.frame, "ESCAPE")
    equal(ns.KeyPrompt.frame:IsShown(), false)
    equal(game.bindings, { BUTTON4 = COMMAND })
end)

test("the key can be removed", function()
    game.bindings.F5 = COMMAND
    local ns = Login()
    ns.KeyPrompt:Open()
    game.clickText("Remove the key")
    equal(game.bindings, {})
end)

test("a fight gives the keyboard back, and no key is asked for in the middle of it", function()
    local ns = Login()
    ns.KeyPrompt:Open()
    game.inCombat = true
    game.fire("PLAYER_REGEN_DISABLED")
    equal(ns.KeyPrompt.frame:IsShown(), false)
    ns.KeyPrompt:Open()
    equal(ns.KeyPrompt.frame:IsShown(), false)
end)

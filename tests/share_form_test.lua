local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

suite.useInterface()

local WHEEL = "THEATRICS1;emote:WAVE;emote:BOW;emote:DANCE;emote:LAUGH"
local OTHER = "THEATRICS1;emote:NOD;emote:CRY;emote:SIT;emote:ROAR;emote:NO"

--- Logs in with four emotes in the wheel, and opens the tab to share it.
local function OpenShare()
    local slots = {}
    for i, token in ipairs({ "WAVE", "BOW", "DANCE", "LAUGH" }) do
        slots[i] = { type = "emote", value = token }
    end
    local ns = suite.login({ defaultKeyTried = true, settings = { slots = slots } })
    ns.Window:Open()
    ns.Window.tabs.share.scripts.OnMouseUp(ns.Window.tabs.share, "LeftButton", true)
    game.wait()
    return ns, ns.Window.contents.share, ns.Window.contents.wheel
end

local function HasText(text)
    for _, shown in ipairs(game.takeTexts()) do
        if shown == text then
            return true
        end
    end
    return false
end

test("a click chooses the whole text of the wheel, and nobody can change it", function()
    local _, share = OpenShare()
    game.click(share.withOptions)
    equal(share.taken:GetText(), WHEEL)
    share.taken:SetFocus()
    equal(share.taken.chosenText, WHEEL)
    game.type(share.taken, "x")
    equal(share.taken:GetText(), WHEEL)
    equal(share.taken.chosenText, WHEEL)
end)

test("the text has the options, unless they are not wanted", function()
    local _, share = OpenShare()
    equal(share.taken:GetText():find(";look=forever", 1, true) ~= nil, true)
    game.click(share.withOptions)
    equal(share.taken:GetText(), WHEEL)
end)

test("a wheel that is pasted is seen in the window, and nothing changes yet", function()
    local ns, share, wheel = OpenShare()
    equal(share.use.isDisabled, true)
    game.type(share.brought, OTHER)
    equal(share.use.isDisabled, false)
    equal(#(wheel:GetShown()), 5)
    equal(HasText("5 sectors. This is the wheel that you see."), true)
    equal(HasText("The wheel that you pasted. Yours does not change yet."), true)
    equal(#ns.Database:GetSlots(), 4)
end)

test("using it leaves the player where the wheel is made, with the way back", function()
    local ns, share, wheel = OpenShare()
    game.type(share.brought, OTHER)
    game.clickText("Use this wheel")
    equal(ns.Database:GetSlots()[1].value, "NOD")
    equal(ns.Window.tabs.wheel.isChecked, true)
    equal(wheel:GetShown() == ns.Database:GetSlots(), true)
    game.clickText("Undo")
    equal(ns.Database:GetSlots()[1].value, "WAVE")
end)

test("what is not a wheel is told, and cannot be used", function()
    local _, share, wheel = OpenShare()
    game.type(share.brought, OTHER)
    game.type(share.brought, "see you at eight")
    equal(share.use.isDisabled, true)
    equal(#(wheel:GetShown()), 4)
    equal(HasText("This is not a whole wheel, or a newer version wrote it."), true)
end)

test("the commands of a wheel are read before using it, and the macros that are missing", function()
    local _, share = OpenShare()
    game.type(share.brought, OTHER .. ";command:/quit;macro:Feast")
    equal(HasText("Read its commands first: /quit\nYou do not have these macros: Feast"), true)
end)

test("what was pasted is forgotten in another tab, and when the window closes", function()
    local ns, share, wheel = OpenShare()
    game.type(share.brought, OTHER)
    ns.Window:OpenOptions()
    equal(#(wheel:GetShown()), 4)
    ns.Window:SelectTab("share")
    equal(share.brought:GetText(), "")
    game.type(share.brought, OTHER)
    ns.Window.frame:Hide()
    ns.Window:SelectTab("share")
    equal(share:GetSlots(), nil)
end)

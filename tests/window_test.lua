local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

suite.useInterface()

local IN_THE_CENTER = 20 -- from the center of the wheel

--- Logs in with four emotes in the wheel, and opens the window.
local function OpenWindow(character)
    local slots = {}
    for i, token in ipairs({ "WAVE", "BOW", "DANCE", "LAUGH" }) do
        slots[i] = { type = "emote", value = token }
    end
    local ns = suite.login({ defaultKeyTried = true, settings = { slots = slots } }, character)
    ns.Window:Open()
    game.wait()
    return ns
end

--- Returns the place on the screen that is so many degrees clockwise from the top of the wheel in the window.
local function FindPlace(ns, degrees, distance)
    local x, y = ns.Window.wheel.frame:GetCenter()
    local angle = math.rad(degrees)
    return x + math.sin(angle) * distance, y + math.cos(angle) * distance
end

local function ClickWheel(ns, degrees, distance)
    game.moveMouse(FindPlace(ns, degrees, distance))
    game.click(ns.Window.wheel.frame)
end

local function ListValues(ns)
    local values = {}
    for i, slot in ipairs(ns.Database:GetSlots()) do
        values[i] = slot.value
    end
    return table.concat(values, " ")
end

test("undoing puts back the wheel that was there", function()
    local ns = OpenWindow()
    ClickWheel(ns, 0, IN_THE_CENTER)
    equal(#ns.Database:GetSlots(), 5)
    game.clickText("Undo")
    equal(ListValues(ns), "WAVE BOW DANCE LAUGH")
end)

test("restoring the wheel asks first", function()
    local ns = OpenWindow()
    game.clickText("Restore the wheel")
    equal(ListValues(ns), "WAVE BOW DANCE LAUGH")
    game.popup.OnAccept()
    equal(ns.Database:GetSlots(), ns.Database:GetDefaultSlots())
end)

test("the plaque chooses between the wheel of the account and the one of the character", function()
    local ns = OpenWindow()
    game.clickText("Only for Elowen")
    equal(ns.Database:HasOwnSlots(), true)
    equal(ns.Window.plaque.own.isChecked, true)
    game.clickText("Only for Elowen")
    equal(ns.Window.plaque.own.isChecked, true, "after clicking it again")
    game.clickText("Wheel of the account")
    equal(ns.Database:HasOwnSlots(), false)
end)

local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

suite.useInterface()

local ON_A_SECTOR, IN_THE_CENTER, OUTSIDE = 110, 20, 240 -- from the center of the wheel

--- Logs in with four emotes, and shows the wheel that is edited in the middle of the screen.
local function ShowEditor()
    local slots = {}
    for i, token in ipairs({ "WAVE", "BOW", "DANCE", "LAUGH" }) do
        slots[i] = { type = "emote", value = token }
    end
    local ns = suite.login({ defaultKeyTried = true, settings = { slots = slots } })
    local wheel = ns.WheelEditor.Create(UIParent)
    wheel.frame:SetPoint("CENTER")
    local function Refresh()
        wheel:Refresh()
    end
    ns:RegisterMessage(ns.MESSAGES.SETTINGS_CHANGED, Refresh)
    ns:RegisterMessage(ns.MESSAGES.EDITOR_CHANGED, Refresh)
    Refresh()
    game.wait()
    return ns, wheel
end

--- Returns the place on the screen that is so many degrees clockwise from the top of the wheel.
local function FindPlace(wheel, degrees, distance)
    local x, y = wheel.frame:GetCenter()
    local angle = math.rad(degrees)
    return x + math.sin(angle) * distance, y + math.cos(angle) * distance
end

local function Click(wheel, degrees, distance)
    game.moveMouse(FindPlace(wheel, degrees, distance))
    game.click(wheel.frame)
end

local function Drag(wheel, fromDegrees, toDegrees, distance)
    game.moveMouse(FindPlace(wheel, fromDegrees, ON_A_SECTOR))
    game.drag(wheel.frame, FindPlace(wheel, toDegrees, distance))
end

local function ListValues(ns)
    local values = {}
    for i, slot in ipairs(ns.Database:GetSlots()) do
        values[i] = slot.value
    end
    return table.concat(values, " ")
end

local function HasText(text)
    for _, shown in ipairs(game.takeTexts()) do
        if shown == text then
            return true
        end
    end
    return false
end

test("a click on a sector selects it and changes nothing", function()
    local ns, wheel = ShowEditor()
    Click(wheel, 90, ON_A_SECTOR)
    equal(ns.Editor:GetSelected(), 2)
    equal(ListValues(ns), "WAVE BOW DANCE LAUGH")
end)

test("dragging a sector onto another one swaps them", function()
    local ns, wheel = ShowEditor()
    Drag(wheel, 0, 180, ON_A_SECTOR)
    equal(ListValues(ns), "DANCE BOW WAVE LAUGH")
    equal(ns.Editor:GetSelected(), 3)
end)

test("a sector that is dropped in the center or outside goes back", function()
    local ns, wheel = ShowEditor()
    Drag(wheel, 0, 180, IN_THE_CENTER)
    Drag(wheel, 0, 180, OUTSIDE)
    equal(ListValues(ns), "WAVE BOW DANCE LAUGH")
    equal(ns.Editor:CanUndo(), false)
end)

test("a click in the center adds a sector until the wheel is full", function()
    local ns, wheel = ShowEditor()
    equal(HasText("4 of 12"), true)
    for _ = 1, 9 do
        Click(wheel, 0, IN_THE_CENTER)
    end
    equal(#ns.Database:GetSlots(), 12)
    equal(HasText("Full"), true)
end)

test("a wheel that is hidden in the middle of a drag stays as it was", function()
    local ns, wheel = ShowEditor()
    game.moveMouse(FindPlace(wheel, 0, ON_A_SECTOR))
    wheel:Press()
    game.moveMouse(FindPlace(wheel, 180, ON_A_SECTOR))
    wheel.frame:Hide()
    wheel.frame:Show()
    wheel:Release()
    equal(ListValues(ns), "WAVE BOW DANCE LAUGH")
end)

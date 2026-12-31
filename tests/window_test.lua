local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

suite.useInterface()

local ON_A_SECTOR, IN_THE_CENTER = 110, 20 -- from the center of the wheel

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
    local x, y = ns.Window.contents.wheel.frame:GetCenter()
    local angle = math.rad(degrees)
    return x + math.sin(angle) * distance, y + math.cos(angle) * distance
end

local function ClickWheel(ns, degrees, distance)
    game.moveMouse(FindPlace(ns, degrees, distance))
    game.click(ns.Window.contents.wheel.frame)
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

test("the heading chooses between the wheel of the account and the one of the character", function()
    local ns = OpenWindow()
    game.clickText("Only for Elowen")
    equal(ns.Database:HasOwnSlots(), true)
    equal(ns.Window.contents.heading.own.isChecked, true)
    game.clickText("Only for Elowen")
    equal(ns.Window.contents.heading.own.isChecked, true, "after clicking it again")
    game.clickText("Wheel of the account")
    equal(ns.Database:HasOwnSlots(), false)
end)

--------------------------------------------------------------------------------
-- The form of the selected sector
--------------------------------------------------------------------------------

test("an action is looked for and chosen", function()
    local ns = OpenWindow()
    game.type(ns.Window.contents.form.choices.search, "roar")
    equal(HasText("Applaud"), false, "what is not looked for")
    game.clickText("Roar")
    equal(ListValues(ns), "ROAR BOW DANCE LAUGH")
    game.type(ns.Window.contents.form.choices.search, "nothing like this")
    equal(HasText("Nothing is called that. Try another word, or write a custom emote."), true)
end)

test("a custom emote is written, and the window shows what others will read", function()
    local ns = OpenWindow()
    game.target = "Thalia"
    game.clickText("Custom emote")
    game.type(ns.Window.contents.form.writing.text, "bows to %t.")
    equal(ns.Editor:GetSlot(), { type = "custom", value = "bows to %t." })
    equal(HasText("Elowen bows to Thalia."), true)
end)

test("undoing also changes what the player was typing", function()
    local ns = OpenWindow()
    game.clickText("Custom emote")
    game.type(ns.Window.contents.form.writing.text, "bows")
    game.clickText("Undo")
    equal(ns.Window.contents.form.writing.text:GetText(), "")
end)

test("a name can have spaces inside while it is typed", function()
    local ns = OpenWindow()
    game.type(ns.Window.contents.form.name, "Good ")
    equal(ns.Window.contents.form.name:GetText(), "Good ")
    game.type(ns.Window.contents.form.name, "Good morning")
    equal(ns.Editor:GetSlot().label, "Good morning")
end)

test("selecting another sector shows it, and leaves the search of the one before", function()
    local ns = OpenWindow()
    game.type(ns.Window.contents.form.choices.search, "roar")
    ClickWheel(ns, 90, ON_A_SECTOR)
    equal(HasText("Sector 2: Bow"), true)
    equal(ns.Window.contents.form.choices.search:GetText(), "")
end)

test("an icon of the game is chosen, and the one of the action comes back", function()
    local ns = OpenWindow()
    game.clickText("Change")
    local cells = ns.Window.contents.form.icons.list.cells
    equal(#cells, 1 + #ns.Actions:GetCatalogIcons() + 2, "its own, the ones of the emotes and the two of the game")
    game.click(cells[#cells])
    equal(ns.Editor:GetSlot().icon, 1002)
    game.clickText("Auto")
    equal(ns.Editor:GetSlot().icon, nil)
    game.clickText("Done")
    equal(HasText("Applaud"), true, "the list of actions is back")
end)

test("the sector goes round and away with its buttons", function()
    local ns = OpenWindow()
    game.click(ns.Window.contents.form.turnOn)
    equal(ListValues(ns), "BOW WAVE DANCE LAUGH")
    ClickWheel(ns, 0, IN_THE_CENTER)
    game.clickText("Remove the sector")
    equal(ListValues(ns), "BOW WAVE DANCE LAUGH")
end)

test("every type can be shown, also without macros", function()
    local ns = OpenWindow()
    for _, slotType in ipairs(ns.Actions.TYPES) do
        game.clickText(ns.L["TYPE_" .. slotType])
        equal(ns.Editor:GetSlot().type, slotType)
    end
    game.clickText("Macro")
    equal(HasText("(no macros)"), true)
end)

--------------------------------------------------------------------------------
-- The page of the options of the game
--------------------------------------------------------------------------------

test("the wheel is made in the page too, and the window shows it", function()
    local ns = OpenWindow()
    ns.Options:OpenWheel()
    local wheel = ns.Window.page.contents.wheel.frame
    local centerX, centerY = wheel:GetCenter()
    local scale = wheel:GetEffectiveScale()
    equal(scale < 1, true, "it has less room than the window")
    game.moveMouse((centerX + ON_A_SECTOR) * scale, centerY * scale)
    game.click(wheel)
    equal(ns.Editor:GetSelected(), 2)
    equal(ns.Window.contents.form.heading:GetText(), "Sector 2: Bow")
    equal(ns.Window.page.contents.form.heading:GetText(), "Sector 2: Bow")
end)

test("the contents fit in the page", function()
    local ns = OpenWindow()
    ns.Options:OpenWheel()
    local left, bottom, width, height = game.getPlace(ns.Window.page)
    local innerLeft, innerBottom, innerWidth, innerHeight = game.getPlace(ns.Window.page.contents.frame)
    equal(innerLeft >= left and innerLeft + innerWidth <= left + width, true, "from side to side")
    equal(innerBottom >= bottom and innerBottom + innerHeight <= bottom + height, true, "from top to bottom")
end)

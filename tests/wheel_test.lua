local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

suite.useInterface()

local CENTER = { x = 800, y = 450 } -- of the screen, where the mouse is when a test starts
local LONGER_THAN_A_TAP = 0.5
local FAR, NEAR = 400, 90 -- outside the wheel, and just past its center

--- Moves the mouse from the center of the wheel, in degrees clockwise from the top.
local function PointAt(degrees, distance)
    local angle = math.rad(degrees)
    game.moveMouse(CENTER.x + math.sin(angle) * distance, CENTER.y + math.cos(angle) * distance)
end

--- Returns a wheel with so many sectors, each one with an emote of its own: E1, E2...
local function SavedWheel(count)
    local slots = {}
    for i = 1, count do
        slots[i] = { type = "emote", value = "E" .. i, label = "Action " .. i }
    end
    return { settings = { slots = slots } }
end

--- Logs in, and holds the key long enough for its release not to be a tap.
local function Hold(saved, character)
    local ns = suite.login(saved, character)
    ns.Wheel:OnKey("down")
    game.wait(LONGER_THAN_A_TAP)
    return ns.Wheel
end

test("releasing the key does what the mouse points at, near or far", function()
    for _, distance in ipairs({ NEAR, FAR }) do
        local wheel = Hold(SavedWheel(8))
        PointAt(90, distance)
        wheel:OnKey("up")
        equal(game.emotes[#game.emotes], { token = "E3" })
        equal(wheel:IsOpen(), false)
        game.moveMouse(CENTER.x, CENTER.y)
    end
    equal(#game.emotes, 2)
end)

test("each sector is where its number says, with any number of them", function()
    for count = 4, 12 do
        for sector = 1, count do
            local wheel = Hold(SavedWheel(count))
            PointAt((sector - 1) * 360 / count, NEAR)
            wheel:OnKey("up")
            equal(game.emotes[#game.emotes].token, "E" .. sector, count .. " sectors")
            game.moveMouse(CENTER.x, CENTER.y)
        end
    end
end)

test("releasing the key over the center does nothing", function()
    local wheel = Hold(SavedWheel(8))
    PointAt(90, FAR)
    PointAt(90, 10)
    wheel:OnKey("up")
    equal(wheel:IsOpen(), false)
    equal(game.emotes, {})
end)

test("a tap leaves the wheel open for a click", function()
    local wheel = suite.login(SavedWheel(8)).Wheel
    wheel:OnKey("down")
    wheel:OnKey("up")
    equal(wheel:IsOpen(), true)
    PointAt(270, NEAR)
    game.click(wheel.frame)
    equal(game.emotes, { { token = "E7" } })
    equal(wheel:IsOpen(), false)
end)

test("a right click closes an open wheel, and does nothing", function()
    local wheel = suite.login(SavedWheel(8)).Wheel
    wheel:Open(true)
    PointAt(270, NEAR)
    game.click(wheel.frame, "RightButton")
    equal(wheel:IsOpen(), false)
    equal(game.emotes, {})
end)

test("the center names what the mouse points at", function()
    local saved = SavedWheel(8)
    saved.settings.showLabels = false
    Hold(saved)
    equal(game.takeTexts(), { "Cancel" })
    PointAt(45, NEAR)
    equal(game.takeTexts(), { "Action 2" })
end)

test("the language sector shows the languages in the same place", function()
    local saved = SavedWheel(8)
    saved.settings.slots[5] = { type = "language", value = "choose" }
    local wheel = Hold(saved)
    PointAt(180, NEAR)
    wheel:OnKey("up")
    equal(wheel:IsOpen(), true)
    game.click(wheel.frame) -- of two languages, the second is below
    equal(wheel:IsOpen(), false)
    equal(_G.ChatFrame1EditBox.languageID, game.languages[2].id)
end)

test("a character with its own wheel opens that one", function()
    local character = { hasOwnSlots = true, slots = SavedWheel(4).settings.slots }
    character.slots[2].value = "ROAR"
    local wheel = Hold(SavedWheel(8), character)
    PointAt(90, NEAR)
    wheel:OnKey("up")
    equal(game.emotes, { { token = "ROAR" } })
end)

test("the names are only on wheels where they fit", function()
    Hold(SavedWheel(9))
    equal(#game.takeTexts(), 10, "nine names and the center")
    game.moveMouse(CENTER.x, CENTER.y)
end)

test("with more sectors, only the center has a name", function()
    Hold(SavedWheel(10))
    equal(game.takeTexts(), { "Cancel" })
    PointAt(36, NEAR)
    equal(game.takeTexts(), { "Action 2" })
end)

test("without icons the names are always there", function()
    local saved = SavedWheel(12)
    saved.settings.showIcons, saved.settings.showLabels = false, false
    Hold(saved)
    equal(#game.takeTexts(), 13)
end)

test("the wheel opens in every look, also in one that this version does not have", function()
    for _, look in ipairs({ "forever", "game", "light", "of another version" }) do
        local saved = SavedWheel(8)
        saved.settings.look = look
        equal(Hold(saved):IsOpen(), true, look)
    end
end)

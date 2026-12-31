local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

suite.useInterface()

--- Logs in with one emote selected, and opens the grid of the icons.
local function OpenPicker()
    local slots = {}
    for i, token in ipairs({ "WAVE", "BOW", "DANCE", "LAUGH" }) do
        slots[i] = { type = "emote", value = token }
    end
    local ns = suite.login({ defaultKeyTried = true, settings = { slots = slots } })
    local picker = ns.IconPicker.Create(UIParent)
    picker.frame:SetPoint("CENTER")
    picker:Open()
    return ns, picker
end

test("the grid has the icon of the action, the ones of the emotes and the ones of the game", function()
    local ns, picker = OpenPicker()
    local catalog = ns.Actions:GetCatalogIcons()
    -- The first icon that the game gives is its question mark, which nobody wants.
    equal(#picker.list.cells, 1 + #catalog + 2)
    equal(picker:GetIcon(1), nil)
    equal(picker:GetIcon(2), catalog[1])
    equal(picker:GetIcon(#picker.list.cells), 1002)
end)

test("a click gives its icon to the sector, and the first one gives back the icon of the action", function()
    local ns, picker = OpenPicker()
    game.click(picker.list.cells[#picker.list.cells])
    equal(ns.Editor:GetSlot().icon, 1002)
    game.clickText("Auto")
    equal(ns.Editor:GetSlot().icon, nil)
end)

test("the icons of the game are forgotten when the grid is hidden", function()
    local _, picker = OpenPicker()
    picker:Close()
    equal(picker:IsOpen(), false)
    equal(picker.gameIcons, nil)
    picker:Open()
    equal(picker:GetIcon(#picker.list.cells), 1002)
end)

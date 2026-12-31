--[[----------------------------------------------------------------------------
    Theatrics - Controls
    The pieces that the window is made of, over the ones of the game: texts, red
    buttons, buttons that stay chosen, and lists that scroll.
------------------------------------------------------------------------------]]

local _, ns = ...

local Theme = ns.Theme

local Controls = {}
ns.Controls = Controls

local BUTTON_HEIGHT, BUTTON_PADDING = 22, 30
local EDGE_WIDTH = 1
local DIVIDER_HEIGHT = 1
local TEXT_MARGIN = 4 -- at each side of the text of a button that stays chosen
local SCROLL_BAR_MARGIN, SCROLL_BAR_WIDTH = 4, 8 -- the width is the one that the game gives it

function Controls.CreateText(parent, font, color)
    local text = parent:CreateFontString(nil, "ARTWORK", font)
    text:SetTextColor(unpack(color))
    return text
end

--- Returns true if this game has a piece of art. One that it does not have is drawn as nothing, without an error.
local function HasAtlas(name)
    return C_Texture.GetAtlasInfo(name) ~= nil
end

--- Fills a window, inside the frame that the game draws, with what the windows of this game have behind.
function Controls.AddBackground(frame)
    local background = frame:CreateTexture(nil, "BACKGROUND")
    if HasAtlas(Theme.LEATHER) then
        background:SetAtlas(Theme.LEATHER)
    else
        background:SetTexture(Theme.ROCK, "REPEAT", "REPEAT")
        background:SetHorizTile(true)
        background:SetVertTile(true)
    end
    background:SetPoint("TOPLEFT", Theme.WINDOW_LEFT, -Theme.WINDOW_TOP)
    background:SetPoint("BOTTOMRIGHT", -Theme.WINDOW_RIGHT, Theme.WINDOW_BOTTOM)
end

--- Draws a line along the top of a frame.
function Controls.AddDivider(frame)
    local divider = frame:CreateTexture(nil, "ARTWORK")
    if HasAtlas(Theme.DIVIDER) then
        divider:SetAtlas(Theme.DIVIDER)
    else
        divider:SetColorTexture(unpack(Theme.DIVIDER_COLOR))
    end
    divider:SetPoint("TOPLEFT")
    divider:SetPoint("TOPRIGHT")
    divider:SetHeight(DIVIDER_HEIGHT)
end

--- Draws a line along the bottom of a frame, which fades to both sides.
function Controls.AddUnderline(frame)
    local red, green, blue = unpack(Theme.UNDERLINE_COLOR)
    local clear, solid = CreateColor(red, green, blue, 0), CreateColor(red, green, blue, 1)
    local left, right = frame:CreateTexture(nil, "ARTWORK"), frame:CreateTexture(nil, "ARTWORK")
    left:SetPoint("BOTTOMLEFT")
    left:SetPoint("BOTTOMRIGHT", frame, "BOTTOM")
    right:SetPoint("BOTTOMLEFT", frame, "BOTTOM")
    right:SetPoint("BOTTOMRIGHT")
    for _, half in ipairs({ left, right }) do
        half:SetColorTexture(unpack(Theme.WHITE))
        half:SetHeight(DIVIDER_HEIGHT)
    end
    left:SetGradient("HORIZONTAL", clear, solid)
    right:SetGradient("HORIZONTAL", solid, clear)
end

--- Creates a red button. Its text is given by SetButtonText.
function Controls.CreateButton(parent, onClick)
    local button = CreateFrame("Button", nil, parent, Theme.BUTTON)
    button:SetScript("OnClick", onClick)
    return button
end

--- Writes on a red button, and makes it as wide as its text needs.
function Controls.SetButtonText(button, text)
    button:SetText(text)
    button:SetSize(button:GetTextWidth() + BUTTON_PADDING, BUTTON_HEIGHT)
end

--- Fills a frame with a dark box and its edge, where something is written or listed.
function Controls.AddBox(frame)
    local edge = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    edge:SetAllPoints()
    local fill = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
    fill:SetPoint("TOPLEFT", EDGE_WIDTH, -EDGE_WIDTH)
    fill:SetPoint("BOTTOMRIGHT", -EDGE_WIDTH, EDGE_WIDTH)
    edge:SetColorTexture(unpack(Theme.BOX.edge))
    fill:SetColorTexture(unpack(Theme.BOX.fill))
    return edge, fill
end

--- Creates a button that stays lit while it is the chosen one: see SetChosen.
function Controls.CreateOption(parent, onClick)
    local option = CreateFrame("Button", nil, parent)
    option.edge, option.fill = Controls.AddBox(option)
    option.label = Controls.CreateText(option, "GameFontNormalSmall", Theme.WHITE)
    option.label:SetPoint("LEFT", TEXT_MARGIN, 0)
    option.label:SetPoint("RIGHT", -TEXT_MARGIN, 0)
    option.label:SetWordWrap(false)
    option:SetScript("OnClick", onClick)
    return option
end

function Controls.SetChosen(option, isChosen)
    local colors = isChosen and Theme.CHOSEN or Theme.OPTION
    option.edge:SetColorTexture(unpack(colors.edge))
    option.fill:SetColorTexture(unpack(colors.fill))
    option.label:SetTextColor(unpack(colors.text))
end

--- Creates a list that scrolls, in lines of so many cells. The game only makes the cells that are seen, and uses them
--- again while it scrolls.
--- @param cell table { width, height, count, create, fill }: the size of a cell and how many there are in a line, what
---   a new one is given, and how it shows one of the things of the list
--- @return table box what the game scrolls. It takes the list with SetDataProvider
function Controls.CreateList(parent, cell)
    local box = CreateFrame("Frame", nil, parent, "WowScrollBoxList")
    box:SetWidth(cell.width * cell.count)
    local bar = CreateFrame("EventFrame", nil, parent, "MinimalScrollBar")
    bar:SetPoint("TOPLEFT", box, "TOPRIGHT", SCROLL_BAR_MARGIN, 0)
    bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", SCROLL_BAR_MARGIN, 0)
    local view = CreateScrollBoxListGridView(cell.count)
    view:SetElementSize(cell.width, cell.height)
    view:SetElementInitializer("Button", function(button, item)
        if not button.isMade then
            button.isMade = true
            cell.create(button)
        end
        cell.fill(button, item)
    end)
    ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)
    return box
end

--- What the bar of a list takes at its right.
Controls.SCROLL_BAR_ROOM = SCROLL_BAR_MARGIN + SCROLL_BAR_WIDTH

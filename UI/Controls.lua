--[[----------------------------------------------------------------------------
    RolePing - Controls
    The pieces that the window is made of, over the ones of the game: texts, red
    buttons, and what is behind them.
------------------------------------------------------------------------------]]

local _, ns = ...

local Theme = ns.Theme

local Controls = {}
ns.Controls = Controls

local BUTTON_HEIGHT, BUTTON_PADDING = 22, 30
local DIVIDER_HEIGHT = 1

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

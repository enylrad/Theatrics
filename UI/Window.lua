--[[----------------------------------------------------------------------------
    RolePing - Window
    Where the player makes the wheel. Its frame, its plaque and its tabs are the
    ones that the game draws. The plaque says whose wheel is being changed.
------------------------------------------------------------------------------]]

local _, ns = ...

local Theme = ns.Theme
local Editor = ns.Editor
local Database = ns.Database
local L = ns.L

local Window = ns:NewModule("Window")

local WIDTH, HEIGHT = 760, 506
local SIDE_MARGIN = 20
local PLAQUE_WIDTH, PLAQUE_HEIGHT = 560, 48
local PLAQUE_TOP = 8 -- under the bar of the title
local CHOICE_HEIGHT = 8 -- from the middle of the plaque to the one of the two choices
local CHOICE_MARGIN = 5 -- between the circle of a choice and its text
local CHOICES_GAP = 24
local PLAQUE_HELP_HEIGHT = -10
local WHEEL_TOP = 12 -- under the plaque
local WHEEL_HELP_TOP = 4 -- under the wheel
local TABS_TOP, TAB_GAP = 40, 2
local FOOTER_HEIGHT = 36
local BUTTON_HEIGHT, BUTTON_PADDING = 22, 30
local DIVIDER_HEIGHT = 1
local CLOSE_BUTTON_SIZE, CLOSE_BUTTON_RISE = 28, 3 -- as in the windows of the game

local FRAME_NAME = "RolePingWindow" -- the game asks for a global name to close it with Escape
local RESTORE = "ROLEPING_RESTORE"

local function CreateText(parent, font, color)
    local text = parent:CreateFontString(nil, "ARTWORK", font)
    text:SetTextColor(unpack(color))
    return text
end

--- Returns true if this game has a piece of art. One that it does not have is drawn as nothing, without an error.
local function HasAtlas(name)
    return C_Texture.GetAtlasInfo(name) ~= nil
end

--- Fills a window, inside the frame that the game draws, with what the windows of this game have behind.
local function AddBackground(frame)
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
local function AddDivider(frame)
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

--- Writes on a red button, and makes it as wide as its text needs.
local function SetButtonText(button, text)
    button:SetText(text)
    button:SetSize(button:GetTextWidth() + BUTTON_PADDING, BUTTON_HEIGHT)
end

--------------------------------------------------------------------------------
-- Whose wheel it is
--------------------------------------------------------------------------------

local function CreateChoice(plaque, isOwn)
    local choice = CreateFrame("CheckButton", nil, plaque, Theme.RADIO)
    choice.text:SetFontObject("GameFontHighlight")
    choice:SetScript("OnClick", function()
        Editor:SetOwn(isOwn)
        Window:Refresh() -- the game changes the mark of the choice with any click, also on the one that was made
    end)
    return choice
end

local function CreatePlaque(frame)
    local plaque = CreateFrame("Frame", nil, frame)
    plaque:SetSize(PLAQUE_WIDTH, PLAQUE_HEIGHT)
    plaque:SetPoint("TOP", 0, -(Theme.WINDOW_TOP + PLAQUE_TOP))
    local art = plaque:CreateTexture(nil, "BACKGROUND")
    art:SetAtlas(Theme.PLAQUE)
    art:SetAllPoints()
    plaque.account, plaque.own = CreateChoice(plaque, false), CreateChoice(plaque, true)
    plaque.help = CreateText(plaque, "GameFontNormalSmall", Theme.MUTED_COLOR)
    plaque.help:SetPoint("CENTER", 0, PLAQUE_HELP_HEIGHT)
    return plaque
end

local function RefreshPlaque(plaque)
    local isOwn = Database:HasOwnSlots()
    local account, own = plaque.account, plaque.own
    account.text:SetText(L["WINDOW_ACCOUNT"])
    own.text:SetText(L["WINDOW_OWN"]:format((UnitName("player"))))
    account:SetChecked(not isOwn)
    own:SetChecked(isOwn)
    plaque.help:SetText(isOwn and L["WINDOW_OWN_HELP"] or L["WINDOW_ACCOUNT_HELP"])

    -- The two are centered together, with their texts, and a click on a text is one on its circle.
    local circle = account:GetWidth() + CHOICE_MARGIN
    local accountWidth, ownWidth = account.text:GetStringWidth(), own.text:GetStringWidth()
    local width = circle + accountWidth + CHOICES_GAP + circle + ownWidth
    account:SetHitRectInsets(0, -CHOICE_MARGIN - accountWidth, 0, 0)
    own:SetHitRectInsets(0, -CHOICE_MARGIN - ownWidth, 0, 0)
    account:SetPoint("LEFT", plaque, "CENTER", -width / 2, CHOICE_HEIGHT)
    own:SetPoint("LEFT", plaque, "CENTER", -width / 2 + circle + accountWidth + CHOICES_GAP, CHOICE_HEIGHT)
end

--------------------------------------------------------------------------------
-- The tabs and the foot
--------------------------------------------------------------------------------

local function CreateTab(frame, icon, textKey, onClick)
    local tab = CreateFrame("Frame", nil, frame, Theme.TAB)
    tab.Icon:SetTexture(icon)
    tab:SetFillToInterior(true) -- the game gives the icon the size of the tab
    tab:SetScript("OnEnter", function()
        GameTooltip:SetOwner(tab, "ANCHOR_RIGHT")
        GameTooltip:SetText(L[textKey], unpack(Theme.WHITE))
        GameTooltip:Show()
    end)
    tab:SetCustomOnMouseUpHandler(function(_, button, isInside)
        if button == "LeftButton" and isInside then
            onClick()
        end
    end)
    return tab
end

--- The options are in the page that the game gives to each addon, and their tab goes there.
local function CreateTabs(frame)
    local wheel = CreateTab(frame, Theme.WHEEL_ICON, "TAB_WHEEL", function() end)
    wheel:SetPoint("TOPLEFT", frame, "TOPRIGHT", 0, -TABS_TOP)
    wheel:SetChecked(true)
    local options = CreateTab(frame, Theme.OPTIONS_ICON, "TAB_OPTIONS", function()
        ns.Options:Open()
    end)
    options:SetPoint("TOPLEFT", wheel, "BOTTOMLEFT", 0, -TAB_GAP)
    options:SetChecked(false)
end

--- Asks before restoring. The window of the game is made each time, in the language of now.
local function AskToRestore()
    StaticPopupDialogs[RESTORE] = {
        text = L["RESTORE_CONFIRM"],
        button1 = L["RESTORE"],
        button2 = CANCEL,
        OnAccept = function()
            Editor:Restore()
        end,
        timeout = 0, -- it does not go away by itself
        whileDead = true,
        hideOnEscape = true,
    }
    StaticPopup_Show(RESTORE)
end

local function CreateFooter(frame)
    local footer = CreateFrame("Frame", nil, frame)
    footer:SetHeight(FOOTER_HEIGHT)
    footer:SetPoint("BOTTOMLEFT", SIDE_MARGIN, Theme.WINDOW_BOTTOM)
    footer:SetPoint("BOTTOMRIGHT", -SIDE_MARGIN, Theme.WINDOW_BOTTOM)
    AddDivider(footer)

    footer.undo = CreateFrame("Button", nil, footer, Theme.BUTTON)
    footer.undo:SetPoint("LEFT")
    footer.undo:SetScript("OnClick", function()
        Editor:Undo()
    end)
    footer.restore = CreateFrame("Button", nil, footer, Theme.BUTTON)
    footer.restore:SetPoint("RIGHT")
    footer.restore:SetScript("OnClick", AskToRestore)
    return footer
end

--------------------------------------------------------------------------------
-- The window
--------------------------------------------------------------------------------

--- Lets the player drag the window from anywhere that does nothing else, and remembers where it ends.
local function MakeMovable(frame)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function()
        frame:StartMoving()
    end)
    frame:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        local point, _, relativePoint, x, y = frame:GetPoint(1)
        ns.db.window = { point = point, relativePoint = relativePoint, x = x, y = y }
    end)
    local place = ns.db.window or { point = "CENTER", relativePoint = "CENTER", x = 0, y = 0 }
    frame:SetPoint(place.point, UIParent, place.relativePoint, place.x, place.y)
end

function Window:Build()
    local frame = CreateFrame("Frame", FRAME_NAME, UIParent, Theme.WINDOW)
    frame:Hide()
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetFrameStrata("HIGH")
    frame.TitleContainer.TitleText:SetText(ns.title)
    self.frame = frame
    MakeMovable(frame)
    tinsert(UISpecialFrames, FRAME_NAME)

    AddBackground(frame)

    local close = CreateFrame("Button", nil, frame, Theme.CLOSE_BUTTON)
    close:SetSize(CLOSE_BUTTON_SIZE, CLOSE_BUTTON_SIZE)
    close:SetPoint("TOPRIGHT", 0, CLOSE_BUTTON_RISE)
    close:SetScript("OnClick", function()
        frame:Hide()
    end)

    self.plaque = CreatePlaque(frame)
    self.wheel = ns.WheelEditor.Create(frame)
    self.wheel.frame:SetPoint("TOPLEFT", SIDE_MARGIN, -(Theme.WINDOW_TOP + PLAQUE_TOP + PLAQUE_HEIGHT + WHEEL_TOP))
    self.wheelHelp = CreateText(frame, "GameFontNormalSmall", Theme.MUTED_COLOR)
    self.wheelHelp:SetWidth(self.wheel.frame:GetWidth())
    self.wheelHelp:SetWordWrap(true)
    self.wheelHelp:SetPoint("TOP", self.wheel.frame, "BOTTOM", 0, -WHEEL_HELP_TOP)
    self.footer = CreateFooter(frame)
    CreateTabs(frame)

    frame:SetScript("OnShow", function()
        self:Refresh()
    end)
    frame:SetScript("OnHide", function()
        Editor:StopTyping()
        StaticPopup_Hide(RESTORE)
    end)
end

function Window:Refresh()
    RefreshPlaque(self.plaque)
    self.wheel:Refresh()
    self.wheelHelp:SetText(L["EDIT_HELP"])
    SetButtonText(self.footer.undo, L["UNDO"])
    self.footer.undo:SetEnabled(Editor:CanUndo())
    SetButtonText(self.footer.restore, L["RESTORE"])
end

function Window:IsOpen()
    return self.frame ~= nil and self.frame:IsShown()
end

function Window:Open()
    if not self.frame then
        self:Build()
    end
    self.frame:Show()
end

function Window:OnLogin()
    local function RefreshIfOpen()
        if self:IsOpen() then
            self:Refresh()
        end
    end
    ns:RegisterMessage(ns.MESSAGES.SETTINGS_CHANGED, RefreshIfOpen)
    ns:RegisterMessage(ns.MESSAGES.EDITOR_CHANGED, RefreshIfOpen)
    ns:RegisterMessage(ns.MESSAGES.LOCALE_CHANGED, RefreshIfOpen)
end

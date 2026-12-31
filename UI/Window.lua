--[[----------------------------------------------------------------------------
    Theatrics - Window
    Where the player makes the wheel: in a window of its own, and in a page of
    the options of the game. Both hold the same contents. The heading says whose
    wheel is being changed. The tabs of the window change the form of the sector for
    the options, or for the text of the wheel, beside the same wheel. The frame and
    the tabs are the ones that the game draws.
------------------------------------------------------------------------------]]

local _, ns = ...

local Theme = ns.Theme
local Editor = ns.Editor
local Database = ns.Database
local Controls = ns.Controls
local L = ns.L

local Window = ns:NewModule("Window")

local WIDTH, HEIGHT = 760, 506
local SIDE_MARGIN = 20
local CONTENTS_WIDTH = WIDTH - 2 * SIDE_MARGIN
local CONTENTS_HEIGHT = HEIGHT - Theme.WINDOW_TOP - Theme.WINDOW_BOTTOM
local HEADING_WIDTH, HEADING_HEIGHT = 600, 48
local HEADING_TOP = 8
local CHOICE_HEIGHT = 10 -- from the middle of the heading to the one of the two choices
local CHOICE_MARGIN = 5 -- between the circle of a choice and its text
local CHOICES_GAP = 24
local HEADING_HELP_HEIGHT = -8
local WHEEL_TOP = 12 -- under the heading
local WHEEL_HELP_TOP = 4 -- under the wheel
local FORM_LEFT = 24 -- from the wheel
local TABS_TOP, TAB_GAP = 40, 2
local FOOTER_HEIGHT = 36
-- Where the pages of the options of the game have the title and the line under it.
local PAGE_MARGIN, PAGE_TITLE_TOP, PAGE_DIVIDER_TOP = 7, 22, 50
local PAGE_CONTENTS_TOP = 54
local CLOSE_BUTTON_SIZE, CLOSE_BUTTON_RISE = 28, 3 -- as in the windows of the game

-- What each tab puts beside the wheel, from the top. The first one is the wheel that is made.
local WHEEL, OPTIONS, SHARE = "wheel", "options", "share"
local TABS = {
    { name = WHEEL, icon = Theme.WHEEL_ICON, text = "TAB_WHEEL" },
    { name = OPTIONS, icon = Theme.OPTIONS_ICON, text = "TAB_OPTIONS", help = "WINDOW_OPTIONS_HELP" },
    { name = SHARE, icon = Theme.SHARE_ICON, text = "TAB_SHARE", help = "WINDOW_SHARE_HELP" },
}
local tabsByName = {}
for _, tab in ipairs(TABS) do
    tabsByName[tab.name] = tab
end

local FRAME_NAME = "RolePingWindow" -- the game asks for a global name to close it with Escape
local RESTORE = "ROLEPING_RESTORE"

--------------------------------------------------------------------------------
-- Whose wheel it is
--------------------------------------------------------------------------------

local function CreateChoice(heading, isOwn)
    local choice = CreateFrame("CheckButton", nil, heading, Theme.RADIO)
    choice.text:SetFontObject("GameFontHighlight")
    choice:SetScript("OnClick", function()
        Editor:SetOwn(isOwn)
        Window:RefreshOpen() -- the game changes the mark of the choice with any click, also on the one that was made
    end)
    return choice
end

local function CreateHeading(parent)
    local heading = CreateFrame("Frame", nil, parent)
    heading:SetSize(HEADING_WIDTH, HEADING_HEIGHT)
    heading:SetPoint("TOP", 0, -HEADING_TOP)
    Controls.AddUnderline(heading)
    heading.account, heading.own = CreateChoice(heading, false), CreateChoice(heading, true)
    heading.title = Controls.CreateText(heading, "GameFontHighlight", Theme.WHITE)
    heading.title:SetPoint("CENTER", 0, CHOICE_HEIGHT)
    heading.help = Controls.CreateText(heading, "GameFontNormalSmall", Theme.MUTED_COLOR)
    heading.help:SetPoint("CENTER", 0, HEADING_HELP_HEIGHT)
    return heading
end

local function RefreshHeading(heading, tab)
    local isWheel = tab == WHEEL
    heading.account:SetShown(isWheel)
    heading.own:SetShown(isWheel)
    heading.title:SetShown(not isWheel)
    if not isWheel then
        heading.title:SetText(L[tabsByName[tab].text])
        heading.help:SetText(L[tabsByName[tab].help])
        return
    end
    local isOwn = Database:HasOwnSlots()
    local account, own = heading.account, heading.own
    account.text:SetText(L["WINDOW_ACCOUNT"])
    own.text:SetText(L["WINDOW_OWN"]:format((UnitName("player"))))
    account:SetChecked(not isOwn)
    own:SetChecked(isOwn)
    heading.help:SetText(isOwn and L["WINDOW_OWN_HELP"] or L["WINDOW_ACCOUNT_HELP"])

    -- The two are centered together, with their texts, and a click on a text is one on its circle.
    local circle = account:GetWidth() + CHOICE_MARGIN
    local accountWidth, ownWidth = account.text:GetStringWidth(), own.text:GetStringWidth()
    local width = circle + accountWidth + CHOICES_GAP + circle + ownWidth
    account:SetHitRectInsets(0, -CHOICE_MARGIN - accountWidth, 0, 0)
    own:SetHitRectInsets(0, -CHOICE_MARGIN - ownWidth, 0, 0)
    account:SetPoint("LEFT", heading, "CENTER", -width / 2, CHOICE_HEIGHT)
    own:SetPoint("LEFT", heading, "CENTER", -width / 2 + circle + accountWidth + CHOICES_GAP, CHOICE_HEIGHT)
end

--------------------------------------------------------------------------------
-- The foot
--------------------------------------------------------------------------------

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

local function CreateFooter(parent)
    local footer = CreateFrame("Frame", nil, parent)
    footer:SetHeight(FOOTER_HEIGHT)
    footer:SetPoint("BOTTOMLEFT")
    footer:SetPoint("BOTTOMRIGHT")
    Controls.AddDivider(footer)

    footer.undo = Controls.CreateButton(footer, function()
        Editor:Undo()
    end)
    footer.undo:SetPoint("LEFT")
    footer.restore = Controls.CreateButton(footer, AskToRestore)
    footer.restore:SetPoint("RIGHT")
    return footer
end

--------------------------------------------------------------------------------
-- What the window and the page hold
--------------------------------------------------------------------------------

local Contents = {}
Contents.__index = Contents

--- Creates what the wheel is made with. Whoever creates it puts it in its place.
function Contents.Create(parent)
    local self = setmetatable({ tab = WHEEL, forms = {} }, Contents)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(CONTENTS_WIDTH, CONTENTS_HEIGHT)
    self.frame = frame

    self.heading = CreateHeading(frame)
    self.wheel = ns.WheelEditor.Create(frame)
    self.wheel.frame:SetPoint("TOPLEFT", 0, -(HEADING_TOP + HEADING_HEIGHT + WHEEL_TOP))
    self.wheelHelp = Controls.CreateText(frame, "GameFontNormalSmall", Theme.MUTED_COLOR)
    self.wheelHelp:SetWidth(ns.WheelEditor.SIZE)
    self.wheelHelp:SetWordWrap(true)
    self.wheelHelp:SetPoint("TOP", self.wheel.frame, "BOTTOM", 0, -WHEEL_HELP_TOP)
    self.form = self:AddForm(WHEEL, ns.SectorForm.Create(frame))
    self.footer = CreateFooter(frame)

    frame:SetScript("OnShow", function()
        self:Refresh()
    end)
    frame:SetScript("OnHide", function()
        Editor:StopTyping()
        StaticPopup_Hide(RESTORE)
    end)
    return self
end

--- Puts a form beside the wheel, as what a tab shows.
function Contents:AddForm(tab, form)
    form.frame:SetPoint("TOPLEFT", self.wheel.frame, "TOPRIGHT", FORM_LEFT, 0)
    self.forms[tab] = form
    return form
end

--- Puts what a tab has beside the wheel: what the selected sector does, the options, or the text of the wheel.
function Contents:ShowTab(tab)
    if tab == OPTIONS and not self.options then
        self.options = self:AddForm(OPTIONS, ns.Options.CreateForm(self.frame))
    elseif tab == SHARE and not self.share then
        self.share = self:AddForm(SHARE, ns.ShareForm.Create(self.frame))
    end
    self.tab = tab
    self.wheel:SetPreview(tab ~= WHEEL)
    self.footer:SetShown(tab == WHEEL)
    for name, form in pairs(self.forms) do
        form.frame:SetShown(name == tab)
    end
end

--- Returns what is told under the wheel.
function Contents:GetWheelHelp(isSample)
    if self.tab == WHEEL then
        return L["EDIT_HELP"]
    end
    return isSample and L["SAMPLE_HELP"] or L["PREVIEW_HELP"]
end

function Contents:Refresh()
    RefreshHeading(self.heading, self.tab)
    local sample = self.tab == SHARE and self.share:GetSlots() or nil
    self.wheel:SetSample(sample)
    self.wheel:Refresh()
    self.wheelHelp:SetText(self:GetWheelHelp(sample ~= nil))
    self.forms[self.tab]:Refresh()
    if self.tab ~= WHEEL then
        return
    end
    Controls.SetButtonText(self.footer.undo, L["UNDO"])
    self.footer.undo:SetEnabled(Editor:CanUndo())
    Controls.SetButtonText(self.footer.restore, L["RESTORE"])
end

--------------------------------------------------------------------------------
-- The window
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

function Window:CreateTabs()
    self.tabs = {}
    local above
    for _, tab in ipairs(TABS) do
        local button = CreateTab(self.frame, tab.icon, tab.text, function()
            self:SelectTab(tab.name)
        end)
        if above then
            button:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -TAB_GAP)
        else
            button:SetPoint("TOPLEFT", self.frame, "TOPRIGHT", 0, -TABS_TOP)
        end
        self.tabs[tab.name], above = button, button
    end
end

--- @param tab string the name of one of the TABS
function Window:SelectTab(tab)
    for name, button in pairs(self.tabs) do
        button:SetChecked(name == tab)
    end
    self.contents:ShowTab(tab)
    self:RefreshOpen()
end

function Window:Build()
    local frame = CreateFrame("Frame", FRAME_NAME, UIParent, Theme.WINDOW)
    frame:Hide()
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true) -- a click brings it over the options of the game
    frame.TitleContainer.TitleText:SetText(ns.title)
    self.frame = frame
    MakeMovable(frame)
    tinsert(UISpecialFrames, FRAME_NAME)

    Controls.AddBackground(frame)

    local close = CreateFrame("Button", nil, frame, Theme.CLOSE_BUTTON)
    close:SetSize(CLOSE_BUTTON_SIZE, CLOSE_BUTTON_SIZE)
    close:SetPoint("TOPRIGHT", 0, CLOSE_BUTTON_RISE)
    close:SetScript("OnClick", function()
        frame:Hide()
    end)

    self.contents = Contents.Create(frame)
    self.contents.frame:SetPoint("TOPLEFT", SIDE_MARGIN, -Theme.WINDOW_TOP)
    self:CreateTabs()
end

function Window:IsOpen()
    return self.frame ~= nil and self.frame:IsShown()
end

function Window:OpenTab(tab)
    if not self.frame then
        self:Build()
    end
    self:SelectTab(tab)
    self.frame:Show()
    self.frame:Raise()
end

--- Opens it where the wheel is made.
function Window:Open()
    self:OpenTab(WHEEL)
end

function Window:OpenOptions()
    self:OpenTab(OPTIONS)
end

--------------------------------------------------------------------------------
-- The page of the options of the game
--------------------------------------------------------------------------------

--- Creates what the page holds, when it is opened for the first time.
local function BuildPage(page)
    page.title = Controls.CreateText(page, "GameFontHighlightHuge", Theme.WHITE)
    page.title:SetPoint("TOPLEFT", PAGE_MARGIN, -PAGE_TITLE_TOP)
    local divider = page:CreateTexture(nil, "ARTWORK")
    divider:SetAtlas(Theme.PAGE_DIVIDER, true)
    divider:SetPoint("TOP", 0, -PAGE_DIVIDER_TOP)
    page.contents = Contents.Create(page)
end

--- Creates the frame that the game shows as a page. The game gives it its place and its size, which is less than the
--- one of the window, so the contents are made smaller to fit.
function Window:CreatePage()
    local page = CreateFrame("Frame")
    page:Hide()
    page:SetScript("OnShow", function()
        if not page.contents then
            BuildPage(page)
        end
        local scale = math.min(1, (page:GetWidth() - 2 * PAGE_MARGIN) / CONTENTS_WIDTH)
        page.contents.frame:SetScale(scale)
        page.contents.frame:SetPoint("TOP", 0, -PAGE_CONTENTS_TOP / scale) -- measured in the scale of what moves
        page.title:SetText(L["TAB_WHEEL"])
        page.contents:Refresh() -- in its place already: a list that has none shows nothing
    end)
    self.page = page
    return page
end

--- Draws again what is on the screen, in the window and in the page.
function Window:RefreshOpen()
    for _, holder in ipairs({ self, self.page }) do
        if holder.contents and holder.contents.frame:IsVisible() then
            holder.contents:Refresh()
        end
    end
end

function Window:OnLogin()
    local function Refresh()
        self:RefreshOpen()
    end
    ns:RegisterMessage(ns.MESSAGES.SETTINGS_CHANGED, Refresh)
    ns:RegisterMessage(ns.MESSAGES.EDITOR_CHANGED, Refresh)
    ns:RegisterMessage(ns.MESSAGES.LOCALE_CHANGED, Refresh)
    ns:RegisterEvent("UPDATE_BINDINGS", Refresh) -- the options say the key
end

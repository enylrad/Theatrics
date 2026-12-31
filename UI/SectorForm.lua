--[[----------------------------------------------------------------------------
    Theatrics - Sector form
    What the selected sector does, beside the wheel in the window: its type, the
    action or the text, its icon and its name. Each type is chosen from a list
    where the player can search, or written.
------------------------------------------------------------------------------]]

local _, ns = ...

local Theme = ns.Theme
local Controls = ns.Controls
local Editor = ns.Editor
local Actions = ns.Actions
local L = ns.L

local SectorForm = {}
SectorForm.__index = SectorForm
ns.SectorForm = SectorForm

local WIDTH, HEIGHT = 362, 352

-- From the top of the form to each of its parts.
local TYPES_TOP = 26
local ACTION_TOP, ACTION_HEIGHT = 86, 180
local LOOKS_TOP = 278
local MOVES_TOP = 328
local CAPTION_HEIGHT = 18 -- of the name of a part, with what goes under it

local TYPE_COLUMNS, TYPE_HEIGHT, TYPE_GAP = 3, 22, 5
local TYPE_WIDTH = (WIDTH - (TYPE_COLUMNS - 1) * TYPE_GAP) / TYPE_COLUMNS

local SEARCH_HEIGHT, SEARCH_ROOM = 20, 26
local MOST_SEEN = 8 -- a longer list can be searched
local ROW_HEIGHT, ROW_ICON_SIZE, ROW_MARGIN = 22, 18, 6
local INPUT_EDGE = 6 -- what a text box of the game draws at its left

local TEXT_HEIGHT, TEXT_MARGIN = 70, 7
local SAMPLE_TOP = 6
local MOST_LETTERS, MOST_NAME_LETTERS = 255, 40 -- the first one is what fits in a message

local ICON_SIZE = 28
local NAME_LEFT = 150
local TURN_SIZE = 32
local TURN_ART = [[Interface\Buttons\UI-Rotation%s-Button-%s]]

-- What is asked for, and the example, of the types that are written.
local WRITTEN = {
    custom = { caption = "FORM_CUSTOM", example = "CUSTOM_PLACEHOLDER" },
    command = { caption = "FORM_COMMAND", example = "COMMAND_PLACEHOLDER" },
}

--------------------------------------------------------------------------------
-- Its parts
--------------------------------------------------------------------------------

function SectorForm:CreateTypes()
    self.types = {}
    for i, slotType in ipairs(Actions.TYPES) do
        local option = Controls.CreateOption(self.frame, function()
            Editor:SetType(slotType)
        end)
        option:SetSize(TYPE_WIDTH, TYPE_HEIGHT)
        local column, row = (i - 1) % TYPE_COLUMNS, math.floor((i - 1) / TYPE_COLUMNS)
        option:SetPoint("TOPLEFT", column * (TYPE_WIDTH + TYPE_GAP), -TYPES_TOP - row * (TYPE_HEIGHT + TYPE_GAP))
        self.types[slotType] = option
    end
end

local function CreateRow(row)
    row:SetHighlightAtlas(Theme.STRIPE)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ROW_ICON_SIZE, ROW_ICON_SIZE)
    row.icon:SetPoint("LEFT", ROW_MARGIN, 0)
    row.check = row:CreateTexture(nil, "ARTWORK")
    row.check:SetAtlas(Theme.CHOSEN_MARK, true)
    row.check:SetPoint("RIGHT", -ROW_MARGIN, 0)
    row.name = Controls.CreateText(row, "GameFontHighlight", Theme.WHITE)
    row.name:SetPoint("LEFT", row.icon, "RIGHT", ROW_MARGIN, 0)
    row.name:SetPoint("RIGHT", row.check, "LEFT", -ROW_MARGIN, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
end

local function FillRow(row, choice)
    local slot = Editor:GetSlot()
    local isChosen = slot.value == choice.value
    row.icon:SetTexture(Actions:GetIcon({ type = slot.type, value = choice.value }))
    row.name:SetText(choice.label)
    row.name:SetTextColor(unpack(isChosen and Theme.GOLD or Theme.WHITE))
    row.check:SetShown(isChosen)
    row:SetScript("OnClick", function()
        Editor:SetValue(choice.value)
    end)
end

--- Creates the list of actions, with what searches in it.
function SectorForm:CreateChoices()
    local choices = CreateFrame("Frame", nil, self.action)
    choices:SetAllPoints()
    choices.search = CreateFrame("EditBox", nil, choices, "SearchBoxTemplate")
    choices.search:SetHeight(SEARCH_HEIGHT)
    choices.search:SetPoint("TOPLEFT", INPUT_EDGE, -CAPTION_HEIGHT)
    choices.search:SetPoint("TOPRIGHT", 0, -CAPTION_HEIGHT)
    choices.search:HookScript("OnTextChanged", function(_, isTyped)
        if isTyped or choices.search:GetText() == "" then
            self:RefreshChoices()
        end
    end)

    choices.box = CreateFrame("Frame", nil, choices)
    choices.box:SetPoint("BOTTOMRIGHT")
    Controls.AddBox(choices.box)
    choices.list = Controls.CreateList(choices.box, {
        width = WIDTH - Controls.SCROLL_BAR_ROOM - 2,
        height = ROW_HEIGHT,
        count = 1,
        create = CreateRow,
        fill = FillRow,
    })
    choices.list:SetPoint("TOPLEFT", choices.box, 1, -1)
    choices.list:SetPoint("BOTTOMLEFT", choices.box, 1, 1)
    choices.none = Controls.CreateText(choices.box, "GameFontNormal", Theme.MUTED_COLOR)
    choices.none:SetPoint("CENTER")
    choices.none:SetWidth(WIDTH - 2 * CAPTION_HEIGHT)
    self.choices = choices
end

--- Creates the box where an emote or a command is written, and the text that others will read.
function SectorForm:CreateWriting()
    local writing = CreateFrame("Frame", nil, self.action)
    writing:SetAllPoints()
    local box = CreateFrame("Frame", nil, writing)
    box:SetPoint("TOPLEFT", 0, -CAPTION_HEIGHT)
    box:SetSize(WIDTH, TEXT_HEIGHT)
    Controls.AddBox(box)

    local text = CreateFrame("EditBox", nil, box)
    text:SetPoint("TOPLEFT", TEXT_MARGIN, -TEXT_MARGIN)
    text:SetPoint("BOTTOMRIGHT", -TEXT_MARGIN, TEXT_MARGIN)
    text:SetFontObject("GameFontHighlight")
    text:SetMultiLine(true)
    text:SetAutoFocus(false)
    text:SetMaxLetters(MOST_LETTERS)
    text:SetScript("OnEnterPressed", text.ClearFocus) -- it is one message, however many lines it takes here
    text:SetScript("OnEscapePressed", text.ClearFocus)
    text:SetScript("OnEditFocusLost", function()
        Editor:StopTyping()
    end)
    text:SetScript("OnTextChanged", function(_, isTyped)
        if isTyped then
            Editor:Type("value", text:GetText())
        end
    end)
    box:EnableMouse(true)
    box:SetScript("OnMouseDown", function()
        text:SetFocus()
    end)

    writing.example = Controls.CreateText(box, "GameFontDisable", Theme.MUTED_COLOR)
    writing.example:SetPoint("TOPLEFT", TEXT_MARGIN, -TEXT_MARGIN)
    writing.sample = Controls.CreateText(writing, "GameFontNormal", Theme.SAID_COLOR)
    writing.sample:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -SAMPLE_TOP)
    writing.sample:SetWidth(WIDTH)
    writing.sample:SetJustifyH("LEFT")
    writing.text = text
    self.writing = writing
end

--- Creates the icon and the name.
function SectorForm:CreateLooks()
    local frame = self.frame
    self.iconCaption = Controls.CreateText(frame, "GameFontNormal", Theme.GOLD)
    self.iconCaption:SetPoint("TOPLEFT", 0, -LOOKS_TOP)
    self.icon = frame:CreateTexture(nil, "ARTWORK")
    self.icon:SetSize(ICON_SIZE, ICON_SIZE)
    self.icon:SetPoint("TOPLEFT", 0, -LOOKS_TOP - CAPTION_HEIGHT)
    self.changeIcon = Controls.CreateButton(frame, function()
        if self.icons:IsOpen() then
            self.icons:Close()
        else
            self.icons:Open()
        end
        self:Refresh()
    end)
    self.changeIcon:SetPoint("LEFT", self.icon, "RIGHT", ROW_MARGIN, 0)

    self.nameCaption = Controls.CreateText(frame, "GameFontNormal", Theme.GOLD)
    self.nameCaption:SetPoint("TOPLEFT", NAME_LEFT, -LOOKS_TOP)
    local name = CreateFrame("EditBox", nil, frame, "InputBoxInstructionsTemplate")
    name:SetHeight(SEARCH_HEIGHT)
    name:SetPoint("LEFT", self.icon, "LEFT", NAME_LEFT + INPUT_EDGE, 0)
    name:SetPoint("RIGHT", frame)
    name:SetAutoFocus(false)
    name:SetMaxLetters(MOST_NAME_LETTERS)
    name.Instructions:SetPoint("TOPLEFT") -- the game leaves room there for the icon of a search
    name:SetScript("OnEnterPressed", name.ClearFocus)
    name:HookScript("OnEditFocusLost", function()
        Editor:StopTyping()
    end)
    name:HookScript("OnTextChanged", function(_, isTyped)
        if isTyped then
            Editor:Type("label", name:GetText())
        end
    end)
    self.name = name
end

local function CreateTurn(frame, side, textKey, offset)
    local turn = CreateFrame("Button", nil, frame)
    turn:SetSize(TURN_SIZE, TURN_SIZE)
    turn:SetNormalTexture(TURN_ART:format(side, "Up"))
    turn:SetPushedTexture(TURN_ART:format(side, "Down"))
    turn:SetScript("OnClick", function()
        Editor:Turn(offset)
    end)
    turn:SetScript("OnEnter", function()
        GameTooltip:SetOwner(turn, "ANCHOR_RIGHT")
        GameTooltip:SetText(L[textKey], unpack(Theme.WHITE))
        GameTooltip:Show()
    end)
    turn:SetScript("OnLeave", GameTooltip_Hide)
    return turn
end

function SectorForm:CreateMoves()
    self.turnBack = CreateTurn(self.frame, "Left", "FORM_TURN_BACK", -1)
    self.turnBack:SetPoint("TOPLEFT", 0, -MOVES_TOP)
    self.turnOn = CreateTurn(self.frame, "Right", "FORM_TURN_ON", 1)
    self.turnOn:SetPoint("LEFT", self.turnBack, "RIGHT")
    self.remove = Controls.CreateButton(self.frame, function()
        Editor:Remove()
    end)
    self.remove:SetPoint("RIGHT", self.frame, "TOPRIGHT", 0, -MOVES_TOP - TURN_SIZE / 2)
end

--- Creates the form. Whoever creates it puts it in its place.
function SectorForm.Create(parent)
    local self = setmetatable({}, SectorForm)
    self.frame = CreateFrame("Frame", nil, parent)
    self.frame:SetSize(WIDTH, HEIGHT)
    self.heading = Controls.CreateText(self.frame, "GameFontNormalLarge", Theme.GOLD)
    self.heading:SetPoint("TOPLEFT")
    self.heading:SetWidth(WIDTH)
    self.heading:SetJustifyH("LEFT")
    self.heading:SetWordWrap(false)
    self:CreateTypes()

    self.action = CreateFrame("Frame", nil, self.frame)
    self.action:SetPoint("TOPLEFT", 0, -ACTION_TOP)
    self.action:SetSize(WIDTH, ACTION_HEIGHT)
    self.caption = Controls.CreateText(self.action, "GameFontNormal", Theme.GOLD)
    self.caption:SetPoint("TOPLEFT")
    self:CreateChoices()
    self:CreateWriting()
    self:CreateLooks()
    self:CreateMoves()

    -- The icons take the place of the type and of the action while one is chosen.
    self.icons = ns.IconPicker.Create(self.frame)
    self.icons.frame:SetPoint("TOPLEFT", 0, -TYPES_TOP)
    self.icons.frame:SetPoint("BOTTOMRIGHT", self.action)
    return self
end

--------------------------------------------------------------------------------
-- What it shows
--------------------------------------------------------------------------------

--- Lists the actions that have what is searched for.
--- @param goesToChosen boolean|nil scroll to the one that the sector has
function SectorForm:RefreshChoices(goesToChosen)
    local slot, choices = Editor:GetSlot(), self.choices
    local all = Actions:GetChoices(slot.type)
    if not all then
        return -- this type is written, and the game tells late that the search was cleared
    end
    local canSearch = #all > MOST_SEEN
    local found = canSearch and Actions:GetChoices(slot.type, choices.search:GetText()) or all
    choices.search:SetShown(canSearch)
    choices.box:SetPoint("TOPLEFT", 0, -CAPTION_HEIGHT - (canSearch and SEARCH_ROOM or 0))
    choices.none:SetShown(#found == 0)
    choices.none:SetText(#all == 0 and L["MACRO_NONE"] or L["FORM_NOT_FOUND"])
    choices.list:SetDataProvider(CreateDataProvider(found), ScrollBoxConstants.RetainScrollPosition)
    if goesToChosen then
        choices.list:ScrollToElementDataByPredicate(function(choice)
            return choice.value == slot.value
        end)
    end
end

--- Puts a text in a box, unless it is what the player is typing there. A name is kept without the spaces around it.
local function SetBoxText(box, text)
    local typed = box:GetText()
    if typed ~= text and strtrim(typed) ~= text then
        box:SetText(text)
        box:SetCursorPosition(0)
    end
end

function SectorForm:RefreshWriting(written)
    local slot, writing = Editor:GetSlot(), self.writing
    SetBoxText(writing.text, slot.value)
    writing.example:SetText(L[written.example])
    writing.example:SetShown(slot.value == "")
    local sample = ""
    if slot.value ~= "" then
        if slot.type == "custom" then
            sample = ("%s %s"):format((UnitName("player")), Actions:Describe(slot).said)
        elseif slot.value:sub(1, 1) ~= "/" then
            sample = L["FORM_NO_SLASH"]
        end
    end
    writing.sample:SetText(sample)
end

--- Shows the selected sector as it is now.
function SectorForm:Refresh()
    local slot, selected = Editor:GetSlot(), Editor:GetSelected()
    local written = WRITTEN[slot.type]
    local isAnother = self.shownSector ~= selected or self.shownType ~= slot.type
    if isAnother then
        self.shownSector, self.shownType = selected, slot.type
        self.choices.search:SetText("")
        self.writing.text:ClearFocus()
        self.name:ClearFocus()
        self.icons:Close()
    end

    self.heading:SetText(L["FORM_HEADING"]:format(selected, Actions:GetLabel(slot)))
    local isChoosingIcon = self.icons:IsOpen()
    for slotType, option in pairs(self.types) do
        option.label:SetText(L["TYPE_" .. slotType])
        Controls.SetChosen(option, slotType == slot.type)
        option:SetShown(not isChoosingIcon)
    end
    self.action:SetShown(not isChoosingIcon)
    self.caption:SetText(written and L[written.caption] or L["FORM_ACTION"])
    self.choices:SetShown(not written)
    self.writing:SetShown(written ~= nil)
    if isChoosingIcon then
        self.icons:Refresh(ScrollBoxConstants.RetainScrollPosition)
    elseif written then
        self:RefreshWriting(written)
    else
        self:RefreshChoices(isAnother)
    end

    self.iconCaption:SetText(L["FORM_ICON"])
    self.icon:SetTexture(Actions:GetIcon(slot))
    Controls.SetButtonText(self.changeIcon, isChoosingIcon and L["FORM_ICON_DONE"] or L["FORM_ICON_CHANGE"])
    self.nameCaption:SetText(L["FORM_NAME"])
    SetBoxText(self.name, slot.label or "")
    self.name.Instructions:SetText(Actions:GetValueLabel(slot.type, slot.value))
    Controls.SetButtonText(self.remove, L["FORM_REMOVE"])
    self.remove:SetEnabled(Editor:CanRemove())
end

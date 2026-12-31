--[[----------------------------------------------------------------------------
    Theatrics - Share form
    Beside the wheel in the window: a text to copy, with the wheel of now, and a
    box where another one is pasted. The window draws the pasted one, and nothing
    changes until the player uses it. The text is the one of Core/Sharing.lua.
------------------------------------------------------------------------------]]

local _, ns = ...

local Theme = ns.Theme
local Controls = ns.Controls
local Editor = ns.Editor
local Sharing = ns.Sharing
local L = ns.L

local ShareForm = {}
ShareForm.__index = ShareForm
ns.ShareForm = ShareForm

local WIDTH, HEIGHT = 362, 352

-- From the top of the form to each of its parts.
local TAKE_TOP, BRING_TOP = 0, 158
local CAPTION_HEIGHT = 18 -- of the name of a part, with what goes under it
local BOX_HEIGHT, BOX_MARGIN = 70, 7
local OPTIONS_TOP = 110
local TOLD_TOP = 6 -- under the box where a wheel is pasted
local MOST_LINES = 4 -- of the commands and the macros of a wheel
local HELP_TOP = 4
local CHECK_SIZE = 24
local TEXT_GAP = 4

--------------------------------------------------------------------------------
-- Its parts
--------------------------------------------------------------------------------

--- Creates the name of a part and a box for a text under it. A longer text goes on under the box, and is not seen.
local function CreateBox(frame, top)
    local caption = Controls.CreateText(frame, "GameFontNormal", Theme.GOLD)
    caption:SetPoint("TOPLEFT", 0, -top)
    local box = CreateFrame("Frame", nil, frame)
    box:SetPoint("TOPLEFT", 0, -top - CAPTION_HEIGHT)
    box:SetSize(WIDTH, BOX_HEIGHT)
    box:SetClipsChildren(true)
    Controls.AddBox(box)

    local text = CreateFrame("EditBox", nil, box)
    text:SetPoint("TOPLEFT", BOX_MARGIN, -BOX_MARGIN)
    text:SetPoint("BOTTOMRIGHT", -BOX_MARGIN, BOX_MARGIN)
    text:SetFontObject("GameFontHighlightSmall")
    text:SetMultiLine(true)
    text:SetAutoFocus(false)
    text:SetScript("OnEnterPressed", text.ClearFocus)
    text:SetScript("OnEscapePressed", text.ClearFocus)
    box:EnableMouse(true)
    box:SetScript("OnMouseDown", function()
        text:SetFocus()
    end)
    return caption, box, text
end

--- Creates a text under something, as wide as the form.
local function CreateNote(frame, above, gap)
    local note = Controls.CreateText(frame, "GameFontNormalSmall", Theme.MUTED_COLOR)
    note:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -gap)
    note:SetWidth(WIDTH)
    note:SetJustifyH("LEFT")
    note:SetWordWrap(true)
    return note
end

--- Creates the text to copy. It cannot be changed, and all of it is chosen when it is clicked.
function ShareForm:CreateTaking()
    local caption, box, text = CreateBox(self.frame, TAKE_TOP)
    local function ChooseAll()
        text:HighlightText()
    end
    text:SetScript("OnEditFocusGained", ChooseAll)
    text:SetScript("OnMouseUp", ChooseAll)
    text:SetScript("OnTextChanged", function(_, isTyped)
        if isTyped then
            text:SetText(self.written)
            ChooseAll()
        end
    end)
    self.takeCaption, self.taken = caption, text
    self.takeHelp = CreateNote(self.frame, box, HELP_TOP)

    local check = CreateFrame("CheckButton", nil, self.frame, "UICheckButtonTemplate")
    check:SetSize(CHECK_SIZE, CHECK_SIZE)
    check:SetPoint("TOPLEFT", 0, -OPTIONS_TOP)
    check:SetScript("OnClick", function()
        self.hasOptions = check:GetChecked() == true
        self:Refresh()
    end)
    self.withOptions = check
    self.optionsText = Controls.CreateText(self.frame, "GameFontHighlight", Theme.WHITE)
    self.optionsText:SetPoint("LEFT", check, "RIGHT", TEXT_GAP, 0)
end

--- Creates the box where a wheel is pasted, and what it tells of it.
function ShareForm:CreateBringing()
    local caption, box, text = CreateBox(self.frame, BRING_TOP)
    text:SetScript("OnTextChanged", function(_, isTyped)
        if isTyped then
            self.wheel = Sharing:Read(text:GetText())
            ns.Window:RefreshOpen()
        end
    end)
    self.bringCaption, self.brought = caption, text
    self.example = Controls.CreateText(box, "GameFontDisable", Theme.MUTED_COLOR)
    self.example:SetPoint("TOPLEFT", BOX_MARGIN, -BOX_MARGIN)
    self.told = CreateNote(self.frame, box, TOLD_TOP)
    self.warning = CreateNote(self.frame, self.told, HELP_TOP)
    self.warning:SetTextColor(unpack(Theme.SAID_COLOR))
    self.warning:SetMaxLines(MOST_LINES)
    self.use = Controls.CreateButton(self.frame, function()
        Editor:Import(self.wheel)
        ns.Window:Open() -- the wheel is there now, with the button that undoes it
    end)
    self.use:SetPoint("BOTTOMRIGHT")
end

--- Creates the form. Whoever creates it puts it in its place.
function ShareForm.Create(parent)
    local self = setmetatable({ hasOptions = true }, ShareForm)
    self.frame = CreateFrame("Frame", nil, parent)
    self.frame:SetSize(WIDTH, HEIGHT)
    self:CreateTaking()
    self:CreateBringing()
    self.frame:SetScript("OnHide", function()
        self:Clear()
    end)
    return self
end

--------------------------------------------------------------------------------
-- What it shows
--------------------------------------------------------------------------------

--- Forgets what was pasted.
function ShareForm:Clear()
    self.wheel = nil
    self.brought:SetText("")
    self.brought:ClearFocus()
    self.taken:ClearFocus()
end

--- Returns the sectors of the wheel that was pasted, or nil if there is none.
function ShareForm:GetSlots()
    return self.wheel and self.wheel.slots
end

--- Returns what the player should read before using the wheel that was pasted.
local function DescribeRisks(slots)
    local risks = {}
    local commands, macros = Sharing:ListCommands(slots), Sharing:ListMissingMacros(slots)
    if #commands > 0 then
        risks[#risks + 1] = L["SHARE_COMMANDS"]:format(table.concat(commands, ", "))
    end
    if #macros > 0 then
        risks[#risks + 1] = L["SHARE_MACROS"]:format(table.concat(macros, ", "))
    end
    return table.concat(risks, "\n")
end

function ShareForm:RefreshBringing()
    local wheel, isEmpty = self.wheel, strtrim(self.brought:GetText()) == ""
    self.bringCaption:SetText(L["SHARE_BRING"])
    self.example:SetText(L["SHARE_PASTE"])
    self.example:SetShown(isEmpty)
    if wheel then
        local hasOptions = next(wheel.options) ~= nil
        self.told:SetText(L[hasOptions and "SHARE_FOUND_OPTIONS" or "SHARE_FOUND"]:format(#wheel.slots))
        self.told:SetTextColor(unpack(Theme.TARGET_COLOR))
        self.warning:SetText(DescribeRisks(wheel.slots))
    else
        self.told:SetText(isEmpty and L["SHARE_BRING_HELP"] or L["SHARE_WRONG"])
        self.told:SetTextColor(unpack(isEmpty and Theme.MUTED_COLOR or Theme.SAID_COLOR))
        self.warning:SetText("")
    end
    Controls.SetButtonText(self.use, L["SHARE_USE"])
    self.use:SetEnabled(wheel ~= nil)
end

function ShareForm:Refresh()
    self.written = Sharing:Write(self.hasOptions)
    self.takeCaption:SetText(L["SHARE_TAKE"])
    if self.taken:GetText() ~= self.written then
        self.taken:SetText(self.written)
        self.taken:SetCursorPosition(0) -- a long one is seen from its start
    end
    self.takeHelp:SetText(L["SHARE_TAKE_HELP"])
    self.withOptions:SetChecked(self.hasOptions)
    self.optionsText:SetText(L["SHARE_OPTIONS"])
    self:RefreshBringing()
end

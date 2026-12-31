--[[----------------------------------------------------------------------------
    RolePing - Options panel
    Registered in the game's AddOns settings. Lets the player bind the wheel
    key, tune its look and edit the sectors (type, action, label and icon).

    Built with stock Blizzard templates of the mainline UI, which both retail
    and WoW: Forever ship.
------------------------------------------------------------------------------]]

local _, ns = ...

local Options = ns:NewModule("Options")
local Actions = ns.Actions
local Database = ns.Database
local Binding = ns.Binding
local L = ns.L

local ROW_HEIGHT = 28
local CONTENT_WIDTH = 600

local MODIFIER_KEYS = {
    LSHIFT = true,
    RSHIFT = true,
    LCTRL = true,
    RCTRL = true,
    LALT = true,
    RALT = true,
    LMETA = true,
    RMETA = true,
}

local MOUSE_BUTTONS = {
    MiddleButton = "BUTTON3",
    Button4 = "BUTTON4",
    Button5 = "BUTTON5",
}

local SCALE_MIN, SCALE_MAX, SCALE_STEP = 0.6, 1.6, 0.1

--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------

local function Notify()
    ns:SendMessage(ns.MESSAGES.SETTINGS_CHANGED)
end

-- Font strings whose text follows the active locale: { fontString, key }.
local localizedTexts = {}

local function SetLocalizedText(fontString, key)
    localizedTexts[#localizedTexts + 1] = { fontString, key }
    fontString:SetText(L[key])
end

local function CreateText(parent, template, key)
    local text = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
    text:SetJustifyH("LEFT")
    if key then
        SetLocalizedText(text, key)
    end
    return text
end

local function CreateButton(parent, width, key, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 22)
    if key then
        SetLocalizedText(button:GetFontString(), key)
    end
    button:SetScript("OnClick", onClick)
    return button
end

local function CreateCheckbox(parent, key, getValue, setValue)
    local checkbox = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    checkbox:SetSize(26, 26)
    local label = checkbox.Text or checkbox.text
    if label then
        label:SetFontObject("GameFontHighlight")
        SetLocalizedText(label, key)
    end
    checkbox:SetScript("OnClick", function(self)
        setValue(self:GetChecked() and true or false)
    end)
    checkbox.Refresh = function(self)
        self:SetChecked(getValue())
    end
    return checkbox
end

--- Creates a dropdown. `buildOptions` returns a list of { value, label } and
--- is evaluated every time the menu is generated.
local function CreateDropdown(parent, width, buildOptions, getValue, setValue)
    local dropdown = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
    dropdown:SetWidth(width)
    dropdown:SetupMenu(function(_, root)
        root:SetScrollMode(380)
        for _, option in ipairs(buildOptions()) do
            root:CreateRadio(option.label, function(value)
                return getValue() == value
            end, function(value)
                setValue(value)
            end, option.value)
        end
    end)
    return dropdown
end

local function CreateEditBox(parent, width, onChanged)
    local editBox = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    editBox:SetSize(width, 20)
    editBox:SetAutoFocus(false)
    editBox:SetScript("OnTextChanged", function(self, userInput)
        if userInput then
            onChanged(self:GetText())
        end
        if self.placeholder then
            self.placeholder:SetShown(self:GetText() == "")
        end
    end)
    editBox:SetScript("OnEnterPressed", editBox.ClearFocus)
    editBox:SetScript("OnEscapePressed", editBox.ClearFocus)

    local placeholder = editBox:CreateFontString(nil, "ARTWORK", "GameFontDisable")
    placeholder:SetPoint("LEFT", 2, 0)
    placeholder:SetPoint("RIGHT", -2, 0)
    placeholder:SetJustifyH("LEFT")
    placeholder:SetWordWrap(false)
    editBox.placeholder = placeholder
    return editBox
end

--- Updates an edit box unless the player is typing in it.
local function SetEditBoxText(editBox, text)
    if not editBox:HasFocus() then
        editBox:SetText(text or "")
        editBox:SetCursorPosition(0)
    end
    editBox.placeholder:SetShown(editBox:GetText() == "")
end

--------------------------------------------------------------------------------
-- Key binding
--------------------------------------------------------------------------------

local function GetBindingDisplay()
    local key = Binding:GetKey()
    if not key then
        return L["KEY_NOT_BOUND"]
    end
    return Binding:GetKeyText(key)
end

-- Asks before binding, so a stray key press (or a key that moves the
-- character) never ends up opening the wheel by accident.
StaticPopupDialogs["ROLEPING_CONFIRM_KEY"] = {
    text = "",
    button1 = YES,
    button2 = NO,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    showAlert = true,
    OnAccept = function(_, key)
        Binding:Bind(key)
    end,
}

local function ConfirmBind(key)
    local keyText = Binding:GetKeyText(key)
    local conflict = Binding:GetConflict(key)
    local dialog = StaticPopupDialogs["ROLEPING_CONFIRM_KEY"]
    dialog.showAlert = conflict ~= nil
    if conflict then
        dialog.text = L["KEY_CONFIRM_REPLACE"]
        StaticPopup_Show("ROLEPING_CONFIRM_KEY", keyText, conflict, key)
    else
        dialog.text = L["KEY_CONFIRM"]
        StaticPopup_Show("ROLEPING_CONFIRM_KEY", keyText, nil, key)
    end
end

local function WithModifiers(key)
    return (IsAltKeyDown() and "ALT-" or "")
        .. (IsControlKeyDown() and "CTRL-" or "")
        .. (IsShiftKeyDown() and "SHIFT-" or "")
        .. key
end

--- Button that captures the next key or extra mouse button pressed.
local function CreateKeyButton(parent)
    local button = CreateButton(parent, 180)
    button:RegisterForClicks("AnyUp")

    local function StopCapture()
        button.capturing = false
        button:EnableKeyboard(false)
        button:Refresh()
    end

    button:SetScript("OnClick", function(self, mouseButton)
        if self.capturing then
            if MOUSE_BUTTONS[mouseButton] then
                ConfirmBind(WithModifiers(MOUSE_BUTTONS[mouseButton]))
            end
            StopCapture()
        elseif mouseButton == "LeftButton" then
            self.capturing = true
            self:EnableKeyboard(true)
            self:SetPropagateKeyboardInput(false)
            self:SetText(L["KEY_PRESS"])
        elseif mouseButton == "RightButton" then
            Binding:Clear()
            self:Refresh()
        end
    end)

    button:SetScript("OnKeyDown", function(self, key)
        if MODIFIER_KEYS[key] then
            return
        end
        if key ~= "ESCAPE" then
            ConfirmBind(WithModifiers(key))
        end
        StopCapture()
    end)

    button:SetScript("OnHide", function(self)
        if self.capturing then
            StopCapture()
        end
    end)

    button.Refresh = function(self)
        if not self.capturing then
            self:SetText(GetBindingDisplay())
        end
    end
    return button
end

--------------------------------------------------------------------------------
-- Sector rows
--------------------------------------------------------------------------------

local function TypeOptions()
    local options = {}
    for _, slotType in ipairs(Actions.TYPES) do
        options[#options + 1] = { value = slotType, label = L["TYPE_" .. slotType] }
    end
    return options
end

local function CatalogOptions(catalog, slotType)
    local options = {}
    for _, entry in ipairs(catalog) do
        options[#options + 1] = { value = entry[1], label = Actions:GetValueLabel(slotType, entry[1]) }
    end
    table.sort(options, function(a, b)
        return a.label < b.label
    end)
    return options
end

local function ValueOptions(slotType)
    if slotType == "emote" then
        return CatalogOptions(Actions.EMOTES, "emote")
    elseif slotType == "voice" then
        return CatalogOptions(Actions.VOICES, "voice")
    elseif slotType == "language" then
        local options = { { value = Actions.LANGUAGE_CHOOSER, label = L["LANGUAGE_CHOOSE"] } }
        for _, language in ipairs(ns.Compat.GetKnownLanguages()) do
            options[#options + 1] = { value = language.id, label = language.name }
        end
        return options
    elseif slotType == "macro" then
        local options = {}
        for _, name in ipairs(ns.Compat.GetMacroNames()) do
            options[#options + 1] = { value = name, label = name }
        end
        if #options == 0 then
            options[1] = { value = "", label = L["MACRO_NONE"] }
        end
        return options
    end
    return {}
end

-- Slot types edited as free text, with the hint shown while empty.
local TEXT_PLACEHOLDERS = {
    custom = "CUSTOM_PLACEHOLDER",
    command = "COMMAND_PLACEHOLDER",
}

StaticPopupDialogs["ROLEPING_ICON"] = {
    text = "",
    button1 = OKAY,
    button2 = CANCEL,
    hasEditBox = true,
    editBoxWidth = 260,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    OnShow = function(self, slot)
        local editBox = self.GetEditBox and self:GetEditBox() or self.editBox
        editBox:SetText(slot.icon or "")
        editBox:HighlightText()
    end,
    OnAccept = function(self, slot)
        local editBox = self.GetEditBox and self:GetEditBox() or self.editBox
        local text = strtrim(editBox:GetText() or "")
        slot.icon = text ~= "" and text or nil
        Notify()
    end,
    EditBoxOnEnterPressed = function(editBox)
        local dialog = editBox:GetParent()
        StaticPopupDialogs["ROLEPING_ICON"].OnAccept(dialog, dialog.data)
        dialog:Hide()
    end,
    EditBoxOnEscapePressed = function(editBox)
        editBox:GetParent():Hide()
    end,
}

local function EditIcon(slot)
    StaticPopupDialogs["ROLEPING_ICON"].text = L["ICON_PROMPT"]
    StaticPopup_Show("ROLEPING_ICON", nil, nil, slot)
end

local function MoveSlot(index, offset)
    local slots = Database:GetSlots()
    local target = index + offset
    if target < 1 or target > #slots then
        return
    end
    slots[index], slots[target] = slots[target], slots[index]
    Notify()
end

local function RemoveSlot(index)
    local slots = Database:GetSlots()
    if #slots <= Database.MIN_SLOTS then
        ns:Print(L["SLOTS_MIN"], Database.MIN_SLOTS)
        return
    end
    table.remove(slots, index)
    Notify()
end

local function AddSlot()
    local slots = Database:GetSlots()
    if #slots >= Database.MAX_SLOTS then
        ns:Print(L["SLOTS_MAX"], Database.MAX_SLOTS)
        return
    end
    slots[#slots + 1] = { type = "emote", value = Actions:GetDefaultValue("emote") }
    Notify()
end

local function CreateArrowButton(parent, direction, onClick)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(22, 22)
    local prefix = "Interface\\Buttons\\UI-ScrollBar-Scroll" .. direction .. "Button-"
    button:SetNormalTexture(prefix .. "Up")
    button:SetPushedTexture(prefix .. "Down")
    button:SetDisabledTexture(prefix .. "Disabled")
    button:SetHighlightTexture(prefix .. "Highlight", "ADD")
    button:SetScript("OnClick", onClick)
    return button
end

local function CreateRow(parent, index)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(CONTENT_WIDTH, ROW_HEIGHT)
    row.index = index

    -- Rows past the current sector count exist but have no slot; the menu
    -- system still evaluates their dropdowns, so every accessor tolerates nil.
    local function Slot()
        return Database:GetSlots()[index]
    end

    local function SlotField(field)
        local slot = Slot()
        return slot and slot[field]
    end

    local function SetSlotField(field, value)
        local slot = Slot()
        if slot then
            slot[field] = value
            Notify()
        end
    end

    row.number = CreateText(row, "GameFontNormal")
    row.number:SetPoint("LEFT", 0, 0)
    row.number:SetWidth(20)
    row.number:SetText(index)

    row.iconButton = CreateFrame("Button", nil, row)
    row.iconButton:SetSize(24, 24)
    row.iconButton:SetPoint("LEFT", 22, 0)
    row.icon = row.iconButton:CreateTexture(nil, "ARTWORK")
    row.icon:SetAllPoints()
    row.iconButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    row.iconButton:SetScript("OnClick", function()
        local slot = Slot()
        if slot then
            EditIcon(slot)
        end
    end)
    row.iconButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L["ICON_TOOLTIP"], 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    row.iconButton:SetScript("OnLeave", GameTooltip_Hide)

    row.typeDropdown = CreateDropdown(row, 110, TypeOptions, function()
        return SlotField("type")
    end, function(value)
        local slot = Slot()
        if slot and slot.type ~= value then
            slot.type = value
            slot.value = Actions:GetDefaultValue(value)
            slot.icon = nil
            Notify()
        end
    end)
    row.typeDropdown:SetPoint("LEFT", 54, 0)

    row.valueDropdown = CreateDropdown(row, 170, function()
        return ValueOptions(SlotField("type"))
    end, function()
        return SlotField("value")
    end, function(value)
        SetSlotField("value", value)
    end)
    row.valueDropdown:SetPoint("LEFT", 172, 0)

    row.customEdit = CreateEditBox(row, 164, function(text)
        SetSlotField("value", text)
    end)
    row.customEdit:SetPoint("LEFT", 178, 0)
    row.customEdit:SetMaxLetters(255)

    row.labelEdit = CreateEditBox(row, 120, function(text)
        text = strtrim(text)
        SetSlotField("label", text ~= "" and text or nil)
    end)
    row.labelEdit:SetPoint("LEFT", 356, 0)
    row.labelEdit:SetMaxLetters(40)

    row.up = CreateArrowButton(row, "Up", function()
        MoveSlot(index, -1)
    end)
    row.up:SetPoint("LEFT", 484, 0)
    row.down = CreateArrowButton(row, "Down", function()
        MoveSlot(index, 1)
    end)
    row.down:SetPoint("LEFT", row.up, "RIGHT", 2, 0)

    row.remove = CreateFrame("Button", nil, row, "UIPanelCloseButtonNoScripts")
    row.remove:SetSize(24, 24)
    row.remove:SetPoint("LEFT", row.down, "RIGHT", 4, 0)
    row.remove:SetScript("OnClick", function()
        RemoveSlot(index)
    end)

    row.Refresh = function(self)
        local slot = Slot()
        local count = #Database:GetSlots()
        self.icon:SetTexture(Actions:GetIcon(slot))
        self.typeDropdown:GenerateMenu()
        -- Free text types are edited in a box, the rest pick from a list.
        local placeholder = TEXT_PLACEHOLDERS[slot.type]
        self.valueDropdown:SetShown(not placeholder)
        self.customEdit:SetShown(placeholder ~= nil)
        if placeholder then
            self.customEdit.placeholder:SetText(L[placeholder])
            SetEditBoxText(self.customEdit, slot.value)
        else
            self.valueDropdown:GenerateMenu()
        end
        self.labelEdit.placeholder:SetText(Actions:GetValueLabel(slot.type, slot.value))
        SetEditBoxText(self.labelEdit, slot.label)
        self.up:SetEnabled(index > 1)
        self.down:SetEnabled(index < count)
        self.remove:SetEnabled(count > Database.MIN_SLOTS)
    end
    return row
end

--------------------------------------------------------------------------------
-- Panel construction
--------------------------------------------------------------------------------

function Options:BuildPanel(panel)
    local widgets = {}
    self.widgets = widgets

    -- The content scrolls so twelve sectors fit on small screens.
    local scrollFrame = CreateFrame("ScrollFrame", nil, panel, "ScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", 0, -4)
    scrollFrame:SetPoint("BOTTOMRIGHT", -26, 4)
    local content = CreateFrame("Frame", nil, scrollFrame)
    content:SetSize(CONTENT_WIDTH + 32, 712)
    scrollFrame:SetScrollChild(content)

    local x = 16
    local title = CreateText(content, "GameFontNormalHuge")
    title:SetPoint("TOPLEFT", x, -12)
    title:SetText("|cffe6b422Role|rPing")

    local version = CreateText(content, "GameFontDisable")
    version:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 8, 2)
    version:SetText("v" .. (ns.Compat.GetAddOnMetadata("Version") or "?"))

    local subtitle = CreateText(content, "GameFontHighlightSmall", "OPTIONS_SUBTITLE")
    subtitle:SetPoint("TOPLEFT", x, -42)
    subtitle:SetWidth(CONTENT_WIDTH)
    subtitle:SetWordWrap(true)

    ------------------------------------------------------------------ Key
    local keyCaption = CreateText(content, "GameFontNormal", "OPT_KEY")
    keyCaption:SetPoint("TOPLEFT", x, -76)
    widgets.key = CreateKeyButton(content)
    widgets.key:SetPoint("TOPLEFT", x, -94)
    local keyHelp = CreateText(content, "GameFontDisableSmall", "OPT_KEY_HELP")
    keyHelp:SetPoint("LEFT", widgets.key, "RIGHT", 10, 0)
    keyHelp:SetWidth(240)
    keyHelp:SetWordWrap(true)

    widgets.test = CreateButton(content, 150, "OPT_TEST", function()
        ns.Wheel:Open(true)
    end)
    widgets.test:SetPoint("TOPLEFT", x + 450, -94)

    ------------------------------------------------------------------ Look
    local scaleCaption = CreateText(content, "GameFontNormal", "OPT_SCALE")
    scaleCaption:SetPoint("TOPLEFT", x, -130)
    local function ChangeScale(delta)
        local value = ns.Round(ns.Clamp(ns.settings.scale + delta, SCALE_MIN, SCALE_MAX), 1)
        ns.settings.scale = value
        Notify()
    end
    widgets.scaleDown = CreateButton(content, 26, nil, function()
        ChangeScale(-SCALE_STEP)
    end)
    widgets.scaleDown:SetText("-")
    widgets.scaleDown:SetPoint("TOPLEFT", x, -148)
    widgets.scaleValue = CreateText(content, "GameFontHighlight")
    widgets.scaleValue:SetPoint("LEFT", widgets.scaleDown, "RIGHT", 6, 0)
    widgets.scaleValue:SetWidth(44)
    widgets.scaleValue:SetJustifyH("CENTER")
    widgets.scaleUp = CreateButton(content, 26, nil, function()
        ChangeScale(SCALE_STEP)
    end)
    widgets.scaleUp:SetText("+")
    widgets.scaleUp:SetPoint("LEFT", widgets.scaleValue, "RIGHT", 6, 0)

    widgets.useTarget = CreateCheckbox(content, "OPT_USE_TARGET", function()
        return ns.settings.useTarget
    end, function(value)
        ns.settings.useTarget = value
        Notify()
    end)
    widgets.useTarget:SetPoint("TOPLEFT", x + 150, -128)

    widgets.showIcons = CreateCheckbox(content, "OPT_SHOW_ICONS", function()
        return ns.settings.showIcons
    end, function(value)
        ns.settings.showIcons = value
        Notify()
    end)
    widgets.showIcons:SetPoint("TOPLEFT", x + 150, -152)

    widgets.showLabels = CreateCheckbox(content, "OPT_SHOW_LABELS", function()
        return ns.settings.showLabels
    end, function(value)
        ns.settings.showLabels = value
        Notify()
    end)
    widgets.showLabels:SetPoint("TOPLEFT", x + 150, -176)

    widgets.showDetails = CreateCheckbox(content, "OPT_SHOW_DETAILS", function()
        return ns.settings.showDetails
    end, function(value)
        ns.settings.showDetails = value
        Notify()
    end)
    widgets.showDetails:SetPoint("TOPLEFT", x + 150, -224)

    widgets.rememberLanguage = CreateCheckbox(content, "OPT_REMEMBER_LANGUAGE", function()
        return ns.settings.rememberLanguage
    end, function(value)
        ns.settings.rememberLanguage = value
        Notify()
    end)
    widgets.rememberLanguage:SetPoint("TOPLEFT", x + 150, -200)

    local languageCaption = CreateText(content, "GameFontNormal", "OPT_LANGUAGE")
    languageCaption:SetPoint("TOPLEFT", x + 420, -130)
    widgets.language = CreateDropdown(content, 180, function()
        local options = {}
        for _, code in ipairs(ns.AVAILABLE_LOCALES) do
            options[#options + 1] = { value = code, label = L["LOCALE_" .. code] }
        end
        return options
    end, function()
        return ns.settings.locale
    end, function(value)
        ns.settings.locale = value
        ns:SetLocale(value)
    end)
    widgets.language:SetPoint("TOPLEFT", x + 420, -148)

    local lookCaption = CreateText(content, "GameFontNormal", "OPT_LOOK")
    lookCaption:SetPoint("TOPLEFT", x + 420, -182)
    widgets.look = CreateDropdown(content, 180, function()
        local options = {}
        for _, look in ipairs(ns.Theme.LOOK_ORDER) do
            options[#options + 1] = { value = look, label = L["LOOK_" .. look] }
        end
        return options
    end, function()
        return ns.Theme:GetLookName()
    end, function(value)
        ns.settings.look = value
        Notify()
    end)
    widgets.look:SetPoint("TOPLEFT", x + 420, -200)

    local openingCaption = CreateText(content, "GameFontNormal", "OPT_OPENING")
    openingCaption:SetPoint("TOPLEFT", x + 420, -234)
    widgets.opening = CreateDropdown(content, 180, function()
        local options = {}
        for _, opening in ipairs(ns.WheelMotion.OPENING_ORDER) do
            options[#options + 1] = { value = opening, label = L["OPENING_" .. opening] }
        end
        return options
    end, function()
        return ns.settings.opening
    end, function(value)
        ns.settings.opening = value
        Notify()
    end)
    widgets.opening:SetPoint("TOPLEFT", x + 420, -252)

    ------------------------------------------------------------------ Sectors
    local slotsCaption = CreateText(content, "GameFontNormal", "OPT_SLOTS")
    slotsCaption:SetPoint("TOPLEFT", x, -296)
    widgets.ownSlots = CreateCheckbox(content, "OPT_OWN_SLOTS", function()
        return Database:HasOwnSlots()
    end, function(value)
        Database:SetOwnSlots(value)
    end)
    widgets.ownSlots:SetPoint("TOPLEFT", x + 150, -284)
    local slotsHelp = CreateText(content, "GameFontDisableSmall", "OPT_SLOTS_HELP")
    slotsHelp:SetPoint("TOPLEFT", x, -312)
    slotsHelp:SetWidth(CONTENT_WIDTH)
    slotsHelp:SetWordWrap(true)

    local headers = {
        { "COLUMN_TYPE", 54 },
        { "COLUMN_ACTION", 172 },
        { "COLUMN_LABEL", 356 },
    }
    for _, header in ipairs(headers) do
        local text = CreateText(content, "GameFontHighlightSmall", header[1])
        text:SetPoint("TOPLEFT", x + header[2], -348)
    end

    widgets.rows = {}
    for i = 1, Database.MAX_SLOTS do
        local row = CreateRow(content, i)
        row:SetPoint("TOPLEFT", x, -362 - (i - 1) * ROW_HEIGHT)
        widgets.rows[i] = row
    end

    widgets.add = CreateButton(content, 150, "OPT_ADD_SLOT", AddSlot)
    widgets.reset = CreateButton(content, 150, "OPT_RESET", function()
        Database:Reset()
        ns:Print(L["RESET_DONE"])
    end)
end

function Options:Refresh()
    local widgets = self.widgets
    if not widgets then
        return
    end
    for _, entry in ipairs(localizedTexts) do
        entry[1]:SetText(L[entry[2]])
    end
    widgets.key:Refresh()
    widgets.scaleValue:SetText(("%d%%"):format(math.floor(ns.settings.scale * 100 + 0.5)))
    widgets.useTarget:Refresh()
    widgets.showIcons:Refresh()
    widgets.showLabels:Refresh()
    widgets.showDetails:Refresh()
    widgets.rememberLanguage:Refresh()
    widgets.ownSlots:Refresh()
    widgets.language:GenerateMenu()
    widgets.look:GenerateMenu()
    widgets.opening:GenerateMenu()

    local count = #Database:GetSlots()
    for i, row in ipairs(widgets.rows) do
        if i <= count then
            row:Show()
            row:Refresh()
        else
            row:Hide()
        end
    end

    local lastRow = widgets.rows[count]
    widgets.add:ClearAllPoints()
    widgets.add:SetPoint("TOPLEFT", lastRow, "BOTTOMLEFT", 22, -8)
    widgets.add:SetEnabled(count < Database.MAX_SLOTS)
    widgets.reset:ClearAllPoints()
    widgets.reset:SetPoint("LEFT", widgets.add, "RIGHT", 10, 0)
end

function Options:OnInitialize()
    local panel = CreateFrame("Frame")
    panel.name = ns.title
    panel:Hide()
    panel:SetScript("OnShow", function()
        if not self.widgets then
            self:BuildPanel(panel)
        end
        self:Refresh()
    end)
    self.panel = panel

    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, ns.title)
        Settings.RegisterAddOnCategory(category)
        self.category = category
    end

    local function RefreshIfShown()
        if panel:IsShown() then
            self:Refresh()
        end
    end
    ns:RegisterMessage(ns.MESSAGES.SETTINGS_CHANGED, RefreshIfShown)
    ns:RegisterMessage(ns.MESSAGES.LOCALE_CHANGED, RefreshIfShown)
    ns:RegisterEvent("UPDATE_BINDINGS", RefreshIfShown)
end

--- Opens the game settings on this addon's page.
function Options:Open()
    if self.category and Settings and Settings.OpenToCategory then
        local id = self.category.GetID and self.category:GetID() or self.category.ID
        Settings.OpenToCategory(id)
    end
end

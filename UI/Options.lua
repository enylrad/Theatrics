--[[----------------------------------------------------------------------------
    Theatrics - Options
    What the player can choose, in two places: a page in Options > AddOns of the
    game, which draws it with its own controls and gives it its button for the
    defaults, and a form beside the wheel in UI/Window.lua. Under the page is the
    one where the wheel is made, which UI/Window.lua fills.
------------------------------------------------------------------------------]]

local _, ns = ...

local Binding = ns.Binding
local Controls = ns.Controls
local Database = ns.Database
local Theme = ns.Theme
local L = ns.L

local Options = ns:NewModule("Options")

local PREFIX = "RolePing_" -- the game wants a name for each setting that no other addon has
local RELOAD = "ROLEPING_RELOAD"
local PERCENT = 100
-- Of the size of the wheel, in percent.
local SCALE_MIN, SCALE_MAX = ns.Round(Database.MIN_SCALE * PERCENT), ns.Round(Database.MAX_SCALE * PERCENT)
local SCALE_STEP = 10

-- Each one is kept in ns.settings by its name. One with `values` is chosen from a list, where the text of each value
-- starts with `prefix`. The size is chosen with a slider, and the others are checked or not.
local LOOKS = {
    { name = "scale", text = "OPT_SCALE", isPercent = true },
    { name = "look", text = "OPT_LOOK", values = Theme.LOOK_ORDER, prefix = "LOOK_" },
    { name = "opening", text = "OPT_OPENING", values = ns.WheelMotion.OPENING_ORDER, prefix = "OPENING_" },
    { name = "iconSet", text = "OPT_ICON_SET", values = ns.Actions.ICON_SETS, prefix = "ICON_SET_" },
    { name = "iconShape", text = "OPT_ICON_SHAPE", values = Theme.ICON_SHAPES, prefix = "ICON_SHAPE_" },
    { name = "showIcons", text = "OPT_SHOW_ICONS" },
    { name = "showLabels", text = "OPT_SHOW_LABELS" },
    { name = "showDetails", text = "OPT_SHOW_DETAILS" },
}
local CHAT = {
    { name = "useTarget", text = "OPT_USE_TARGET" },
    { name = "rememberLanguage", text = "OPT_REMEMBER_LANGUAGE" },
}
local LANGUAGE = { name = "locale", text = "OPT_LANGUAGE", values = ns.AVAILABLE_LOCALES, prefix = "LOCALE_" }

-- The form, whose lines are as wide as the one of a sector.
local FORM_WIDTH, CONTROL_WIDTH = 362, 164
local LINE_HEIGHT, HEADING_HEIGHT, GROUPS_GAP = 26, 22, 6
local SLIDER_HEIGHT, PERCENT_WIDTH = 20, 46
local CHECK_SIZE = 24
local TEXT_GAP = 4 -- between a text and its control

local function DescribePercent(value)
    return L["OPT_PERCENT"]:format(value)
end

local function DescribeKey()
    local key = Binding:GetKey()
    return key and Binding:GetKeyText(key) or L["KEY_NOT_BOUND"]
end

--- The rest of the addon changes its language at once, but the game keeps the names of the lines of this page as they
--- were given. To change them the interface has to load again, and a window of the game offers it.
local function OfferReload()
    if ns.activeLocale == Options.shownLocale then
        StaticPopup_Hide(RELOAD)
        return
    end
    StaticPopupDialogs[RELOAD] = {
        text = L["RELOAD_TEXT"],
        button1 = L["RELOAD_NOW"],
        button2 = L["RELOAD_LATER"],
        OnAccept = function()
            ReloadUI()
        end,
        timeout = 0, -- it does not go away by itself
        whileDead = true,
        hideOnEscape = true,
    }
    StaticPopup_Show(RELOAD)
end

--- Returns a value as the player sees it: the size is kept as a part of 1.
local function ToShown(option, kept)
    return option.isPercent and ns.Round(kept * PERCENT) or kept
end

local function GetShown(option)
    return ToShown(option, ns.settings[option.name])
end

--- Changes an option to a value as the player sees it.
local function Change(option, shown)
    if GetShown(option) == shown then
        return
    end
    ns.settings[option.name] = option.isPercent and shown / PERCENT or shown
    if option == LANGUAGE then
        ns:SetLocale(shown)
        OfferReload()
    else
        ns:SendMessage(ns.MESSAGES.SETTINGS_CHANGED)
    end
end

--------------------------------------------------------------------------------
-- The page of the game
--------------------------------------------------------------------------------

--- Returns what gives the game the choices of a list, in this order.
local function ListChoices(option)
    return function()
        local list = Settings.CreateControlTextContainer()
        for _, value in ipairs(option.values) do
            list:Add(value, L[option.prefix .. value])
        end
        return list:GetData()
    end
end

--- Adds the line of an option, with the control of the game that it needs.
local function AddOption(category, option)
    local default = ToShown(option, Database:GetDefault(option.name))
    local function Get()
        return GetShown(option)
    end
    local function Set(shown)
        Change(option, shown)
    end
    local variable = PREFIX .. option.name
    local setting = Settings.RegisterProxySetting(category, variable, type(default), L[option.text], default, Get, Set)
    if option.isPercent then
        local sizes = Settings.CreateSliderOptions(SCALE_MIN, SCALE_MAX, SCALE_STEP)
        sizes:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, DescribePercent)
        Settings.CreateSlider(category, setting, sizes)
    elseif option.values then
        Settings.CreateDropdown(category, setting, ListChoices(option))
    else
        Settings.CreateCheckbox(category, setting)
    end
end

local function AddHeading(layout, text)
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(text))
end

local function AddWheel(layout)
    AddHeading(layout, L["OPTIONS_WHEEL"])
    local function AskForKey()
        ns.KeyPrompt:Open()
    end
    local function ShowKey(button)
        button:SetText(DescribeKey())
    end
    local isFound, newTag = false, nil -- by the search of the options, and not marked as new
    layout:AddInitializer(
        CreateSettingsButtonInitializer(
            L["OPT_KEY"],
            DescribeKey,
            AskForKey,
            L["OPT_KEY_HELP"],
            isFound,
            newTag,
            ShowKey,
            "UPDATE_BINDINGS"
        )
    )
    local function OpenWheel()
        Options:OpenWheel()
    end
    layout:AddInitializer(
        CreateSettingsButtonInitializer(L["OPT_SECTORS"], L["OPT_SECTORS_OPEN"], OpenWheel, nil, isFound)
    )
end

function Options:OnLogin()
    self.shownLocale = ns.activeLocale
    local category, layout = Settings.RegisterVerticalLayoutCategory(ns.title)
    AddWheel(layout)
    AddHeading(layout, L["OPTIONS_LOOKS"])
    for _, option in ipairs(LOOKS) do
        AddOption(category, option)
    end
    AddHeading(layout, L["OPTIONS_CHAT"])
    for _, option in ipairs(CHAT) do
        AddOption(category, option)
    end
    local version = ns.Compat.GetAddOnMetadata("Version") -- to be named in a report of a fault
    AddHeading(layout, ("%s %s"):format(L["OPTIONS_ADDON"], version or ""))
    AddOption(category, LANGUAGE)

    self.wheelPage = Settings.RegisterCanvasLayoutSubcategory(category, ns.Window:CreatePage(), L["TAB_WHEEL"])
    Settings.RegisterAddOnCategory(category)
end

--- Opens the options of the game on the page where the wheel is made.
function Options:OpenWheel()
    Settings.OpenToCategory(self.wheelPage:GetID())
end

--------------------------------------------------------------------------------
-- The form beside the wheel
--------------------------------------------------------------------------------

local Form = {}
Form.__index = Form

--- Changes an option from the form, and tells the page of the game, which may be on the screen too.
local function ChangeFromForm(option, shown)
    Change(option, shown)
    Settings.NotifyUpdate(PREFIX .. option.name)
end

--- Each of these creates the control of an option in its line, and returns what shows the value of now in it.
local function CreateSlider(line, option)
    local slider = CreateFrame("Frame", nil, line, "MinimalSliderWithSteppersTemplate")
    slider:SetSize(CONTROL_WIDTH - PERCENT_WIDTH, SLIDER_HEIGHT)
    slider:SetPoint("LEFT", line, "RIGHT", -CONTROL_WIDTH, 0)
    slider:Init(GetShown(option), SCALE_MIN, SCALE_MAX, (SCALE_MAX - SCALE_MIN) / SCALE_STEP, {
        [MinimalSliderWithSteppersMixin.Label.Right] = DescribePercent,
    })
    slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, shown)
        ChangeFromForm(option, ns.Round(shown))
    end, slider)
    return slider, function()
        slider:SetValue(GetShown(option))
    end
end

local function CreateDropdown(line, option)
    local dropdown = CreateFrame("DropdownButton", nil, line, "WowStyle1DropdownTemplate")
    dropdown:SetWidth(CONTROL_WIDTH)
    dropdown:SetPoint("RIGHT")
    local function IsChosen(value)
        return GetShown(option) == value
    end
    local function Choose(value)
        ChangeFromForm(option, value)
    end
    dropdown:SetupMenu(function(_, menu)
        for _, value in ipairs(option.values) do
            menu:CreateRadio(L[option.prefix .. value], IsChosen, Choose, value)
        end
    end)
    return dropdown,
        function()
            -- While something is chosen in its menu, the game writes it, and making the menu again would take it away.
            if not dropdown:IsMenuOpen() then
                dropdown:GenerateMenu()
            end
        end
end

local function CreateCheck(line, option)
    local check = CreateFrame("CheckButton", nil, line, "UICheckButtonTemplate")
    check:SetSize(CHECK_SIZE, CHECK_SIZE)
    check:SetPoint("LEFT", line, "RIGHT", -CONTROL_WIDTH, 0)
    check:SetScript("OnClick", function()
        ChangeFromForm(option, check:GetChecked() == true)
    end)
    return check, function()
        check:SetChecked(GetShown(option))
    end
end

local function CreateKey(line)
    local button = Controls.CreateButton(line, function()
        ns.KeyPrompt:Open()
    end)
    button:SetPoint("LEFT", line, "RIGHT", -CONTROL_WIDTH, 0)
    return button, function()
        Controls.SetButtonText(button, DescribeKey())
    end
end

--- Adds a line under the ones that there are, and returns it.
function Form:AddLine(textKey, height, font, color)
    local frame = CreateFrame("Frame", nil, self.frame)
    frame:SetSize(FORM_WIDTH, height)
    frame:SetPoint("TOPLEFT", 0, -self.height)
    self.height = self.height + height
    local text = Controls.CreateText(frame, font, color)
    text:SetPoint("LEFT")
    local line = { frame = frame, text = text, textKey = textKey }
    self.lines[#self.lines + 1] = line
    return line
end

function Form:AddHeading(textKey)
    self:AddLine(textKey, HEADING_HEIGHT, "GameFontNormal", Theme.GOLD)
end

--- @param create function one of the above
function Form:AddControl(textKey, create, option)
    local line = self:AddLine(textKey, LINE_HEIGHT, "GameFontHighlight", Theme.WHITE)
    line.control, line.showValue = create(line.frame, option)
    line.text:SetPoint("RIGHT", line.frame, "RIGHT", -CONTROL_WIDTH - TEXT_GAP, 0)
    line.text:SetJustifyH("LEFT")
    line.text:SetWordWrap(false)
end

function Form:AddOption(option)
    local create = option.isPercent and CreateSlider or option.values and CreateDropdown or CreateCheck
    self:AddControl(option.text, create, option)
end

function Form:Refresh()
    for _, line in ipairs(self.lines) do
        line.text:SetText(L[line.textKey])
        if line.showValue then
            line.showValue()
        end
    end
end

--- Creates the form. Whoever creates it puts it in its place.
function Options.CreateForm(parent)
    local self = setmetatable({ lines = {}, height = 0 }, Form)
    self.frame = CreateFrame("Frame", nil, parent)
    self:AddHeading("OPTIONS_WHEEL")
    self:AddControl("OPT_KEY", CreateKey)
    for _, option in ipairs(LOOKS) do
        self:AddOption(option)
    end
    self.height = self.height + GROUPS_GAP
    self:AddHeading("OPTIONS_CHAT_LANGUAGE")
    for _, option in ipairs(CHAT) do
        self:AddOption(option)
    end
    self:AddOption(LANGUAGE)
    self.frame:SetSize(FORM_WIDTH, self.height)
    return self
end

--[[----------------------------------------------------------------------------
    RolePing - The page of the options
    In Options > AddOns of the game, which draws it with its own controls and
    gives it its button for the defaults. Under it is the page where the wheel is
    made, which UI/Window.lua fills.
------------------------------------------------------------------------------]]

local _, ns = ...

local Binding = ns.Binding
local Database = ns.Database
local Theme = ns.Theme
local L = ns.L

local Options = ns:NewModule("Options")

local PREFIX = "RolePing_" -- the game wants a name for each setting that no other addon has
local RELOAD = "ROLEPING_RELOAD"
local PERCENT = 100
local SCALE_MIN, SCALE_MAX, SCALE_STEP = 60, 160, 10 -- of the size of the wheel, in percent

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
    self.category = category
end

--- Opens the options of the game on the page where the wheel is made.
function Options:OpenWheel()
    Settings.OpenToCategory(self.wheelPage:GetID())
end

--- Opens the options of the game on this page.
function Options:Open()
    Settings.OpenToCategory(self.category:GetID())
end

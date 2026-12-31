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

local function DescribePercent(value)
    return L["OPT_PERCENT"]:format(value)
end

local function DescribeKey()
    local key = Binding:GetKey()
    return key and Binding:GetKeyText(key) or L["KEY_NOT_BOUND"]
end

--- Returns what gives the game the choices of a list, in this order.
--- @param prefix string what the names of their texts start with
local function ListChoices(values, prefix)
    return function()
        local list = Settings.CreateControlTextContainer()
        for _, value in ipairs(values) do
            list:Add(value, L[prefix .. value])
        end
        return list:GetData()
    end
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

--- Makes the setting of the game that reads and changes one of the addon.
local function Register(category, name, text, default, get, set)
    return Settings.RegisterProxySetting(category, PREFIX .. name, type(default), text, default, get, set)
end

--- The same for one that is kept in ns.settings as the game shows it.
local function RegisterOption(category, name, textKey)
    return Register(category, name, L[textKey], Database:GetDefault(name), function()
        return ns.settings[name]
    end, function(value)
        ns.settings[name] = value
        ns:SendMessage(ns.MESSAGES.SETTINGS_CHANGED)
    end)
end

local function AddWheel(_, layout)
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L["OPTIONS_WHEEL"]))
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

local function AddLooks(category, layout)
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L["OPTIONS_LOOKS"]))
    local sizes = Settings.CreateSliderOptions(SCALE_MIN, SCALE_MAX, SCALE_STEP)
    sizes:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, DescribePercent)
    local size = Register(category, "scale", L["OPT_SCALE"], Database:GetDefault("scale") * PERCENT, function()
        return ns.Round(ns.settings.scale * PERCENT)
    end, function(value)
        ns.settings.scale = value / PERCENT
        ns:SendMessage(ns.MESSAGES.SETTINGS_CHANGED)
    end)
    Settings.CreateSlider(category, size, sizes)

    local look = RegisterOption(category, "look", "OPT_LOOK")
    Settings.CreateDropdown(category, look, ListChoices(Theme.LOOK_ORDER, "LOOK_"))
    local opening = RegisterOption(category, "opening", "OPT_OPENING")
    Settings.CreateDropdown(category, opening, ListChoices(ns.WheelMotion.OPENING_ORDER, "OPENING_"))
    local iconSet = RegisterOption(category, "iconSet", "OPT_ICON_SET")
    Settings.CreateDropdown(category, iconSet, ListChoices(ns.Actions.ICON_SETS, "ICON_SET_"))
    local iconShape = RegisterOption(category, "iconShape", "OPT_ICON_SHAPE")
    Settings.CreateDropdown(category, iconShape, ListChoices(Theme.ICON_SHAPES, "ICON_SHAPE_"))
    Settings.CreateCheckbox(category, RegisterOption(category, "showIcons", "OPT_SHOW_ICONS"))
    Settings.CreateCheckbox(category, RegisterOption(category, "showLabels", "OPT_SHOW_LABELS"))
    Settings.CreateCheckbox(category, RegisterOption(category, "showDetails", "OPT_SHOW_DETAILS"))
end

local function AddChat(category, layout)
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L["OPTIONS_CHAT"]))
    Settings.CreateCheckbox(category, RegisterOption(category, "useTarget", "OPT_USE_TARGET"))
    Settings.CreateCheckbox(category, RegisterOption(category, "rememberLanguage", "OPT_REMEMBER_LANGUAGE"))
end

local function AddLanguage(category, layout)
    local version = ns.Compat.GetAddOnMetadata("Version") -- to be named in a report of a fault
    local heading = ("%s %s"):format(L["OPTIONS_ADDON"], version or "")
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(heading))
    local language = Register(category, "locale", L["OPT_LANGUAGE"], Database:GetDefault("locale"), function()
        return ns.settings.locale
    end, function(value)
        ns.settings.locale = value
        ns:SetLocale(value)
        OfferReload()
    end)
    Settings.CreateDropdown(category, language, ListChoices(ns.AVAILABLE_LOCALES, "LOCALE_"))
end

function Options:OnLogin()
    self.shownLocale = ns.activeLocale
    local category, layout = Settings.RegisterVerticalLayoutCategory(ns.title)
    for _, add in ipairs({ AddWheel, AddLooks, AddChat, AddLanguage }) do
        add(category, layout)
    end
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

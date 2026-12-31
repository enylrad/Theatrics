-- luacheck configuration: https://luacheck.readthedocs.io/en/stable/config.html
-- Run it with tools/bin/luacheck.exe (installed by tools/setup.ps1) or `npm run lint`.
std = "lua51"
max_line_length = 120

exclude_files = { ".release/", "node_modules/" }

ignore = {
    -- A method that does not use its object still takes it, so that it is called like the others.
    "212/self",
}

-- Globals the addon defines or changes: the slash commands, the names that Bindings.xml and the TOC ask for, and the
-- tables of the game it adds entries to.
globals = {
    "BINDING_HEADER_ROLEPING",
    "RolePing_OnAddonCompartmentClick",
    "RolePing_OnWheelKey",
    "SLASH_ROLEPING1",
    "SLASH_ROLEPING2",
    "SLASH_ROLEPING3",
    "SlashCmdList",
    "StaticPopupDialogs",
}

-- What the addon reads from the game. A name that is not here is a typo or a global by accident: add an API to
-- this list in the commit that starts using it, in alphabetical order.
read_globals = {
    "CANCEL", "C_AddOns", "C_ChatInfo", "C_EventUtils", "C_Texture", "C_Timer", "CreateAndInitFromMixin", "CreateColor",
    "CreateDataProvider", "CreateFrame", "CreateIndexRangeDataProvider", "CreateScrollBoxListGridView",
    "CreateSettingsButtonInitializer", "CreateSettingsListSectionHeaderInitializer", "DEFAULT_CHAT_FRAME",
    "GameTooltip", "GameTooltip_Hide", "GetBindingAction", "GetBindingKey", "GetBindingText", "GetBuildInfo",
    "GetCurrentBindingSet", "GetCursorPosition", "GetDefaultLanguage", "GetFileIDFromPath", "GetLanguageByIndex",
    "GetLocale", "GetMacroInfo", "GetNumLanguages", "GetNumMacros", "GetTime", "IconDataProviderExtraType",
    "IconDataProviderMixin", "InCombatLockdown", "IsAltKeyDown", "IsControlKeyDown", "IsInInstance", "IsShiftKeyDown",
    "MinimalSliderWithSteppersMixin", "NO", "NUM_CHAT_WINDOWS", "ReloadUI", "SaveBindings", "ScrollBoxConstants",
    "ScrollUtil", "SetBinding", "Settings", "StaticPopup_Hide", "StaticPopup_Show", "UIParent", "UISpecialFrames",
    "UnitName", "WOW_PROJECT_ID", "WOW_PROJECT_MAINLINE", "YES", "geterrorhandler", "issecretvalue", "strtrim",
    "tinsert", "wipe",
}

-- Translated texts are one string per line, however long.
files["Locales/"] = { max_line_length = false }

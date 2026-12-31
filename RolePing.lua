--[[----------------------------------------------------------------------------
    Theatrics - Bootstrap
    Loaded last. Wires the saved variables, the module lifecycle, the slash
    commands and the addon compartment entry together.
------------------------------------------------------------------------------]]

local ADDON_NAME, ns = ...

-- Texts shown in the game's key bindings menu.
BINDING_HEADER_ROLEPING = ns.title

local function RefreshBindingNames()
    _G.BINDING_NAME_ROLEPING_WHEEL = ns.L["BINDING_WHEEL"]
end
RefreshBindingNames()
ns:RegisterMessage(ns.MESSAGES.LOCALE_CHANGED, RefreshBindingNames)

ns:RegisterEvent("ADDON_LOADED", function(_, loadedName)
    if loadedName ~= ADDON_NAME then
        return
    end
    ns:CallModules("OnInitialize")
end)

ns:RegisterEvent("PLAYER_LOGIN", function()
    ns:CallModules("OnLogin")
end)

--------------------------------------------------------------------------------
-- Slash commands
--------------------------------------------------------------------------------

local function PrintHelp()
    local L = ns.L
    ns:Print(L["HELP_HEADER"])
    for _, line in ipairs({ "HELP_WHEEL", "HELP_OPTIONS", "HELP_OPEN", "HELP_RESET", "HELP_HELP" }) do
        DEFAULT_CHAT_FRAME:AddMessage("  " .. L[line])
    end
end

SLASH_ROLEPING1 = "/theatrics"
SLASH_ROLEPING2 = "/rp"
SLASH_ROLEPING3 = "/roleping" -- its name until 0.2.1
SlashCmdList.ROLEPING = function(input)
    local command = strtrim(input or ""):lower()
    if command == "" then
        ns.Window:Open()
    elseif command == "options" or command == "config" then
        ns.Window:OpenOptions()
    elseif command == "open" then
        ns.Wheel:Open(true)
    elseif command == "reset" then
        ns.Database:Reset()
        ns:Print(ns.L["RESET_DONE"])
    else
        PrintHelp()
    end
end

--------------------------------------------------------------------------------
-- Addon compartment (minimap addons menu)
--------------------------------------------------------------------------------

function RolePing_OnAddonCompartmentClick()
    ns.Window:Open()
end

--[[----------------------------------------------------------------------------
    Theatrics - Compatibility layer
    Hides the API differences between game flavors behind a small interface.

    Supported flavors:
      retail   Midnight and later (mainline client, 12.x)
      forever  WoW: Forever ("Camelot"): runs the mainline UI and API but
               reports a 1.x build and the mainline WOW_PROJECT_ID

    Rule of thumb: always probe for an API instead of branching on the flavor.
------------------------------------------------------------------------------]]

local ADDON_NAME, ns = ...

local Compat = {}
ns.Compat = Compat

--------------------------------------------------------------------------------
-- Flavor detection
--------------------------------------------------------------------------------

local _, _, _, interfaceVersion = GetBuildInfo()
Compat.interfaceVersion = interfaceVersion or 0

local function DetectFlavor()
    local projectID = WOW_PROJECT_ID
    local foreverID = _G.WOW_PROJECT_CAMELOT or _G.WOW_PROJECT_FOREVER
    if foreverID and projectID == foreverID then
        return "forever"
    end
    if projectID == WOW_PROJECT_MAINLINE and Compat.interfaceVersion < 20000 then
        -- Forever shares the mainline project id but ships a 1.x build.
        return "forever"
    end
    return "retail"
end

Compat.flavor = DetectFlavor()

--------------------------------------------------------------------------------
-- API shims
--------------------------------------------------------------------------------

--- Reads a TOC metadata field of this addon.
function Compat.GetAddOnMetadata(field)
    local getter = (C_AddOns and C_AddOns.GetAddOnMetadata) or _G.GetAddOnMetadata
    return getter and getter(ADDON_NAME, field)
end

-- Midnight moved the emote and chat functions into C_ChatInfo.
local performEmote = (C_ChatInfo and C_ChatInfo.PerformEmote) or _G.DoEmote
local sendChatMessage = (C_ChatInfo and C_ChatInfo.SendChatMessage) or _G.SendChatMessage

--- Performs an emote token (DANCE, BOW, HELLO...). Returns false on failure.
--- @param token string
--- @param target string|nil unit or "none" to ignore the current target
function Compat.PerformEmote(token, target)
    if not performEmote then
        return false
    end
    return (pcall(performEmote, token, target))
end

--- Sends a chat message. Returns false when the client refused it.
function Compat.SendChatMessage(text, chatType, languageID)
    if not sendChatMessage then
        return false
    end
    return (pcall(sendChatMessage, text, chatType, languageID))
end

--------------------------------------------------------------------------------
-- Chat commands and macros
--------------------------------------------------------------------------------

-- Midnight moved the edit box send function into a mixin.
local function GetSendText()
    local mixin = _G.ChatFrameEditBoxBaseMixin
    return (mixin and mixin.SendText) or _G.ChatEdit_SendText
end

--- Returns the slash command of a line ("/cast" for "/cast Fireball").
function Compat.GetSlashCommand(line)
    return line:match("^(/[^%s]+)")
end

--- Returns true when a slash command can only run from a secure button
--- (/cast, /use, /target...). Addon code is not allowed to run those.
function Compat.IsSecureCommand(command)
    return command ~= nil and _G.IsSecureCmd ~= nil and _G.IsSecureCmd(command) == true
end

--- Runs one line exactly as if it was typed in the chat box: slash commands,
--- emotes and plain text (sent to the current chat type and language).
--- Returns false, reason when the line was not run ("secure" or "failed").
function Compat.RunChatLine(line)
    if Compat.IsSecureCommand(Compat.GetSlashCommand(line)) then
        return false, "secure"
    end
    local editBox = _G.ChatFrame1EditBox or (DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox)
    local sendText = GetSendText()
    if not (editBox and sendText) then
        return false, "failed"
    end
    -- Borrow the edit box without losing what the player was typing.
    local previous = editBox:GetText()
    editBox:SetText(line)
    local ok = pcall(sendText, editBox, 0)
    editBox:SetText(previous or "")
    if not ok then
        return false, "failed"
    end
    return true
end

--- Returns the body and icon of a macro by name, or nil when it does not exist.
function Compat.GetMacro(name)
    if not name or name == "" or not GetMacroInfo then
        return nil
    end
    local _, icon, body = GetMacroInfo(name)
    return body, icon
end

--- Returns the names of the account and character macros, in that order.
function Compat.GetMacroNames()
    local names = {}
    if not GetNumMacros then
        return names
    end
    local accountCount, characterCount = GetNumMacros()
    local accountMax = _G.MAX_ACCOUNT_MACROS or 120
    local function Add(index)
        local name = GetMacroInfo(index)
        if name then
            names[#names + 1] = name
        end
    end
    for i = 1, accountCount do
        Add(i)
    end
    for i = 1, characterCount do
        Add(accountMax + i)
    end
    return names
end

--- Returns true while the player is in combat.
function Compat.InCombat()
    return InCombatLockdown() == true
end

--- Returns true inside a dungeon, raid or scenario while in combat, where the
--- client may lock chat down during encounters.
function Compat.InRestrictedCombat()
    if not InCombatLockdown() then
        return false
    end
    local inInstance, instanceType = IsInInstance()
    return inInstance and instanceType ~= "none"
end

--------------------------------------------------------------------------------
-- Chat languages
--------------------------------------------------------------------------------

--- Returns the languages the character can speak as a list of { id, name }.
function Compat.GetKnownLanguages()
    local languages = {}
    local count = GetNumLanguages and GetNumLanguages() or 0
    for i = 1, count do
        local name, id = GetLanguageByIndex(i)
        if name and id then
            languages[#languages + 1] = { id = id, name = name }
        end
    end
    return languages
end

--- Returns the chat edit boxes whose language must be kept in sync.
local function ForEachEditBox(callback)
    local count = NUM_CHAT_WINDOWS or 10
    for i = 1, count do
        local editBox = _G["ChatFrame" .. i .. "EditBox"]
        if editBox then
            callback(editBox)
        end
    end
end

--- Returns the id of the language currently used by the chat.
function Compat.GetChatLanguageID()
    local editBox = _G.ChatFrame1EditBox
    local id = editBox and editBox.languageID
    if not id and GetDefaultLanguage then
        local _, defaultID = GetDefaultLanguage()
        id = defaultID
    end
    return id
end

--- Makes every chat edit box speak the given language.
function Compat.SetChatLanguage(id, name)
    ForEachEditBox(function(editBox)
        editBox.languageID = id
        editBox.language = name
    end)
end

--[[----------------------------------------------------------------------------
    RolePing - Chat languages
    Sets the language the character speaks and remembers it between sessions.

    The client does not save the chat language: it falls back to the default
    language on login, on /reload and sometimes after a loading screen. The
    last language is kept per character in RolePingCharDB and restored then.

    totalRP3 manages the chat language too. When it is loaded its API is used
    to set the language, so both addons agree on the saved one, and the
    restore is left to it when its "remember last language" option is on.
------------------------------------------------------------------------------]]

local _, ns = ...

local Languages = ns:NewModule("Languages")
local Compat = ns.Compat
local L = ns.L

local RESTORE_DELAY = 1 -- seconds after entering the world, once chat is ready
local TRP3_REMEMBER_KEY = "chat_language_remember_last_used"

--------------------------------------------------------------------------------
-- totalRP3 integration
--------------------------------------------------------------------------------

--- Returns the totalRP3 languages API when it is loaded.
local function GetTotalRP3Languages()
    local addon = _G.AddOn_TotalRP3
    local languages = addon and addon.Languages
    if languages and languages.setLanguageByID then
        return languages
    end
end

--- Returns true when totalRP3 already restores the last language on login.
local function TotalRP3RemembersLanguage()
    local api = _G.TRP3_API
    if not (api and api.configuration and api.configuration.getValue) then
        return false
    end
    local ok, value = pcall(api.configuration.getValue, TRP3_REMEMBER_KEY)
    return ok and value == true
end

--------------------------------------------------------------------------------
-- Queries
--------------------------------------------------------------------------------

--- Returns the name of a language the character speaks, or nil.
function Languages:GetName(id)
    for _, language in ipairs(Compat.GetKnownLanguages()) do
        if language.id == id then
            return language.name
        end
    end
end

--- Returns the id and name of the language currently used by the chat.
function Languages:GetCurrent()
    local id = Compat.GetChatLanguageID()
    return id, self:GetName(id)
end

--------------------------------------------------------------------------------
-- Changing the language
--------------------------------------------------------------------------------

--- Makes the chat speak a language. Returns true on success.
--- @param id number language id
--- @param silent boolean|nil skip the chat confirmation
function Languages:Set(id, silent)
    local name = self:GetName(id)
    if not name then
        if not silent then
            ns:Print(L["LANGUAGE_NOT_KNOWN"])
        end
        return false
    end
    if Compat.InRestrictedCombat() then
        -- Touching the chat language during encounters risks locking chat down.
        if not silent then
            ns:Print(L["LANGUAGE_COMBAT"])
        end
        return false
    end

    local totalRP3 = GetTotalRP3Languages()
    if not (totalRP3 and pcall(totalRP3.setLanguageByID, id)) then
        Compat.SetChatLanguage(id, name)
    end
    self:Remember(id)

    if not silent then
        ns:Print(L["LANGUAGE_SET"], name)
    end
    return true
end

--- Stores the language of this character for the next session.
function Languages:Remember(id)
    if self.charDB and id then
        self.charDB.languageID = id
    end
end

--- Restores the saved language when the client has reset it.
function Languages:Restore()
    if not ns.settings.rememberLanguage or TotalRP3RemembersLanguage() then
        return
    end
    local saved = self.charDB and self.charDB.languageID
    if not saved or saved == Compat.GetChatLanguageID() then
        return
    end
    -- A language the character no longer speaks is simply left alone.
    if self:GetName(saved) then
        self:Set(saved, true)
    end
end

--------------------------------------------------------------------------------
-- Lifecycle
--------------------------------------------------------------------------------

function Languages:OnInitialize()
    if type(_G.RolePingCharDB) ~= "table" then
        _G.RolePingCharDB = {}
    end
    self.charDB = _G.RolePingCharDB

    local function Restore()
        self:Restore()
    end

    ns:RegisterEvent("PLAYER_ENTERING_WORLD", function()
        C_Timer.After(RESTORE_DELAY, Restore)
    end)
    ns:RegisterEvent("LOADING_SCREEN_DISABLED", Restore)
    ns:RegisterEvent("LANGUAGE_LIST_CHANGED", Restore)

    -- Also catches languages picked outside the addon (chat menu, other addons).
    ns:RegisterEvent("PLAYER_LOGOUT", function()
        if ns.settings.rememberLanguage then
            self:Remember(Compat.GetChatLanguageID())
        end
    end)
end

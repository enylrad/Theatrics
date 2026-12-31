--[[----------------------------------------------------------------------------
    The game, as far as Core/ can see it: made-up answers for its API, and events
    and timers that a test sets off.

    A test changes the fields of `game` and then does what the player would do.
    An API that is not here is nil: add it when Core/ starts using it. The order
    of the events of a real client is not in it.

    Every test runs once as each of FLAVORS, which holds what Core/ sees differ
    between them.
------------------------------------------------------------------------------]]

local MAINLINE_PROJECT = 1

local FLAVORS = {
    Retail = {
        interface = 120100,
        name = "retail",
        -- Art that only the other one has.
        missingAtlases = { ["UI-Character-Info-General-BG"] = true, ["UI-Character-Info-ScrollLine"] = true },
    },
    -- It says it is the mainline project, with a build of 1.x.
    Forever = { interface = 16001, name = "forever", missingAtlases = {} },
}
local flavor = assert(FLAVORS[...], "unknown flavor")

local COMMON = { id = 7, name = "Common" }
local DWARVISH = { id = 6, name = "Dwarvish" }

local game = {
    flavor = flavor.name,
    locale = "enUS",
    chat = {}, -- lines printed in the chat
    languages = { COMMON, DWARVISH }, -- the ones the character speaks, the default one first
    emotes = {}, -- what was performed: { token, target }
    said = {}, -- what was sent to the chat: { text, chatType }
    typed = {}, -- lines run through the edit box
    macros = {}, -- of the account: { name, icon, body }
    bindings = {}, -- the command of each key
    savedBindings = 0, -- how many times they were saved
    inCombat = false,
    instanceType = "none",
    target = nil, -- the name of the target
    SECRET = "secret", -- stands for a secret value, such as the name of a target during an encounter
    missingTextures = {}, -- true for each path that the client does not have
}

--------------------------------------------------------------------------------
-- Events and timers
--------------------------------------------------------------------------------

local errors = {}

--- What the addon hands its errors to. A test fails if one is left here.
function _G.geterrorhandler()
    return function(problem)
        errors[#errors + 1] = tostring(problem)
    end
end

--- Returns the errors the addon reported, and forgets them.
function game.takeErrors()
    local taken = errors
    errors = {}
    return taken
end

--- The one of the game hands its arguments to the function, unlike the one of Lua 5.1.
local callProtected = xpcall
function _G.xpcall(run, onError, ...)
    local count, arguments = select("#", ...), { ... }
    return callProtected(function()
        return run(unpack(arguments, 1, count))
    end, onError)
end

local frames, timers = {}, {}

--- Sends an event to every frame that registered it.
function game.fire(event, ...)
    for _, frame in ipairs(frames) do
        if frame.events[event] and frame.onEvent then
            frame.onEvent(frame, event, ...)
        end
    end
end

--- Calls everything that waits for its moment, whatever that is.
function game.runTimers()
    local due = timers
    timers = {}
    for _, callback in ipairs(due) do
        callback()
    end
end

function _G.CreateFrame()
    local frame = { events = {} }
    function frame:RegisterEvent(event)
        self.events[event] = true
    end
    function frame:SetScript(script, handler)
        if script == "OnEvent" then
            self.onEvent = handler
        end
    end
    frames[#frames + 1] = frame
    return frame
end

_G.C_Timer = {
    After = function(_, callback)
        timers[#timers + 1] = callback
    end,
}

_G.C_EventUtils = {
    IsEventValid = function()
        return true
    end,
}

--------------------------------------------------------------------------------
-- Client
--------------------------------------------------------------------------------

_G.WOW_PROJECT_MAINLINE = MAINLINE_PROJECT
_G.WOW_PROJECT_ID = MAINLINE_PROJECT

function _G.GetBuildInfo()
    return "1.0.0", "1", "Jan 1 2026", flavor.interface
end

function _G.GetLocale()
    return game.locale
end

function _G.strtrim(text)
    return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

function _G.wipe(list)
    for key in pairs(list) do
        list[key] = nil
    end
    return list
end

function _G.GetFileIDFromPath(path)
    return not game.missingTextures[path] and 1 or nil
end

function _G.InCombatLockdown()
    return game.inCombat
end

function _G.IsInInstance()
    return game.instanceType ~= "none", game.instanceType
end

function _G.issecretvalue(value)
    return value == game.SECRET
end

function _G.UnitName(unit)
    if unit == "player" then
        return "Elowen"
    end
    return unit == "target" and game.target or nil
end

--------------------------------------------------------------------------------
-- Chat, emotes and macros
--------------------------------------------------------------------------------

_G.SlashCmdList = {}
_G.DEFAULT_CHAT_FRAME = {
    AddMessage = function(_, text)
        game.chat[#game.chat + 1] = text
    end,
}

_G.C_ChatInfo = {
    PerformEmote = function(token, target)
        game.emotes[#game.emotes + 1] = { token = token, target = target }
    end,
    SendChatMessage = function(text, chatType)
        game.said[#game.said + 1] = { text = text, chatType = chatType }
    end,
}

_G.NUM_CHAT_WINDOWS = 2

--- The edit box of a chat window, with the language that it speaks.
local function CreateEditBox()
    local editBox = { text = "", languageID = game.languages[1].id }
    function editBox:SetText(text)
        self.text = text
    end
    function editBox:GetText()
        return self.text
    end
    return editBox
end
_G.ChatFrame1EditBox = CreateEditBox()
_G.ChatFrame2EditBox = CreateEditBox()

_G.ChatFrameEditBoxBaseMixin = {
    SendText = function(editBox)
        game.typed[#game.typed + 1] = editBox:GetText()
        editBox:SetText("")
    end,
}

local SECURE_COMMANDS = { ["/cast"] = true, ["/use"] = true }

function _G.IsSecureCmd(command)
    return SECURE_COMMANDS[command] == true
end

function _G.GetNumMacros()
    return #game.macros, 0
end

function _G.GetMacroInfo(nameOrIndex)
    for i, macro in ipairs(game.macros) do
        if i == nameOrIndex or macro.name == nameOrIndex then
            return macro.name, macro.icon, macro.body
        end
    end
end

function _G.GetNumLanguages()
    return #game.languages
end

function _G.GetLanguageByIndex(index)
    local language = game.languages[index]
    return language.name, language.id
end

function _G.GetDefaultLanguage()
    return game.languages[1].name, game.languages[1].id
end

--------------------------------------------------------------------------------
-- What the TOC says
--------------------------------------------------------------------------------

_G.C_Texture = {
    GetAtlasInfo = function(name)
        return not flavor.missingAtlases[name] and {} or nil
    end,
}

_G.C_AddOns = {
    GetAddOnMetadata = function(addon, field)
        assert(addon == "RolePing", "an addon asks for its own data")
        return field == "Version" and "4.5.6" or nil
    end,
}

--------------------------------------------------------------------------------
-- Key bindings
--------------------------------------------------------------------------------

function _G.GetBindingAction(key)
    return game.bindings[key] or ""
end

function _G.GetBindingKey(command)
    local keys = {}
    for key, bound in pairs(game.bindings) do
        if bound == command then
            keys[#keys + 1] = key
        end
    end
    table.sort(keys)
    return unpack(keys)
end

function _G.SetBinding(key, command)
    game.bindings[key] = command
end

function _G.GetCurrentBindingSet()
    return 1
end

function _G.SaveBindings()
    game.savedBindings = game.savedBindings + 1
end

return game

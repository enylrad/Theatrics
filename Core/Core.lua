--[[----------------------------------------------------------------------------
    Theatrics - Core
    Addon namespace, event dispatching, internal message bus and shared helpers.

    Every other file receives the same private namespace table (`ns`) through
    the vararg passed by the client when the file is loaded.
------------------------------------------------------------------------------]]

local ADDON_NAME, ns = ...

ns.name = ADDON_NAME
ns.title = "Theatrics"

-- Expose the namespace globally for debugging (/dump RolePing) and for the
-- key binding and addon compartment callbacks, which must be reachable by name.
_G.RolePing = ns

--------------------------------------------------------------------------------
-- Errors
--------------------------------------------------------------------------------

--- Calls a function so that its error is told to the game, as any other one, but does not stop the caller: a fault
--- in one part of the addon must not take the rest with it. Returns false when it failed.
local function CallIsolated(run, ...)
    return (xpcall(run, geterrorhandler(), ...))
end

--------------------------------------------------------------------------------
-- Module registry
--------------------------------------------------------------------------------

-- Modules are plain tables stored on the namespace. The bootstrap calls their
-- optional lifecycle hooks in registration order (which follows the TOC order):
--   module:OnInitialize()  saved variables are available (ADDON_LOADED)
--   module:OnLogin()       character data is available (PLAYER_LOGIN)
-- A module with `isEssential` is one the rest cannot work without: if one of
-- its hooks fails, no other hook is called.
ns.modules = {}
local hasEssentialFailed = false

--- Creates and registers a new module, also reachable as ns[name].
function ns:NewModule(name)
    local module = { moduleName = name }
    ns[name] = module
    ns.modules[#ns.modules + 1] = module
    return module
end

--- Invokes a lifecycle hook on every module that implements it.
function ns:CallModules(hook, ...)
    for i = 1, #ns.modules do
        local module = ns.modules[i]
        if hasEssentialFailed then
            return
        end
        if module[hook] and not CallIsolated(module[hook], module, ...) then
            hasEssentialFailed = module.isEssential == true
        end
    end
end

--------------------------------------------------------------------------------
-- Secret value guards
--------------------------------------------------------------------------------

--- Returns the value when it is a plain string, nil otherwise. Since Midnight (12.0) some values of the game can be
--- "secret": any operation on them, such as putting one inside a text, raises an error.
function ns.SafeString(value)
    if issecretvalue and issecretvalue(value) or type(value) ~= "string" then
        return nil
    end
    return value
end

--------------------------------------------------------------------------------
-- Game event dispatching
--------------------------------------------------------------------------------

local eventFrame = CreateFrame("Frame")
local eventHandlers = {}

--- Checks whether the running client knows an event, so registering it is safe.
local function IsEventValid(event)
    if C_EventUtils and C_EventUtils.IsEventValid then
        return C_EventUtils.IsEventValid(event)
    end
    local probe = CreateFrame("Frame")
    local ok = pcall(probe.RegisterEvent, probe, event)
    probe:UnregisterAllEvents()
    return ok
end

--- Registers a handler for a game event. Several handlers per event are allowed.
--- Events unknown to the running client are ignored and false is returned.
--- @param event string
--- @param handler fun(event: string, ...)
--- @return boolean registered
function ns:RegisterEvent(event, handler)
    local handlers = eventHandlers[event]
    if not handlers then
        if not IsEventValid(event) then
            return false
        end
        handlers = {}
        eventHandlers[event] = handlers
        eventFrame:RegisterEvent(event)
    end
    handlers[#handlers + 1] = handler
    return true
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local handlers = eventHandlers[event]
    if not handlers then
        return
    end
    for i = 1, #handlers do
        CallIsolated(handlers[i], event, ...)
    end
end)

--------------------------------------------------------------------------------
-- Internal message bus (decouples the actions from the UI)
--------------------------------------------------------------------------------

--- Every message, with what goes along with it. Asking for one that is not here is an error: nobody would hear it.
ns.MESSAGES = setmetatable({
    SETTINGS_CHANGED = "RP_SETTINGS_CHANGED",
    LOCALE_CHANGED = "RP_LOCALE_CHANGED", -- code of the language
    EDITOR_CHANGED = "RP_EDITOR_CHANGED", -- another sector is selected
}, {
    __index = function(_, name)
        error("unknown message: " .. tostring(name), 2)
    end,
})

local messageHandlers = {}

--- Subscribes to a message of ns.MESSAGES.
function ns:RegisterMessage(message, handler)
    local handlers = messageHandlers[message]
    if not handlers then
        handlers = {}
        messageHandlers[message] = handlers
    end
    handlers[#handlers + 1] = handler
end

--- Broadcasts a message of ns.MESSAGES to every subscriber.
function ns:SendMessage(message, ...)
    local handlers = messageHandlers[message]
    if not handlers then
        return
    end
    for i = 1, #handlers do
        CallIsolated(handlers[i], message, ...)
    end
end

--------------------------------------------------------------------------------
-- Output
--------------------------------------------------------------------------------

local CHAT_PREFIX = "|cffe6b422Theatrics|r: "

--- Prints a message to the default chat frame with the addon prefix.
function ns:Print(message, ...)
    if select("#", ...) > 0 then
        message = message:format(...)
    end
    DEFAULT_CHAT_FRAME:AddMessage(CHAT_PREFIX .. tostring(message))
end

--------------------------------------------------------------------------------
-- Generic helpers
--------------------------------------------------------------------------------

--- Clamps a number into the [low, high] range.
function ns.Clamp(value, low, high)
    if value < low then
        return low
    elseif value > high then
        return high
    end
    return value
end

--- Rounds a number to the given amount of decimals.
function ns.Round(value, decimals)
    local factor = 10 ^ (decimals or 0)
    return math.floor(value * factor + 0.5) / factor
end

-- The letters that a player writes without their mark when looking for something, by the letter that they are.
local MARKED_LETTERS = {
    a = "àáâãäåÀÁÂÃÄÅ",
    c = "çÇ",
    e = "èéêëÈÉÊË",
    i = "ìíîïÌÍÎÏ",
    n = "ñÑ",
    o = "òóôõöÒÓÔÕÖ",
    u = "ùúûüÙÚÛÜ",
    y = "ýÿÝ",
    oe = "œŒ",
    ae = "æÆ",
    ss = "ß",
}
local MARKED_LETTER = "[\194-\244][\128-\191]+" -- in UTF-8, a letter of more than one byte
local plainLetters = {}
for plain, marked in pairs(MARKED_LETTERS) do
    for letter in marked:gmatch(MARKED_LETTER) do
        plainLetters[letter] = plain
    end
end

--- Returns a text in lower case and without marks, to look for it and to put it in order.
function ns.Fold(text)
    return (text:gsub(MARKED_LETTER, plainLetters):lower())
end

--- Recursively fills missing keys of `target` with copies of `defaults`.
function ns.ApplyDefaults(target, defaults)
    for key, value in pairs(defaults) do
        if type(value) == "table" then
            if type(target[key]) ~= "table" then
                target[key] = ns.DeepCopy(value)
            else
                ns.ApplyDefaults(target[key], value)
            end
        elseif target[key] == nil then
            target[key] = value
        end
    end
    return target
end

--- Returns a deep copy of a plain data table.
function ns.DeepCopy(source)
    if type(source) ~= "table" then
        return source
    end
    local copy = {}
    for key, value in pairs(source) do
        copy[key] = ns.DeepCopy(value)
    end
    return copy
end

--[[----------------------------------------------------------------------------
    Theatrics - Wheel key binding
    The key is a regular game binding (Bindings.xml), stored by the client in
    the active binding set (account wide, or per character when the player
    uses character specific bindings).

    On the first login the default key is bound, but only when nothing else
    uses it: a key taken by another action is never stolen silently.
------------------------------------------------------------------------------]]

local _, ns = ...

local Binding = ns:NewModule("Binding")
local L = ns.L

Binding.COMMAND = "ROLEPING_WHEEL"
Binding.DEFAULT_KEY = "CTRL-E"

-- Delay after login before touching bindings, so the binding set is loaded.
local LOGIN_DELAY = 2

--- Returns the first key bound to the wheel, or nil.
function Binding:GetKey()
    return GetBindingKey(self.COMMAND)
end

--- Returns a key as the game displays it ("Ctrl-E").
function Binding:GetKeyText(key)
    return GetBindingText and GetBindingText(key) or key
end

--- Returns the localized name of the action another addon or the game has
--- bound to a key, or nil when the key is free or already opens the wheel.
function Binding:GetConflict(key)
    local action = GetBindingAction(key)
    if not action or action == "" or action == self.COMMAND then
        return nil
    end
    return _G["BINDING_NAME_" .. action] or action
end

local function SaveBindingSet()
    SaveBindings(GetCurrentBindingSet())
end

--- Removes every key bound to the wheel, without saving.
function Binding:ClearKeys()
    for _, key in ipairs({ GetBindingKey(self.COMMAND) }) do
        SetBinding(key)
    end
end

--- Binds the wheel to a key, replacing its previous keys. Returns true on success.
function Binding:Bind(key)
    if InCombatLockdown() then
        ns:Print(L["KEY_COMBAT"])
        return false
    end
    self:ClearKeys()
    SetBinding(key, self.COMMAND)
    SaveBindingSet()
    ns:Print(L["KEY_BOUND"], self:GetKeyText(key))
    return true
end

--- Removes the wheel key.
function Binding:Clear()
    if InCombatLockdown() then
        ns:Print(L["KEY_COMBAT"])
        return false
    end
    self:ClearKeys()
    SaveBindingSet()
    return true
end

--- Binds the default key once, unless it is taken. Returns true when it
--- already told the player what happened.
function Binding:TryDefaultKey()
    if ns.db.defaultKeyTried or InCombatLockdown() then
        return false
    end
    ns.db.defaultKeyTried = true

    if self:GetKey() then
        return false
    end
    local key = self.DEFAULT_KEY
    local conflict = self:GetConflict(key)
    if conflict then
        ns:Print(L["KEY_DEFAULT_CONFLICT"], self:GetKeyText(key), conflict)
        return true
    end
    SetBinding(key, self.COMMAND)
    SaveBindingSet()
    ns:Print(L["KEY_DEFAULT_BOUND"], self:GetKeyText(key))
    return true
end

function Binding:OnLogin()
    C_Timer.After(LOGIN_DELAY, function()
        if not self:TryDefaultKey() and not self:GetKey() then
            ns:Print(L["LOGIN_NO_KEY"])
        end
    end)
end

--[[----------------------------------------------------------------------------
    RolePing - Database
    Owns the account-wide saved variable RolePingDB.

    Layout:
      RolePingDB = {
          schema   = <number>,
          settings = {
              locale, scale, useTarget, showIcons, showLabels, rememberLanguage,
              slots = { { type, value, label, icon }, ... }, -- clockwise from the top
          },
      }

    The key that opens the wheel is a regular game binding (Bindings.xml), so
    the client stores it, not this table.
------------------------------------------------------------------------------]]

local _, ns = ...

local Database = ns:NewModule("Database")
Database.isEssential = true -- without the saved data there is no wheel, and nothing must be written

local SCHEMA_VERSION = 1

Database.MIN_SLOTS = 4
Database.MAX_SLOTS = 12

local DEFAULT_SLOTS = {
    { type = "emote", value = "WAVE" },
    { type = "emote", value = "BOW" },
    { type = "emote", value = "DANCE" },
    { type = "emote", value = "LAUGH" },
    { type = "emote", value = "APPLAUD" },
    { type = "voice", value = "HELLO" },
    { type = "voice", value = "THANK" },
    { type = "language", value = "choose" },
}

local DEFAULT_SETTINGS = {
    locale = "auto",
    scale = 1,
    useTarget = true, -- emotes are aimed at the current target when there is one
    showIcons = true,
    showLabels = true,
    rememberLanguage = true, -- restore the chat language the client resets on login
}

--- Returns a fresh copy of the default wheel slots.
function Database:GetDefaultSlots()
    return ns.DeepCopy(DEFAULT_SLOTS)
end

function Database:OnInitialize()
    local db = _G.RolePingDB
    if type(db) ~= "table" then
        db = {}
        _G.RolePingDB = db
    end
    db.schema = db.schema or SCHEMA_VERSION
    db.settings = ns.ApplyDefaults(type(db.settings) == "table" and db.settings or {}, DEFAULT_SETTINGS)

    local settings = db.settings
    if type(settings.slots) ~= "table" or #settings.slots < self.MIN_SLOTS then
        settings.slots = self:GetDefaultSlots()
    end

    -- 0.1.0 had a "cycle" language slot, replaced by the language picker.
    for _, slot in ipairs(settings.slots) do
        if slot.type == "language" and slot.value == "cycle" then
            slot.value = "choose"
        end
    end

    ns.db = db
    ns.settings = settings
    ns:SetLocale(settings.locale)
end

--- Restores every setting and the default wheel.
function Database:Reset()
    local locale = ns.settings.locale
    wipe(ns.settings)
    ns.ApplyDefaults(ns.settings, DEFAULT_SETTINGS)
    ns.settings.locale = locale
    ns.settings.slots = self:GetDefaultSlots()
    ns:SendMessage(ns.MESSAGES.SETTINGS_CHANGED)
end

--[[----------------------------------------------------------------------------
    RolePing - Database
    Owns the account-wide saved variable RolePingDB: defaults and migrations.

    Layout:
      RolePingDB = {
          schema   = <number>, -- of the last migration it went through, see MIGRATIONS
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

--------------------------------------------------------------------------------
-- Migrations
--------------------------------------------------------------------------------

local FIRST_SCHEMA = 1 -- what 0.2.1 and older saved, whatever the shape of the data

-- Changes of the shape of the saved data, in order. Each one runs once, before any module reads the data, which may be
-- as any older version left it, or damaged. One that was published is never edited: another change is another entry.
local MIGRATIONS = {
    {
        -- 0.1.0 had a language sector that went from one to the next. The language picker replaced it.
        version = 2,
        run = function(db)
            local slots = type(db.settings) == "table" and db.settings.slots
            for _, slot in ipairs(type(slots) == "table" and slots or {}) do
                if type(slot) == "table" and slot.type == "language" and slot.value == "cycle" then
                    slot.value = "choose"
                end
            end
        end,
    },
}

local function Migrate(db)
    if type(db.schema) ~= "number" then
        db.schema = FIRST_SCHEMA
    end
    for _, migration in ipairs(MIGRATIONS) do
        if db.schema < migration.version then
            migration.run(db)
            db.schema = migration.version
        end
    end
end

--------------------------------------------------------------------------------
-- Lifecycle
--------------------------------------------------------------------------------

--- Returns a fresh copy of the default wheel slots.
function Database:GetDefaultSlots()
    return ns.DeepCopy(DEFAULT_SLOTS)
end

function Database:OnInitialize()
    local db = _G.RolePingDB
    if type(db) ~= "table" then
        db = { schema = MIGRATIONS[#MIGRATIONS].version }
        _G.RolePingDB = db
    end

    Migrate(db)

    db.settings = ns.ApplyDefaults(type(db.settings) == "table" and db.settings or {}, DEFAULT_SETTINGS)

    local settings = db.settings
    if type(settings.slots) ~= "table" or #settings.slots < self.MIN_SLOTS then
        settings.slots = self:GetDefaultSlots()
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

--[[----------------------------------------------------------------------------
    Theatrics - Database
    Owns what is saved: defaults, migrations and which wheel a character uses.

    Layout:
      RolePingDB = {
          schema   = <number>, -- of the last migration it went through, see MIGRATIONS
          settings = {
              locale, scale, useTarget, showIcons, showLabels, rememberLanguage,
              slots = { { type, value, label, icon }, ... }, -- clockwise from the top
          },
      }
      RolePingCharDB = {
          languageID,  -- the last chat language, see Languages
          hasOwnSlots, -- true while the character uses its own wheel
          slots,       -- that wheel. It stays when the character goes back to the one of the account
      }

    The key that opens the wheel is a regular game binding (Bindings.xml), so
    the client stores it, not this table.
------------------------------------------------------------------------------]]

local _, ns = ...

local Database = ns:NewModule("Database")

Database.isEssential = true -- without the saved data there is no wheel, and nothing must be written

Database.MIN_SLOTS = 4
Database.MAX_SLOTS = 12
Database.MIN_SCALE, Database.MAX_SCALE = 0.6, 1.6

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
    look = "forever", -- one of the LOOKS of UI/Theme.lua
    opening = "grow", -- how the wheel opens: "grow", "unfold" or "fade"
    iconSet = "game", -- one of the ICON_SETS of Core/Actions.lua
    iconShape = "soft", -- one of the ICON_SHAPES of UI/Theme.lua
    useTarget = true, -- emotes are aimed at the current target when there is one
    showIcons = true,
    showLabels = true,
    showDetails = true, -- the center tells who an emote goes to, or the text to be sent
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

--- Returns true for a list with enough sectors to be a wheel.
local function IsWheel(slots)
    return type(slots) == "table" and #slots >= Database.MIN_SLOTS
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
    if not IsWheel(settings.slots) then
        settings.slots = self:GetDefaultSlots()
    end

    if type(_G.RolePingCharDB) ~= "table" then
        _G.RolePingCharDB = {}
    end

    ns.db = db
    ns.charDB = _G.RolePingCharDB
    ns.settings = settings
    ns:SetLocale(settings.locale)
end

--- Returns true when the character uses its own wheel, and not the one of the account.
function Database:HasOwnSlots()
    return ns.charDB.hasOwnSlots == true and IsWheel(ns.charDB.slots)
end

--- Returns the sectors of the wheel that the character uses, clockwise from the top.
function Database:GetSlots()
    return self:HasOwnSlots() and ns.charDB.slots or ns.settings.slots
end

--- Gives the character its own wheel, or goes back to the one of the account. The first time it starts as a copy of the
--- one of the account, and later it is the one that the character left.
function Database:SetOwnSlots(isOwn)
    local charDB = ns.charDB
    if isOwn and not IsWheel(charDB.slots) then
        charDB.slots = ns.DeepCopy(ns.settings.slots)
    end
    charDB.hasOwnSlots = isOwn
    ns:SendMessage(ns.MESSAGES.SETTINGS_CHANGED)
end

--- Returns the value that an option has for a new player.
function Database:GetDefault(name)
    return DEFAULT_SETTINGS[name]
end

--- Returns a copy of the two wheels and of which one the character uses, for PutWheels.
function Database:CopyWheels()
    local charDB = ns.charDB
    return ns.DeepCopy({ account = ns.settings.slots, own = charDB.slots, hasOwn = charDB.hasOwnSlots })
end

--- Puts back the wheels of a copy. Whoever calls it sends the message.
function Database:PutWheels(copy)
    ns.settings.slots, ns.charDB.slots, ns.charDB.hasOwnSlots = copy.account, copy.own, copy.hasOwn
end

--- Puts other sectors in the wheel that the character uses. Whoever calls it sends the message.
function Database:SetSlots(slots)
    if self:HasOwnSlots() then
        ns.charDB.slots = slots
    else
        ns.settings.slots = slots
    end
end

--- Restores the wheel that the character uses, and nothing else. Whoever calls it sends the message.
function Database:ResetSlots()
    self:SetSlots(self:GetDefaultSlots())
end

--- Restores every setting and the wheel that the character uses. The one of the account, which the other characters
--- have, stays as it is while this one has its own.
function Database:Reset()
    local locale, accountSlots = ns.settings.locale, ns.settings.slots
    wipe(ns.settings)
    ns.ApplyDefaults(ns.settings, DEFAULT_SETTINGS)
    ns.settings.locale = locale
    ns.settings.slots = accountSlots
    self:ResetSlots()
    ns:SendMessage(ns.MESSAGES.SETTINGS_CHANGED)
end

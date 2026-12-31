--[[----------------------------------------------------------------------------
    Theatrics - Sharing
    A wheel as a text, to take it to the other game or to give it to somebody.
    Each game keeps what it saves apart, and no addon can read the other one.

    The text is `THEATRICS1;<sector>;<sector>;...;<option>=<value>;...`, where a
    sector is `<type>:<value>:<name>:<icon>` without the empty parts at its end.
    It may come from a stranger, so nothing in it is believed: what is not a whole
    wheel is not read at all, and whoever shows it says which commands it has.
------------------------------------------------------------------------------]]

local _, ns = ...

local Sharing = ns:NewModule("Sharing")
local Actions = ns.Actions
local Compat = ns.Compat
local Database = ns.Database
local Editor = ns.Editor

local HEADER = "THEATRICS1" -- its number changes if an older version could not read what follows
local PARTS = ";"

-- The options that go with a wheel. The language of the addon is of each player, and the game keeps the key.
local OPTIONS = {
    "look",
    "opening",
    "iconSet",
    "iconShape",
    "scale",
    "showIcons",
    "showLabels",
    "showDetails",
    "useTarget",
    "rememberLanguage",
}

--------------------------------------------------------------------------------
-- Writing
--------------------------------------------------------------------------------

--- Returns a text without what separates the parts, and without the bar that the boxes of the game write twice.
local function Escape(value)
    return (
        tostring(value):gsub("[%c%%;:=|]", function(character)
            return ("%%%02X"):format(character:byte())
        end)
    )
end

local function WriteSector(slot)
    local fields = { slot.type, Escape(slot.value or ""), Escape(slot.label or ""), Escape(slot.icon or "") }
    return (table.concat(fields, ":"):gsub(":+$", ""))
end

--- Returns the wheel that the character uses as a text.
--- @param hasOptions boolean whether the options go with it
function Sharing:Write(hasOptions)
    local parts = { HEADER }
    for _, slot in ipairs(Database:GetSlots()) do
        parts[#parts + 1] = WriteSector(slot)
    end
    if hasOptions then
        for _, name in ipairs(OPTIONS) do
            parts[#parts + 1] = name .. "=" .. tostring(ns.settings[name])
        end
    end
    return table.concat(parts, PARTS)
end

--------------------------------------------------------------------------------
-- Reading
--------------------------------------------------------------------------------

--- Returns the text that was escaped. A single bar would start a color or an image of the game, which could hide what
--- the text says, so it is written as the boxes of the game do.
local function Unescape(text)
    text = text:gsub("%%(%x%x)", function(code)
        return string.char(tonumber(code, 16))
    end)
    return (text:gsub("|+", function(bars)
        return #bars % 2 == 0 and bars or bars .. "|"
    end))
end

--- Returns true if the player could have typed a text in its box.
local function Fits(field, text)
    local letters = #text:gsub("[\128-\191]", "") -- without the bytes that continue a letter of UTF-8
    return letters <= Editor.MOST_LETTERS[field]
end

--- Returns a number for what was one: a language, or the file of an icon.
local function ToNumber(text)
    return text:match("^%d+$") and tonumber(text) or text
end

--- Returns the sector that a part says, or nil if it is not one.
local function ReadSector(part)
    local fields = {}
    for field in (part .. ":"):gmatch("([^:]*):") do
        fields[#fields + 1] = Unescape(field)
    end
    local slotType, value, label, icon = fields[1], fields[2] or "", fields[3] or "", fields[4] or ""
    if slotType == "language" then
        value = ToNumber(value)
    end
    if not Actions:CanDo(slotType, value) or not Fits("value", tostring(value)) or not Fits("label", label) then
        return nil
    end
    return {
        type = slotType,
        value = value,
        label = label ~= "" and label or nil,
        icon = icon ~= "" and ToNumber(icon) or nil,
    }
end

local BOOLEANS = { ["true"] = true, ["false"] = false }

--- Returns the value of an option, or nil if it cannot have that one.
local function ReadOption(name, text)
    local default = Database:GetDefault(name)
    if type(default) == "boolean" then
        return BOOLEANS[text]
    elseif type(default) == "number" then
        local number = text:match("^%d[%d.]*$") and tonumber(text)
        return number and ns.Clamp(number, Database.MIN_SCALE, Database.MAX_SCALE)
    end
    return text:match("^%a+$") -- one that this version does not have is drawn as the default
end

--- Reads a wheel that Write wrote, here or in another game.
--- @return table|nil wheel { slots, options }, for Editor:Import, or nil if the text is not a whole wheel
function Sharing:Read(text)
    text = strtrim((text:gsub("[\r\n]", ""))) -- the lines that a chat or a mail cut it into
    local header, rest = text:match("^([^;]*);(.*)$")
    if header ~= HEADER then
        return nil
    end
    local found = {}
    local wheel = { slots = {}, options = {} }
    for part in rest:gmatch("[^;]+") do
        local name, value = part:match("^(%a+)=(.*)$")
        if name then
            found[name] = value
        else
            local slot = ReadSector(part)
            if not slot then
                return nil
            end
            wheel.slots[#wheel.slots + 1] = slot
        end
    end
    if #wheel.slots < Database.MIN_SLOTS or #wheel.slots > Database.MAX_SLOTS then
        return nil
    end
    for _, name in ipairs(OPTIONS) do
        if found[name] then
            wheel.options[name] = ReadOption(name, found[name])
        end
    end
    return wheel
end

--------------------------------------------------------------------------------
-- What to know before using one
--------------------------------------------------------------------------------

--- Returns the commands that a wheel would run, each one in a line.
function Sharing:ListCommands(slots)
    local commands = {}
    for _, slot in ipairs(slots) do
        if slot.type == "command" and slot.value ~= "" then
            commands[#commands + 1] = (slot.value:gsub("%c+", " "))
        end
    end
    return commands
end

--- Returns the names of the macros of a wheel that are not in this game. A wheel has their names, and not what they do.
function Sharing:ListMissingMacros(slots)
    local names = {}
    for _, slot in ipairs(slots) do
        if slot.type == "macro" and slot.value ~= "" and not Compat.GetMacro(slot.value) then
            names[#names + 1] = slot.value
        end
    end
    return names
end

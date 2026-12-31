--[[----------------------------------------------------------------------------
    Theatrics - Editor
    What the player does to the wheel in the window: one sector is selected, and
    every change is made on it. Each change can be undone.
------------------------------------------------------------------------------]]

local _, ns = ...

local Editor = ns:NewModule("Editor")
local Database = ns.Database
local Actions = ns.Actions

local MAX_UNDO = 30

-- The texts of a sector that the player types, with how long each one can be. The first is what fits in a message.
Editor.MOST_LETTERS = { value = 255, label = 40 }

local selected = 1
local past = {} -- the wheels as they were before each change, the last one at the end
local typing -- the field being typed. All that is typed in one go is undone at once

--------------------------------------------------------------------------------
-- The selected sector
--------------------------------------------------------------------------------

--- Returns the position of the selected sector. There is always one.
function Editor:GetSelected()
    return math.min(selected, #Database:GetSlots())
end

function Editor:GetSlot()
    return Database:GetSlots()[self:GetSelected()]
end

--- Selects a sector by its position.
function Editor:Select(index)
    if index == self:GetSelected() or not Database:GetSlots()[index] then
        return
    end
    selected, typing = index, nil
    ns:SendMessage(ns.MESSAGES.EDITOR_CHANGED)
end

--------------------------------------------------------------------------------
-- Changing it
--------------------------------------------------------------------------------

local function Remember()
    past[#past + 1] = { wheels = Database:CopyWheels(), selected = Editor:GetSelected() }
    if #past > MAX_UNDO then
        table.remove(past, 1)
    end
end

--- Tells everybody that the wheel is another one.
local function Finish()
    ns:SendMessage(ns.MESSAGES.SETTINGS_CHANGED)
end

--- Leaves what was being typed as one change. What is typed next is another one.
function Editor:StopTyping()
    typing = nil
end

--- Changes what the sector does. Its name and its icon were of what it did before, so they go away.
function Editor:SetType(slotType)
    local slot = self:GetSlot()
    if slot.type == slotType then
        return
    end
    Remember()
    typing = nil
    slot.type, slot.value, slot.label, slot.icon = slotType, Actions:GetDefaultValue(slotType), nil, nil
    Finish()
end

--- Chooses an action of the list of its type.
function Editor:SetValue(value)
    local slot = self:GetSlot()
    if slot.value == value then
        return
    end
    Remember()
    typing = nil
    slot.value = value
    Finish()
end

--- Sets a text while the player types it.
--- @param field string "value" or "label"
function Editor:Type(field, text)
    assert(Editor.MOST_LETTERS[field], "nobody types that")
    local slot = self:GetSlot()
    if field == "label" then
        text = strtrim(text)
        text = text ~= "" and text or nil -- without a name of its own, it has the one of the action
    end
    if slot[field] == text then
        return
    end
    if typing ~= field then
        Remember()
        typing = field
    end
    slot[field] = text
    Finish()
end

--- @param icon string|number|nil the one of the action, without it
function Editor:SetIcon(icon)
    local slot = self:GetSlot()
    if slot.icon == icon then
        return
    end
    Remember()
    typing = nil
    slot.icon = icon
    Finish()
end

--------------------------------------------------------------------------------
-- Changing the wheel
--------------------------------------------------------------------------------

--- Changes the places of two sectors. The one that moved, the first, is then the selected one.
function Editor:Swap(from, to)
    local slots = Database:GetSlots()
    if from == to or not slots[from] or not slots[to] then
        return
    end
    Remember()
    typing = nil
    slots[from], slots[to] = slots[to], slots[from]
    selected = to
    Finish()
end

--- Moves the selected sector so many places clockwise, or the other way with less than zero.
function Editor:Turn(offset)
    local from, count = self:GetSelected(), #Database:GetSlots()
    self:Swap(from, (from - 1 + offset) % count + 1)
end

function Editor:CanAdd()
    return #Database:GetSlots() < Database.MAX_SLOTS
end

--- Adds a sector after the last one, and selects it.
function Editor:Add()
    if not self:CanAdd() then
        return
    end
    Remember()
    typing = nil
    local slots = Database:GetSlots()
    slots[#slots + 1] = { type = "emote", value = Actions:GetDefaultValue("emote") }
    selected = #slots
    Finish()
end

function Editor:CanRemove()
    return #Database:GetSlots() > Database.MIN_SLOTS
end

--- Removes the selected sector.
function Editor:Remove()
    if not self:CanRemove() then
        return
    end
    Remember()
    typing = nil
    table.remove(Database:GetSlots(), self:GetSelected())
    Finish()
end

--- Gives the character its own wheel, or goes back to the one of the account.
function Editor:SetOwn(isOwn)
    if isOwn == Database:HasOwnSlots() then
        return
    end
    Remember()
    typing = nil
    Database:SetOwnSlots(isOwn)
end

--- Puts back the wheel that a new player has. The options stay.
function Editor:Restore()
    Remember()
    typing = nil
    selected = 1
    Database:ResetSlots()
    Finish()
end

--- Puts a wheel that Sharing read in the place of the one that the character uses, with the options that came with it.
function Editor:Import(wheel)
    Remember()
    typing = nil
    selected = 1
    local replaced = {}
    for name, value in pairs(wheel.options) do
        replaced[name] = ns.settings[name]
        ns.settings[name] = value
    end
    past[#past].options = replaced
    Database:SetSlots(ns.DeepCopy(wheel.slots))
    Finish()
end

function Editor:CanUndo()
    return #past > 0
end

--- Leaves the wheels, and the options that came with one, as they were before the last change.
function Editor:Undo()
    local last = table.remove(past)
    if not last then
        return
    end
    typing = nil
    selected = last.selected
    Database:PutWheels(last.wheels)
    for name, value in pairs(last.options or {}) do
        ns.settings[name] = value
    end
    Finish()
end

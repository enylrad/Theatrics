--[[----------------------------------------------------------------------------
    Theatrics - Wheel editor
    The wheel where it is made. A click selects a sector, dragging it onto another
    one swaps them, and the center adds one more. What each change does is in
    Core/Editor.lua.
------------------------------------------------------------------------------]]

local _, ns = ...

local Theme = ns.Theme
local Editor = ns.Editor
local Database = ns.Database
local L = ns.L

local WheelEditor = {}
WheelEditor.__index = WheelEditor
ns.WheelEditor = WheelEditor

local DRAG_DISTANCE = 8 -- what the mouse has to move with the button down before it carries the sector
local CARRIED_SIZE = 1.15
local REACH = Theme.OUTER + Theme.RIM -- outside it, the mouse is not on the wheel

WheelEditor.SIZE = REACH * 2

local sqrt = math.sqrt

--- Creates the wheel, as big as it is drawn. Whoever creates it puts it in its place.
function WheelEditor.Create(parent)
    local self = setmetatable({}, WheelEditor)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(WheelEditor.SIZE, WheelEditor.SIZE)
    frame:EnableMouse(true)
    self.frame = frame
    self.art = ns.WheelArt.New(frame)
    self.motion = ns.WheelMotion.New(self.art)

    frame:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" then
            self:Press()
        end
    end)
    frame:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then
            self:Release()
        end
    end)
    frame:SetScript("OnUpdate", function(_, elapsed)
        self:Update(elapsed)
    end)
    frame:SetScript("OnHide", function()
        self:LetGo()
    end)
    return self
end

--- Returns where the mouse is from the center of the wheel.
function WheelEditor:GetMouse()
    local scale = self.frame:GetEffectiveScale()
    local cursorX, cursorY = GetCursorPosition()
    local centerX, centerY = self.frame:GetCenter()
    return cursorX / scale - centerX, cursorY / scale - centerY
end

--------------------------------------------------------------------------------
-- The mouse
--------------------------------------------------------------------------------

function WheelEditor:Press()
    local x, y = self:GetMouse()
    local distance = sqrt(x * x + y * y)
    if distance < Theme.HUB then
        Editor:Add()
    elseif distance <= REACH then
        self.pressed = self.art:FindSector(x, y)
        self.pressedX, self.pressedY = x, y
    end
end

function WheelEditor:Release()
    local pressed, carried = self.pressed, self.carried
    self:LetGo()
    if carried then
        local target = self:FindTarget(self:GetMouse())
        if target then
            Editor:Swap(carried, target)
        end
    elseif pressed then
        Editor:Select(pressed)
    end
end

--- Returns the sector where the one that the mouse carries would go, or nil if it would go back to its place.
function WheelEditor:FindTarget(x, y)
    local distance = sqrt(x * x + y * y)
    if distance < Theme.HUB or distance > REACH then
        return nil
    end
    return self.art:FindSector(x, y)
end

--- Leaves the sector that the mouse has, if there is one. It goes back to its place.
function WheelEditor:LetGo()
    if self.carried then
        self.art:DropAction(self.carried)
    end
    self.pressed, self.carried = nil, nil
end

function WheelEditor:Update(elapsed)
    local _, lit = self:GetShown()
    local x, y
    if self.pressed then
        x, y = self:GetMouse()
        local movedX, movedY = x - self.pressedX, y - self.pressedY
        if sqrt(movedX * movedX + movedY * movedY) >= DRAG_DISTANCE then
            self.carried = self.pressed
        end
    end
    local carried = self.carried
    if carried then
        lit = self:FindTarget(x, y) or carried
    end
    self.motion:Point(lit)
    self.motion:Update(elapsed)
    if carried then
        self.art:MoveAction(carried, x, y, CARRIED_SIZE)
    end
end

--------------------------------------------------------------------------------
-- What it shows
--------------------------------------------------------------------------------

--- Only shows how the wheel looks, or lets the player change it again.
function WheelEditor:SetPreview(isPreview)
    self:LetGo()
    self.isPreview = isPreview
    self.frame:EnableMouse(not isPreview)
end

--- Shows another wheel in the place of the one of now, or that one again without it. Only while it is a preview.
--- @param slots table|nil
function WheelEditor:SetSample(slots)
    self.sample = slots
end

--- Returns the sectors that are drawn, and the position of the lit one.
function WheelEditor:GetShown()
    if self.sample then
        return self.sample, 1
    end
    return Database:GetSlots(), Editor:GetSelected()
end

--- Draws the wheel as it is now, or the sample.
function WheelEditor:Refresh()
    local slots, lit = self:GetShown()
    local opening = ns.settings.opening
    self.art:Layout(slots)
    self.motion:Point(lit)
    if self.isPreview and self.opening ~= opening then
        self.motion:Open(opening) -- another one was chosen, so it is played
    else
        self.motion:Resume()
    end
    self.opening = opening
    if self.isPreview then
        self.art:TellAction(slots[lit], ns.settings.showDetails)
        return
    end
    local title = Editor:CanAdd() and L["EDIT_ADD"] or L["EDIT_FULL"]
    local count = L["EDIT_COUNT"]:format(#slots, Database.MAX_SLOTS)
    self.art:SetCenter(title, Theme.GOLD, nil, count, Theme.MUTED_COLOR)
end

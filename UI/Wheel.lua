--[[----------------------------------------------------------------------------
    RolePing - Radial wheel
    Hold the bound key: the wheel opens under the cursor. Move the mouse
    towards a sector (picked by angle, the distance does not matter) and
    release the key to perform it. Releasing over the hub cancels.

    A quick tap keeps the wheel open instead: then a left click picks the
    sector under the cursor, and a right click or Escape closes it. Pressing
    the key again holds the open wheel, so its release picks or cancels.

    The language sector swaps the wheel for a picker with one sector per
    language the character speaks, the current one checked.

    How it looks is in UI/WheelArt.lua.
------------------------------------------------------------------------------]]

local _, ns = ...

local Wheel = ns:NewModule("Wheel")
local Theme = ns.Theme
local Actions = ns.Actions
local L = ns.L

local TAP_TIME = 0.3 -- releases faster than this keep the wheel open
-- What the mouse has to move before it chooses. Near the edge of the screen the wheel moves to fit, and the mouse is
-- over a sector that nobody pointed at.
local MOVED_DISTANCE = 12
-- A sector keeps the light until the mouse is this far into the next one, so that it does not flicker between two.
local BORDER_GRIP = math.rad(2)
local HUB_GRIP = 3 -- the same, between the sectors and the center

local TWO_PI = math.pi * 2
local abs, atan2, floor, sqrt = math.abs, math.atan2, math.floor, math.sqrt

--- Creates the frame of the wheel, which takes the mouse, with the drawing in it.
function Wheel:Build()
    local size = (Theme.OUTER + Theme.RIM) * 2
    local frame = CreateFrame("Frame", "RolePingWheelFrame", UIParent)
    frame:SetSize(size, size)
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:Hide()
    self.frame = frame
    self.art = ns.WheelArt.New(frame)
    self.motion = ns.WheelMotion.New(self.art)

    -- Escape closes the wheel like any other panel.
    tinsert(UISpecialFrames, frame:GetName())

    frame:SetScript("OnUpdate", function(_, elapsed)
        if not self.motion:IsClosing() then
            self:UpdateHover()
        end
        if not self.motion:Update(elapsed) then
            frame:Hide()
        end
    end)
    frame:SetScript("OnHide", function()
        self.sticky = false
        self.hovered = nil
    end)
    frame:SetScript("OnMouseDown", function(_, button)
        -- A click says where, even if the mouse never moved.
        self.hasMoved = true
        self:UpdateHover()
        if button == "LeftButton" and self.hovered then
            self:Perform(self.hovered)
        else
            self:Close()
        end
    end)
end

--------------------------------------------------------------------------------
-- Hover tracking
--------------------------------------------------------------------------------

--- Returns true once the mouse has gone somewhere since the wheel opened.
function Wheel:HasMoved(cursorX, cursorY, scale)
    if not self.hasMoved then
        local x, y = (cursorX - self.startX) / scale, (cursorY - self.startY) / scale
        self.hasMoved = sqrt(x * x + y * y) >= MOVED_DISTANCE
    end
    return self.hasMoved
end

--- Returns the sector under the cursor, or nil inside the hub.
function Wheel:GetSectorAtCursor()
    local frame = self.frame
    local scale = frame:GetEffectiveScale()
    local cursorX, cursorY = GetCursorPosition()
    local centerX, centerY = frame:GetCenter()
    if not centerX or not self:HasMoved(cursorX, cursorY, scale) then
        return nil
    end
    local dx = cursorX / scale - centerX
    local dy = cursorY / scale - centerY
    local hovered = self.hovered
    if sqrt(dx * dx + dy * dy) < Theme.HUB + (hovered and -HUB_GRIP or HUB_GRIP) then
        return nil
    end
    -- Clockwise from the top, so sector 1 is centered at the top.
    local angle = atan2(dx, dy) % TWO_PI
    if hovered then
        local away = (angle - (hovered - 1) * self.step + math.pi) % TWO_PI - math.pi
        if abs(away) < self.step / 2 + BORDER_GRIP then
            return hovered
        end
    end
    return floor((angle + self.step / 2) / self.step) % self.count + 1
end

function Wheel:UpdateHover()
    local sector = self:GetSectorAtCursor()
    if sector == self.hovered then
        return
    end
    self.hovered = sector
    self.motion:Point(sector)
    self:UpdateCenter()
end

--- Says in the center what releasing the key would do.
function Wheel:UpdateCenter()
    local art, slot = self.art, self.slots[self.hovered]
    local hasDetails = ns.settings.showDetails
    if not slot then
        local language = hasDetails and self.language or nil
        art:SetCenter(self.idleText, Theme.MUTED_COLOR, nil, language, Theme.LANGUAGE_COLOR)
        return
    end
    if not hasDetails then
        art:SetCenter(Actions:GetLabel(slot), art.look.litColor)
        return
    end
    local told = Actions:Describe(slot)
    if told.said then
        art:SetCenter(told.said, Theme.SAID_COLOR, told.kind)
        return
    end
    local detailColor = Theme.LANGUAGE_COLOR
    if told.hasTarget ~= nil then
        detailColor = told.hasTarget and Theme.TARGET_COLOR or Theme.MUTED_COLOR
    end
    art:SetCenter(told.name, art.look.labelColor, told.kind, told.detail, detailColor)
end

--------------------------------------------------------------------------------
-- Opening and closing
--------------------------------------------------------------------------------

--- Shows a set of slots on the wheel.
--- @param slots table list of slots, clockwise from the top
--- @param sticky boolean stay open after the key is released
--- @param idleText string what the center says while no sector is pointed at
--- @param keepPosition boolean|nil keep the current position instead of the cursor
function Wheel:ShowSlots(slots, sticky, idleText, keepPosition)
    if not self.frame then
        self:Build()
    end
    local frame = self.frame
    -- Hiding first clears the hover state of the previous slots.
    frame:Hide()
    self.slots, self.count, self.step = slots, #slots, TWO_PI / #slots
    frame:SetScale(ns.settings.scale)
    self.art:Layout(slots)

    self.hasMoved = keepPosition or false
    self.startX, self.startY = GetCursorPosition()
    if not keepPosition then
        local scale = frame:GetEffectiveScale()
        local x, y = self.startX, self.startY
        frame:ClearAllPoints()
        frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
    end

    local _, language = ns.Languages:GetCurrent()
    self.idleText = idleText
    self.language = language and L["LANGUAGE_CURRENT"]:format(language) or nil
    self.openedAt = GetTime()
    self.sticky = sticky or false
    self.held = false
    self.hovered = false -- forces the first UpdateHover to refresh everything
    self.motion:Open(ns.settings.opening)
    frame:EnableMouse(true)
    frame:Show()
    self:UpdateHover()
end

--- Opens the main wheel centered on the mouse cursor.
function Wheel:Open(sticky)
    self:ShowSlots(ns.Database:GetSlots(), sticky, L["WHEEL_CANCEL"])
end

--- Swaps the wheel for one sector per language the character speaks.
function Wheel:OpenLanguages()
    local slots = Actions:GetLanguageSlots()
    local _, current = ns.Languages:GetCurrent()
    current = current or L["LANGUAGE_UNKNOWN"]
    if #slots < 2 then
        self:Close()
        ns:Print(L["LANGUAGE_ONLY_ONE"], current)
        return
    end
    self:ShowSlots(slots, true, L["TYPE_language"], self:IsOpen())
end

--- Closes the wheel. It is closed at once, and what is left on the screen lets the mouse through while it goes.
--- @param picked number|nil the sector that was chosen
function Wheel:Close(picked)
    if self:IsOpen() then
        self.motion:Close(picked)
        self.frame:EnableMouse(false)
    end
end

function Wheel:IsOpen()
    return self.frame ~= nil and self.frame:IsShown() and not self.motion:IsClosing()
end

--- Performs the action of a sector, or opens the language picker.
function Wheel:Perform(sector)
    local slot = self.slots[sector]
    if Actions:IsLanguageChooser(slot) then
        self:OpenLanguages()
        return
    end
    self:Close(sector)
    Actions:Run(slot)
end

--- Key binding handler (see Bindings.xml).
function Wheel:OnKey(keystate)
    if keystate == "down" then
        if self:IsOpen() and self.sticky then
            -- Hold the open wheel: the coming release picks or closes it.
            self.sticky = false
            self.held = true
            self.hasMoved = true
        else
            self:Open(false)
        end
        return
    end

    if not self:IsOpen() or self.sticky then
        return
    end
    if self.hovered then
        self:Perform(self.hovered)
    elseif not self.held and GetTime() - self.openedAt < TAP_TIME then
        self.sticky = true
    else
        self:Close()
    end
end

--- Global entry point used by Bindings.xml.
function RolePing_OnWheelKey(keystate)
    Wheel:OnKey(keystate)
end

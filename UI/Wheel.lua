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

local TWO_PI = math.pi * 2
local atan2, floor, sqrt = math.atan2, math.floor, math.sqrt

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

    -- Escape closes the wheel like any other panel.
    tinsert(UISpecialFrames, frame:GetName())

    frame:SetScript("OnUpdate", function()
        self:UpdateHover()
    end)
    frame:SetScript("OnHide", function()
        self.sticky = false
        self.hovered = nil
    end)
    frame:SetScript("OnMouseDown", function(_, button)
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

--- Returns the sector under the cursor, or nil inside the hub.
function Wheel:GetSectorAtCursor()
    local frame = self.frame
    local scale = frame:GetEffectiveScale()
    local cursorX, cursorY = GetCursorPosition()
    local centerX, centerY = frame:GetCenter()
    if not centerX then
        return nil
    end
    local dx = cursorX / scale - centerX
    local dy = cursorY / scale - centerY
    if sqrt(dx * dx + dy * dy) < Theme.HUB then
        return nil
    end
    -- Clockwise from the top, so sector 1 is centered at the top.
    local angle = atan2(dx, dy) % TWO_PI
    return floor((angle + self.step / 2) / self.step) % self.count + 1
end

function Wheel:UpdateHover()
    local sector = self:GetSectorAtCursor()
    if sector == self.hovered then
        return
    end
    local art, previous = self.art, self.hovered
    self.hovered = sector
    if previous then
        art:SetActionLight(previous, 0)
    end
    if sector then
        art:SetActionLight(sector, 1)
        art:SetBeam((sector - 1) * self.step, 1)
        art.center:SetText(Actions:GetLabel(self.slots[sector]))
        art.center:SetTextColor(unpack(art.look.litColor))
    else
        art:SetBeam(0, 0)
        art.center:SetText(self.idleText)
        art.center:SetTextColor(unpack(Theme.MUTED_COLOR))
    end
end

--------------------------------------------------------------------------------
-- Opening and closing
--------------------------------------------------------------------------------

--- Shows a set of slots on the wheel.
--- @param slots table list of slots, clockwise from the top
--- @param sticky boolean stay open after the key is released
--- @param idleText string text of the hub while no sector is hovered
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

    if not keepPosition then
        local scale = frame:GetEffectiveScale()
        local x, y = GetCursorPosition()
        frame:ClearAllPoints()
        frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
    end

    self.idleText = idleText
    self.openedAt = GetTime()
    self.sticky = sticky or false
    self.held = false
    self.hovered = false -- forces the first UpdateHover to refresh everything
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
    self:ShowSlots(slots, true, L["LANGUAGE_CURRENT"]:format(current), self:IsOpen())
end

function Wheel:Close()
    if self.frame then
        self.frame:Hide()
    end
end

function Wheel:IsOpen()
    return self.frame ~= nil and self.frame:IsShown()
end

--- Performs the action of a sector, or opens the language picker.
function Wheel:Perform(sector)
    local slot = self.slots[sector]
    if Actions:IsLanguageChooser(slot) then
        self:OpenLanguages()
        return
    end
    self:Close()
    Actions:Run(slot)
end

--- Key binding handler (see Bindings.xml).
function Wheel:OnKey(keystate)
    if keystate == "down" then
        if self:IsOpen() and self.sticky then
            -- Hold the open wheel: the coming release picks or closes it.
            self.sticky = false
            self.held = true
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

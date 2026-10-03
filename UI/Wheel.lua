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

    Everything is drawn with plain color textures, circular masks and rotated
    strips, so the addon ships no art of its own.
------------------------------------------------------------------------------]]

local _, ns = ...

local Wheel = ns:NewModule("Wheel")
local Actions = ns.Actions
local L = ns.L

-- Geometry in wheel units (before the scale setting).
local OUTER = 160          -- radius of the sector disc
local RIM = 5              -- width of the outer bronze ring
local HUB = 52             -- radius of the central hub (dead zone)
local ICON_SIZE = 40
local ICON_RADIUS = 110    -- distance from the center to the icons
local SEPARATOR_WIDTH = 3
local FAN_SPACING = 2.5    -- max gap between highlight strips at the outer edge
local TAP_TIME = 0.3       -- releases faster than this keep the wheel open

local CIRCLE_MASK = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
local CHECK_TEXTURE = "Interface\\Buttons\\UI-CheckBox-Check"

local COLORS = {
    rim = { 0.30, 0.24, 0.15, 0.95 },
    disc = { 0.03, 0.03, 0.04, 0.88 },
    highlight = { 0.24, 0.24, 0.26, 0.95 },
    separator = { 0.30, 0.24, 0.15, 1 },
    hub = { 0.02, 0.02, 0.02, 0.96 },
    label = { 1, 0.82, 0 },
    labelHover = { 1, 1, 1 },
    labelCurrent = { 0.25, 1, 0.25 },
    muted = { 0.6, 0.6, 0.6 },
}

local TWO_PI = math.pi * 2
local sin, cos, atan2, floor, ceil, sqrt = math.sin, math.cos, math.atan2, math.floor, math.ceil, math.sqrt

--------------------------------------------------------------------------------
-- Drawing helpers
--------------------------------------------------------------------------------

--- Creates a filled circle of the given radius centered on the frame.
local function CreateDisc(frame, layer, sublevel, radius, color)
    local texture = frame:CreateTexture(nil, layer, nil, sublevel)
    texture:SetColorTexture(unpack(color))
    texture:SetSize(radius * 2, radius * 2)
    texture:SetPoint("CENTER")
    local mask = frame:CreateMaskTexture()
    mask:SetTexture(CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(texture)
    texture:AddMaskTexture(mask)
    return texture, mask
end

--- Places a strip texture along a radius. `angle` is measured clockwise from
--- the top, like the sectors.
local function PlaceStrip(texture, angle, fromRadius, toRadius, width)
    local length = toRadius - fromRadius
    local middle = (fromRadius + toRadius) / 2
    texture:SetSize(length, width)
    texture:ClearAllPoints()
    texture:SetPoint("CENTER", sin(angle) * middle, cos(angle) * middle)
    -- SetRotation is counterclockwise from the +x axis.
    texture:SetRotation(math.pi / 2 - angle)
end

--------------------------------------------------------------------------------
-- Frame construction
--------------------------------------------------------------------------------

function Wheel:Build()
    local frame = CreateFrame("Frame", "RolePingWheelFrame", UIParent)
    frame:SetSize((OUTER + RIM) * 2, (OUTER + RIM) * 2)
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:Hide()
    self.frame = frame

    -- Escape closes the wheel like any other panel.
    tinsert(UISpecialFrames, frame:GetName())

    CreateDisc(frame, "BACKGROUND", 0, OUTER + RIM, COLORS.rim)
    local _, discMask = CreateDisc(frame, "BACKGROUND", 1, OUTER, COLORS.disc)
    self.discMask = discMask

    CreateDisc(frame, "ARTWORK", 2, HUB + RIM, COLORS.rim)
    CreateDisc(frame, "ARTWORK", 3, HUB, COLORS.hub)

    local center = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    center:SetPoint("CENTER")
    center:SetWidth(HUB * 2 - 12)
    center:SetWordWrap(true)
    self.centerText = center

    self.fan = {}
    self.separators = {}
    self.buttons = {}

    frame:SetScript("OnUpdate", function() self:UpdateHover() end)
    frame:SetScript("OnHide", function()
        if self.hovered and self.buttons[self.hovered] then
            self:SetButtonHover(self.buttons[self.hovered], false)
        end
        self:ShowFan(nil)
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

--- Returns the texture of a pool, creating it when needed.
local function Acquire(pool, index, create)
    local item = pool[index]
    if not item then
        item = create()
        pool[index] = item
    end
    return item
end

--- Lays the sectors out for the given slots.
function Wheel:Layout(slots)
    local frame = self.frame
    local count = #slots
    local step = TWO_PI / count
    self.slots = slots
    self.count = count
    self.step = step

    frame:SetScale(ns.settings.scale)

    -- Sector borders sit half a step away from the sector centers.
    for i = 1, count do
        local separator = Acquire(self.separators, i, function()
            local texture = frame:CreateTexture(nil, "ARTWORK", nil, 1)
            texture:SetColorTexture(unpack(COLORS.separator))
            return texture
        end)
        PlaceStrip(separator, (i - 0.5) * step, HUB, OUTER, SEPARATOR_WIDTH)
        separator:Show()
    end
    for i = count + 1, #self.separators do
        self.separators[i]:Hide()
    end

    -- The highlight is a fan of thin strips covering one sector; it is placed
    -- on the hovered sector by ShowFan.
    local strips = ceil(step * OUTER / FAN_SPACING) + 1
    self.fanCount = strips
    for i = 1, strips do
        Acquire(self.fan, i, function()
            local texture = frame:CreateTexture(nil, "BORDER")
            texture:SetColorTexture(unpack(COLORS.highlight))
            texture:AddMaskTexture(self.discMask)
            return texture
        end)
    end
    for _, strip in ipairs(self.fan) do
        strip:Hide()
    end
    self.fanSector = nil

    -- A wheel without icons always shows its labels, so it is never empty.
    local showIcons = ns.settings.showIcons
    local showLabels = ns.settings.showLabels or not showIcons
    for i = 1, count do
        local button = Acquire(self.buttons, i, function()
            local icon = frame:CreateTexture(nil, "OVERLAY")
            local mask = frame:CreateMaskTexture()
            mask:SetTexture(CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            mask:SetAllPoints(icon)
            icon:AddMaskTexture(mask)
            local check = frame:CreateTexture(nil, "OVERLAY", nil, 2)
            check:SetTexture(CHECK_TEXTURE)
            check:SetSize(24, 24)
            local label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            label:SetWordWrap(true)
            return { icon = icon, check = check, label = label }
        end)
        local slot = slots[i]
        local angle = (i - 1) * step
        local x, y = sin(angle) * ICON_RADIUS, cos(angle) * ICON_RADIUS
        local label, check = button.label, button.check
        label:ClearAllPoints()
        check:ClearAllPoints()
        if showIcons then
            -- Pull the icon up a little so icon and label are centered together.
            if showLabels then
                y = y + 7
            end
            label:SetFontObject("GameFontNormalSmall")
            label:SetWidth(96)
            label:SetPoint("TOP", button.icon, "BOTTOM", 0, -4)
            check:SetPoint("CENTER", button.icon, "TOPRIGHT", -4, -4)
        else
            -- Text only: the label takes the place of the icon.
            label:SetFontObject("GameFontNormal")
            label:SetWidth(110)
            label:SetPoint("CENTER", x, y)
        end
        button.x, button.y = x, y
        button.current = slot.current == true
        button.icon:SetTexture(Actions:GetIcon(slot))
        button.icon:SetShown(showIcons)
        label:SetText(Actions:GetLabel(slot))
        label:SetShown(showLabels)
        if not showIcons then
            -- The label box is wider than its text: hug the text itself.
            local textWidth = math.min(label:GetStringWidth(), label:GetWidth())
            check:SetPoint("RIGHT", label, "CENTER", -textWidth / 2, 0)
        end
        check:SetShown(button.current)
        self:SetButtonHover(button, false)
    end
    for i = count + 1, #self.buttons do
        local button = self.buttons[i]
        button.icon:Hide()
        button.check:Hide()
        button.label:Hide()
    end
end

function Wheel:SetButtonHover(button, hovered)
    local size = hovered and ICON_SIZE * 1.15 or ICON_SIZE
    button.icon:SetSize(size, size)
    button.icon:ClearAllPoints()
    button.icon:SetPoint("CENTER", button.x, button.y)
    local color = COLORS.label
    if hovered then
        color = COLORS.labelHover
    elseif button.current then
        color = COLORS.labelCurrent
    end
    button.label:SetTextColor(unpack(color))
end

--- Rotates the highlight fan onto a sector, or hides it (nil).
function Wheel:ShowFan(sector)
    if sector == self.fanSector then
        return
    end
    self.fanSector = sector
    local strips = self.fanCount
    if not sector then
        for i = 1, strips do
            self.fan[i]:Hide()
        end
        return
    end
    local step = self.step
    local first = (sector - 1) * step - step / 2
    for i = 1, strips do
        local strip = self.fan[i]
        PlaceStrip(strip, first + step * (i - 1) / (strips - 1), 0, OUTER, FAN_SPACING + 1.5)
        strip:Show()
    end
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
    if sqrt(dx * dx + dy * dy) < HUB then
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
    if self.hovered and self.buttons[self.hovered] then
        self:SetButtonHover(self.buttons[self.hovered], false)
    end
    self.hovered = sector
    self:ShowFan(sector)

    local center = self.centerText
    if sector then
        self:SetButtonHover(self.buttons[sector], true)
        center:SetText(Actions:GetLabel(self.slots[sector]))
        center:SetTextColor(unpack(COLORS.labelHover))
    else
        center:SetText(self.idleText)
        center:SetTextColor(unpack(COLORS.muted))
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
    self:Layout(slots)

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
    self:ShowSlots(ns.settings.slots, sticky, L["WHEEL_CANCEL"])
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

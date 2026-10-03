--[[----------------------------------------------------------------------------
    RolePing - Radial wheel
    Hold the bound key: the wheel opens under the cursor. Move the mouse
    towards a sector (picked by angle, the distance does not matter) and
    release the key to perform it. Releasing over the hub cancels.

    A quick tap keeps the wheel open instead: then a left click picks the
    sector under the cursor and a right click, Escape or the key closes it.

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

local COLORS = {
    rim = { 0.30, 0.24, 0.15, 0.95 },
    disc = { 0.03, 0.03, 0.04, 0.88 },
    highlight = { 0.24, 0.24, 0.26, 0.95 },
    separator = { 0.30, 0.24, 0.15, 1 },
    hub = { 0.02, 0.02, 0.02, 0.96 },
    label = { 1, 0.82, 0 },
    labelHover = { 1, 1, 1 },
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

--- Lays the sectors out for the current slots. Called lazily before opening.
function Wheel:Layout()
    local frame = self.frame
    local slots = ns.settings.slots
    local count = #slots
    local step = TWO_PI / count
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

    -- The highlight is a fan of thin strips covering one sector; it is laid
    -- out around the top and rotated to the hovered sector when shown.
    local strips = ceil(step * OUTER / FAN_SPACING) + 1
    self.fanCount = strips
    for i = 1, math.max(strips, #self.fan) do
        local strip = self.fan[i]
        if i <= strips then
            strip = Acquire(self.fan, i, function()
                local texture = frame:CreateTexture(nil, "BORDER")
                texture:SetColorTexture(unpack(COLORS.highlight))
                texture:AddMaskTexture(self.discMask)
                return texture
            end)
        end
        if strip then
            strip:Hide()
        end
    end
    self.fanSector = nil

    for i = 1, count do
        local button = Acquire(self.buttons, i, function()
            local icon = frame:CreateTexture(nil, "OVERLAY")
            local mask = frame:CreateMaskTexture()
            mask:SetTexture(CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            mask:SetAllPoints(icon)
            icon:AddMaskTexture(mask)
            local label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            label:SetWidth(96)
            label:SetWordWrap(true)
            label:SetPoint("TOP", icon, "BOTTOM", 0, -4)
            return { icon = icon, label = label }
        end)
        local slot = slots[i]
        local angle = (i - 1) * step
        -- Pull the icon up a little so icon and label are centered together.
        local x, y = sin(angle) * ICON_RADIUS, cos(angle) * ICON_RADIUS
        if ns.settings.showLabels then
            y = y + 7
        end
        button.x, button.y = x, y
        button.icon:SetTexture(Actions:GetIcon(slot))
        button.label:SetText(Actions:GetLabel(slot))
        button.label:SetShown(ns.settings.showLabels)
        button.icon:Show()
        self:SetButtonHover(button, false)
    end
    for i = count + 1, #self.buttons do
        self.buttons[i].icon:Hide()
        self.buttons[i].label:Hide()
    end

    self.dirty = false
end

function Wheel:SetButtonHover(button, hovered)
    local size = hovered and ICON_SIZE * 1.15 or ICON_SIZE
    button.icon:SetSize(size, size)
    button.icon:ClearAllPoints()
    button.icon:SetPoint("CENTER", button.x, button.y)
    button.label:SetTextColor(unpack(hovered and COLORS.labelHover or COLORS.label))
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
        center:SetText(Actions:GetLabel(ns.settings.slots[sector]))
        center:SetTextColor(unpack(COLORS.labelHover))
    else
        center:SetText(L["WHEEL_CANCEL"])
        center:SetTextColor(unpack(COLORS.muted))
    end
end

--------------------------------------------------------------------------------
-- Opening and closing
--------------------------------------------------------------------------------

--- Opens the wheel centered on the mouse cursor.
function Wheel:Open(sticky)
    if not self.frame then
        self:Build()
    end
    if self.dirty ~= false or self.count ~= #ns.settings.slots then
        self:Layout()
    else
        -- Labels such as the current language may have changed.
        for i, button in ipairs(self.buttons) do
            if i <= self.count then
                button.label:SetText(Actions:GetLabel(ns.settings.slots[i]))
            end
        end
    end

    local frame = self.frame
    local scale = frame:GetEffectiveScale()
    local x, y = GetCursorPosition()
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)

    self.openedAt = GetTime()
    self.sticky = sticky or false
    self.hovered = false -- forces the first UpdateHover to refresh everything
    frame:Show()
    self:UpdateHover()
end

function Wheel:Close()
    if self.frame then
        self.frame:Hide()
    end
end

function Wheel:IsOpen()
    return self.frame and self.frame:IsShown()
end

--- Closes the wheel and performs the action of a sector.
function Wheel:Perform(sector)
    local slot = ns.settings.slots[sector]
    self:Close()
    Actions:Run(slot)
end

--- Key binding handler (see Bindings.xml).
function Wheel:OnKey(keystate)
    if keystate == "down" then
        if self:IsOpen() and self.sticky then
            self:Close()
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
    elseif GetTime() - self.openedAt < TAP_TIME then
        self.sticky = true
    else
        self:Close()
    end
end

function Wheel:OnInitialize()
    self.dirty = true
    ns:RegisterMessage("RP_SETTINGS_CHANGED", function() self.dirty = true end)
    ns:RegisterMessage("RP_LOCALE_CHANGED", function() self.dirty = true end)
end

--- Global entry point used by Bindings.xml.
function RolePing_OnWheelKey(keystate)
    Wheel:OnKey(keystate)
end

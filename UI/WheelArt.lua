--[[----------------------------------------------------------------------------
    Theatrics - Wheel art
    Draws a wheel: what is behind, the lit sector, the center, and the icon and
    the name of each action. It knows nothing of keys or of the mouse. Whoever
    uses it says what is lit, and how much.

    Angles go clockwise from the top, like the sectors.
------------------------------------------------------------------------------]]

local _, ns = ...

local Theme = ns.Theme
local Actions = ns.Actions

local WheelArt = {}
WheelArt.__index = WheelArt
ns.WheelArt = WheelArt

local TWO_PI = math.pi * 2
local QUARTER, HALF = math.pi / 2, math.pi
local sin, cos, atan2, floor = math.sin, math.cos, math.atan2, math.floor

local CLEAR = "CLAMPTOBLACKADDITIVE" -- a mask lets nothing through outside its image
local HALF_MASK_SIZE = Theme.OUTER * 3 -- it covers the sectors however it is turned

-- The icons of the game bring an edge of their own.
local ICON_CROP_START, ICON_CROP_END = 0.07, 0.93
local GROWTH = 0.16 -- how much the icon grows when its sector is lit
local CROWDED, CROWDED_SIZE = 9, 0.9 -- from so many sectors on, the icons are smaller and do not touch
local MOST_NAMED = 9 -- with more, the names run into the icons beside them, and only the center says them

local LABEL_FONT, LABEL_WIDTH = "GameFontNormalSmallOutline", 88
local ALONE_FONT, ALONE_WIDTH = "GameFontNormalOutline", 110 -- a name without an icon
local LABEL_LINES = 2
local LABEL_GAP = 3
local CHECK_SIZE = 24
local CHECK_OFFSET = 0.4 -- from the center of the icon to the check, by the size of the icon
-- The center has up to three texts, one over the other. The first and the last one have less room in the circle.
local TITLE_WIDTH, KIND_WIDTH, DETAIL_WIDTH = 108, 84, 100
local CENTER_LINES = 5
local CENTER_GAP = 2
local MOVED_LEVEL = 5 -- how much higher than the others an action is while the mouse carries it

--- Returns the item of a list at a position, creating it when it is not there.
local function Acquire(list, index, create)
    local item = list[index]
    if not item then
        item = create()
        list[index] = item
    end
    return item
end

--- Hides what a wheel with more sectors left.
local function HideFrom(list, index)
    for i = index, #list do
        list[i]:Hide()
    end
end

local function CreateImage(frame, layer, sublevel, size)
    local texture = frame:CreateTexture(nil, layer, nil, sublevel)
    texture:SetSize(size, size)
    texture:SetPoint("CENTER")
    return texture
end

--- Returns a frame of the size of the wheel, over the one it is in by so many levels.
local function CreateLayer(parent, level)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize((Theme.OUTER + Theme.RIM) * 2, (Theme.OUTER + Theme.RIM) * 2)
    frame:SetPoint("CENTER")
    frame:SetFrameLevel(parent:GetFrameLevel() + level)
    return frame
end

--- Puts the image of a line along a radius, from the center of the wheel to its rim.
local function PlaceLine(line, angle)
    local middle = (Theme.HUB + Theme.OUTER) / 2
    line:SetPoint("CENTER", sin(angle) * middle, cos(angle) * middle)
    line:SetRotation(QUARTER - angle) -- the image lies flat, and the game turns to the left
end

--- Creates a wheel in the center of a frame.
function WheelArt.New(parent)
    local self = setmetatable({ lines = {}, jewels = {}, actions = {} }, WheelArt)
    self.canvas = CreateLayer(parent, 0)
    local base = CreateLayer(self.canvas, 1)
    self.base = base
    self.cover = CreateLayer(self.canvas, 3)
    self.top = CreateLayer(self.canvas, 4)

    self.plate = CreateImage(base, "BACKGROUND", 0, Theme.PLATE_REACH * 2)
    self.hub = CreateImage(self.cover, "ARTWORK", 2, Theme.HUB_REACH * 2)

    -- The light has a frame of its own, so that it can go later than what is around it.
    self.glow = CreateLayer(self.canvas, 2)
    -- The lit sector is the whole disc lit, seen through two halves that are turned to its two sides.
    self.beam = CreateImage(self.glow, "BORDER", 0, Theme.OUTER * 2)
    self.beamMasks, self.beamEdges = {}, {}
    for i = 1, 2 do
        local mask = self.glow:CreateMaskTexture()
        mask:SetTexture(Theme.HALF_MASK, CLEAR, CLEAR)
        mask:SetSize(HALF_MASK_SIZE, HALF_MASK_SIZE)
        mask:SetPoint("CENTER")
        self.beam:AddMaskTexture(mask)
        self.beamMasks[i] = mask
        local edge = self.glow:CreateTexture(nil, "BORDER", nil, 1)
        edge:SetSize(Theme.OUTER - Theme.HUB, Theme.LINE_WIDTH)
        self.beamEdges[i] = edge
    end

    local function CreateCenterText(font, width)
        local text = self.cover:CreateFontString(nil, "OVERLAY", font)
        text:SetWidth(width)
        text:SetWordWrap(true)
        text:SetMaxLines(CENTER_LINES)
        return text
    end
    self.kind = CreateCenterText("GameFontNormalSmall", KIND_WIDTH)
    self.title = CreateCenterText("GameFontNormal", TITLE_WIDTH)
    self.detail = CreateCenterText("GameFontNormalSmall", DETAIL_WIDTH)
    return self
end

--------------------------------------------------------------------------------
-- Laying it out
--------------------------------------------------------------------------------

--- Puts the lines between the sectors, and the jewels of the rim.
function WheelArt:LayoutRim()
    local base, look, count, step = self.base, self.look, self.count, self.step
    local lineCount = look.line and count or 0
    for i = 1, lineCount do
        local line = Acquire(self.lines, i, function()
            return base:CreateTexture(nil, "BACKGROUND", nil, 1)
        end)
        line:SetTexture(look.line)
        line:SetSize(Theme.OUTER - Theme.HUB, Theme.LINE_WIDTH)
        PlaceLine(line, (i - 0.5) * step)
        line:Show()
    end
    HideFrom(self.lines, lineCount + 1)

    local jewelCount = look.jewel and (look.jewelCount or count) or 0
    for i = 1, jewelCount do
        local jewel = Acquire(self.jewels, i, function()
            return CreateImage(self.cover, "ARTWORK", 1, Theme.JEWEL_REACH * 2)
        end)
        local angle = look.jewelCount and (i - 1) * TWO_PI / look.jewelCount or (i - 0.5) * step
        jewel:SetTexture(look.jewel)
        jewel:SetPoint("CENTER", sin(angle) * look.jewelRadius, cos(angle) * look.jewelRadius)
        jewel:Show()
    end
    HideFrom(self.jewels, jewelCount + 1)
end

--- Creates the pieces of an action: its border, its icon, its name and the check of the language in use.
function WheelArt:CreateAction()
    local frame = CreateLayer(self.top, 0)
    local border = frame:CreateTexture(nil, "ARTWORK")
    border:SetPoint("CENTER")
    local icon = frame:CreateTexture(nil, "ARTWORK", nil, 1)
    icon:SetPoint("CENTER")
    icon:SetTexCoord(ICON_CROP_START, ICON_CROP_END, ICON_CROP_START, ICON_CROP_END)
    local mask = frame:CreateMaskTexture()
    mask:SetAllPoints(icon)
    local check = CreateImage(frame, "OVERLAY", 1, CHECK_SIZE)
    check:SetTexture(Theme.CHECK)
    local label = frame:CreateFontString(nil, "OVERLAY", LABEL_FONT)
    label:SetWordWrap(true)
    label:SetMaxLines(LABEL_LINES)
    frame.border, frame.icon, frame.mask, frame.check, frame.label = border, icon, mask, check, label
    return frame
end

--- Returns the sector that is towards a place, given from the center of the wheel, however far it is.
function WheelArt:FindSector(x, y)
    -- Clockwise from the top, so sector 1 is centered at the top.
    local angle = atan2(x, y) % TWO_PI
    return floor((angle + self.step / 2) / self.step) % self.count + 1
end

--- Gives the icon of an action the shape that the player chose, with the border of the look if it has one.
function WheelArt:ShapeAction(action, hasIcon)
    local shape, border = self.shape, self.look.borders[self.shape]
    if action.shape ~= shape then
        local maskImage = Theme.ICON_MASKS[shape]
        if action.isMasked then
            action.icon:RemoveMaskTexture(action.mask)
        end
        if maskImage then
            action.mask:SetTexture(maskImage, CLEAR, CLEAR)
            action.icon:AddMaskTexture(action.mask)
        end
        action.shape, action.isMasked = shape, maskImage ~= nil
    end
    action.border:SetTexture(border)
    action.border:SetShown(hasIcon and border ~= nil)
end

--- Puts what an action shows in its place, around the center of its frame.
function WheelArt:LayoutAction(action, slot, hasIcon, hasLabel)
    local label, check = action.label, action.check
    self:ShapeAction(action, hasIcon)
    action.icon:SetTexture(Actions:GetIcon(slot))
    action.icon:SetShown(hasIcon)

    label:SetFontObject(hasIcon and LABEL_FONT or ALONE_FONT)
    label:SetWidth(hasIcon and LABEL_WIDTH or ALONE_WIDTH)
    label:SetText(Actions:GetLabel(slot))
    label:SetShown(hasLabel)
    label:ClearAllPoints()
    check:ClearAllPoints()
    action.rise = 0
    if hasIcon then
        label:SetPoint("TOP", action, "CENTER", 0, -self.iconSize / 2 - self.borderWidth - LABEL_GAP)
        check:SetPoint("CENTER", self.iconSize * CHECK_OFFSET, self.iconSize * CHECK_OFFSET)
        if hasLabel then
            -- The icon and the name are centered together.
            action.rise = (label:GetStringHeight() + LABEL_GAP) / 2
        end
    else
        label:SetPoint("CENTER")
        -- The box of the name is wider than its text, and the check goes beside the text.
        check:SetPoint("RIGHT", label, "CENTER", -math.min(label:GetStringWidth(), ALONE_WIDTH) / 2, 0)
    end
    action.isCurrent = slot.current == true
    check:SetShown(action.isCurrent)
end

--- Draws a wheel with these sectors, as the options say, and with none of them lit.
--- @param slots table list of slots, clockwise from the top
function WheelArt:Layout(slots)
    local look, count = Theme:GetLook(), #slots
    self.look, self.count, self.step = look, count, TWO_PI / count
    self.shape = Theme.ICON_SIZES[ns.settings.iconShape] and ns.settings.iconShape or Theme.ICON_SHAPES[1]
    self.borderWidth = look.borders[self.shape] and look.borderWidth or 0
    self.iconSize = Theme.ICON_SIZES[self.shape] * (count >= CROWDED and CROWDED_SIZE or 1)
    self.plate:SetTexture(look.plate)
    self.hub:SetTexture(look.hub)
    self.beam:SetTexture(look.lit)
    for _, edge in ipairs(self.beamEdges) do
        edge:SetShown(look.litEdge ~= nil)
        if look.litEdge then
            edge:SetTexture(look.litEdge)
        end
    end
    self:LayoutRim()

    -- A wheel without icons always has its names, so it is never empty.
    local hasIcons = ns.settings.showIcons
    local hasLabels = not hasIcons or (ns.settings.showLabels and count <= MOST_NAMED)
    for i, slot in ipairs(slots) do
        local action = Acquire(self.actions, i, function()
            return self:CreateAction()
        end)
        self:LayoutAction(action, slot, hasIcons, hasLabels)
        self:PlaceAction(i, 1, 1, 1)
        self:SetActionLight(i, 0)
        action:Show()
    end
    HideFrom(self.actions, count + 1)
    self:SetBeam(0, 0)
    self:SetSize(1)
    self:SetOpacity(1, 1)
end

--------------------------------------------------------------------------------
-- What changes while it is open
--------------------------------------------------------------------------------

--- Returns the height that a text of the center takes, with the gap to the next one.
local function ShowCenterText(text, content, color)
    text:SetText(content or "")
    text:SetShown(content ~= nil)
    if not content then
        return 0
    end
    text:SetTextColor(unpack(color))
    return text:GetStringHeight() + CENTER_GAP
end

--- Writes in the center. Only the title has to be there.
function WheelArt:SetCenter(title, titleColor, kind, detail, detailColor)
    local above = ShowCenterText(self.kind, kind, Theme.MUTED_COLOR)
    local below = ShowCenterText(self.detail, detail, detailColor)
    ShowCenterText(self.title, title, titleColor)
    -- The three are centered together.
    self.title:SetPoint("CENTER", 0, (below - above) / 2)
    self.kind:SetPoint("BOTTOM", self.title, "TOP", 0, CENTER_GAP)
    self.detail:SetPoint("TOP", self.title, "BOTTOM", 0, -CENTER_GAP)
end

--- Says in the center what an action would do, or only its name.
function WheelArt:TellAction(slot, hasDetails)
    if not hasDetails then
        self:SetCenter(Actions:GetLabel(slot), self.look.litColor)
        return
    end
    local told = Actions:Describe(slot)
    if told.said then
        self:SetCenter(told.said, Theme.SAID_COLOR, told.kind)
        return
    end
    local detailColor = Theme.LANGUAGE_COLOR
    if told.hasTarget ~= nil then
        detailColor = told.hasTarget and Theme.TARGET_COLOR or Theme.MUTED_COLOR
    end
    self:SetCenter(told.name, self.look.labelColor, told.kind, told.detail, detailColor)
end

--- Makes the whole wheel smaller or bigger around its center. 1 is the size that the player chose.
function WheelArt:SetSize(size)
    self.canvas:SetScale(size)
end

--- Lets see through the whole wheel, and once more through what is behind and between the actions.
function WheelArt:SetOpacity(whole, around)
    self.canvas:SetAlpha(whole)
    self.base:SetAlpha(around)
    self.cover:SetAlpha(around)
end

--- Lights the sector that is centered at an angle, from not at all (0) to fully (1).
function WheelArt:SetBeam(angle, light)
    self.beam:SetAlpha(light)
    -- Each half lets through what is to its right, so the second one is turned around.
    self.beamMasks[1]:SetRotation(self.step / 2 - angle)
    self.beamMasks[2]:SetRotation(HALF - self.step / 2 - angle)
    for i, edge in ipairs(self.beamEdges) do
        edge:SetAlpha(light)
        PlaceLine(edge, angle + (i == 1 and -1 or 1) * self.step / 2)
    end
end

--- Puts an action on its way from the center of the wheel (0) to its place (1), with a size and an opacity.
function WheelArt:PlaceAction(index, part, size, opacity)
    local action, angle = self.actions[index], (index - 1) * self.step
    local radius = Theme.ICON_RADIUS * part
    action:SetScale(size)
    action:SetAlpha(opacity)
    -- An offset is measured in the scale of the frame that moves.
    action:SetPoint("CENTER", self.top, "CENTER", sin(angle) * radius / size, cos(angle) * radius / size + action.rise)
end

--- Takes an action out of its place, to somewhere from the center of the wheel, over the other ones.
function WheelArt:MoveAction(index, x, y, size)
    local action = self.actions[index]
    action:SetScale(size)
    action:SetPoint("CENTER", self.top, "CENTER", x / size, y / size)
    action:SetFrameLevel(self.top:GetFrameLevel() + MOVED_LEVEL)
end

--- Puts back at the height of the others an action that was moved.
function WheelArt:DropAction(index)
    self.actions[index]:SetFrameLevel(self.top:GetFrameLevel())
end

--- Lights an action, from not at all (0) to fully (1): its icon grows and its name changes color.
function WheelArt:SetActionLight(index, light)
    local action, look = self.actions[index], self.look
    local size = self.iconSize * (1 + GROWTH * light)
    action.icon:SetSize(size, size)
    action.border:SetSize(size + self.borderWidth * 2, size + self.borderWidth * 2)
    local from, to = action.isCurrent and Theme.CURRENT_COLOR or look.labelColor, look.litColor
    action.label:SetTextColor(
        from[1] + (to[1] - from[1]) * light,
        from[2] + (to[2] - from[2]) * light,
        from[3] + (to[3] - from[3]) * light
    )
end

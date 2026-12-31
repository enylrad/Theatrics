--[[----------------------------------------------------------------------------
    Theatrics - Wheel motion
    Moves the drawing of a wheel: how it opens, how the light goes from sector
    to sector, and how it closes. It changes only what is seen. What the player
    chooses never waits for it.
------------------------------------------------------------------------------]]

local _, ns = ...

local WheelMotion = {}
WheelMotion.__index = WheelMotion
ns.WheelMotion = WheelMotion

WheelMotion.OPENING_ORDER = { "grow", "unfold", "fade" } -- as the options list them

local TWO_PI = math.pi * 2
local exp, max, min = math.exp, math.max, math.min

-- Seconds.
local OPENING_TIME = { grow = 0.15, unfold = 0.26, fade = 0.11 }
local CLOSING_TIME = 0.17
local ACTION_TIME = 0.15 -- what an action takes to unfold
local ACTIONS_DELAY = 0.11 -- between the first action that unfolds and the last one
local LONGEST_FRAME = 0.05 -- after a hitch the motion goes on, instead of jumping to its end

-- Seconds that something takes to cover most (63 %) of what it has left.
local TURN_EASE = 0.038
local LIGHT_EASE = 0.045

local GROW_FROM = 0.72 -- the size that the wheel grows from
local UNFOLD_FROM = 0.4 -- the size that each action unfolds from
local CLOSING_SHRINK = 0.12 -- how much the wheel shrinks when nothing was chosen
local PICKED_GROWTH = 0.34 -- how much the chosen action grows while the wheel goes away
local DARK = 0.02 -- with less light than this, the light starts at the next sector instead of going there

local function Limit(value)
    return max(0, min(1, value))
end

--- Starts fast and ends slowly.
local function EaseOut(part)
    return 1 - (1 - part) ^ 3
end

--- Returns how much of what is left is covered in a frame.
local function Approach(elapsed, ease)
    return 1 - exp(-elapsed / ease)
end

--- Creates the motion of a drawing made with ns.WheelArt.
function WheelMotion.New(art)
    return setmetatable({ art = art, lights = {} }, WheelMotion)
end

--- Starts opening the wheel that the drawing was just laid out with.
--- @param opening string "grow", "unfold" or "fade"
function WheelMotion:Open(opening)
    self.opening = OPENING_TIME[opening] and opening or "grow"
    self.age, self.closing, self.picked, self.pointed = 0, nil, nil, nil
    self.angle, self.light = 0, 0
    for i = 1, self.art.count do
        self.lights[i] = 0
    end
    self:Update(0)
end

--- Goes on from where it was after the drawing was laid out again. The first time, the drawing is there at once.
function WheelMotion:Resume()
    if not self.age then
        self:Open("fade")
        self.age = OPENING_TIME.fade
    end
    for i = 1, self.art.count do
        self.lights[i] = self.lights[i] or 0
    end
    self:Update(0)
end

--- Sends the light to a sector, or puts it out (nil).
function WheelMotion:Point(sector)
    self.pointed = sector
end

--- Starts closing the wheel. The sector that was chosen, if there is one, is the last to go.
function WheelMotion:Close(picked)
    self.closing, self.picked = 0, picked
end

function WheelMotion:IsClosing()
    return self.closing ~= nil
end

--- Takes the light a bit nearer to the sector that is pointed at, by the shorter way.
function WheelMotion:UpdateLight(elapsed, opacity)
    local art, pointed = self.art, self.pointed
    if pointed then
        local goal = (pointed - 1) * art.step
        if self.light < DARK then
            self.angle = goal
        end
        local turn = (goal - self.angle + math.pi) % TWO_PI - math.pi
        self.angle = self.angle + turn * Approach(elapsed, TURN_EASE)
    end
    self.light = self.light + ((pointed and 1 or 0) - self.light) * Approach(elapsed, LIGHT_EASE)
    art:SetBeam(self.angle, self.light * opacity)
end

--- Draws the next frame. Returns false when the wheel has closed.
function WheelMotion:Update(elapsed)
    elapsed = min(elapsed, LONGEST_FRAME)
    self.age = self.age + elapsed
    local gone = 0
    if self.closing then
        self.closing = self.closing + elapsed
        gone = Limit(self.closing / CLOSING_TIME)
        if gone == 1 then
            return false
        end
    end

    local art, picked, count = self.art, self.picked, self.art.count
    local opened = EaseOut(Limit(self.age / OPENING_TIME[self.opening]))
    local isUnfolding = self.opening == "unfold"
    local rest, pickedRest = 1 - gone, 1 - gone ^ 3
    local size = self.opening == "grow" and GROW_FROM + (1 - GROW_FROM) * opened or 1
    if not picked then
        size = size * (1 - CLOSING_SHRINK * gone)
    end
    art:SetSize(size)
    art:SetOpacity(isUnfolding and 1 or opened, rest * (isUnfolding and opened or 1))
    self:UpdateLight(elapsed, picked and pickedRest or rest)

    local lightPart = Approach(elapsed, LIGHT_EASE)
    for i = 1, count do
        local light = self.lights[i] + ((i == self.pointed and 1 or 0) - self.lights[i]) * lightPart
        self.lights[i] = light
        art:SetActionLight(i, light)
        local part = isUnfolding and EaseOut(Limit((self.age - (i - 1) * ACTIONS_DELAY / count) / ACTION_TIME)) or 1
        local isPicked = i == picked
        local actionSize = UNFOLD_FROM + (1 - UNFOLD_FROM) * part + (isPicked and PICKED_GROWTH * EaseOut(gone) or 0)
        art:PlaceAction(i, part, actionSize, part * (isPicked and pickedRest or rest))
    end
    return true
end

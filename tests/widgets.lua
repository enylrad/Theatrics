--[[----------------------------------------------------------------------------
    The interface of the game, made up: a screen, a mouse, and widgets that draw
    nothing and keep what a player would read. A test file gets it by calling
    suite.useInterface() first.

    A method that is not here is an error, as in the game. When UI/ starts using
    another one, it is added after reading in the source of the client that it
    exists. How anything looks is only seen in the game.
------------------------------------------------------------------------------]]

local game = ...

local FRAME_SECONDS = 1 / 60

game.screen = { width = 1600, height = 900 }
game.mouse = { x = 800, y = 450 }
game.time = 0

local createListener = _G.CreateFrame -- of game.lua: it hears the events and nothing else
local widgets = {} -- in the order they were created

local methods = {}
local metatable = {
    __index = function(_, name)
        -- The addon starts its own fields in lower case, and asks if they are there.
        if type(name) == "string" and name:match("^%u") then
            return methods[name] or error("the game has no " .. name, 2)
        end
    end,
}

local function NewWidget(kind, parent)
    local widget = setmetatable({ kind = kind, parent = parent, isShown = true, scale = 1, scripts = {} }, metatable)
    widgets[#widgets + 1] = widget
    return widget
end

-- What only changes how something looks.
for _, name in ipairs({
    "AddMaskTexture",
    "RemoveMaskTexture",
    "SetAllPoints",
    "SetAlpha",
    "SetColorTexture",
    "SetFontObject",
    "SetFrameLevel",
    "SetFrameStrata",
    "SetMaxLines",
    "SetRotation",
    "SetTextColor",
    "SetTexCoord",
    "SetTexture",
    "SetWordWrap",
}) do
    methods[name] = function() end
end

function _G.CreateFrame(kind, name, parent)
    local frame = NewWidget(kind, parent)
    frame.name = name
    frame.listener = createListener()
    return frame
end

function methods.CreateTexture(self)
    return NewWidget("Texture", self)
end
methods.CreateMaskTexture = methods.CreateTexture

function methods.CreateFontString(self)
    return NewWidget("FontString", self)
end

function methods.EnableMouse(self, takesMouse)
    self.takesMouse = takesMouse
end

function methods.GetFrameLevel()
    return 1
end

function methods.GetName(self)
    return self.name
end

--------------------------------------------------------------------------------
-- Events and scripts
--------------------------------------------------------------------------------

function methods.RegisterEvent(self, event)
    self.listener:RegisterEvent(event)
end

function methods.SetScript(self, script, handler)
    self.scripts[script] = handler
    self.listener:SetScript(script, handler)
end

local function Run(widget, script, ...)
    if widget.scripts[script] then
        widget.scripts[script](widget, ...)
    end
end

--------------------------------------------------------------------------------
-- Being there
--------------------------------------------------------------------------------

function methods.SetShown(self, isShown)
    if self.isShown == isShown then
        return
    end
    self.isShown = isShown
    Run(self, isShown and "OnShow" or "OnHide")
end

function methods.Show(self)
    self:SetShown(true)
end

function methods.Hide(self)
    self:SetShown(false)
end

function methods.IsShown(self)
    return self.isShown
end

local function IsVisible(widget)
    return widget.isShown and (not widget.parent or IsVisible(widget.parent))
end

--------------------------------------------------------------------------------
-- Texts
--------------------------------------------------------------------------------

local LETTER_WIDTH, LINE_HEIGHT = 6, 12

function methods.SetText(self, text)
    self.text = text
end

function methods.GetStringWidth(self)
    return #(self.text or "") * LETTER_WIDTH
end

function methods.GetStringHeight()
    return LINE_HEIGHT
end

--- Returns the texts that are on the screen, in the order they were created.
function game.takeTexts()
    local texts = {}
    for _, widget in ipairs(widgets) do
        if widget.kind == "FontString" and widget.text and IsVisible(widget) then
            texts[#texts + 1] = widget.text
        end
    end
    return texts
end

--------------------------------------------------------------------------------
-- Places. The lower left corner of the screen is 0, 0
--------------------------------------------------------------------------------

function methods.SetSize(self, width, height)
    self.width, self.height = width, height
end

function methods.SetWidth(self, width)
    self.width = width
end

function methods.GetWidth(self)
    return self.width
end

function methods.SetScale(self, scale)
    self.scale = scale
end

function methods.GetEffectiveScale(self)
    return self.scale * (self.parent and self.parent:GetEffectiveScale() or 1)
end

function methods.SetClampedToScreen(self, isClamped)
    self.isClamped = isClamped
end

function methods.ClearAllPoints(self)
    self.x, self.y = nil, nil
end

--- Only the place of a frame on the screen is kept.
function methods.SetPoint(self, point, anchor, anchorPoint, x, y)
    if point == "CENTER" and anchor == _G.UIParent and anchorPoint == "BOTTOMLEFT" then
        self.x, self.y = x, y
    end
end

--- Returns where the center is, in the scale of the frame, after moving it inside the screen as the game does.
function methods.GetCenter(self)
    if not self.x then
        return nil
    end
    local scale = self:GetEffectiveScale()
    local function Fit(value, size, room)
        return math.max(size / 2, math.min(room / scale - size / 2, value))
    end
    if self.isClamped then
        return Fit(self.x, self.width, game.screen.width), Fit(self.y, self.height, game.screen.height)
    end
    return self.x, self.y
end

--------------------------------------------------------------------------------
-- Mouse and time
--------------------------------------------------------------------------------

_G.UIParent = _G.CreateFrame("Frame", "UIParent")
_G.UISpecialFrames = {}
_G.StaticPopupDialogs = {}
_G.tinsert = table.insert

function _G.GetCursorPosition()
    return game.mouse.x, game.mouse.y
end

function _G.GetTime()
    return game.time
end

--- Lets the game draw for some seconds, one frame at least.
function game.wait(seconds)
    local finish = game.time + (seconds or 0)
    repeat
        game.time = game.time + FRAME_SECONDS
        for _, widget in ipairs(widgets) do
            if IsVisible(widget) then
                Run(widget, "OnUpdate", FRAME_SECONDS)
            end
        end
    until game.time >= finish
end

--- Puts the mouse somewhere on the screen, and lets the game draw it.
function game.moveMouse(x, y)
    game.mouse.x, game.mouse.y = x, y
    game.wait()
end

--- Clicks a frame.
function game.click(frame, button)
    assert(IsVisible(frame) and frame.takesMouse, "nobody can click that")
    Run(frame, "OnMouseDown", button or "LeftButton")
end

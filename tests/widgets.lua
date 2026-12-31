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
local BUTTONS = { Button = true, CheckButton = true }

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
    local widget = { kind = kind, parent = parent, isShown = true, scale = 1, scripts = {}, points = {} }
    setmetatable(widget, metatable)
    widgets[#widgets + 1] = widget
    return widget
end

function _G.CreateColor(...)
    return { ... }
end

-- What only changes how something looks.
for _, name in ipairs({
    "AddMaskTexture",
    "RemoveMaskTexture",
    "SetAlpha",
    "SetAutoFocus",
    "SetColorTexture",
    "SetCursorPosition",
    "SetClipsChildren",
    "SetFontObject",
    "SetFrameLevel",
    "SetFrameStrata",
    "SetGradient",
    "SetHorizTile",
    "SetHitRectInsets",
    "SetJustifyH",
    "SetMaxLetters",
    "SetMaxLines",
    "SetMovable",
    "SetMultiLine",
    "SetNormalTexture",
    "Raise",
    "SetPushedTexture",
    "SetRotation",
    "SetTextColor",
    "SetTexCoord",
    "SetTexture",
    "SetToplevel",
    "SetVertTile",
    "SetWordWrap",
}) do
    methods[name] = function() end
end

-- The client draws nothing for art that it does not have, and says nothing. Here it is a fault.
for _, name in ipairs({ "SetAtlas", "SetHighlightAtlas" }) do
    methods[name] = function(_, atlas)
        assert(C_Texture.GetAtlasInfo(atlas), "this game does not have the art " .. tostring(atlas))
    end
end

-- What the templates of the game bring with them, for those whose pieces the addon uses.
local templates = {}

function _G.CreateFrame(kind, name, parent, template)
    local frame = NewWidget(kind, parent)
    frame.name = name
    frame.listener = createListener()
    if kind == "EditBox" then
        frame.text = ""
    end
    if templates[template] then
        templates[template](frame)
    end
    return frame
end

function templates.DefaultPanelBaseTemplate(frame)
    frame.TitleContainer = { TitleText = frame:CreateFontString() }
end

function templates.LargeSideTabButtonTemplate(tab)
    tab.Icon = tab:CreateTexture()
    function tab.SetFillToInterior() end
    function tab.SetCustomOnMouseUpHandler(_, handler)
        tab.scripts.OnMouseUp = handler
    end
    function tab.SetChecked(_, isChecked)
        assert(type(isChecked) == "boolean", "SetChecked takes true or false")
        tab.isChecked = isChecked
    end
end

function templates.InputBoxInstructionsTemplate(editBox)
    editBox.Instructions = editBox:CreateFontString()
end
templates.SearchBoxTemplate = templates.InputBoxInstructionsTemplate

function templates.UIRadioButtonTemplate(button)
    button:SetSize(16, 16)
    button.text = button:CreateFontString()
    button.text:SetPoint("LEFT", button, "RIGHT", 5, 0)
end

function templates.UICheckButtonTemplate(button)
    button:SetSize(32, 32)
end

--- A list that opens. What it says is the choice of now, once its menu was made.
function templates.WowStyle1DropdownTemplate(dropdown)
    dropdown:SetSize(120, 25)
    dropdown.text = dropdown:CreateFontString()
    dropdown.text:SetPoint("LEFT")
    function dropdown.IsMenuOpen()
        return dropdown.isOpen == true
    end
    function dropdown.GenerateMenu()
        assert(not dropdown.isOpen, "the menu is made again while the player chooses in it")
        dropdown.choices = {}
        local menu = {}
        function menu.CreateRadio(_, label, isChosen, choose, value)
            dropdown.choices[label] = function()
                dropdown.isOpen = true
                choose(value)
                dropdown.isOpen = false
                dropdown.text:SetText(label)
            end
            if isChosen(value) then
                dropdown.text:SetText(label)
            end
        end
        dropdown.generate(dropdown, menu)
    end
    function dropdown.SetupMenu(_, generate)
        dropdown.generate = generate
        dropdown.GenerateMenu()
    end
end

--- Moving it tells the addon, also when it is the addon that moves it.
function templates.MinimalSliderWithSteppersTemplate(slider)
    slider.label = slider:CreateFontString()
    slider.label:SetPoint("LEFT", slider, "RIGHT", 6, 0)
    function slider.Init(_, value, min, max, steps, formatters)
        slider.min, slider.max, slider.step = min, max, (max - min) / steps
        slider.format = formatters[_G.MinimalSliderWithSteppersMixin.Label.Right]
        slider.value = value
        slider.label:SetText(slider.format(value))
    end
    function slider.RegisterCallback(_, event, handler, owner)
        assert(event == _G.MinimalSliderWithSteppersMixin.Event.OnValueChanged, "nobody tells that")
        slider.handler, slider.owner = handler, owner
    end
    function slider.SetValue(_, value)
        assert(value >= slider.min and value <= slider.max, "the slider ends before")
        if slider.value ~= value then
            slider.value = value
            slider.label:SetText(slider.format(value))
            slider.handler(slider.owner, value)
        end
    end
end

function methods.CreateTexture(self)
    return NewWidget("Texture", self)
end
methods.CreateMaskTexture = methods.CreateTexture

function methods.CreateFontString(self)
    return NewWidget("FontString", self)
end

function methods.EnableKeyboard(self, takesKeys)
    self.takesKeys = takesKeys
end

function methods.SetPropagateKeyboardInput(self, passesOn)
    self.passesKeysOn = passesOn
end

function methods.SetEnabled(self, isEnabled)
    self.isDisabled = not isEnabled
end

function methods.SetChecked(self, isChecked)
    self.isChecked = isChecked
end

function methods.GetChecked(self)
    return self.isChecked == true
end

function methods.RegisterForDrag(self, button)
    assert(button == "LeftButton", "only the left button drags")
    self.canDrag = true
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

function methods.HookScript(self, script, handler)
    local before = self.scripts[script]
    self:SetScript(script, function(...)
        if before then
            before(...)
        end
        handler(...)
    end)
end

local function Run(widget, script, ...)
    if widget.scripts[script] then
        widget.scripts[script](widget, ...)
    end
end

--------------------------------------------------------------------------------
-- Being there
--------------------------------------------------------------------------------

local function IsVisible(widget)
    return widget.isShown and (not widget.parent or IsVisible(widget.parent))
end

--- Makes a change, and tells each widget that it puts on the screen or takes away.
local function TellVisible(change)
    local wasVisible = {}
    for _, widget in ipairs(widgets) do
        wasVisible[widget] = IsVisible(widget)
    end
    change()
    for widget, was in pairs(wasVisible) do
        local isVisible = IsVisible(widget)
        if isVisible ~= was then
            Run(widget, isVisible and "OnShow" or "OnHide")
        end
    end
end

function methods.SetShown(self, isShown)
    if self.isShown ~= isShown then
        TellVisible(function()
            self.isShown = isShown
        end)
    end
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

methods.IsVisible = IsVisible

--------------------------------------------------------------------------------
-- Texts
--------------------------------------------------------------------------------

local LETTER_WIDTH, LINE_HEIGHT = 6, 12

--- The game tells an edit box of each change, and whether the player typed it.
local function ChangeText(editBox, text, isTyped)
    if editBox.text ~= text then
        editBox.text, editBox.chosenText = text, nil
        Run(editBox, "OnTextChanged", isTyped)
    end
end

function methods.SetText(self, text)
    if self.kind == "EditBox" then
        return ChangeText(self, text, false)
    end
    if self.kind == "Button" then
        self.caption = self.caption or self:CreateFontString()
        self.caption:SetPoint("CENTER")
        self.caption:SetText(text)
        return
    end
    self.text = text
end

function methods.GetText(self)
    if self.kind == "Button" then
        return self.caption and self.caption.text
    end
    return self.text
end

function methods.SetFocus(self)
    if not self.hasFocus then
        self.hasFocus = true
        Run(self, "OnEditFocusGained")
    end
end

--- Chooses all of its text, to be copied.
function methods.HighlightText(self)
    self.chosenText = self.text
end

function methods.ClearFocus(self)
    if self.hasFocus then
        self.hasFocus = false
        Run(self, "OnEditFocusLost")
    end
end

--- Types in an edit box, in the place of what it has.
function game.type(editBox, text)
    assert(IsVisible(editBox), "nobody can type there")
    editBox:SetFocus()
    ChangeText(editBox, text, true)
end

function methods.GetTextWidth(self)
    return self.caption:GetStringWidth()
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
-- Lists. All their cells are made at once, where the game only makes the ones that are seen
--------------------------------------------------------------------------------

_G.ScrollBoxConstants = { RetainScrollPosition = true }
_G.ScrollUtil = {}

function _G.CreateScrollBoxListGridView()
    local view = {}
    function view.SetElementSize(_, width, height)
        view.width, view.height = width, height
    end
    function view.SetElementInitializer(_, kind, initialize)
        view.kind, view.initialize = kind, initialize
    end
    return view
end

function _G.ScrollUtil.InitScrollBoxListWithScrollBar(box, _, view)
    box.cells = {}
    function box.SetDataProvider(_, items)
        game.getPlace(box) -- an error if it has no place yet: the client would show nothing
        for _, cell in ipairs(box.cells) do
            cell:Hide()
        end
        for i, item in ipairs(items) do
            local cell = box.cells[i] or _G.CreateFrame(view.kind, nil, box)
            box.cells[i] = cell
            cell:SetSize(view.width, view.height)
            view.initialize(cell, item)
            cell:Show()
        end
        box.items = items
    end
    function box.ScrollToElementDataByPredicate(_, isWanted)
        for _, item in ipairs(box.items) do
            if isWanted(item) then
                return
            end
        end
    end
end

function _G.CreateDataProvider(items)
    return items
end

function _G.CreateIndexRangeDataProvider(count)
    local items = {}
    for i = 1, count do
        items[i] = i
    end
    return items
end

game.icons = { "INTERFACE\\ICONS\\INV_MISC_QUESTIONMARK", 1001, 1002 } -- the ones that the game gives to choose from
_G.IconDataProviderExtraType = { None = 1 }
_G.IconDataProviderMixin = {}

function _G.CreateAndInitFromMixin()
    local provider = {}
    function provider.GetNumIcons()
        return #game.icons
    end
    function provider.GetIconByIndex(_, index)
        return game.icons[index]
    end
    function provider.Release()
        provider.GetIconByIndex = nil -- the game forgets them
    end
    return provider
end

--------------------------------------------------------------------------------
-- The page of the options, which the game draws. Only its lines are kept, in game.page
--------------------------------------------------------------------------------

game.page = {}
game.toldUpdates = {} -- the settings that the addon said that changed
game.canvases = {} -- the frame of each page that the addon fills, by its id
local PAGE_WIDTH, PAGE_HEIGHT = 665, 602 -- the room that the client has for one

local function AddLine(kind)
    return function(_, setting, options)
        game.page[#game.page + 1] = { kind = kind, text = setting.text, setting = setting, options = options }
    end
end

function _G.CreateSettingsListSectionHeaderInitializer(text)
    return { kind = "header", text = text }
end

--- `describe` is what the button says, or what tells it.
function _G.CreateSettingsButtonInitializer(text, describe, click, _, isFound, _, refresh, event)
    assert(type(isFound) == "boolean", "the game wants to know if the search finds the button")
    assert((refresh == nil) == (event == nil), "a button is refreshed by an event")
    return { kind = "button", text = text, describe = describe, click = click }
end

_G.MinimalSliderWithSteppersMixin = { Label = { Right = 2 }, Event = { OnValueChanged = "OnValueChanged" } }

_G.Settings = {
    RegisterVerticalLayoutCategory = function(name)
        local category = {}
        function category.GetID()
            return name
        end
        return category,
            {
                AddInitializer = function(_, line)
                    game.page[#game.page + 1] = line
                end,
            }
    end,
    -- A page that the addon fills. The game keeps its frame and gives it a place when it is opened.
    RegisterCanvasLayoutSubcategory = function(parent, frame, name)
        local id = parent.GetID() .. " > " .. name
        game.canvases[id] = frame
        return {
            GetID = function()
                return id
            end,
        }
    end,
    RegisterProxySetting = function(_, variable, kind, text, default, get, set)
        assert(variable:find("^RolePing_"), "the name of a setting is shared with every addon")
        assert(type(default) == kind and type(get()) == kind, "a setting has values of its type")
        return { text = text, default = default, get = get, set = set, variable = variable }
    end,
    -- The page of the game reads the value again.
    NotifyUpdate = function(variable)
        for _, line in ipairs(game.page) do
            if line.setting and line.setting.variable == variable then
                game.toldUpdates[#game.toldUpdates + 1] = variable
                return
            end
        end
        error("no setting is called " .. variable)
    end,
    RegisterAddOnCategory = function() end,
    OpenToCategory = function(id)
        game.openedPage = id
        local frame = game.canvases[id]
        if frame then
            frame.parent = _G.UIParent
            frame:SetSize(PAGE_WIDTH, PAGE_HEIGHT)
            frame:SetPoint("CENTER")
            frame:Show()
        end
    end,
    CreateCheckbox = AddLine("checkbox"),
    CreateSlider = AddLine("slider"),
    CreateDropdown = AddLine("dropdown"),
    CreateSliderOptions = function(min, max, step)
        return { min = min, max = max, step = step, SetLabelFormatter = function() end }
    end,
    CreateControlTextContainer = function()
        local choices = {}
        return {
            Add = function(_, value, label)
                choices[#choices + 1] = { value = value, label = label }
            end,
            GetData = function()
                return choices
            end,
        }
    end,
}

--------------------------------------------------------------------------------
-- Places. The lower left corner of the screen is 0, 0
--------------------------------------------------------------------------------

function methods.SetSize(self, width, height)
    self.width, self.height = width, height
end

function methods.SetWidth(self, width)
    self.width = width
end

function methods.SetHeight(self, height)
    self.height = height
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
    self.points = {}
end

--- Takes what the game does: a point, and then the region it hangs from, its point and the offset, all optional.
function methods.SetPoint(self, point, ...)
    local values = { ... }
    local anchor = { point = point, to = self.parent, toPoint = point, x = 0, y = 0 }
    if type(values[1]) == "table" then
        anchor.to = table.remove(values, 1)
    end
    if type(values[1]) == "string" then
        anchor.toPoint = table.remove(values, 1)
    end
    anchor.x, anchor.y = values[1] or 0, values[2] or 0
    for i, other in ipairs(self.points) do
        if other.point == point then
            self.points[i] = anchor
            return
        end
    end
    self.points[#self.points + 1] = anchor
end

function methods.SetAllPoints(self, region)
    self:ClearAllPoints()
    self:SetPoint("TOPLEFT", region or self.parent, "TOPLEFT")
    self:SetPoint("BOTTOMRIGHT", region or self.parent, "BOTTOMRIGHT")
end

function methods.GetPoint(self, index)
    local anchor = self.points[index]
    return anchor.point, anchor.to, anchor.toPoint, anchor.x, anchor.y
end

--- Returns how far along a side a point is, from 0 to 1.
local function GetPart(point, low, high)
    return point:find(low) and 0 or point:find(high) and 1 or 0.5
end

local GetSpan

--- Returns the start and the size on the screen of a widget, along one of its sides.
--- @param side table { "width" or "height", "x" or "y", the name of its start, and the one of its end }
function GetSpan(widget, side)
    local sizeName, offsetName, low, high = unpack(side)
    if widget == _G.UIParent then
        return 0, game.screen[sizeName]
    end
    local scale = widget:GetEffectiveScale()
    local size = widget[sizeName]
    if not size and widget.kind == "FontString" then
        size = sizeName == "width" and widget:GetStringWidth() or widget:GetStringHeight()
    end
    size = (size or 0) * scale
    local firstPart, firstPlace
    for _, anchor in ipairs(widget.points) do
        local start, length = GetSpan(anchor.to, side)
        local place = start + length * GetPart(anchor.toPoint, low, high) + anchor[offsetName] * scale
        local part = GetPart(anchor.point, low, high)
        if not firstPart then
            firstPart, firstPlace = part, place
        elseif part ~= firstPart then
            size = (place - firstPlace) / (part - firstPart)
        end
    end
    if not firstPart then
        return nil, size -- it has a size and no place
    end
    local start = firstPlace - size * firstPart
    if widget.isClamped then
        start = math.max(0, math.min(game.screen[sizeName] - size, start))
    end
    return start, size
end

local ACROSS = { "width", "x", "LEFT", "RIGHT" }
local UPWARDS = { "height", "y", "BOTTOM", "TOP" }

--- Returns where a widget is on the screen: its left side, its bottom, its width and its height.
function game.getPlace(widget)
    local left, width = GetSpan(widget, ACROSS)
    local bottom, height = GetSpan(widget, UPWARDS)
    return left, bottom, width, height
end

function methods.GetWidth(self)
    local _, width = GetSpan(self, ACROSS)
    return width / self:GetEffectiveScale()
end

--- Returns where the center is, in the scale of the widget.
function methods.GetCenter(self)
    local left, bottom, width, height = game.getPlace(self)
    local scale = self:GetEffectiveScale()
    return (left + width / 2) / scale, (bottom + height / 2) / scale
end

--------------------------------------------------------------------------------
-- Mouse and time
--------------------------------------------------------------------------------

_G.UIParent = _G.CreateFrame("Frame", "UIParent")
_G.UISpecialFrames = {}
_G.StaticPopupDialogs = {}
_G.CANCEL, _G.YES, _G.NO = "Cancel", "Yes", "No"

--- Shows one of the windows that ask something, kept in game.popup until it is answered.
function _G.StaticPopup_Show(which, ...)
    game.popup = assert(_G.StaticPopupDialogs[which], "there is no such window")
    game.popup.said = game.popup.text:format(...)
end

function _G.StaticPopup_Hide(which)
    if game.popup == _G.StaticPopupDialogs[which] then
        game.popup = nil
    end
end

_G.tinsert = table.insert

game.modifiers = {} -- the ones that are held: ALT, CTRL or SHIFT

function _G.IsAltKeyDown()
    return game.modifiers.ALT == true
end

function _G.IsControlKeyDown()
    return game.modifiers.CTRL == true
end

function _G.IsShiftKeyDown()
    return game.modifiers.SHIFT == true
end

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

local function CanClick(widget)
    return IsVisible(widget) and (widget.takesMouse or BUTTONS[widget.kind]) and not widget.isDisabled
end

--- Clicks a frame.
function game.click(frame, button)
    button = button or "LeftButton"
    assert(CanClick(frame), "nobody can click that")
    Run(frame, "OnMouseDown", button)
    Run(frame, "OnMouseUp", button, true)
    if frame.kind == "CheckButton" then
        frame:SetChecked(not frame.isChecked)
    end
    Run(frame, "OnClick", button)
end

--- Presses a key on a frame that waits for one.
function game.pressKey(frame, key)
    assert(IsVisible(frame) and frame.takesKeys and not frame.passesKeysOn, "nobody waits for a key")
    Run(frame, "OnKeyDown", key)
end

--- Presses the mouse where it is, takes it somewhere else and lets it go there.
function game.drag(frame, x, y)
    assert(CanClick(frame), "nobody can drag that")
    Run(frame, "OnMouseDown", "LeftButton")
    game.moveMouse(x, y)
    Run(frame, "OnMouseUp", "LeftButton", true)
end

--- Returns whether a button says a text, by itself or in one of the texts that it shows.
local function Says(button, text)
    for _, widget in ipairs(widgets) do
        if widget.kind == "FontString" and widget.parent == button and widget.text == text and IsVisible(widget) then
            return true
        end
    end
    return false
end

--- Clicks the button that has a text.
function game.clickText(text)
    for _, widget in ipairs(widgets) do
        if BUTTONS[widget.kind] and IsVisible(widget) and Says(widget, text) then
            return game.click(widget)
        end
    end
    error("no button says " .. text, 2)
end

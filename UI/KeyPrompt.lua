--[[----------------------------------------------------------------------------
    Theatrics - Key prompt
    A small window that waits for the key that will open the wheel. It asks
    before binding it, so that a key pressed by accident changes nothing.
------------------------------------------------------------------------------]]

local _, ns = ...

local Theme = ns.Theme
local Controls = ns.Controls
local Binding = ns.Binding
local L = ns.L

local KeyPrompt = ns:NewModule("KeyPrompt")

local WIDTH, HEIGHT = 360, 140
local MARGIN = 20
local TEXT_TOP = 14 -- under the bar of the title
local BUTTON_BOTTOM = 14
local CONFIRM = "ROLEPING_CONFIRM_KEY"

local MODIFIER_KEYS = {
    LSHIFT = true,
    RSHIFT = true,
    LCTRL = true,
    RCTRL = true,
    LALT = true,
    RALT = true,
    LMETA = true,
    RMETA = true,
}

local MOUSE_BUTTONS = {
    MiddleButton = "BUTTON3",
    Button4 = "BUTTON4",
    Button5 = "BUTTON5",
}

local function WithModifiers(key)
    return (IsAltKeyDown() and "ALT-" or "")
        .. (IsControlKeyDown() and "CTRL-" or "")
        .. (IsShiftKeyDown() and "SHIFT-" or "")
        .. key
end

--- Asks whether the wheel opens with a key, and says what the key does now if it is in use.
local function Confirm(key)
    local conflict = Binding:GetConflict(key)
    StaticPopupDialogs[CONFIRM] = { -- each time, in the language of now
        text = conflict and L["KEY_CONFIRM_REPLACE"] or L["KEY_CONFIRM"],
        button1 = YES,
        button2 = NO,
        showAlert = conflict ~= nil,
        timeout = 0, -- it does not go away by itself
        whileDead = true,
        hideOnEscape = true,
        OnAccept = function()
            Binding:Bind(key)
        end,
    }
    StaticPopup_Show(CONFIRM, Binding:GetKeyText(key), conflict)
end

function KeyPrompt:Take(key)
    self.frame:Hide()
    Confirm(WithModifiers(key))
end

function KeyPrompt:Build()
    local frame = CreateFrame("Frame", nil, UIParent, Theme.WINDOW)
    frame:Hide()
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("FULLSCREEN_DIALOG") -- over the options of the game
    frame:EnableMouse(true)
    self.frame = frame
    Controls.AddBackground(frame)

    self.text = Controls.CreateText(frame, "GameFontHighlight", Theme.WHITE)
    self.text:SetPoint("TOP", 0, -(Theme.WINDOW_TOP + TEXT_TOP))
    self.text:SetWidth(WIDTH - 2 * MARGIN)
    self.cancel = Controls.CreateButton(frame, function()
        frame:Hide()
    end)
    self.cancel:SetPoint("BOTTOMRIGHT", -MARGIN, BUTTON_BOTTOM)
    self.remove = Controls.CreateButton(frame, function()
        frame:Hide()
        Binding:Clear()
    end)
    self.remove:SetPoint("BOTTOMLEFT", MARGIN, BUTTON_BOTTOM)

    frame:SetScript("OnKeyDown", function(_, key)
        if key == "ESCAPE" then
            frame:Hide()
        elseif not MODIFIER_KEYS[key] then
            self:Take(key)
        end
    end)
    frame:SetScript("OnMouseDown", function(_, button)
        if MOUSE_BUTTONS[button] then
            self:Take(MOUSE_BUTTONS[button])
        end
    end)
end

--- Waits for a key. In combat the game lets nobody change them.
function KeyPrompt:Open()
    if InCombatLockdown() then
        ns:Print(L["KEY_COMBAT"])
        return
    end
    if not self.frame then
        self:Build()
    end
    local frame = self.frame
    frame.TitleContainer.TitleText:SetText(L["OPT_KEY"])
    self.text:SetText(L["KEY_PROMPT"])
    Controls.SetButtonText(self.cancel, CANCEL)
    Controls.SetButtonText(self.remove, L["KEY_REMOVE"])
    self.remove:SetEnabled(Binding:GetKey() ~= nil)
    frame:Show()
    frame:EnableKeyboard(true)
    frame:SetPropagateKeyboardInput(false) -- the key does nothing else while it is waited for
end

--- A fight that starts gets the keyboard back.
function KeyPrompt:OnLogin()
    ns:RegisterEvent("PLAYER_REGEN_DISABLED", function()
        if self.frame then
            self.frame:Hide()
        end
    end)
end

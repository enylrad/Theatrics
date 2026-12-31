--[[----------------------------------------------------------------------------
    Theatrics - Theme
    The measures, the colors and the art of the wheel. The art of Media/ is
    drawn by tools/art/wheel.mjs, which reads the measures here: after changing
    one, run `npm run art`.
------------------------------------------------------------------------------]]

local _, ns = ...

local MEDIA = [[Interface\AddOns\RolePing\Media\]]

ns.Theme = {
    -- Pieces of the game for the window, by the names that the game has for them, so that each game draws its own.
    WINDOW = "DefaultPanelBaseTemplate", -- the frame and the bar with the title
    CLOSE_BUTTON = "UIPanelCloseButtonNoScripts",
    TAB = "LargeSideTabButtonTemplate", -- at the right of a window
    BUTTON = "UIPanelButtonTemplate", -- the red one
    RADIO = "UIRadioButtonTemplate",
    LEATHER = "UI-Character-Info-General-BG", -- what is behind the window. Only Forever has it
    ROCK = [[Interface\FrameGeneral\UI-Background-Rock]], -- what the windows of Retail have there, a tile
    PAGE_DIVIDER = "Options_HorizontalDivider", -- under the title of a page of the options
    DIVIDER = "UI-Character-Info-ScrollLine", -- only Forever has it
    DIVIDER_COLOR = { 0.45, 0.36, 0.2 }, -- of a plain line, where there is no divider
    UNDERLINE_COLOR = { 0.78, 0.63, 0.31 }, -- under the heading of the window
    STRIPE = "UI-Character-Info-Line-Bounce", -- behind the line that the mouse is on
    CHOSEN_MARK = "common-dropdown-icon-checkmark-yellow",
    WHEEL_ICON = [[Interface\AddOns\RolePing\Media\Icons\ADDON]], -- the one of the addon
    OPTIONS_ICON = [[Interface\Icons\INV_Misc_Gear_01]],
    SHARE_ICON = [[Interface\Icons\INV_Letter_15]],

    -- What the frame of a window leaves for the rest, in from each side.
    WINDOW_LEFT = 6,
    WINDOW_RIGHT = 2,
    WINDOW_TOP = 21,
    WINDOW_BOTTOM = 2,

    GOLD = { 1, 0.82, 0 },
    WHITE = { 1, 1, 1 },

    -- A box where something is written or listed, and a button, as it is and while it is the chosen one.
    BOX = { edge = { 0.23, 0.16, 0.08 }, fill = { 0.04, 0.02, 0.01, 0.8 } },
    OPTION = { edge = { 0.33, 0.31, 0.29 }, fill = { 0.12, 0.11, 0.11 }, text = { 0.94, 0.90, 0.82 } },
    CHOSEN = { edge = { 0.85, 0.69, 0.24 }, fill = { 0.3, 0.19, 0.05 }, text = { 1, 1, 1 } },

    -- Measures of the wheel, before the size that the player chose.
    OUTER = 160, -- radius of the sectors
    RIM = 7, -- width of the ring around them
    HUB = 60, -- radius of the center, where nothing is chosen
    ICON_RADIUS = 113, -- from the center to the icons
    PLATE_REACH = 190, -- half the side of the image behind the icons
    HUB_REACH = 66, -- half the side of the image of the center
    LINE_WIDTH = 8, -- of the image between two sectors, with its clear edges
    JEWEL_REACH = 10, -- half the side of the image of a jewel

    HALF_MASK = MEDIA .. "Half", -- its right half lets through. Two of them, turned, cut a sector out of a disc
    -- What cuts an icon in each shape. A square one is not cut.
    ICON_MASKS = {
        soft = MEDIA .. "Fade", -- a disc with soft edges, which needs no border
        round = [[Interface\CHARACTERFRAME\TempPortraitAlphaMask]],
    },
    ICON_SIZES = { soft = 50, round = 44, square = 40 }, -- what is seen of each one is about as big
    ICON_SHAPES = { "soft", "round", "square" },
    CHECK = [[Interface\Buttons\UI-CheckBox-Check]], -- on the language in use

    CURRENT_COLOR = { 0.25, 1, 0.25 }, -- the name of the language in use
    MUTED_COLOR = { 0.73, 0.70, 0.66 }, -- what is there, but does nothing
    -- In the center: who an emote goes to, the text that will be sent, and the language in use.
    TARGET_COLOR = { 0.56, 0.94, 0.56 },
    SAID_COLOR = { 1, 0.62, 0.32 }, -- as the chat shows the emotes
    LANGUAGE_COLOR = { 0.56, 0.77, 1 },

    LOOK_ORDER = { "forever", "game", "light" }, -- as the options list them
    LOOKS = {
        forever = {
            plate = MEDIA .. "ForeverPlate",
            lit = MEDIA .. "ForeverLit",
            litEdge = MEDIA .. "ForeverLitEdge", -- at the two sides of the lit sector
            hub = MEDIA .. "ForeverHub",
            line = MEDIA .. "ForeverLine",
            jewel = MEDIA .. "ForeverJewel", -- one at the end of each line
            jewelRadius = 163.5,
            borders = { square = MEDIA .. "ForeverSquare", round = MEDIA .. "ForeverRound" },
            borderWidth = 2.6,
            labelColor = { 1, 0.82, 0 },
            litColor = { 1, 1, 1 },
        },
        game = {
            plate = MEDIA .. "GamePlate",
            lit = MEDIA .. "GameLit",
            hub = MEDIA .. "GameHub",
            line = MEDIA .. "GameLine",
            jewel = MEDIA .. "GameJewel",
            jewelRadius = 166,
            jewelCount = 4, -- at the top, the right, the bottom and the left, whatever the sectors are
            borders = { square = MEDIA .. "GameSquare", round = MEDIA .. "GameRound" },
            borderWidth = 2.6,
            labelColor = { 1, 0.82, 0 },
            litColor = { 1, 1, 1 },
        },
        light = {
            plate = MEDIA .. "LightPlate",
            lit = MEDIA .. "LightLit",
            hub = MEDIA .. "LightHub",
            borders = { square = MEDIA .. "LightSquare", round = MEDIA .. "LightRound" },
            borderWidth = 1.6,
            labelColor = { 1, 1, 1 },
            litColor = { 1, 0.91, 0.66 },
        },
    },
}

--- Returns the name of the look that the player chose, or of the first one if this version does not have it.
function ns.Theme:GetLookName()
    local name = ns.settings.look
    return self.LOOKS[name] and name or self.LOOK_ORDER[1]
end

function ns.Theme:GetLook()
    return self.LOOKS[self:GetLookName()]
end

--[[----------------------------------------------------------------------------
    Theatrics - Actions
    Catalog of what a wheel slot can do and how it is performed.

    A slot is a plain table: { type, value, label?, icon? }
      emote     value = emote token (BOW, DANCE...)         -> PerformEmote
      voice     value = voice emote token (HELLO, CHEER...) -> PerformEmote
      custom    value = free text sent as /e (%t = target name)
      language  value = language id, or "choose" to open the language picker
      command   value = one line run as if typed in the chat (/mountspecial, /s Hi)
      macro     value = name of an account or character macro, run line by line
------------------------------------------------------------------------------]]

local _, ns = ...

local Actions = ns:NewModule("Actions")
local Compat = ns.Compat
local L = ns.L

local ICON_PATH = "Interface\\Icons\\"
local FALLBACK_ICON = ICON_PATH .. "INV_Misc_QuestionMark"

-- The icons of the addon, where a mask acts each emote. Each one has the name of its emote, its voice or its type.
local MASK_PATH = "Interface\\AddOns\\RolePing\\Media\\Icons\\"
local MASK_PREFIX = "mask:" -- how a sector keeps one that the player chose

local MASKS = "masks" -- the set of icons that has them, made with an image generator
Actions.ICON_SETS = { "game", MASKS }

Actions.TYPES = { "emote", "voice", "custom", "command", "macro", "language" }

-- Language slot value that opens the picker instead of a fixed language.
Actions.LANGUAGE_CHOOSER = "choose"

-- Text and animation emotes: { token, icon }.
Actions.EMOTES = {
    { "WAVE", "Spell_Misc_EmotionHappy" },
    { "BOW", "Spell_Holy_PrayerOfSpirit" },
    { "DANCE", "INV_Misc_Toy_07" },
    { "LAUGH", "Spell_Misc_EmotionHappy" },
    { "APPLAUD", "Spell_Holy_Heroism" },
    { "CLAP", "Spell_Holy_Heroism" },
    { "CHEER", "Achievement_Reputation_01" },
    { "SALUTE", "Ability_Warrior_BattleShout" },
    { "KNEEL", "Spell_Holy_Restoration" },
    { "PRAY", "Spell_Holy_PrayerOfHealing" },
    { "GREET", "Achievement_Reputation_01" },
    { "KISS", "INV_ValentinesCandy" },
    { "FLIRT", "INV_ValentinesCandy" },
    { "SHY", "Spell_Misc_EmotionAfraid" },
    { "CRY", "Spell_Misc_EmotionSad" },
    { "MOURN", "Spell_Misc_EmotionSad" },
    { "ANGRY", "Spell_Misc_EmotionAngry" },
    { "ROAR", "Ability_Druid_ChallangingRoar" },
    { "RUDE", "Spell_Misc_EmotionAngry" },
    { "THREATEN", "Ability_Warrior_Rampage" },
    { "FLEX", "Ability_Warrior_Rampage" },
    { "POINT", "Ability_Hunter_MarkedForDeath" },
    { "NOD", "Spell_Holy_SealOfWisdom" },
    { "NO", "Spell_Holy_Silence" },
    { "SHRUG", "Spell_Misc_EmotionAfraid" },
    { "PONDER", "INV_Misc_Book_09" },
    { "CONFUSED", "INV_Misc_QuestionMark" },
    { "TALK", "Spell_Holy_Silence" },
    { "TALKEX", "Spell_Holy_Silence" },
    { "TALKQ", "Spell_Holy_Silence" },
    { "BEG", "INV_Misc_Coin_01" },
    { "COWER", "Ability_Druid_Cower" },
    { "CHICKEN", "Spell_Magic_PolymorphChicken" },
    { "TRAIN", "Ability_Mount_MechaStrider" },
    { "SIT", "Spell_Nature_Sleep" },
    { "STAND", "Ability_Warrior_Charge" },
    { "SLEEP", "Spell_Nature_Sleep" },
    { "LAYDOWN", "Spell_Nature_Sleep" },
    { "EAT", "INV_Misc_Food_15" },
    { "DRINK", "INV_Drink_04" },
    { "READ", "INV_Misc_Book_09" },
    { "VICTORY", "Achievement_Reputation_08" },
    { "SURRENDER", "Spell_Holy_SealOfSalvation" },
    { "BYE", "Spell_Misc_EmotionSad" },
    { "MOUNTSPECIAL", "Ability_Mount_RidingHorse" },
}

-- Voice emotes (Blizzard's TextEmoteSpeechList): { token, icon }.
Actions.VOICES = {
    { "HELLO", "Spell_Misc_EmotionHappy" },
    { "BYE", "Spell_Misc_EmotionSad" },
    { "THANK", "Spell_Holy_HolyBolt" },
    { "WELCOME", "Achievement_Reputation_01" },
    { "CONGRATULATE", "Achievement_Reputation_08" },
    { "CHEER", "Spell_Holy_Heroism" },
    { "FLIRT", "INV_ValentinesCandy" },
    { "JOKE", "Spell_Misc_EmotionHappy" },
    { "TRAIN", "Ability_Mount_MechaStrider" },
    { "NOD", "Spell_Holy_SealOfWisdom" },
    { "NO", "Spell_Holy_Silence" },
    { "RASP", "Spell_Misc_EmotionAngry" },
    { "HELPME", "Spell_Holy_SealOfSalvation" },
    { "HEALME", "Spell_Holy_FlashHeal" },
    { "OOM", "INV_Potion_76" },
    { "INCOMING", "Ability_Hunter_MarkedForDeath" },
    { "CHARGE", "Ability_Warrior_Charge" },
    { "ATTACKMYTARGET", "Ability_Warrior_BattleShout" },
    { "OPENFIRE", "Ability_Marksmanship" },
    { "FLEE", "Ability_Rogue_Sprint" },
    { "FOLLOW", "Ability_Tracking" },
    { "WAIT", "Spell_Nature_TimeStop" },
}

local TYPE_ICONS = {
    custom = ICON_PATH .. "INV_Misc_Note_01",
    command = ICON_PATH .. "INV_Misc_Note_02",
    macro = ICON_PATH .. "INV_Misc_Gear_01",
    language = ICON_PATH .. "INV_Misc_Book_09",
}

local catalogIcons = { emote = {}, voice = {} }
for _, entry in ipairs(Actions.EMOTES) do
    catalogIcons.emote[entry[1]] = ICON_PATH .. entry[2]
end
for _, entry in ipairs(Actions.VOICES) do
    catalogIcons.voice[entry[1]] = ICON_PATH .. entry[2]
end

local VOICE_MASKS = { HELLO = "GREET" } -- a voice that has the mask of an emote with another name

local maskNames, isMask = {}, {}

local function AddMask(name)
    if not isMask[name] then
        isMask[name] = true
        maskNames[#maskNames + 1] = name
    end
end

for _, entry in ipairs(Actions.EMOTES) do
    AddMask(entry[1])
end
for _, entry in ipairs(Actions.VOICES) do
    AddMask(VOICE_MASKS[entry[1]] or entry[1])
end
for slotType in pairs(TYPE_ICONS) do
    AddMask(slotType:upper())
end

--- Returns the image of a mask, or nil if there is none for what the sector does.
local function GetMask(slot)
    local name = slot.type:upper()
    if catalogIcons[slot.type] then
        name = slot.type == "voice" and VOICE_MASKS[slot.value] or slot.value
    end
    return isMask[name] and MASK_PATH .. name or nil
end

--------------------------------------------------------------------------------
-- Descriptions
--------------------------------------------------------------------------------

--- Returns true when the texture path exists in the client files.
local function TextureExists(path)
    if not GetFileIDFromPath then
        return true
    end
    return GetFileIDFromPath(path) ~= nil
end

local iconCache = {}

--- Returns a texture path that the client can actually display.
local function ResolveIcon(path)
    if type(path) == "number" then
        return path -- a file id, such as the icon of a macro
    end
    if not path or path == "" then
        return FALLBACK_ICON
    end
    if path:sub(1, #MASK_PREFIX) == MASK_PREFIX then
        local name = path:sub(#MASK_PREFIX + 1)
        return isMask[name] and MASK_PATH .. name or FALLBACK_ICON
    end
    if not path:find("[\\/]") then
        path = ICON_PATH .. path
    end
    local cached = iconCache[path]
    if cached == nil then
        cached = TextureExists(path) and path or FALLBACK_ICON
        iconCache[path] = cached
    end
    return cached
end

-- The longest text of a sector that is shown whole, and how much of a longer one is. In letters.
local MAX_TEXT_LENGTH = 18
local SHORTENED_LENGTH = 16

local LETTER = "[%z\1-\127\194-\244][\128-\191]*" -- one letter of UTF-8, which takes from one to four bytes

--- Returns a text cut to fit in a sector. The cut never leaves half a letter.
local function Shorten(text)
    local letters = {}
    for letter in text:gmatch(LETTER) do
        letters[#letters + 1] = letter
    end
    if #letters <= MAX_TEXT_LENGTH then
        return text
    end
    return table.concat(letters, "", 1, SHORTENED_LENGTH) .. "..."
end

--- Default label of a catalog value, ignoring the custom label of the slot.
function Actions:GetValueLabel(slotType, value)
    if slotType == "emote" then
        return L["EMOTE_" .. tostring(value)]
    elseif slotType == "voice" then
        return L["VOICE_" .. tostring(value)]
    elseif slotType == "language" then
        if value == Actions.LANGUAGE_CHOOSER then
            return L["LANGUAGE_CHOOSE"]
        end
        return ns.Languages:GetName(tonumber(value)) or L["LANGUAGE_UNKNOWN"]
    elseif slotType == "macro" then
        return (value and value ~= "") and value or L["MACRO_NONE"]
    end
    local text = Shorten(tostring(value or ""))
    return text ~= "" and text or L["CUSTOM_EMPTY"]
end

--- Returns true when the slot opens the language picker.
function Actions:IsLanguageChooser(slot)
    return slot ~= nil and slot.type == "language" and slot.value == self.LANGUAGE_CHOOSER
end

--- Text shown on the wheel for a slot.
function Actions:GetLabel(slot)
    if slot.label and slot.label ~= "" then
        return slot.label
    end
    if self:IsLanguageChooser(slot) then
        -- The picker shows the language being spoken right now.
        local _, current = ns.Languages:GetCurrent()
        if current then
            return current
        end
    end
    return self:GetValueLabel(slot.type, slot.value)
end

--- Icon shown on the wheel for a slot.
function Actions:GetIcon(slot)
    if slot.icon and slot.icon ~= "" then
        return ResolveIcon(slot.icon)
    end
    if slot.type == "macro" then
        local _, macroIcon = Compat.GetMacro(slot.value)
        if macroIcon then
            return ResolveIcon(macroIcon)
        end
    end
    local mask = ns.settings.iconSet == MASKS and GetMask(slot)
    if mask then
        return mask
    end
    local byType = catalogIcons[slot.type]
    local path = byType and byType[slot.value] or TYPE_ICONS[slot.type]
    return ResolveIcon(path)
end

--- Returns true if a sector of a type can have a value. What is written can be any text, and a macro or a language may
--- be of another character.
function Actions:CanDo(slotType, value)
    if catalogIcons[slotType] then
        return catalogIcons[slotType][value] ~= nil
    elseif slotType == "language" then
        return value == self.LANGUAGE_CHOOSER or type(value) == "number"
    end
    return TYPE_ICONS[slotType] ~= nil and type(value) == "string"
end

--- Default value for a newly chosen slot type.
function Actions:GetDefaultValue(slotType)
    if slotType == "emote" then
        return self.EMOTES[1][1]
    elseif slotType == "voice" then
        return self.VOICES[1][1]
    elseif slotType == "language" then
        return self.LANGUAGE_CHOOSER
    elseif slotType == "macro" then
        return Compat.GetMacroNames()[1] or ""
    end
    return ""
end

--- Builds the slots of the language picker: one per language the character
--- speaks, with the current one flagged.
function Actions:GetLanguageSlots()
    local currentID = ns.Languages:GetCurrent()
    local slots = {}
    for _, language in ipairs(Compat.GetKnownLanguages()) do
        slots[#slots + 1] = {
            type = "language",
            value = language.id,
            label = language.name,
            current = language.id == currentID,
        }
    end
    return slots
end

--------------------------------------------------------------------------------
-- What a sector can do
--------------------------------------------------------------------------------

--- Returns the actions of a list of emotes, in the order of their names.
local function ListCatalog(catalog, slotType)
    local choices = {}
    for i, entry in ipairs(catalog) do
        choices[i] = { value = entry[1], label = Actions:GetValueLabel(slotType, entry[1]) }
    end
    table.sort(choices, function(a, b)
        return ns.Fold(a.label) < ns.Fold(b.label)
    end)
    return choices
end

local usedIcons -- the ones of the game that the emotes and the voices have, without repeating any

local function ListUsedIcons()
    local icons, isListed = {}, {}
    for _, catalog in ipairs({ Actions.EMOTES, Actions.VOICES }) do
        for _, entry in ipairs(catalog) do
            local icon = entry[2]
            if not isListed[icon] and TextureExists(ICON_PATH .. icon) then
                isListed[icon] = true
                icons[#icons + 1] = icon
            end
        end
    end
    return icons
end

local maskIcons = {} -- the masks, as a sector keeps them
for _, name in ipairs(maskNames) do
    maskIcons[#maskIcons + 1] = MASK_PREFIX .. name
end

--- Returns the icons to offer first, as a sector keeps them: the ones of the set that the player chose. Who does not
--- want the masks is not shown them.
function Actions:GetCatalogIcons()
    if ns.settings.iconSet == MASKS then
        return maskIcons
    end
    usedIcons = usedIcons or ListUsedIcons()
    return usedIcons
end

--- Returns what a sector of a type can do, as { value, label }, or nil if the player writes it.
--- @param search string|nil only what has this in its name, whatever its capitals and its accents
function Actions:GetChoices(slotType, search)
    local choices = {}
    if slotType == "emote" then
        choices = ListCatalog(self.EMOTES, slotType)
    elseif slotType == "voice" then
        choices = ListCatalog(self.VOICES, slotType)
    elseif slotType == "language" then
        choices[1] = { value = self.LANGUAGE_CHOOSER, label = L["LANGUAGE_CHOOSE"] }
        for _, language in ipairs(Compat.GetKnownLanguages()) do
            choices[#choices + 1] = { value = language.id, label = language.name }
        end
    elseif slotType == "macro" then
        for i, name in ipairs(Compat.GetMacroNames()) do
            choices[i] = { value = name, label = name }
        end
    else
        return nil
    end
    local wanted = ns.Fold(strtrim(search or ""))
    if wanted == "" then
        return choices
    end
    local found = {}
    for _, choice in ipairs(choices) do
        if ns.Fold(choice.label):find(wanted, 1, true) then
            found[#found + 1] = choice
        end
    end
    return found
end

--------------------------------------------------------------------------------
-- Execution
--------------------------------------------------------------------------------

local function EmoteTarget()
    -- nil lets the client use the current target, "none" ignores it.
    if ns.settings.useTarget then
        return nil
    end
    return "none"
end

--- Returns the text of a custom emote with the name of the target in it.
local function FillTarget(text)
    local target = ns.SafeString((UnitName("target"))) or L["CUSTOM_NO_TARGET"]
    return (text:gsub("%%t", function()
        return target
    end))
end

local function SendCustom(text)
    if not text or text == "" then
        return
    end
    text = FillTarget(text)
    if not Compat.SendChatMessage(text, "EMOTE") then
        ns:Print(L["CUSTOM_FAILED"])
    end
end

--- Runs chat lines as if typed. Comments (#), blank lines and protected
--- commands are skipped; the protected ones are reported once.
local function RunLines(text)
    local blocked = {}
    for line in tostring(text or ""):gmatch("[^\r\n]+") do
        line = strtrim(line)
        if line ~= "" and line:sub(1, 1) ~= "#" then
            local ok, reason = Compat.RunChatLine(line)
            if not ok then
                if reason == "secure" then
                    blocked[#blocked + 1] = Compat.GetSlashCommand(line)
                else
                    ns:Print(L["COMMAND_FAILED"], line)
                end
            end
        end
    end
    if #blocked > 0 then
        ns:Print(L["COMMAND_SECURE"], table.concat(blocked, ", "))
    end
end

local function RunMacro(name)
    local body = Compat.GetMacro(name)
    if not body then
        ns:Print(L["MACRO_MISSING"], tostring(name or ""))
        return
    end
    RunLines(body)
end

--- Performs the action of a wheel slot. The language picker is opened by the
--- wheel itself; reaching it here only reports the current language.
function Actions:Run(slot)
    if not slot then
        return
    end
    if slot.type == "emote" or slot.type == "voice" then
        Compat.PerformEmote(slot.value, EmoteTarget())
    elseif slot.type == "custom" then
        SendCustom(slot.value)
    elseif slot.type == "command" then
        RunLines(slot.value)
    elseif slot.type == "macro" then
        RunMacro(slot.value)
    elseif self:IsLanguageChooser(slot) then
        local _, current = ns.Languages:GetCurrent()
        ns:Print(L["LANGUAGE_SET"], current or L["LANGUAGE_UNKNOWN"])
    elseif slot.type == "language" then
        ns.Languages:Set(tonumber(slot.value))
    end
end

--------------------------------------------------------------------------------
-- What a sector would do
--------------------------------------------------------------------------------

--- Returns who an emote would go to, as a text, and true if it is somebody.
local function DescribeTarget()
    local name = UnitName("target")
    if ns.settings.useTarget and type(name) ~= "nil" then
        name = ns.SafeString(name)
        return name and L["CENTER_TO"]:format(name) or L["CENTER_TO_TARGET"], true
    end
    return L["CENTER_NO_TARGET"], false
end

--- Tells what choosing a sector would do now, for the center of the wheel. `kind` is its type. `said` is the exact
--- text that would go to the chat, or else `name` is the action and `detail` what goes with it. `hasTarget` is true
--- when that is a target, and nil when the action has none.
--- @return table { kind, name, detail, hasTarget, said }
function Actions:Describe(slot)
    local description = { kind = L["TYPE_" .. slot.type] }
    if (slot.type == "custom" or slot.type == "command") and (slot.value or "") ~= "" then
        description.said = slot.type == "custom" and FillTarget(slot.value) or slot.value
        return description
    end
    description.name = self:GetLabel(slot)
    if slot.type == "emote" or slot.type == "voice" then
        description.detail, description.hasTarget = DescribeTarget()
    elseif self:IsLanguageChooser(slot) then
        local _, current = ns.Languages:GetCurrent()
        local hasLabel = slot.label and slot.label ~= ""
        description.name = hasLabel and slot.label or self:GetValueLabel(slot.type, slot.value)
        description.detail = L["LANGUAGE_CURRENT"]:format(current or L["LANGUAGE_UNKNOWN"])
    elseif slot.current then
        description.detail = L["CENTER_IN_USE"]
    end
    return description
end

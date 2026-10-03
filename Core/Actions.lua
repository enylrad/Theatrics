--[[----------------------------------------------------------------------------
    RolePing - Actions
    Catalog of what a wheel slot can do and how it is performed.

    A slot is a plain table: { type, value, label?, icon? }
      emote     value = emote token (BOW, DANCE...)         -> PerformEmote
      voice     value = voice emote token (HELLO, CHEER...) -> PerformEmote
      custom    value = free text sent as /e (%t = target name)
      language  value = language id, or "cycle" to rotate through the known ones
------------------------------------------------------------------------------]]

local _, ns = ...

local Actions = ns:NewModule("Actions")
local Compat = ns.Compat
local L = ns.L

local ICON_PATH = "Interface\\Icons\\"
local FALLBACK_ICON = ICON_PATH .. "INV_Misc_QuestionMark"

Actions.TYPES = { "emote", "voice", "custom", "language" }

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
    language = ICON_PATH .. "INV_Misc_Book_09",
}

local catalogIcons = { emote = {}, voice = {} }
for _, entry in ipairs(Actions.EMOTES) do
    catalogIcons.emote[entry[1]] = ICON_PATH .. entry[2]
end
for _, entry in ipairs(Actions.VOICES) do
    catalogIcons.voice[entry[1]] = ICON_PATH .. entry[2]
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
    if not path or path == "" then
        return FALLBACK_ICON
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

--- Returns the name of a known language by id, or nil.
local function GetLanguageName(id)
    for _, language in ipairs(Compat.GetKnownLanguages()) do
        if language.id == id then
            return language.name
        end
    end
end

--- Default label of a catalog value, ignoring the custom label of the slot.
function Actions:GetValueLabel(slotType, value)
    if slotType == "emote" then
        return L["EMOTE_" .. tostring(value)]
    elseif slotType == "voice" then
        return L["VOICE_" .. tostring(value)]
    elseif slotType == "language" then
        if value == "cycle" then
            return L["LANGUAGE_CYCLE"]
        end
        return GetLanguageName(tonumber(value)) or L["LANGUAGE_UNKNOWN"]
    end
    local text = tostring(value or "")
    if #text > 18 then
        text = text:sub(1, 16) .. "..."
    end
    return text ~= "" and text or L["CUSTOM_EMPTY"]
end

--- Text shown on the wheel for a slot.
function Actions:GetLabel(slot)
    if slot.label and slot.label ~= "" then
        return slot.label
    end
    if slot.type == "language" and slot.value == "cycle" then
        local current = GetLanguageName(Compat.GetChatLanguageID())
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
    local byType = catalogIcons[slot.type]
    local path = byType and byType[slot.value] or TYPE_ICONS[slot.type]
    return ResolveIcon(path)
end

--- Default value for a newly chosen slot type.
function Actions:GetDefaultValue(slotType)
    if slotType == "emote" then
        return self.EMOTES[1][1]
    elseif slotType == "voice" then
        return self.VOICES[1][1]
    elseif slotType == "language" then
        return "cycle"
    end
    return ""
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

local function SetLanguage(id, name)
    if Compat.InRestrictedCombat() then
        -- Touching the chat language during encounters risks locking chat down.
        ns:Print(L["LANGUAGE_COMBAT"])
        return
    end
    Compat.SetChatLanguage(id, name)
    ns:Print(L["LANGUAGE_SET"], name)
end

local function CycleLanguage()
    local languages = Compat.GetKnownLanguages()
    if #languages == 0 then
        return
    end
    local current = Compat.GetChatLanguageID()
    local nextIndex = 1
    for i, language in ipairs(languages) do
        if language.id == current then
            nextIndex = i % #languages + 1
            break
        end
    end
    local language = languages[nextIndex]
    SetLanguage(language.id, language.name)
end

local function SendCustom(text)
    if not text or text == "" then
        return
    end
    if text:find("%%t") then
        local target = UnitExists("target") and UnitName("target") or L["CUSTOM_NO_TARGET"]
        text = text:gsub("%%t", function() return target end)
    end
    if not Compat.SendChatMessage(text, "EMOTE") then
        ns:Print(L["CUSTOM_FAILED"])
    end
end

--- Performs the action of a wheel slot.
function Actions:Run(slot)
    if not slot then
        return
    end
    if slot.type == "emote" or slot.type == "voice" then
        Compat.PerformEmote(slot.value, EmoteTarget())
    elseif slot.type == "custom" then
        SendCustom(slot.value)
    elseif slot.type == "language" then
        if slot.value == "cycle" then
            CycleLanguage()
        else
            local id = tonumber(slot.value)
            local name = GetLanguageName(id)
            if name then
                SetLanguage(id, name)
            else
                ns:Print(L["LANGUAGE_NOT_KNOWN"])
            end
        end
    end
end

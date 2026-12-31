local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

--- Logs in with four emotes in the wheel, and returns the editor.
local function LoadEditor(character)
    local slots = {}
    for i, token in ipairs({ "WAVE", "BOW", "DANCE", "LAUGH" }) do
        slots[i] = { type = "emote", value = token }
    end
    local ns = suite.login({ defaultKeyTried = true, settings = { slots = slots } }, character)
    return ns.Editor, ns.Database, ns
end

local function ListValues(database)
    local values = {}
    for i, slot in ipairs(database:GetSlots()) do
        values[i] = slot.value
    end
    return values
end

test("a change is made on the selected sector", function()
    local editor, database = LoadEditor()
    editor:Select(3)
    editor:SetValue("ROAR")
    equal(ListValues(database), { "WAVE", "BOW", "ROAR", "LAUGH" })
    equal(editor:GetSelected(), 3)
end)

test("another type starts without the name and the icon of the one before", function()
    local editor = LoadEditor()
    editor:Type("label", " Hi ")
    editor:SetIcon(5)
    equal(editor:GetSlot(), { type = "emote", value = "WAVE", label = "Hi", icon = 5 })
    editor:SetType("custom")
    equal(editor:GetSlot(), { type = "custom", value = "" })
end)

test("a name that is deleted is the one of the action again", function()
    local editor = LoadEditor()
    editor:Type("label", "Hi")
    editor:Type("label", "  ")
    equal(editor:GetSlot().label, nil)
end)

test("two sectors change their places, and the moved one stays selected", function()
    local editor, database = LoadEditor()
    editor:Swap(1, 3)
    equal(ListValues(database), { "DANCE", "BOW", "WAVE", "LAUGH" })
    equal(editor:GetSelected(), 3)
end)

test("a sector goes round the wheel, also past the last one", function()
    local editor, database = LoadEditor()
    editor:Turn(-1)
    equal(ListValues(database), { "LAUGH", "BOW", "DANCE", "WAVE" })
    equal(editor:GetSelected(), 4)
    editor:Turn(1)
    equal(ListValues(database), { "WAVE", "BOW", "DANCE", "LAUGH" })
end)

test("the wheel has from four to twelve sectors", function()
    local editor, database = LoadEditor()
    equal(editor:CanRemove(), false)
    editor:Remove()
    equal(#database:GetSlots(), 4)
    for _ = 1, 20 do
        editor:Add()
    end
    equal(#database:GetSlots(), 12)
    equal(editor:CanAdd(), false)
    equal(editor:GetSelected(), 12)
    editor:Remove()
    equal(#database:GetSlots(), 11)
    equal(editor:GetSelected(), 11)
end)

test("each change is undone, from the last to the first", function()
    local editor, database = LoadEditor()
    editor:Select(2)
    editor:SetValue("ROAR")
    editor:Add()
    editor:Undo()
    equal(ListValues(database), { "WAVE", "ROAR", "DANCE", "LAUGH" })
    equal(editor:GetSelected(), 2)
    editor:Undo()
    equal(ListValues(database), { "WAVE", "BOW", "DANCE", "LAUGH" })
    equal(editor:CanUndo(), false)
    editor:Undo()
end)

test("what is typed in one go is undone at once", function()
    local editor = LoadEditor()
    editor:SetType("custom")
    for _, text in ipairs({ "b", "bo", "bows" }) do
        editor:Type("value", text)
    end
    editor:StopTyping()
    editor:Type("value", "bows low")
    editor:Undo()
    equal(editor:GetSlot().value, "bows")
    editor:Undo()
    equal(editor:GetSlot().value, "")
end)

test("restoring the wheel leaves the options, and can be undone", function()
    local editor, database, ns = LoadEditor()
    ns.settings.scale = 1.3
    editor:Restore()
    equal(database:GetSlots(), database:GetDefaultSlots())
    equal(ns.settings.scale, 1.3)
    editor:Undo()
    equal(ListValues(database), { "WAVE", "BOW", "DANCE", "LAUGH" })
end)

test("the own wheel of a character can be undone, and the one of the account does not notice", function()
    local editor, database, ns = LoadEditor({})
    editor:SetOwn(true)
    editor:SetValue("ROAR")
    equal(ns.settings.slots[1].value, "WAVE")
    editor:Undo()
    editor:Undo()
    equal(database:HasOwnSlots(), false)
end)

test("an action is found by a part of its name, without accents nor capitals", function()
    game.locale = "esES"
    local _, _, ns = LoadEditor()
    local function Find(text)
        local labels = {}
        for i, choice in ipairs(ns.Actions:GetChoices("emote", text)) do
            labels[i] = choice.label
        end
        return labels
    end
    equal(Find(" REIR "), { ns.L["EMOTE_LAUGH"] })
    equal(Find("nothing is called this"), {})
    equal(#Find(""), #ns.Actions.EMOTES)
end)

test("what the player writes has no list", function()
    local _, _, ns = LoadEditor()
    equal(ns.Actions:GetChoices("custom"), nil)
    equal(ns.Actions:GetChoices("macro"), {})
    equal(#ns.Actions:GetChoices("language"), 3)
end)

local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

local FOUR = "emote:WAVE;emote:BOW;emote:DANCE;voice:HELLO"

--- Logs in with these sectors in the wheel, or with the ones of a new player.
local function Login(slots, character)
    return suite.login({ defaultKeyTried = true, settings = { slots = slots } }, character)
end

local function Read(text)
    return Login().Sharing:Read(text)
end

test("a wheel is written with its sectors, and with its options if they are wanted", function()
    local ns = Login({
        { type = "emote", value = "WAVE" },
        { type = "voice", value = "HELLO", label = "Hi" },
        { type = "language", value = 7, icon = 136243 },
        { type = "command", value = "/say 50%: yes; no" },
    })
    local sectors = "THEATRICS1;emote:WAVE;voice:HELLO:Hi;language:7::136243;command:/say 50%25%3A yes%3B no"
    equal(ns.Sharing:Write(false), sectors)
    ns.settings.scale, ns.settings.showLabels = 1.3, false
    equal(
        ns.Sharing:Write(true),
        sectors
            .. ";look=forever;opening=grow;iconSet=game;iconShape=soft;scale=1.3;showIcons=true;showLabels=false"
            .. ";showDetails=true;useTarget=true;rememberLanguage=true"
    )
end)

test("what is read is what was written", function()
    local slots = {
        { type = "emote", value = "BOW", label = "¡Olé; señor!", icon = "mask:KNEEL" },
        { type = "custom", value = "gives %t a 100% real || sword = good." },
        { type = "command", value = "/dance\n/say Now: go" },
        { type = "macro", value = "123" },
        { type = "language", value = 7 },
        { type = "language", value = "choose" },
        { type = "custom", value = "" },
    }
    local sharing = Login(slots).Sharing
    equal(sharing:Read(sharing:Write(false)), { slots = slots, options = {} })
end)

test("the options that came are the ones that this addon has, with values that they can have", function()
    local wheel =
        Read("THEATRICS1;" .. FOUR .. ";scale=900;showIcons=false;useTarget=maybe;locale=deDE;opening=fade;new=1")
    equal(wheel.options, { scale = 1.6, showIcons = false, opening = "fade" })
end)

test("the text can come with spaces around it, and cut into lines", function()
    equal(#Read("  THEATRICS1;emote:WAVE;emote:B\r\nOW;emote:DANCE;\nvoice:HELLO \n").slots, 4)
end)

test("what is not a whole wheel is not read", function()
    for _, text in ipairs({
        "",
        "hello",
        FOUR,
        "THEATRICS2;" .. FOUR,
        "THEATRICS1",
        "THEATRICS1;emote:WAVE;emote:BOW;emote:DANCE",
        "THEATRICS1;" .. FOUR .. ";" .. FOUR .. ";" .. FOUR .. ";emote:NOD",
        "THEATRICS1;" .. FOUR .. ";emote:NOTHINGLIKETHIS",
        "THEATRICS1;" .. FOUR .. ";spell:FIREBALL",
        "THEATRICS1;" .. FOUR .. ";language:elvish",
        "THEATRICS1;" .. FOUR .. ";custom:" .. ("a"):rep(256),
        "THEATRICS1;" .. FOUR .. ";emote:NOD:" .. ("a"):rep(41),
    }) do
        equal(Read(text), nil, text)
    end
end)

test("a text as long as the game lets write is read, whatever its letters take", function()
    equal(#Read("THEATRICS1;" .. FOUR .. ";custom:" .. ("ñ"):rep(255)).slots, 5)
end)

test("a text cannot bring colors or images, which could hide what it says", function()
    local wheel = Read("THEATRICS1;" .. FOUR .. ";command:/dance:%7Ccff000000Nice")
    equal(wheel.slots[5].label, "||cff000000Nice")
end)

test("the commands are listed, and the macros that are not here", function()
    local ns = Login()
    game.macros = { { name = "Here", icon = 1, body = "/dance" } }
    local text = "THEATRICS1;command:/dance%0A/quit;command:;macro:Here;macro:Gone"
    local slots = ns.Sharing:Read(text).slots
    equal(ns.Sharing:ListCommands(slots), { "/dance /quit" })
    equal(ns.Sharing:ListMissingMacros(slots), { "Gone" })
end)

test("a wheel that is used takes the place of the one of now, with its options, and is undone at once", function()
    local ns = Login(nil, { hasOwnSlots = true, slots = { {}, {}, {}, {} } })
    local own = { { type = "emote", value = "NOD" }, { type = "emote", value = "NO" } }
    own[3], own[4] = { type = "emote", value = "CRY" }, { type = "emote", value = "SIT" }
    ns.charDB.slots = own
    local account = ns.DeepCopy(ns.settings.slots)
    ns.Editor:Select(4)
    ns.Editor:Import(ns.Sharing:Read("THEATRICS1;" .. FOUR .. ";scale=1.2;showIcons=false"))
    equal(ns.Database:GetSlots()[1].value, "WAVE")
    equal(ns.settings.slots, account, "the wheel of the account")
    equal({ ns.settings.scale, ns.settings.showIcons, ns.Editor:GetSelected() }, { 1.2, false, 1 })
    ns.Editor:Undo()
    equal(ns.Database:GetSlots()[1].value, "NOD")
    equal({ ns.settings.scale, ns.settings.showIcons, ns.Editor:GetSelected() }, { 1, true, 4 })
end)

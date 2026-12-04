-- Describe/Data and Describe/Describer: language fallback, decorative entries, repeat filter,
-- the on/off switch, the Scenes buffer.
local Strings = Ext.Require("Core/Strings.lua")
local Config = Ext.Require("Core/Config.lua")
local Buffers = Ext.Require("Core/Buffers.lua")
local Data = Ext.Require("Describe/Data.lua")
local Describer = Ext.Require("Describe/Describer.lua")

-- JSON stand-in: each file's text is a key into this table.
local parsed = {}
Ext.Json.Parse = function(text) return parsed[text] end
local function file(code, set, t)
    local text = "json:" .. code .. "/" .. set
    parsed[text] = t
    Test.files["Mods/BG3Access/Descriptions/" .. code .. "/" .. set .. ".json"] = text
end

file("es", "images", { a = "Un valle.", deco = "" })
file("en", "images", { a = "A valley.", b = "A cave." })
Config.Load()

T.case("player's language first, then English", function()
    Strings.SetLanguage("es")
    Data.Reset()
    T.eq(Data.Get("images", "a"), "Un valle.")
    T.eq(Data.Get("images", "b"), "A cave.", "missing in Spanish: English")
    T.eq(Data.Get("images", "deco"), nil, "an empty entry is decorative")
    T.eq(Data.Get("images", "zzz"), nil)
    T.eq(Data.Get("nosuchset", "a"), nil)
end)

T.case("Latin American Spanish uses Spain's descriptions", function()
    Strings.SetLanguage("es-419")
    Data.Reset()
    T.eq(Data.Get("images", "a"), "Un valle.")
    Strings.SetLanguage("es")
end)

T.case("a description is spoken once, recorded in scenes and events", function()
    Data.Reset()
    local before = Buffers.Serial("scenes")
    T.truthy(Describer.Image("a"))
    T.eq(Buffers.Lines("scenes")[1], "Un valle.")
    T.eq(Buffers.Lines("events")[1], "Un valle.")
    T.eq(Buffers.Serial("scenes"), before + 1)
    T.falsy(Describer.Image("a"), "the same picture again at once stays quiet")
    Test.clock = Test.clock + 31000
    T.truthy(Describer.Image("a"), "after the repeat window it is said again")
    T.falsy(Describer.Image("deco"), "decorative pictures say nothing")
end)

T.case("switched off: nothing is said", function()
    Config.Set("describe.enabled", false)
    T.falsy(Describer.Say("Algo.", "scenes"))
    Config.Set("describe.enabled", true)
    Config.Set("describe.images", false)
    T.falsy(Describer.Image("b"))
    T.truthy(Describer.Say("Otra cosa.", "scenes"))
    Config.Set("describe.images", true)
end)

T.case("name tokens become the game's names in the player's language", function()
    Ext.Loca = { GetTranslatedString = function(h) return h == "hGALE" and "Gale" or "" end }
    file("fr", "images", { g = "{{n7}} sourit à {{n9}}." })
    parsed["json:names"] = { n7 = "hGALE", n9 = "hNONE" }
    Test.files["Mods/BG3Access/Descriptions/names.json"] = "json:names"
    Strings.SetLanguage("fr")
    Data.Reset()
    T.eq(Data.Get("images", "g"), "Gale sourit à .", "an unknown handle leaves the name out")
    T.eq(Data.FillNames("{{n7}}"), "Gale")
    Strings.SetLanguage("es")
end)

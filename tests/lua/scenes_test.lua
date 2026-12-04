-- Describe/Scenes: node messages -> descriptions (opening, plain, timed tracks, end).
local handlers = {}
Ext.Net = { CreateChannel = function(_, name)
    return {
        SetHandler = function(_, fn) handlers[name] = fn end,
        SetRequestHandler = function() end,
        Broadcast = function() end,
    }
end }
ModuleUUID = "test"

local Strings = Ext.Require("Core/Strings.lua")
local Config = Ext.Require("Core/Config.lua")
local Buffers = Ext.Require("Core/Buffers.lua")
local Data = Ext.Require("Describe/Data.lua")
local Scenes = Ext.Require("Describe/Scenes.lua")

local parsed = {}
local prevParse = Ext.Json.Parse
Ext.Json.Parse = function(text) return parsed[text] or (prevParse and prevParse(text)) end
local function file(code, set, t)
    local text = "json:" .. code .. "/" .. set
    parsed[text] = t
    Test.files["Mods/BG3Access/Descriptions/" .. code .. "/" .. set .. ".json"] = text
end

file("es", "scenes/TEST_Scene", {
    _start = "Gale está junto al fuego.",
    ["n-plain"] = "Gale sonríe.",
    ["n-timed"] = { { 0, "Una nave cruza el cielo." }, { 5, "La nave estalla." }, { 12, "Caes en la playa." } },
    ["n-other"] = "Te levantas.",
})
Config.Load()
Strings.SetLanguage("es")
Data.Reset()
Scenes.Start()

local function said() return Buffers.Lines("scenes")[1] end

T.case("opening and a plain node", function()
    handlers.BG3Access_SceneNode({ inst = 1, dialog = "TEST_Scene", node = "n-plain" })
    T.eq(Buffers.Lines("scenes")[2], "Gale está junto al fuego.")
    T.eq(said(), "Gale sonríe.")
    local n = Buffers.Serial("scenes")
    handlers.BG3Access_SceneNode({ inst = 1, dialog = "TEST_Scene", node = "n-nothing" })
    T.eq(Buffers.Serial("scenes"), n, "a node without words says nothing, the opening is not repeated")
end)

T.case("a timed track follows the clock and stops at the next described node", function()
    handlers.BG3Access_SceneNode({ inst = 2, dialog = "TEST_Scene", node = "n-timed" })
    T.eq(said(), "Una nave cruza el cielo.")
    Test.advance(5100)
    T.eq(said(), "La nave estalla.")
    handlers.BG3Access_SceneNode({ inst = 2, dialog = "TEST_Scene", node = "n-shared-staging" })
    Test.advance(3000)
    T.eq(said(), "La nave estalla.", "a node without words keeps the track running")
    handlers.BG3Access_SceneNode({ inst = 2, dialog = "TEST_Scene", node = "n-other" })
    T.eq(said(), "Te levantas.")
    Test.advance(10000)
    T.eq(said(), "Te levantas.", "the old track stopped")
end)

T.case("an unknown dialogue is quiet", function()
    local n = Buffers.Serial("scenes")
    handlers.BG3Access_SceneNode({ inst = 3, dialog = "AMB_Nothing", node = "x" })
    handlers.BG3Access_SceneNode({ inst = 3, ended = true })
    T.eq(Buffers.Serial("scenes"), n)
end)

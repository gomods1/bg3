-- Server/Discoveries (which rolls are finds), Exploration/Discoveries (the sentence) and
-- Exploration/Harm (volleys of harm out of a fight, the sentence).
Ext.Net = Ext.Net or { CreateChannel = function() return { SetHandler = function() end, Broadcast = function() end } end }
ModuleUUID = ModuleUUID or "test"

local ServerFinds = Ext.Require("Server/Discoveries.lua")
local Finds = Ext.Require("Exploration/Discoveries.lua")
local Harm = Ext.Require("Exploration/Harm.lua")

local MOUND = "S_FOR_BuriedMound_03_09910e93-7960-4a26-a880-c4c9603e710b"
local GALE = "S_Player_Gale_ad9af97d-75da-406a-ae13-7071c563f604"

T.case("A won hidden-item check is a find; a buried mound says so", function()
    local msg = ServerFinds.Message("GLO_CONST_HiddenItemCheck", GALE, MOUND, 1)
    T.eq(msg, { kind = "found", finder = "ad9af97d-75da-406a-ae13-7071c563f604", thing = "09910e93-7960-4a26-a880-c4c9603e710b", buried = true })
    T.truthy(ServerFinds.Message("GLO_HiddenItemCheck", GALE, "S_HAG_SpikeTrap_009_0d88a72b-e7b9-4609-8f56-ccb4a15e61bd", 1), "trap finds use the other roll name")
    T.eq(ServerFinds.Message("GLO_CONST_HiddenItemCheck", GALE, MOUND, 0), nil, "a failed roll finds nothing")
    T.eq(ServerFinds.Message("SomeOtherRoll", GALE, MOUND, 1), nil)
    local chest = ServerFinds.Message("GLO_CONST_HiddenItemCheck", GALE, "CONT_Chest_A_68f094b9-c1a7-271a-1694-2663c6abcc60", 1)
    T.eq(chest.buried, false)
end)

T.case("The find is said with who, what, how far and which way", function()
    T.eq(Finds.Text({ buried = false }, "Gale", "Lever", 3.4, "ahead left"),
        "Gale found something hidden: Lever, 3 meters, ahead left")
    local buried = Finds.Text({ buried = true }, "Gale", "Dirt Mound", 1.2, nil)
    T.truthy(buried:find("^Gale found something buried: Dirt Mound, 1 meter%. Dig it up with a shovel"))
    T.eq(Finds.Text({}, nil, nil, nil, nil), "Someone in the party found something hidden: something, ")
    T.eq(Finds.Text({ trap = true }, "Gale", "Spike Trap", 4, "left"), "Gale found a hidden trap: Spike Trap, 4 meters, left")
end)

T.case("Harm is gathered into one volley per member", function()
    local t = Harm.Tracker()
    local function party(tav, gale) return { { uuid = "t", name = "Tav", hp = tav, max = 12 }, { uuid = "g", name = "Gale", hp = gale, max = 8 } } end
    T.eq(t:Update(party(12, 8), 0), nil, "the first reading is the baseline")
    T.eq(t:Update(party(9, 8), 100), nil, "gathering")
    T.eq(t:Update(party(5, 6), 300), nil)
    local v = t:Update(party(5, 6), 650)
    T.eq(#v, 2)
    T.eq(v[1], { name = "Tav", lost = 7, hp = 5, max = 12 })
    T.eq(v[2], { name = "Gale", lost = 2, hp = 6, max = 8 })
    T.eq(t:Update(party(5, 6), 900), nil, "said once")
    T.eq(t:Update(party(7, 6), 1000), nil, "healing is not harm")
end)

T.case("Reset forgets the hit points (after a fight)", function()
    local t = Harm.Tracker()
    t:Update({ { uuid = "t", name = "Tav", hp = 12, max = 12 } }, 0)
    t:Reset()
    T.eq(t:Update({ { uuid = "t", name = "Tav", hp = 3, max = 12 } }, 1000), nil)
    T.eq(t:Update({ { uuid = "t", name = "Tav", hp = 3, max = 12 } }, 2000), nil, "a new baseline, no harm")
end)

T.case("The harm sentence", function()
    T.eq(Harm.Text({ { name = "Tav", lost = 7, hp = 5, max = 12 } }, true),
        "Walk stopped. Tav: minus 7, 5 of 12 hit points.")
    T.eq(Harm.Text({ { name = "Tav", lost = 7, hp = 5, max = 12 }, { name = "Gale", lost = 8, hp = 0, max = 8 } }, false),
        "Tav: minus 7, 5 of 12 hit points. Gale: minus 8, no hit points left.")
end)

T.case("Crime families: real crimes only", function()
    T.eq(ServerFinds.CrimeFamily("Assault_Zero_Damage"), "assault")
    T.eq(ServerFinds.CrimeFamily("Assault_Monster"), "assault")
    T.eq(ServerFinds.CrimeFamily("Steal"), "theft")
    T.eq(ServerFinds.CrimeFamily("DEN_SacredPond_Trespassing"), "trespassing")
    T.eq(ServerFinds.CrimeFamily("UseForbiddenItem"), "forbidden")
    T.eq(ServerFinds.CrimeFamily("SelfHealing"), nil)
    T.eq(ServerFinds.CrimeFamily("DEN_GreetingAD"), nil)
end)

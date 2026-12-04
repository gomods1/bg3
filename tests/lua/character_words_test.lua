-- Screens/CharacterWords: Ctrl+D on a character, from a Game/CharacterInfo shape (the values read
-- from Sharp-Eye Raagg in the goblin camp, 2026-12-04), no engine needed.
local Strings = Ext.Require("Core/Strings.lua")
local CharacterWords = Ext.Require("Screens/CharacterWords.lua")

local function raagg()
    return {
        uuid = "u1", name = "Sharp-Eye Raagg", title = "Novice of the Absolute", race = "Goblin",
        raceDescription = "Weak, selfish humanoids.", sex = "female", creatureType = "Humanoid", size = "Small",
        level = 2, classes = {}, hp = 12, maxHp = 12, tempHp = 0, ac = 13,
        abilities = { { id = "Strength", name = "Strength", value = 8 }, { id = "Dexterity", name = "Dexterity", value = 14 } },
        darkvision = 12, weight = 35, dead = false,
        statuses = { "Drunk", "Sleeping" }, passives = { "Opportunity Attack" },
        resistances = { { kind = "resistant_nonmagical", damage = "Slashing" }, { kind = "immune", damage = "Poison" } },
        gear = { { name = "Goblin Bow", slot = "RangedMainHand" } },
    }
end

T.case("An NPC in English", function()
    Strings.SetLanguage("en")
    T.eq(CharacterWords.Details(raagg(), "neutral"),
        "Sharp-Eye Raagg, Novice of the Absolute. Goblin, female, Humanoid, Small, level 2. 12 of 12 hit points, armour class 13, neutral. Conditions: Drunk, Sleeping. Wearing and holding: Goblin Bow. Damage: resistant to non-magical Slashing, immune to Poison. Strength 8, Dexterity 14. Features: Opportunity Attack. Darkvision 12 meters. Weighs 35 kilograms. Goblin: Weak, selfish humanoids.")
end)

T.case("A dead one with a class, in Spanish, no title", function()
    Strings.SetLanguage("es")
    local c = raagg()
    c.title, c.dead, c.statuses, c.gear, c.resistances, c.abilities, c.passives = nil, true, {}, {}, {}, {}, {}
    c.raceDescription, c.darkvision, c.weight = nil, nil, nil
    c.classes = { { name = "Explorador", subclass = "Cazador", level = 2 } }
    T.eq(CharacterWords.Details(c, nil), "Sharp-Eye Raagg. Goblin, mujer, Humanoid, Small, Explorador (Cazador) de nivel 2. Sin vida, clase de armadura 13.")
end)

-- A character's details (Game/CharacterInfo) as spoken sentences for Ctrl+D: who it is, what it
-- is, how it stands, what it wears and carries in hand, what it resists, its abilities and
-- features, then its race's description. Pure (offline tests).
local Strings = Ext.Require("Core/Strings.lua")

local L = Strings.Get

local CharacterWords = {}

local RELATIONS = { enemy = "relation_enemy", ally = "relation_ally", neutral = "relation_neutral", party = "relation_party" }

local function classes(info)
    local out = {}
    for _, c in ipairs(info.classes or {}) do
        local name = c.subclass and L("sheet_class_subclass", { class = c.name, subclass = c.subclass }) or c.name
        out[#out + 1] = c.level and L("char_class_level", { class = name, n = c.level }) or name
    end
    return out
end

-- info: Game/CharacterInfo.Read; relation: "enemy"/"ally"/"neutral"/"party" or nil; extra: more
-- sentences to put after the state (a party member's resources).
function CharacterWords.Details(info, relation, extra)
    if not info then return nil end
    local s = {}
    local function add(text) if text and text ~= "" then s[#s + 1] = text end end
    add(info.title and L("char_title", { name = info.name or "?", title = info.title }) or info.name)

    local what = {}
    for _, w in ipairs({ info.race or false, info.sex and L("sex_" .. info.sex) or false, info.creatureType or false, info.size or false }) do
        if w then what[#what + 1] = w end
    end
    local cls = classes(info)
    if #cls > 0 then
        for _, c in ipairs(cls) do what[#what + 1] = c end
    elseif info.level then
        what[#what + 1] = L("char_level", { n = info.level })
    end
    add(Strings.List(what))

    local state = {}
    if info.dead then
        state[#state + 1] = L("char_dead")
    elseif info.hp and info.maxHp then
        state[#state + 1] = L("hp", { value = info.hp, max = info.maxHp })
        if info.tempHp and info.tempHp > 0 then state[#state + 1] = L("char_temp_hp", { n = info.tempHp }) end
    end
    if info.ac and info.ac > 0 then state[#state + 1] = L("char_ac", { n = info.ac }) end
    if relation and RELATIONS[relation] then state[#state + 1] = L(RELATIONS[relation]) end
    add(Strings.List(state))
    add(extra)
    if info.statuses and #info.statuses > 0 then add(L("char_conditions", { list = Strings.List(info.statuses) })) end

    local gear = {}
    for _, g in ipairs(info.gear or {}) do gear[#gear + 1] = g.name end
    if #gear > 0 then add(L("char_gear", { list = Strings.List(gear) })) end

    local res = {}
    for _, r in ipairs(info.resistances or {}) do res[#res + 1] = L("char_" .. r.kind, { damage = r.damage }) end
    if #res > 0 then add(L("char_resistances", { list = Strings.List(res) })) end

    local ab = {}
    for _, a in ipairs(info.abilities or {}) do ab[#ab + 1] = L("char_ability", { name = a.name, value = a.value }) end
    if #ab > 0 then add(Strings.List(ab)) end

    if info.passives and #info.passives > 0 then add(L("char_features", { list = Strings.List(info.passives) })) end
    -- 2 m is everyone's base sight in the dark (Gale, a human, read 2): only more is darkvision.
    if info.darkvision and info.darkvision > 2 then add(L("char_darkvision", { n = math.floor(info.darkvision + 0.5) })) end
    if info.weight then add(L("char_weight", { n = info.weight })) end
    if info.race and info.raceDescription then
        add(L("label_value", { label = info.race, value = info.raceDescription }))
    end
    return Strings.Sentences(s)
end

return CharacterWords

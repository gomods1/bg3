-- What the client knows of any character, read from its entity: what a sighted player gets from
-- its looks, its hover card and the Examine window. Facts (verified 2026-12-04 on Sharp-Eye Raagg,
-- goblin camp):
--  * Race.Race -> static data "Race" (DisplayName "Goblin", Description); DisplayName.Title the
--    line under the name ("Novice of the Absolute"); EocLevel.Level; Health {Hp, MaxHp,
--    TemporaryHp}; Resistances.AC; Stats.Abilities[1..7] = None, Strength ... Charisma;
--    ObjectSize.Size 0 Tiny .. 5 Gargantuan; Data.Weight (g); Sight.DarkvisionRange (m).
--  * Tag.Tags -> static data "Tag" (Name GOBLIN, HUMANOID, FEMALE, GUARD...; DisplayName).
--  * Classes.Classes[] { ClassUUID, SubClassUUID, Level } (zero uuids for monsters).
--  * Resistances.Resistances[1..14] = flags per DamageType (index - 1), ResistanceBoostFlags:
--    Resistant/Immune/VulnerableTo(Non)Magical.
--  * StatusContainer.Statuses { handle = id }; PassiveContainer.Passives[].Passive.PassiveId.
--  * Gear: the items of InventoryOwner.Inventories whose Wielding component names the character
--    (worn armour too: Tav's Breast; Raagg's Goblin Bow). Osiris GetEquippedItem finds nothing on
--    the goblins, so the client is the source.
local Entities = Ext.Require("Game/Entities.lua")
local Loca = Ext.Require("Game/Loca.lua")

local CharacterInfo = {}

local ABILITIES = { "Strength", "Dexterity", "Constitution", "Intelligence", "Wisdom", "Charisma" }
local SIZES = { [0] = "Tiny", "Small", "Medium", "Large", "Huge", "Gargantuan" }
-- Tags that name a creature type (D&D), shown with the game's own words for them.
local CREATURE_TYPES = {
    ABERRATION = true, BEAST = true, CELESTIAL = true, CONSTRUCT = true, DRAGON = true,
    ELEMENTAL = true, FEY = true, FIEND = true, GIANT = true, HUMANOID = true,
    MONSTROSITY = true, OOZE = true, PLANT = true, UNDEAD = true,
}

local function get(f)
    local ok, v = pcall(f)
    if ok then return v end
    return nil
end

local function tr(handle)
    return Loca.Text(handle)
end

local function staticName(guid, kind)
    return get(function()
        local d = Ext.StaticData.Get(guid, kind)
        return d and tr(d.DisplayName.Handle.Handle)
    end)
end

-- A stat's display name, or nil for hidden and placeholder ones ("%%% EMPTY" on HAS_SHOVEL).
local function statName(id)
    local name = Loca.StatName(id)
    if not name or name:find("%%%%%%") or name:find("^%s*$") then return nil end
    return name
end

-- A passive marked IsHidden in its stats (Properties: a list of flags, or a ";" string).
local function isHidden(id)
    local props = get(function() return Ext.Stats.Get(id).Properties end)
    if type(props) == "table" then
        for _, p in ipairs(props) do if p == "IsHidden" then return true end end
        return false
    end
    return tostring(props or ""):find("IsHidden") ~= nil
end

local function readTags(e, out)
    for _, guid in ipairs(get(function() return e.Tag.Tags end) or {}) do
        local tag = get(function() return Ext.StaticData.Get(guid, "Tag") end)
        local id = tag and get(function() return tag.Name end)
        if id == "FEMALE" then
            out.sex = "female"
        elseif id == "MALE" then
            out.sex = "male"
        elseif id and CREATURE_TYPES[id] then
            out.creatureType = get(function() return tr(tag.DisplayName.Handle.Handle) end) or id
        end
    end
end

local function readResistances(e, out)
    local list = get(function() return e.Resistances.Resistances end)
    if not list then return end
    for i = 1, 14 do
        local flags = {}
        for _, f in ipairs(get(function() return list[i] end) or {}) do flags[tostring(f)] = true end
        local damage = tostring(get(function() return Ext.Enums.DamageType[i - 1] end) or "")
        local name = Loca.Enum("DamageTypeNameStyle", damage)
        if name then
            for _, kind in ipairs({ "Immune", "Resistant", "Vulnerable" }) do
                local magical, plain = flags[kind .. "ToMagical"], flags[kind .. "ToNonMagical"]
                if magical or plain then
                    local key = kind:lower()
                    -- Only against non-magical attacks (or only magical): said with the type.
                    local which = (magical and plain) and "" or (plain and "_nonmagical" or "_magical")
                    out.resistances[#out.resistances + 1] = { kind = key .. which, damage = name }
                    break
                end
            end
        end
    end
end

-- Slots the world does not see: the camp outfit and underwear (Tav's "Homely Clothes" and
-- "Tasteful Boots" next to the armour and boots worn).
local HIDDEN_SLOTS = { VanityBody = true, VanityBoots = true, Underwear = true }

-- The worn and held items of the character: { { name, slot, uuid } }.
local function readGear(e, uuid)
    local out = {}
    for _, inv in ipairs(get(function() return e.InventoryOwner.Inventories end) or {}) do
        for _, it in pairs(get(function() return inv.InventoryContainer.Items end) or {}) do
            local item = get(function() return it.Item end)
            local owner = item and get(function() return item.Wielding.Owner end)
            local ownerUuid = owner and get(function() return owner.Uuid.EntityUuid end)
            local slot = tostring(item and get(function() return item.Equipable.Slot end) or "")
            if ownerUuid == uuid and not HIDDEN_SLOTS[slot] then
                out[#out + 1] = {
                    name = get(function() return tr(item.DisplayName.NameKey.Handle.Handle) end) or "?",
                    slot = slot,
                    uuid = get(function() return item.Uuid.EntityUuid end),
                }
            end
        end
    end
    return out
end

-- { uuid, name, title, race, raceDescription, creatureType, sex ("female"/"male"), size, level,
--   classes = { { name, subclass, level } }, hp, maxHp, tempHp, ac,
--   abilities = { { id, name, value, modifier } }, darkvision (m), weight (kg), dead,
--   statuses = { name }, passives = { name }, resistances = { { kind, damage } }, gear = { item } }
-- Read from entity e (client or server: the same eoc components; the server answers for characters
-- the client holds only as visuals, Server/Queries CharacterInfo).
function CharacterInfo.ReadEntity(e, uuid)
    if not e then return nil end
    local out = {
        uuid = uuid,
        name = Entities.Name(uuid),
        title = get(function() return tr(e.DisplayName.Title.Handle.Handle) end),
        level = get(function() return e.EocLevel.Level end),
        hp = get(function() return e.Health.Hp end),
        maxHp = get(function() return e.Health.MaxHp end),
        tempHp = get(function() return e.Health.TemporaryHp end),
        ac = get(function() return e.Resistances.AC end),
        -- SightData: the character's darkvision (12 m for an elf and a goblin); Sight's own
        -- DarkvisionRange read 2 for Tav while hiding.
        darkvision = get(function() return e.SightData.DarkvisionRange end),
        dead = Entities.IsDead(uuid),
        classes = {}, abilities = {}, statuses = {}, passives = {}, resistances = {},
    }
    if out.title == out.name then out.title = nil end
    local race = get(function() return e.Race.Race end)
    if race then
        out.race = staticName(race, "Race")
        out.raceDescription = get(function() return tr(Ext.StaticData.Get(race, "Race").Description.Handle.Handle) end)
    end
    local size = get(function() return e.ObjectSize.Size end)
    out.size = size and SIZES[size] and Loca.Enum("DefaultShared.Styles.ObjectSize", SIZES[size])
    local grams = get(function() return e.Data.Weight end)
    out.weight = grams and grams > 0 and math.floor(grams / 1000 + 0.5) or nil
    readTags(e, out)
    for _, c in ipairs(get(function() return e.Classes.Classes end) or {}) do
        local name = staticName(c.ClassUUID, "ClassDescription")
        if name then
            out.classes[#out.classes + 1] = { name = name, subclass = staticName(c.SubClassUUID, "ClassDescription"), level = c.Level }
        end
    end
    local abilities = get(function() return e.Stats.Abilities end)
    if abilities then
        for i, id in ipairs(ABILITIES) do
            local v = get(function() return abilities[i + 1] end)
            if v then
                out.abilities[#out.abilities + 1] = {
                    id = id, name = Loca.Enum("AbilityDisplayName", id) or id,
                    value = v, modifier = math.floor((v - 10) / 2),
                }
            end
        end
    end
    local seen = {}
    for _, id in pairs(get(function() return e.StatusContainer.Statuses end) or {}) do
        local name = statName(tostring(id))
        if name and not seen[name] then
            seen[name] = true
            out.statuses[#out.statuses + 1] = name
        end
    end
    for _, p in ipairs(get(function() return e.PassiveContainer.Passives end) or {}) do
        local id = get(function() return p.Passive.PassiveId end)
        local hidden = id and isHidden(id)
        local name = id and not hidden and statName(id)
        if name and not seen[name] then
            seen[name] = true
            out.passives[#out.passives + 1] = name
        end
    end
    readResistances(e, out)
    out.gear = readGear(e, uuid)
    return out
end

-- Whether the client holds character uuid with its stats: far away it keeps only the visuals
-- (Grat 41 m off: 17 components, no Race, Health or Stats; 2026-12-04).
function CharacterInfo.Loaded(uuid)
    local e = Entities.IsCharacter(uuid) and Entities.Get(uuid)
    return e and get(function() return e.Health ~= nil and e.Race ~= nil end) or false
end

-- The client's reading (CharacterInfo.ReadEntity), or nil for something that is not a character
-- or a character the client does not hold in full.
function CharacterInfo.Read(uuid)
    if not CharacterInfo.Loaded(uuid) then return nil end
    return CharacterInfo.ReadEntity(Entities.Get(uuid), uuid)
end

return CharacterInfo

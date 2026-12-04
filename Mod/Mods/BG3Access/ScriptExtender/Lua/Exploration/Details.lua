-- Ctrl+D on anything in the world, the same in every list (Nearby, Farther, map markers, places,
-- targets, the turn order, the party, the HUD):
--  * a character: who and what it is, how it stands, its gear, resistances, abilities and
--    features (Game/CharacterInfo, Screens/CharacterWords); a party member's resources too;
--  * a thing: its weapon or armour numbers, rarity, value, weight, the game's description, its
--    hit points when it can be broken, locked, fixed in place (Screens/ItemWords, server ItemInfo);
--  * a spot (a marker, a place): what is around it (Exploration/Surroundings);
--  * and, for what is farther than ROUTE_FROM meters, the way there (Game/Paths): its length,
--    ladders, how far up or down, or that no way was found.
-- Some of it comes from the server (relations, item tooltips): Details.Get answers when known.
local Entities = Ext.Require("Game/Entities.lua")
local CharacterInfo = Ext.Require("Game/CharacterInfo.lua")
local Characters = Ext.Require("Game/Characters.lua")
local Player = Ext.Require("Game/Player.lua")
local Combat = Ext.Require("Game/Combat.lua")
local Relations = Ext.Require("Game/Relations.lua")
local Items = Ext.Require("Game/Items.lua")
local Paths = Ext.Require("Game/Paths.lua")
local Interactables = Ext.Require("Game/Interactables.lua")
local CharacterWords = Ext.Require("Screens/CharacterWords.lua")
local ItemWords = Ext.Require("Screens/ItemWords.lua")
local Words = Ext.Require("Combat/Words.lua")
local Surroundings = Ext.Require("Exploration/Surroundings.lua")
local Strings = Ext.Require("Core/Strings.lua")

local L = Strings.Get

local Details = {}

local ROUTE_FROM = 20 -- meters: nearer than this, the list's distance and direction say enough

local RELATION_OF_COMBATANT = { Enemy = "enemy", Ally = "ally", Neutral = "neutral", Player = "party" }

local function relationOf(uuid)
    if Entities.IsPartyMember(uuid) then return "party" end
    for _, c in ipairs(Combat.Combatants and Combat.Combatants() or {}) do
        if c.uuid == uuid and RELATION_OF_COMBATANT[c.relation or ""] then return RELATION_OF_COMBATANT[c.relation] end
    end
    return Relations.Of(uuid)
end

local function characterText(uuid)
    local extra = nil
    if Entities.IsPartyMember(uuid) then
        local s = Characters.Snapshot(Player.MemberVm(uuid))
        extra = s and Words.Status(s) or nil
    end
    return CharacterWords.Details(CharacterInfo.Read(uuid), relationOf(uuid), extra)
end

local function itemText(uuid)
    local info = Items.WorldInfo(uuid)
    local hp, maxHp = Entities.Health(uuid)
    local buried = Interactables.BuriedUnder and Interactables.BuriedUnder(uuid)
    return Strings.Sentences({
        ItemWords.Stats(uuid),
        ItemWords.WorldDetails(info),
        hp and maxHp and maxHp > 0 and L("item_hit_points", { value = hp, max = maxHp }) or nil,
        info and info.locked and L("state_locked") or nil,
        info and info.movable == false and L("item_fixed") or nil,
        buried and L("item_buried_here", { name = Entities.Name(buried) or "?" }) or nil,
    })
end

-- The way from the controlled character to point p, in words, or nil when it is near.
function Details.RouteWords(p)
    local me = Entities.Controlled()
    local here = Entities.Position(me)
    if not (here and p) or Entities.Distance(here, p) < ROUTE_FROM then return nil end
    local route = Paths.Find(me, p)
    if not (route and route.found) then return L("details_no_way") end
    local length, up, down = 0, 0, 0
    for i = 2, #route.points do
        local a, b = route.points[i - 1], route.points[i]
        length = length + Entities.Distance(a, b)
        local dy = b[2] - a[2]
        if dy > 0 then up = up + dy else down = down - dy end
    end
    local ladders = 0
    for _, info in pairs(route.portalInfo or {}) do
        if info.ladder then ladders = ladders + 1 end
    end
    return Strings.List({
        L("details_way", { n = math.floor(length + 0.5) }),
        ladders > 0 and L("details_ladders", { n = ladders }) or nil,
        up >= 3 and L("details_climbs", { n = math.floor(up + 0.5) }) or nil,
        down >= 3 and L("details_descends", { n = math.floor(down + 0.5) }) or nil,
    })
end

-- The details text of target { uuid?, position? } (synchronous: what is known now).
function Details.Text(target)
    local uuid = target.uuid
    local parts = {}
    if uuid and Entities.IsCharacter(uuid) then
        parts[#parts + 1] = characterText(uuid)
    elseif uuid and Entities.Get(uuid) then
        parts[#parts + 1] = itemText(uuid)
    end
    local p = (uuid and Entities.Position(uuid)) or target.position
    parts[#parts + 1] = p and Details.RouteWords(p) or nil
    if not uuid and p then
        local around = Surroundings.TextAt(p)
        if around ~= "" then parts[#parts + 1] = L("details_around", { text = around }) end
    end
    local text = Strings.Sentences(parts)
    return text ~= "" and text or nil
end

-- Asks the server for what only it knows (a character's relation, an item's tooltip), then
-- onDone(text or nil).
function Details.Get(target, onDone)
    local uuid = target.uuid
    if uuid and Entities.IsCharacter(uuid) and not Entities.IsPartyMember(uuid) and not Relations.Of(uuid) then
        Relations.Fetch({ uuid }, function() onDone(Details.Text(target)) end)
    elseif uuid and not Entities.IsCharacter(uuid) and not Items.WorldInfo(uuid) and Entities.Get(uuid) then
        Items.Fetch({ uuid }, function() onDone(Details.Text(target)) end)
    else
        onDone(Details.Text(target))
    end
end

return Details

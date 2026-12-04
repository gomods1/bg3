-- What is around a point, in words (Exploration/DescribePlace for the character's spot, Ctrl+L;
-- Exploration/Details for a marker's or a place's spot, Ctrl+D). Built from what the game knows
-- about the surroundings, in the game's own words (Game/Interactables.WorldItems, Paths.Shelter /
-- SurfacesAround / MaterialAt, Entities.CharactersNear; kinds from Exploration/PlaceKinds).
local Entities = Ext.Require("Game/Entities.lua")
local Interactables = Ext.Require("Game/Interactables.lua")
local Paths = Ext.Require("Game/Paths.lua")
local PlaceKinds = Ext.Require("Exploration/PlaceKinds.lua")
local Strings = Ext.Require("Core/Strings.lua")

local L = Strings.Get

local Surroundings = {}


local RADIUS = 15         -- meters, horizontally, indoors
local RADIUS_OUTSIDE = 25 -- outdoors one sees farther
local MAX_DY = 4          -- meters above or below: the same floor
local NAMED_PER_KIND = 5
local PEOPLE_NAMED = 4
local SURFACE_STEP = 3
local SURFACES_NAMED = 3

-- { kind = { name = { n, size } } } of the world items around here.
local function gather(here, radius)
    local kinds = {}
    for _, item in ipairs(Interactables.WorldItems(here, radius, MAX_DY)) do
        local kind = PlaceKinds.KindOf(item.stats, item.size)
        kinds[kind] = kinds[kind] or {}
        local entry = kinds[kind][item.name] or { n = 0, size = 0 }
        entry.n = entry.n + 1
        entry.size = math.max(entry.size, item.size)
        kinds[kind][item.name] = entry
    end
    return kinds
end

-- "Mesa: 3", biggest things first, at most NAMED_PER_KIND, then "and N more kinds".
local function thingList(byName)
    local list = {}
    for name, e in pairs(byName or {}) do list[#list + 1] = { name = name, n = e.n, weight = e.size * e.n } end
    table.sort(list, function(a, b)
        if a.weight ~= b.weight then return a.weight > b.weight end
        return a.name < b.name
    end)
    local words = {}
    for i = 1, math.min(#list, NAMED_PER_KIND) do
        words[i] = L("place_thing", { name = list[i].name, n = list[i].n })
    end
    if #list > NAMED_PER_KIND then words[#words + 1] = L("place_more_kinds", { n = #list - NAMED_PER_KIND }) end
    return #words > 0 and Strings.List(words) or nil
end

-- The surfaces the mod has names for, most common first.
local function surfaceWords(here, radius)
    local list = {}
    for s, n in pairs(Paths.SurfacesAround(here, radius, SURFACE_STEP)) do
        if Strings.Has("surface_" .. s) then list[#list + 1] = { s = s, n = n } end
    end
    table.sort(list, function(a, b) return a.n > b.n end)
    local words = {}
    for i = 1, math.min(#list, SURFACES_NAMED) do words[i] = L("surface_" .. list[i].s) end
    return #words > 0 and Strings.List(words) or nil
end

-- What is around point here: lights, indoors or out, things by kind, people and bodies, surfaces,
-- the ground (a marker's or a place's spot for Ctrl+D; the character's own spot for Ctrl+L).
-- Things far from the party may not be loaded on the client: then little or nothing is said.
function Surroundings.TextAt(here)
    local parts = {}
    local where = Paths.Shelter(here)
    local radius = (where == "inside") and RADIUS or RADIUS_OUTSIDE
    local kinds = gather(here, radius)

    local lights = thingList(kinds.light)
    if where then
        parts[#parts + 1] = lights and L("place_" .. where .. "_lit", { lights = lights }) or L("place_" .. where)
    elseif lights then
        parts[#parts + 1] = L("place_lit", { lights = lights })
    end

    for _, kind in ipairs(PlaceKinds.SPOKEN) do
        local list = thingList(kinds[kind])
        if list then parts[#parts + 1] = L("place_kind_" .. kind, { things = list }) end
    end

    local alive, bodies = {}, 0
    for _, c in ipairs(Entities.CharactersNear(here, radius, MAX_DY)) do
        if c.dead then bodies = bodies + 1 elseif c.name then alive[#alive + 1] = c.name end
    end
    for _, e in pairs(kinds.body or {}) do bodies = bodies + e.n end
    if #alive > PEOPLE_NAMED then
        local more = #alive - PEOPLE_NAMED
        for i = #alive, PEOPLE_NAMED + 1, -1 do alive[i] = nil end
        alive[#alive + 1] = L("place_more_people", { n = more })
    end
    if #alive > 0 then parts[#parts + 1] = L("place_people", { names = Strings.List(alive) }) end
    if bodies > 0 then parts[#parts + 1] = L("place_bodies", { n = bodies }) end

    local surfaces = surfaceWords(here, radius)
    if surfaces then parts[#parts + 1] = L("place_surfaces", { surfaces = surfaces }) end
    local ground = Paths.MaterialAt(here)
    if ground and Strings.Has("material_" .. ground) then
        parts[#parts + 1] = L("where_ground", { ground = L("material_" .. ground) })
    end
    return Strings.Sentences(parts)
end

return Surroundings

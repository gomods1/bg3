-- Explore (mod menu): walking in a compass direction, the way a sighted player heads toward the
-- unknown. Eight directions (north = +z on the world map, east = +x: checked against the map's
-- markers 2026-09-24); each says how far the character can really walk that way (the engine's
-- route to a point up to REACH meters off, a little to either side when straight ahead is blocked).
-- Enter walks there with Travel (verified clicks along the route) and then names what came into
-- range (the Farther list before and after). Needed because places with no marker cannot be picked
-- from any list (the grove gate from the chapel, 2026-09-24).
-- A second section lists jumps (Game/Jumps): gaps the engine's routes cannot cross, onto ground
-- that cannot be walked to (the Risen Road from north of the windmill, 2026-12-06: a 5 m gap 16 m
-- from Tav was the only way; nothing said so). Enter walks to the edge (Travel), arms the game's
-- Jump and opens the place cursor on the landing (Combat/Place), where the game's preview says
-- whether it is possible; Enter there jumps.
local Paths = Ext.Require("Game/Paths.lua")
local Entities = Ext.Require("Game/Entities.lua")
local Travel = Ext.Require("Exploration/Travel.lua")
local Nearby = Ext.Require("Exploration/Nearby.lua")
local Speech = Ext.Require("Core/Speech.lua")
local Strings = Ext.Require("Core/Strings.lua")
local ListScreen = Ext.Require("Screens/ListScreen.lua")
local Controls = Ext.Require("Screens/Controls.lua")
local Jumps = Ext.Require("Game/Jumps.lua")
local Hotbar = Ext.Require("Game/Hotbar.lua")
local Place = Ext.Require("Combat/Place.lua")

local L = Strings.Get

local Explore = ListScreen.Extend()

local REACH = { 30, 22, 15, 8 }        -- meters tried, farthest first
local SIDE_ANGLES = { 0, 20, -20, 40, -40 } -- degrees off the chosen direction
local ARRIVE_SLACK = 3                  -- the route must end this close to the aimed point
local MAX_DETOUR = 2.5                  -- a route longer than this times the distance is not "that way"
local MAX_NEW_NAMES = 6
-- Terrain words: materials sampled along each direction (every TERRAIN_STEP meters up to
-- TERRAIN_REACH), the most common ones said when they cover TERRAIN_SHARE of the samples.
local TERRAIN_STEP, TERRAIN_REACH, TERRAIN_SHARE, TERRAIN_WORDS = 3, 30, 0.3, 2

local DIRECTIONS = {
    { key = "compass_north", x = 0, z = 1 }, { key = "compass_north_east", x = 1, z = 1 },
    { key = "compass_east", x = 1, z = 0 }, { key = "compass_south_east", x = 1, z = -1 },
    { key = "compass_south", x = 0, z = -1 }, { key = "compass_south_west", x = -1, z = -1 },
    { key = "compass_west", x = -1, z = 0 }, { key = "compass_north_west", x = -1, z = 1 },
}

local JUMP_RADIUS = 40 -- meters of walkable ground searched for jumps
local JUMP_SPELL = "Projectile_Jump"

-- open(screen): shows another mod screen in this one's place (the jump's place cursor).
function Explore.New(onClose, open)
    local self = setmetatable(ListScreen.New("(explore)", L("screen_explore")), Explore)
    self.onClose, self.open = onClose, open
    return self
end

-- The compass word for the ground direction from a to b (eight points; north = +z).
local function compass(a, b)
    local deg = math.deg(math.atan(b[1] - a[1], b[3] - a[3])) % 360
    return L(DIRECTIONS[math.floor((deg + 22.5) / 45) % 8 + 1].key)
end

-- The farthest walkable point toward direction d: point, route length; or nil.
local function reachable(d)
    local me = Entities.Controlled()
    local from = Entities.Position(me)
    if not from then return nil end
    local len = math.sqrt(d.x * d.x + d.z * d.z)
    local base = math.atan(d.x / len, d.z / len)
    for _, reach in ipairs(REACH) do
        for _, deg in ipairs(SIDE_ANGLES) do
            local a = base + math.rad(deg)
            local p = { from[1] + math.sin(a) * reach, from[2], from[3] + math.cos(a) * reach }
            local route = Paths.Find(me, p)
            local last = route and route.found and route.points[#route.points]
            if last and Entities.Distance(last, p) <= ARRIVE_SLACK and Paths.Length(route.points) <= reach * MAX_DETOUR then
                return last, Paths.Length(route.points)
            end
        end
    end
    return nil
end

-- The compass directions (their words) in which a route of about reach meters leads straight
-- away (no sideways tries: a quick look, for Where am I).
function Explore.OpenDirections(reach)
    local me = Entities.Controlled()
    local from = Entities.Position(me)
    local out = {}
    if not from then return out end
    for _, d in ipairs(DIRECTIONS) do
        local len = math.sqrt(d.x * d.x + d.z * d.z)
        local p = { from[1] + d.x / len * reach, from[2], from[3] + d.z / len * reach }
        local route = Paths.Find(me, p)
        local last = route and route.found and route.points[#route.points]
        if last and Entities.Distance(last, p) <= ARRIVE_SLACK and Paths.Length(route.points) <= reach * MAX_DETOUR then
            out[#out + 1] = L(d.key)
        end
    end
    return out
end

-- "grava y tierra": what the ground is like toward d, in the mod's words for the materials it
-- names (Strings "material_<Name>"); nil when nothing stands out.
local function terrain(d)
    local from = Entities.Position(Entities.Controlled())
    if not from then return nil end
    local len = math.sqrt(d.x * d.x + d.z * d.z)
    local counts, total = {}, 0
    for r = TERRAIN_STEP, TERRAIN_REACH, TERRAIN_STEP do
        local m = Paths.MaterialAt({ from[1] + d.x / len * r, from[2], from[3] + d.z / len * r })
        if m then
            counts[m] = (counts[m] or 0) + 1
            total = total + 1
        end
    end
    local ranked = {}
    for m, n in pairs(counts) do
        if n / total >= TERRAIN_SHARE and Strings.Has("material_" .. m) then ranked[#ranked + 1] = { m = m, n = n } end
    end
    table.sort(ranked, function(a, b) return a.n > b.n end)
    local words = {}
    for i = 1, math.min(#ranked, TERRAIN_WORDS) do words[i] = L("material_" .. ranked[i].m) end
    if #words == 0 then return nil end
    return #words == 1 and words[1] or L("terrain_two", { a = words[1], b = words[2] })
end

-- What matters most first when new things come into range (barrels last).
local CATEGORY_ORDER = { character = 1, trap = 2, door = 3, container = 4, loot = 5, other = 6 }

local function farEntries(onResult)
    Nearby.GatherFar(function(entries)
        local byUuid = {}
        for _, e in ipairs(entries) do byUuid[e.uuid] = e end
        onResult(byUuid)
    end)
end

-- "Lae'zel, Puerta, 3 Barril de madera": new entries by category, repeated names counted.
local function newThings(before, after)
    local fresh = {}
    for uuid, e in pairs(after) do
        if not before[uuid] then fresh[#fresh + 1] = e end
    end
    table.sort(fresh, function(a, b)
        local ca, cb = CATEGORY_ORDER[a.category] or 9, CATEGORY_ORDER[b.category] or 9
        if ca ~= cb then return ca < cb end
        return (a.name or "") < (b.name or "")
    end)
    local names, counts = {}, {}
    for _, e in ipairs(fresh) do
        local name = e.name or "?"
        if not counts[name] then names[#names + 1] = name end
        counts[name] = (counts[name] or 0) + 1
    end
    local out = {}
    for i = 1, math.min(#names, MAX_NEW_NAMES) do
        local n = counts[names[i]]
        out[i] = n > 1 and L("count_of", { n = n, name = names[i] }) or names[i]
    end
    return out
end

function Explore:Walk(d)
    local target = reachable(d)
    if not target then
        Speech.Say(L("explore_blocked", { direction = L(d.key) }), { interrupt = true })
        return
    end
    farEntries(function(before)
        Speech.Say(L("explore_going", { direction = L(d.key) }), { interrupt = true })
        if self.onClose then self.onClose() end
        Travel.GoTo(target, function(ok, reason, detail)
            if not ok then
                local text = Travel.FailureText(L(d.key), reason, detail)
                if text then Speech.Say(text) end
                return
            end
            farEntries(function(after)
                local fresh = newThings(before, after)
                Speech.Say(#fresh > 0 and L("explore_new", { names = Strings.List(fresh) }) or L("explore_nothing_new"))
            end)
        end)
    end)
end

-- "Jump of 5 meters to the north, 16 meters from here, 1 meter lower; walking there: no way."
function Explore.JumpWords(j)
    local me = Entities.Position(Entities.Controlled()) or j.takeoff
    local parts = {
        L("explore_jump", { n = j.gap, direction = compass(j.takeoff, j.landing) }),
        L("explore_jump_from", { n = math.floor(Entities.Distance(me, j.takeoff) + 0.5) }),
    }
    local dy = math.floor(j.dy + 0.5)
    if dy >= 1 then parts[#parts + 1] = L("scanner_up", { n = dy }) end
    if dy <= -1 then parts[#parts + 1] = L("scanner_down", { n = -dy }) end
    parts[#parts + 1] = j.route and L("explore_jump_walk", { n = math.floor(j.route + 0.5) }) or L("explore_jump_no_walk")
    return Strings.List(parts)
end

-- Enter on a jump: walk to the edge, arm the game's Jump, then its place cursor on the landing.
function Explore:Jump(j)
    if self.onClose then self.onClose() end
    Speech.Say(L("explore_jump_going"), { interrupt = true })
    Travel.GoTo(j.takeoff, function(ok, reason, detail)
        if not ok then
            local text = Travel.FailureText(L("explore_jump_edge"), reason, detail)
            if text then Speech.Say(text) end
            return
        end
        local jump = nil
        for _, a in ipairs(Hotbar.Actions()) do
            if a.id == JUMP_SPELL then jump = a end
        end
        if not (jump and Hotbar.CanUse(jump.bar, jump.slot) and Hotbar.Use(jump.bar, jump.slot)) then
            Speech.Say(L("could_not_activate", { label = jump and jump.name or "?", reason = L("reason_unavailable") }))
            return
        end
        if self.open then
            self.open(Place.New(jump.name, self.onClose, { spell = JUMP_SPELL, start = { j.landing[1], j.landing[2], j.landing[3] } }))
        end
    end)
end

function Explore:Build()
    local out = {}
    for _, d in ipairs(DIRECTIONS) do
        out[#out + 1] = Controls.Item({
            kind = "button",
            describe = function()
                local _, meters = reachable(d)
                local ground = terrain(d)
                if not meters then return Strings.List({ L(d.key), L("explore_no_way"), ground }) end
                return Strings.List({ L(d.key), L("explore_meters", { n = math.floor(meters + 0.5) }), ground })
            end,
            activate = function() self:Walk(d) end,
        })
        out[#out].section = L("explore_section_directions")
    end
    local jumps = Jumps.Find(JUMP_RADIUS)
    for _, j in ipairs(jumps) do
        local item = Controls.Item({
            kind = "button",
            describe = function() return Explore.JumpWords(j) end,
            activate = function() self:Jump(j) end,
        })
        item.section = L("explore_section_jumps")
        out[#out + 1] = item
    end
    if #jumps == 0 then
        local item = Controls.Text(L("explore_no_jumps"))
        item.section = L("explore_section_jumps")
        out[#out + 1] = item
    end
    return out
end

function Explore:Help()
    local lines = ListScreen.Help(self)
    lines[#lines + 1] = L("help_explore")
    lines[#lines + 1] = L("help_explore_jumps")
    return lines
end

return Explore

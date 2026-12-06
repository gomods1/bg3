-- Jumps across gaps the engine's routes cannot cross (it plans ladders and portals, never free
-- jumps; CLAUDE.md "Exploration facts"). Found 2026-12-06 north of the Blighted Village windmill:
-- the walkable ground ended 16 m north of Tav at a 5 m gap with the same height on the far side,
-- and the far side was the Risen Road (and beyond it Waukeen's Rest and the Mountain Pass), which
-- no route reached from the village side. The game's Jump (Projectile_Jump: TargetRadius 4.5 m,
-- more with Strength: 7.7 m was "posible" for Tav; it may land up to TargetCeiling 0.8 m higher)
-- crossed it at once.
--
-- Search: the walkable grid around the character (Game/SafeRoute.Flood, 1 m cells); from each of
-- its edge cells, points GAP_MIN..GAP_MAX m away in 16 directions whose ground is walkable, at
-- most MAX_UP higher or MAX_DROP lower, with no ground at about the takeoff's height in between
-- (a real gap, not a wall) and not itself in the walked area. Landings are grouped (GROUP m) and
-- kept when the engine's route to them fails or is far longer than the walk plus the jump
-- (SHORTCUT times), and when they open onto a real area (AREA_CELLS). The game's own preview
-- decides whether the jump is possible.
local Entities = Ext.Require("Game/Entities.lua")
local Paths = Ext.Require("Game/Paths.lua")
local SafeRoute = Ext.Require("Game/SafeRoute.lua")

local Jumps = {}

local GAP_MIN, GAP_MAX = 2, 6
local MAX_UP, MAX_DROP = 0.8, 4
local DIRS = 16
local GROUP = 8
local SHORTCUT = 3
-- A landing must open onto real ground: at least AREA_CELLS cells walkable within AREA_RADIUS m of
-- it (rock tops and window ledges were a third of the first results).
local AREA_RADIUS, AREA_CELLS = 12, 80
local BLOCKING = { WalkBlock = true, SlopeBlock = true, WalkBlockItem = true }

local function key(x, z) return math.floor(x + 0.5) .. ":" .. math.floor(z + 0.5) end

-- Walkable heights in the column at (x, z).
local function heights(x, z)
    local out = {}
    local ok, hs = pcall(Ext.Level.GetHeightsAt, x, z)
    for _, h in ipairs(ok and hs or {}) do
        local okTile, t = pcall(Ext.Level.GetTileDebugInfo, { x, h, z })
        local blocked = false
        for _, f in ipairs(okTile and t and t.Flags or {}) do
            if BLOCKING[tostring(f)] then blocked = true break end
        end
        if not blocked then out[#out + 1] = h end
    end
    return out
end

local function groundNear(x, z, y, tolerance)
    for _, h in ipairs(heights(x, z)) do
        if math.abs(h - y) <= tolerance then return h end
    end
    return nil
end

-- Jumps from the walkable area within radius meters of the character: { { takeoff = {x,y,z},
-- landing = {x,y,z}, gap (m), dy (landing minus takeoff), walk (m on the grid to the takeoff),
-- route = the engine's walk to the landing in meters, or nil when there is none } }, nearest
-- walk first.
function Jumps.Find(radius)
    local uuid = Entities.Controlled()
    local me = uuid and Entities.Position(uuid)
    if not me then return {} end
    local cells = SafeRoute.Flood(me, radius)
    local walked = {}
    for _, c in ipairs(cells) do walked[key(c[1], c[3])] = c end
    local found = {}
    for _, c in ipairs(cells) do
        -- An edge cell: some neighbour is not walked.
        local edge = false
        for dx = -1, 1 do
            for dz = -1, 1 do
                if not walked[key(c[1] + dx, c[3] + dz)] then edge = true end
            end
        end
        if edge then
            for k = 0, DIRS - 1 do
                local a = 2 * math.pi * k / DIRS
                local sx, sz = math.sin(a), math.cos(a)
                for gap = GAP_MIN, GAP_MAX do
                    local x, z = c[1] + sx * gap, c[3] + sz * gap
                    if not walked[key(x, z)] then
                        local land = nil
                        for _, h in ipairs(heights(x, z)) do
                            local dy = h - c[2]
                            if dy <= MAX_UP and -dy <= MAX_DROP then land = h break end
                        end
                        if land then
                            -- A gap: no ground near the takeoff's height somewhere between.
                            local hole = false
                            for t = 1, gap - 1 do
                                if not groundNear(c[1] + sx * t, c[3] + sz * t, c[2], 1.5) then hole = true break end
                            end
                            if hole then
                                found[#found + 1] = { takeoff = { c[1], c[2], c[3] }, landing = { x, land, z }, gap = gap, dy = land - c[2], walk = c.cost }
                            end
                            break -- the nearest landing in this direction
                        end
                    end
                end
            end
        end
    end
    -- One jump per landing area: the shortest walk, then the shortest gap.
    table.sort(found, function(a, b)
        if a.walk + a.gap ~= b.walk + b.gap then return a.walk + a.gap < b.walk + b.gap end
        return a.gap < b.gap
    end)
    local out = {}
    for _, j in ipairs(found) do
        local near = false
        for _, o in ipairs(out) do
            if Entities.Distance(o.landing, j.landing) < GROUP then near = true break end
        end
        if not near and #SafeRoute.Flood(j.landing, AREA_RADIUS) >= AREA_CELLS then
            -- Kept only when walking there is impossible or far longer.
            local r = Paths.Find(uuid, j.landing)
            local last = r and r.found and r.points[#r.points]
            local len = last and Entities.Distance(last, j.landing) <= 2 and Paths.Length(r.points) or nil
            if not len or len > SHORTCUT * (j.walk + j.gap) then
                j.route = len
                out[#out + 1] = j
            end
        end
    end
    return out
end

return Jumps

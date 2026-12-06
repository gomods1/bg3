-- Terrain facts about places in a fight (user request 2026-12-05: "a cover map or a terrain
-- scanner, not an advisor"), for the terrain scanner (Combat/Scanner: the places the controlled
-- character can walk to this turn) and the move cursor (Combat/Place: the point under the cursor).
-- Facts, never a recommendation:
--   * which enemies would see a character standing there (line of sight: shots and most spells
--     need it; BG3 has no cover bonus, an obstacle in the way blocks the shot): Game/Terrain rays,
--     run on the server (channel Sightlines). Checked against the game's own HasLineOfSight: the
--     same three enemies saw Gale where she stood, and after she walked to a scanned place the
--     game agreed with the scan (Stimk and Teghun, goblin camp, 2026-12-06);
--   * which enemies could walk up and hit it in melee on their turn: the game's own route to
--     within MELEE_REACH no longer than their full movement (Game/Paths with closeEnough; the
--     1 m grid's walks were 12-13 m where the engine's were 9.3 m, between crates and tents);
--   * high or low ground against each enemy (the game's rule, ExtraData: 2.3 m or more above the
--     target, +2 to ranged attack rolls; below, -2);
--   * enemies whose melee reach the character leaves to get there (an attack of opportunity);
--   * something overhead (the camera may not show the ground: the move cursor may not reach it).
-- Estimates: light and darkness are not counted, nor reach weapons (MELEE_REACH for everyone).
local Combat = Ext.Require("Game/Combat.lua")
local Entities = Ext.Require("Game/Entities.lua")
local Paths = Ext.Require("Game/Paths.lua")
local Terrain = Ext.Require("Game/Terrain.lua")
local Direction = Ext.Require("Exploration/Direction.lua")
local Channels = Ext.Require("Net/Channels.lua")
local Strings = Ext.Require("Core/Strings.lua")
local Threads = Ext.Require("Core/Threads.lua")

local L = Strings.Get

local TerrainFacts = {}

TerrainFacts.MELEE_REACH = 1.5 -- most melee weapons (reach weapons: 2.5 m, not read yet)
local MELEE_REACH = TerrainFacts.MELEE_REACH
-- Routes are run a few per frame so a big fight does not freeze the game (~0.7 ms a route).
local FRAME_BUDGET_MS = 12

local function flat(a, b)
    local dx, dz = a[1] - b[1], a[3] - b[3]
    return math.sqrt(dx * dx + dz * dz)
end
TerrainFacts.Flat = flat

local function round(v) return math.floor(v + 0.5) end

-- Runs work(item) for each item, within FRAME_BUDGET_MS per frame, then done().
function TerrainFacts.Chunked(items, work, done)
    local i = 1
    local function step()
        local t0 = Ext.Utils.MonotonicTime()
        while i <= #items do
            work(items[i])
            i = i + 1
            if Ext.Utils.MonotonicTime() - t0 >= FRAME_BUDGET_MS then
                Threads.After(1, step)
                return
            end
        end
        done()
    end
    step()
end

-- Length of the game's route from uuid to within closeEnough meters of p, or nil when there is
-- none.
function TerrainFacts.RouteLength(uuid, p, closeEnough)
    local r = Paths.Find(uuid, p, { closeEnough = closeEnough })
    if not (r and r.found and #r.points > 0) then return nil end
    if flat(r.points[#r.points], p) > closeEnough + 0.3 then return nil end
    return Paths.Length(r.points)
end

-- The fight around the controlled character: { uuid, me = position, enemies = { { uuid, name,
-- pos, moveMax } }, high = Terrain.HighGround() }, or nil and a reason key.
function TerrainFacts.Context()
    local uuid = Entities.Controlled()
    local me = uuid and Entities.Position(uuid)
    if not (me and Combat.Current()) then return nil, "not_available_here" end
    local foes = {}
    for _, c in ipairs(Combat.Combatants()) do
        if c.relation == "Enemy" and c.uuid and (c.hp or 1) > 0 then
            local pos = Entities.Position(c.uuid)
            if pos then
                foes[#foes + 1] = { uuid = c.uuid, name = c.name or "?", pos = pos, moveMax = Terrain.MaxMovement(Entities.Get(c.uuid)) or 9 }
            end
        end
    end
    if #foes == 0 then return nil, "scanner_no_enemies" end
    return { uuid = uuid, me = me, enemies = foes, high = Terrain.HighGround() }
end

-- Facts about places { { p = {x,y,z}, cost, danger }, ... } in ctx: onDone(list) with, for each
-- place, { p, cost, danger, roof, seen = {names}, reached = {names}, above, below, aoo, exposure },
-- or onDone(nil, reasonKey).
function TerrainFacts.Evaluate(ctx, places, onDone)
    local reachedBy, jobs = {}, {}
    for n, pl in ipairs(places) do
        reachedBy[n] = {}
        for i, e in ipairs(ctx.enemies) do
            local d = flat(pl.p, e.pos)
            if d <= MELEE_REACH then
                reachedBy[n][i] = true
            elseif d <= e.moveMax + MELEE_REACH then
                jobs[#jobs + 1] = { n = n, i = i, e = e, p = pl.p }
            end
        end
    end
    local seen, roof, routesDone = nil, {}, false
    local function finish()
        if not (seen and routesDone) then return end
        local out = {}
        for n, pl in ipairs(places) do
            local f = { p = pl.p, cost = pl.cost or 0, danger = pl.danger, roof = roof[n] == true,
                seen = {}, reached = {}, above = {}, below = {}, aoo = {} }
            for _, i in ipairs(seen[n] or {}) do f.seen[#f.seen + 1] = ctx.enemies[i].name end
            for i, e in ipairs(ctx.enemies) do
                if reachedBy[n][i] then f.reached[#f.reached + 1] = e.name end
                local dh = pl.p[2] - e.pos[2]
                if dh >= ctx.high.threshold then f.above[#f.above + 1] = e.name end
                if -dh >= ctx.high.threshold then f.below[#f.below + 1] = e.name end
                -- Leaving an enemy's melee reach (now within it, there out of it).
                if flat(ctx.me, e.pos) <= MELEE_REACH + 0.5 and flat(pl.p, e.pos) > MELEE_REACH + 0.5 then f.aoo[#f.aoo + 1] = e.name end
            end
            f.exposure = #f.seen + #f.reached
            out[n] = f
        end
        onDone(out)
    end
    local points, watchers = {}, {}
    for n, pl in ipairs(places) do points[n] = pl.p end
    for i, e in ipairs(ctx.enemies) do watchers[i] = e.uuid end
    Channels.Ask("Sightlines", Channels.Sightlines,
        { points = points, height = Terrain.Height(Entities.Get(ctx.uuid)), watchers = watchers },
        function(reply)
            if not (reply and reply.seen) then return onDone(nil, "scanner_no_reply") end
            seen, roof = reply.seen, reply.roof or {}
            finish()
        end)
    TerrainFacts.Chunked(jobs, function(j)
        local len = TerrainFacts.RouteLength(j.e.uuid, j.p, MELEE_REACH)
        if len and len <= j.e.moveMax + 0.3 then reachedBy[j.n][j.i] = true end
    end, function()
        routesDone = true
        finish()
    end)
end

-- The facts as words. mode: "here" (the character's own spot: sight, reach, ground), "place" (a
-- scanned place: where it is, the facts, attacks of opportunity, the cost), "cursor" (the move
-- cursor's point, after the game's own preview, which says the cost and attacks of opportunity).
-- "3 meters, ahead left, 1 meter higher. Seen by 1 of 4: Teghun. No enemy reaches it in melee.
-- High ground over Stimk. About 4 meters of movement."
function TerrainFacts.Words(ctx, f, mode)
    local parts = {}
    if mode == "place" then
        local where = { L("meters", { n = round(flat(ctx.me, f.p)) }), Direction.Words(ctx.me, f.p) }
        local dh = round(f.p[2] - ctx.me[2])
        if dh >= 1 then where[#where + 1] = L("scanner_up", { n = dh }) end
        if dh <= -1 then where[#where + 1] = L("scanner_down", { n = -dh }) end
        parts[#parts + 1] = Strings.List(where)
    end
    parts[#parts + 1] = #f.seen == 0 and L("scanner_seen_none")
        or L("scanner_seen", { n = #f.seen, total = #ctx.enemies, names = Strings.List(f.seen) })
    parts[#parts + 1] = #f.reached == 0 and L("scanner_reached_none") or L("scanner_reached", { names = Strings.List(f.reached) })
    if #f.above > 0 then parts[#parts + 1] = L("scanner_high", { names = Strings.List(f.above) }) end
    if #f.below > 0 then parts[#parts + 1] = L("scanner_low", { names = Strings.List(f.below) }) end
    if f.danger and mode ~= "cursor" then parts[#parts + 1] = L("scanner_danger") end
    if f.roof and mode ~= "here" then parts[#parts + 1] = L("scanner_roof") end
    if mode == "place" then
        if #f.aoo > 0 then parts[#parts + 1] = L("scanner_aoo", { names = Strings.List(f.aoo) }) end
        parts[#parts + 1] = L("scanner_cost", { n = math.max(1, round(f.cost)) })
    end
    return Strings.Sentences(parts)
end

-- The facts about one point as words (the move cursor): onDone(text) or onDone(nil).
function TerrainFacts.ForPoint(p, onDone)
    local ctx = TerrainFacts.Context()
    if not ctx then return onDone(nil) end
    TerrainFacts.Evaluate(ctx, { { p = { p[1], p[2], p[3] } } }, function(list)
        onDone(list and TerrainFacts.Words(ctx, list[1], "cursor") or nil)
    end)
end

return TerrainFacts

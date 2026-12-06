-- Terrain scanner (mod menu, Combat; user request 2026-12-05: "a cover map or a terrain scanner,
-- not an advisor"): the places the controlled character can walk to this turn, each with its
-- terrain facts (Combat/TerrainFacts: who sees it, who reaches it in melee, high or low ground,
-- attacks of opportunity, something overhead), never a recommendation. Places come from the AI
-- grid (Game/SafeRoute.Flood) and are kept when the game's own route there fits the movement left
-- (its length is the cost said). Enter opens the move cursor (Combat/Place) on the place, where
-- the game's own preview gives the exact cost and attacks of opportunity; Enter there walks
-- (verified: Gale, 3 m as scanned, previewed "3 metros, quedan 6", walked there).
-- Sections (NAVIGATION.md): here; out of every enemy's sight; out of melee reach; high ground;
-- least exposed (the fallback ranking: fewest enemies seeing or reaching it, then nearest). An
-- empty section says so (no hidden place within reach is worth knowing).
local Combat = Ext.Require("Game/Combat.lua")
local Entities = Ext.Require("Game/Entities.lua")
local Characters = Ext.Require("Game/Characters.lua")
local Player = Ext.Require("Game/Player.lua")
local Paths = Ext.Require("Game/Paths.lua")
local SafeRoute = Ext.Require("Game/SafeRoute.lua")
local TerrainFacts = Ext.Require("Combat/TerrainFacts.lua")
local Speech = Ext.Require("Core/Speech.lua")
local Strings = Ext.Require("Core/Strings.lua")
local ListScreen = Ext.Require("Screens/ListScreen.lua")
local Controls = Ext.Require("Screens/Controls.lua")
local Place = Ext.Require("Combat/Place.lua")

local L = Strings.Get

local Scanner = ListScreen.Extend()

local OCCUPIED = 0.9         -- cells this close to another character are left out
local SPACING = 2.0          -- places listed in one section keep this far apart
local PER_SECTION = 8
local MIN_RADIUS = 1.5       -- with no movement left, only the spot itself
-- The grid's walks are longer than the game's (1 m cells miss narrow gaps): it proposes places up
-- to GRID_SLACK times the movement, and the game's routes decide.
local GRID_SLACK = 1.4

local flat = TerrainFacts.Flat

-- The places, nearest first within each group, SPACING apart, at most PER_SECTION.
local function pick(list, keep)
    local out = {}
    for _, f in ipairs(list) do
        if keep(f) then
            local near = false
            for _, o in ipairs(out) do
                if flat(o.p, f.p) < SPACING then near = true break end
            end
            if not near then out[#out + 1] = f end
            if #out >= PER_SECTION then break end
        end
    end
    return out
end

-- Scans from the controlled character and calls onDone(scan) or onDone(nil, reasonKey); scan is
-- TerrainFacts.Context() plus places (TerrainFacts.Evaluate's list, the character's spot first).
function Scanner.Scan(onDone)
    local ctx, reason = TerrainFacts.Context()
    if not ctx then return onDone(nil, reason) end
    local uuid, me = ctx.uuid, ctx.me
    local snap = Characters.Snapshot(Player.SelectedCharacter())
    local movement = snap and snap.movement or 0
    local cells = SafeRoute.Flood(me, math.max(movement * GRID_SLACK, MIN_RADIUS), Paths.DangerTest(uuid))
    -- Leave out where other characters stand (the game cannot walk there).
    local others = {}
    for _, c in ipairs(Combat.Combatants()) do
        local pos = c.uuid ~= uuid and c.uuid and Entities.Position(c.uuid)
        if pos then others[#others + 1] = pos end
    end
    local candidates = {}
    for i, c in ipairs(cells) do
        local free = i > 1 and flat(c, me) > 0.7
        for _, o in ipairs(others) do
            if free and flat(c, o) < OCCUPIED and math.abs(c[2] - o[2]) < 2 then free = false end
        end
        if free then candidates[#candidates + 1] = c end
    end
    -- The character's own spot first, at its exact position.
    local places = { { p = { me[1], me[2], me[3] }, cost = 0, danger = cells[1] and cells[1].danger or false } }
    TerrainFacts.Chunked(candidates, function(c)
        local len = movement > 0 and TerrainFacts.RouteLength(uuid, c, 0)
        if len and len <= movement + 0.3 then
            places[#places + 1] = { p = { c[1], c[2], c[3] }, cost = len, danger = c.danger }
        end
    end, function()
        TerrainFacts.Evaluate(ctx, places, function(list, why)
            if not list then return onDone(nil, why) end
            ctx.places = list
            onDone(ctx)
        end)
    end)
end

-- open(screen): shows another mod screen in this one's place (the move cursor on Enter).
function Scanner.New(scan, open, onClose)
    local self = setmetatable(ListScreen.New("(scanner)", L("screen_scanner")), Scanner)
    self.scan, self.open, self.onClose = scan, open, onClose
    return self
end

function Scanner:Build()
    local scan = self.scan
    local others = {}
    for i = 2, #scan.places do others[#others + 1] = scan.places[i] end
    table.sort(others, function(a, b) return a.cost < b.cost end)
    local byExposure = {}
    for _, f in ipairs(others) do byExposure[#byExposure + 1] = f end
    table.sort(byExposure, function(a, b)
        if a.exposure ~= b.exposure then return a.exposure < b.exposure end
        return a.cost < b.cost
    end)
    local sections = {
        { "scanner_section_here", { scan.places[1] }, true },
        { "scanner_section_hidden", pick(others, function(f) return #f.seen == 0 end) },
        { "scanner_section_unreached", pick(others, function(f) return #f.reached == 0 end) },
        { "scanner_section_high", pick(others, function(f) return #f.above > 0 end) },
        { "scanner_section_least", pick(byExposure, function() return true end) },
    }
    local out = {}
    for _, s in ipairs(sections) do
        -- An empty section is said too: no hidden place within reach is worth knowing.
        if #s[2] == 0 then
            local item = Controls.Text(L("scanner_none"))
            item.section = L(s[1])
            out[#out + 1] = item
        end
        for _, f in ipairs(s[2]) do
            local isHere = s[3]
            local item = Controls.Item({
                kind = isHere and "text" or "button",
                describe = function() return TerrainFacts.Words(scan, f, isHere and "here" or "place") end,
                activate = not isHere and function() self:Go(f) end or nil,
            })
            item.section = L(s[1])
            out[#out + 1] = item
        end
    end
    return out
end

-- Enter: the move cursor on that place, with the game's own preview.
function Scanner:Go(f)
    self.open(Place.New(L("action_move"), self.onClose, { title = L("screen_move"), move = true, start = { f.p[1], f.p[2], f.p[3] } }))
end

function Scanner:Help()
    local lines = ListScreen.Help(self)
    lines[#lines + 1] = L("help_scanner")
    return lines
end

-- The command: scan, then open the list (the server's answer takes a frame or two).
function Scanner.Run(open, onClose)
    Speech.Say(L("scanner_working"), { interrupt = true })
    Scanner.Scan(function(scan, reason)
        if not scan then
            Speech.Say(L(reason), { interrupt = true })
            return
        end
        open(Scanner.New(scan, open, onClose))
    end)
end

return Scanner

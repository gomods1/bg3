-- Story cues a sighted player sees (client half of Server/Discoveries), said as events (also in
-- the events buffer): hidden things a companion found (buried treasure: what to do; a trap: that
-- it is one), things the story reveals, a hidden ambush spotted, a crime noticed, a guard coming
-- over. Who, what, how far and which way. User rule (2026-12-04): everything visual is told.
local Channels = Ext.Require("Net/Channels.lua")
local Threads = Ext.Require("Core/Threads.lua")
local Timer = Ext.Require("Core/Timer.lua")
local Entities = Ext.Require("Game/Entities.lua")
local Speech = Ext.Require("Core/Speech.lua")
local Strings = Ext.Require("Core/Strings.lua")
local Direction = Ext.Require("Exploration/Direction.lua")
local Interactables = Ext.Require("Game/Interactables.lua")
local Loca = Ext.Require("Game/Loca.lua")
local Recent = Ext.Require("Core/Recent.lua")

local L = Strings.Get

local Discoveries = {}

local AMBUSH_GATHER_MS = 800 -- reveals of one ambush come one per character, in the same moment

local said = {}   -- key -> true: said once per session (several companions can win the same roll)
local buried = {} -- thing uuid -> true: a buried treasure mound (dig it up)

-- "16 meters, right, 4 up" (pure: tests pass meters and words).
local function whereText(meters, directionWords)
    local where = {}
    if meters then where[#where + 1] = L("meters", { n = math.max(1, math.floor(meters + 0.5)) }) end
    if directionWords then where[#where + 1] = directionWords end
    return Strings.List(where)
end

local function whereOf(uuid)
    local me, at = Entities.Position(Entities.Controlled()), uuid and Entities.Position(uuid)
    if not (me and at) then return "" end
    return whereText(Entities.Distance(me, at), Direction.Words(me, at))
end

-- The sentence for a find (pure apart from the names: tests pass them in).
function Discoveries.Text(msg, finderName, thingName, meters, directionWords)
    local key = "found_hidden"
    if msg.buried then key = "found_buried" elseif msg.trap then key = "found_trap" end
    return L(key, {
        who = finderName or L("found_someone"),
        what = thingName or L("found_something"),
        where = whereText(meters, directionWords),
    })
end

local function onFound(msg)
    if said[msg.thing] then return end
    said[msg.thing] = true
    -- A mound with an off-stage chest under it (Game/Interactables); the server's guess from the
    -- object's name is kept for things the client has not loaded.
    if not msg.buried and Interactables.BuriedUnder(msg.thing) then msg.buried = true end
    if msg.buried then buried[msg.thing] = true end
    msg.trap = Entities.Get(msg.thing) ~= nil and Interactables.Category(msg.thing) == "trap"
    local me, at = Entities.Position(Entities.Controlled()), Entities.Position(msg.thing)
    local meters = (me and at) and Entities.Distance(me, at) or nil
    local words = (me and at) and Direction.Words(me, at) or nil
    Speech.Event(Discoveries.Text(msg, Entities.Name(msg.finder), Entities.Name(msg.thing), meters, words))
end

local function onRevealed(msg)
    if said[msg.thing] then return end
    said[msg.thing] = true
    Speech.Event(L("found_revealed", { what = Entities.Name(msg.thing) or L("found_something"), where = whereOf(msg.thing) }))
end

local ambushes = {} -- group -> { finder, uuids = {} } while gathering

local function onAmbusher(msg)
    local key = "ambush:" .. tostring(msg.thing)
    if said[key] then return end
    said[key] = true
    local g = ambushes[msg.group]
    if g then
        g.uuids[#g.uuids + 1] = msg.thing
        return
    end
    g = { finder = msg.finder, uuids = { msg.thing } }
    ambushes[msg.group] = g
    Timer.After(AMBUSH_GATHER_MS, function()
        ambushes[msg.group] = nil
        local names = {}
        for _, u in ipairs(g.uuids) do names[#names + 1] = Entities.Name(u) or L("found_something") end
        Speech.Event(L("found_ambush", {
            who = Entities.Name(g.finder) or L("found_someone"),
            names = Strings.List(names),
            where = whereOf(g.uuids[1]),
        }))
    end)
end

-- Every witness registers the crime under its own id (four "Sneaking" crimes, ids 54-57, for
-- one Hide in the goblin camp, 2026-12-04): one line per kind of crime and criminal in a while.
local CRIME_WINDOW_MS = 10000
local crimesSaid = Recent.New(CRIME_WINDOW_MS)

local function onCrime(msg)
    local key = "crime:" .. tostring(msg.id)
    if said[key] then return end
    said[key] = true
    if crimesSaid:Take(tostring(msg.family) .. ":" .. tostring(msg.criminal)) then return end
    Speech.Event(L("crime_" .. msg.family, {
        who = Entities.Name(msg.criminal) or L("found_someone"),
        victim = Entities.Name(msg.victim) or L("found_someone"),
    }))
end

local function onConfront(msg)
    local key = "confront:" .. tostring(msg.thing) .. ":" .. tostring(msg.id)
    if said[key] then return end
    said[key] = true
    Speech.Event(L("crime_confront", { who = Entities.Name(msg.thing) or L("found_someone"), where = whereOf(msg.thing) }))
end

local function onSpotted(msg)
    local key = "spotted:" .. tostring(msg.group)
    if said[key] then return end
    said[key] = true
    Speech.Event(L("spotted_by", { who = Entities.Name(msg.thing) or L("found_someone"), where = whereOf(msg.thing) }))
end

local function onMapPlace(msg)
    local key = "map:" .. tostring(msg.id)
    if said[key] then return end
    said[key] = true
    local name = Loca.Text(msg.handle)
    if name then Speech.Event(L("map_place_shown", { name = name })) end
end

local HANDLERS = { found = onFound, revealed = onRevealed, ambusher = onAmbusher, crime = onCrime, confront = onConfront,
    spotted = onSpotted, mapPlace = onMapPlace }

function Discoveries.OnFound(msg)
    if type(msg) ~= "table" or not (msg.thing or msg.id) then return end
    local handler = HANDLERS[msg.kind or "found"]
    if handler then handler(msg) end
end

-- true for a thing found as a buried treasure mound this session.
function Discoveries.IsBuried(uuid)
    return buried[uuid] == true
end

function Discoveries.Start()
    Channels.Found:SetHandler(Threads.UiFn("discoveries", Discoveries.OnFound))
end

return Discoveries

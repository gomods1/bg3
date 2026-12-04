-- Story cues a sighted player sees and a blind one would miss (server half; Exploration/
-- Discoveries speaks them). All found in the Osiris logs of real sessions (audit 2026-12-04):
--   RollResult(name, roller, object, result, isActive, criticality): passive hidden-item checks,
--     result 1 = found. "GLO_CONST_HiddenItemCheck" on buried mounds (S_FOR_BuriedMound_03: Tav 0,
--     Gale 1, 2026-12-03); "GLO_HiddenItemCheck" on hidden traps (S_HAG_SpikeTrap_009/010/017),
--     a stash in hay, a cage door.
--   EntityEvent(object, "StoryReveal"): something hidden now shown (perception finds and story
--     reveals: the tiefling children's crawl hole, 2026-09-24).
--   PROC_RequestRevealAmbush(trigger, revealer, character, n): a hidden ambusher revealed (Gale's
--     Perception showed five invisible goblins on the road).
--   CrimeIsRegistered(victim, type, id, evidence, criminal, ...): a crime noticed (Steal,
--     Trespassing, Assault_*, UseForbiddenItem, Sneaking, Murder, Vandalise*). The checkpoint
--     fights of 2026-12-03 began with "Assault_Zero_Damage" / "Assault_Monster".
--   OnCrimeInvestigatorSwitchedState(crime, npc, from, to): to "Confronting" = a guard comes over.
--   PROC_InternSpotPlayers_Spotted_Delayed(npc, group, player): an NPC has seen the party and
--     comes to talk or attack (273 calls in the logs: CHA_OutsideBanditSpotter...).
--   PROC_CheckSetRegionMarker(key, show, character): a place shown on the map (once per party
--     member: the client drops repeats); the key names it (Ext.Loca.GetTranslatedStringKey).
-- Osiris passes objects as "<name>_<uuid>". Every message: { kind = ..., ... } on Channels.Found.
local Channels = Ext.Require("Net/Channels.lua")
local Log = Ext.Require("Core/Log.lua")

local Discoveries = {}

local function uuidOf(guidString)
    return tostring(guidString or ""):match("(%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x)$")
end
Discoveries.UuidOf = uuidOf

-- The message for one roll, or nil when it is not a successful hidden-item check. Pure (tests).
function Discoveries.Message(eventName, roller, object, result)
    eventName = tostring(eventName or "")
    if not eventName:find("HiddenItemCheck$") or tonumber(result) ~= 1 then return nil end
    local finder, thing = uuidOf(roller), uuidOf(object)
    if not (finder and thing) then return nil end
    local name = tostring(object):lower()
    return { kind = "found", finder = finder, thing = thing,
        buried = name:find("buried", 1, true) ~= nil or name:find("dirtmound", 1, true) ~= nil }
end

-- Crime families by the type's name (the rest, e.g. "SelfHealing", "DEN_GreetingAD", are story
-- bookkeeping, not crimes a player sees). Pure (tests).
local CRIME_FAMILIES = {
    { "assault", "assault" }, { "murder", "murder" }, { "steal", "theft" }, { "pickpocket", "theft" },
    { "trespass", "trespassing" }, { "forbidden", "forbidden" }, { "vandal", "vandalism" },
    { "sneaking", "sneaking" }, { "lockpick", "lockpicking" },
}
function Discoveries.CrimeFamily(crimeType)
    local t = tostring(crimeType or ""):lower()
    for _, f in ipairs(CRIME_FAMILIES) do
        if t:find(f[1], 1, true) then return f[2] end
    end
    return nil
end

local function send(msg)
    Channels.Found:Broadcast(msg)
end

local function listen(name, arity, fn)
    local ok, err = pcall(Ext.Osiris.RegisterListener, name, arity, "after", function(...)
        local args = table.pack(...)
        local okCall, errCall = pcall(fn, table.unpack(args, 1, args.n))
        if not okCall then Log.Error("discoveries " .. name .. ": " .. tostring(errCall)) end
    end)
    if not ok then Log.Error("discoveries listener " .. name .. ": " .. tostring(err)) end
end

function Discoveries.Start()
    listen("RollResult", 6, function(eventName, roller, object, result)
        local msg = Discoveries.Message(eventName, roller, object, result)
        if msg then send(msg) end
    end)
    listen("EntityEvent", 2, function(object, event)
        if event ~= "StoryReveal" then return end
        local thing = uuidOf(object)
        if thing then send({ kind = "revealed", thing = thing }) end
    end)
    listen("PROC_RequestRevealAmbush", 4, function(trigger, revealer, character)
        local who, finder = uuidOf(character), uuidOf(revealer)
        if who then send({ kind = "ambusher", finder = finder, thing = who, group = tostring(trigger) }) end
    end)
    listen("CrimeIsRegistered", 8, function(victim, crimeType, crimeId, evidence, criminal)
        local family = Discoveries.CrimeFamily(crimeType)
        if not family then return end
        send({ kind = "crime", family = family, victim = uuidOf(victim), criminal = uuidOf(criminal), id = tostring(crimeId) })
    end)
    listen("PROC_InternSpotPlayers_Spotted_Delayed", 3, function(npc, group, player)
        local who = uuidOf(npc)
        if who then send({ kind = "spotted", thing = who, group = tostring(group), player = uuidOf(player) }) end
    end)
    listen("PROC_CheckSetRegionMarker", 3, function(key, show)
        if tonumber(show) ~= 1 then return end
        local handle
        pcall(function() handle = Ext.Loca.GetTranslatedStringKey(tostring(key)) end)
        if handle then send({ kind = "mapPlace", id = tostring(key), handle = tostring(handle) }) end
    end)
    listen("OnCrimeInvestigatorSwitchedState", 4, function(crimeId, npc, from, to)
        if to == "Confronting" then send({ kind = "confront", thing = uuidOf(npc), id = tostring(crimeId) }) end
    end)
end

return Discoveries

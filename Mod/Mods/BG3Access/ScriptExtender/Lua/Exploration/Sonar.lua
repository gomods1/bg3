-- Sonar: the nearby list as sound. One cue per thing, nearest first, a moment apart: what it is by
-- the cue (enemy, ally, neutral, body, chest, loose item, door, open door, trap, passage, other),
-- where by stereo position (left/right in the camera's frame, the frame of the place cursor and the
-- direction words), how far by loudness, higher pitch above and lower below the character, a
-- little lower for things behind. A sighted player takes in the room at a glance; this gives the
-- layout in two seconds. Cues and idea: another BG3 accessibility mod (MIT), from Wrath Access
-- (zlib); see assets/sounds/NOTICE.md.
local Nearby = Ext.Require("Exploration/Nearby.lua")
local Entities = Ext.Require("Game/Entities.lua")
local Camera = Ext.Require("Game/Camera.lua")
local Relations = Ext.Require("Game/Relations.lua")
local Sound = Ext.Require("Core/Sound.lua")
local Speech = Ext.Require("Core/Speech.lua")
local Strings = Ext.Require("Core/Strings.lua")
local Timer = Ext.Require("Core/Timer.lua")

local Sonar = {}

local GAP_MS = 140
local MAX_PINGS = 24
local FAR_METERS = 40 -- the quietest distance
local HEIGHT_METERS = 2

-- The cue for an entry: kind is the Nearby category; flags { party, dead, relation, open, passage }.
function Sonar.Cue(kind, flags)
    flags = flags or {}
    if kind == "character" then
        if flags.party then return nil end
        if flags.dead then return "interactables/loot-corpse" end
        if flags.relation == "enemy" then return "interactables/units-enemy" end
        if flags.relation == "ally" then return "interactables/units-ally" end
        return "interactables/units-neutral"
    end
    if flags.passage then return "interactables/transition" end
    if kind == "door" then return flags.open and "interactables/door_open" or "interactables/door" end
    if kind == "container" then return "interactables/loot-chest" end
    if kind == "loot" then return "interactables/loot-single" end
    if kind == "trap" then return "interactables/trap-zone" end
    return "interactables/unknown"
end

-- Pan, gain and pitch for a thing at pos heard from me, with the camera's ground axes (right and
-- forward unit vectors on x/z). Pure: tests.
function Sonar.Place(me, pos, right, forward)
    local dx, dy, dz = pos[1] - me[1], pos[2] - me[2], pos[3] - me[3]
    local dist = math.sqrt(dx * dx + dz * dz)
    local pan, ahead = 0, 1
    if dist > 0.25 then
        pan = (dx * right[1] + dz * right[2]) / dist
        ahead = (dx * forward[1] + dz * forward[2]) / dist
    end
    local gain = 1 - 0.75 * math.min(dist, FAR_METERS) / FAR_METERS
    local pitch = 1
    if dy >= HEIGHT_METERS then pitch = 1.25 elseif dy <= -HEIGHT_METERS then pitch = 0.8 end
    if ahead < -0.3 then pitch = pitch * 0.9 end
    return pan, gain, pitch
end

local function flagsOf(e)
    local flags = {}
    if e.category == "character" then
        flags.party = Entities.IsPartyMember(e.uuid)
        flags.dead = Entities.IsDead(e.uuid)
        flags.relation = Relations.Of(e.uuid)
    end
    flags.open = e.door and e.door.opened
    local ent = Entities.Get(e.uuid)
    pcall(function() flags.passage = ent.ItemPortal ~= nil end)
    return flags
end

function Sonar.Run()
    local right, forward = Camera.GroundAxes()
    if not right then return end
    Nearby.Gather(function(entries)
        local me = Entities.Position(Entities.Controlled())
        if not me then return end
        local pings = {}
        for _, e in ipairs(entries) do
            local pos = e.uuid and Entities.Position(e.uuid)
            local cue = pos and Sonar.Cue(e.category, flagsOf(e))
            if cue then pings[#pings + 1] = { cue = cue, pos = pos, d = Entities.Distance(me, pos) } end
        end
        table.sort(pings, function(a, b) return a.d < b.d end)
        if #pings == 0 then
            Speech.Say(Strings.Get("nothing_nearby"), { interrupt = true })
            return
        end
        for i = 1, math.min(#pings, MAX_PINGS) do
            local p = pings[i]
            Timer.After((i - 1) * GAP_MS, function()
                local pan, gain, pitch = Sonar.Place(me, p.pos, right, forward)
                Sound.Play(p.cue, pan, gain, pitch)
            end)
        end
    end)
end

return Sonar

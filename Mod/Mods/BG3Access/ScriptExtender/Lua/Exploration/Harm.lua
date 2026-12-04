-- Harm out of a fight. A trap or a hazard can hurt the party with no fight starting (another BG3
-- accessibility mod lost its whole party that way, 2026-12-01: a trap shot fire for 25 s and
-- nothing was said until all four were dead). A sighted player sees the health bars drop. Here the
-- party's hit points are watched outside combat (in combat the log narrator speaks). A volley
-- is gathered for a moment and said at once, interrupting: who lost how much and what is left.
-- A walk the mod started (Travel) is stopped first, since walking on can mean walking deeper in.
local Poll = Ext.Require("Core/Poll.lua")
local Speech = Ext.Require("Core/Speech.lua")
local Buffers = Ext.Require("Core/Buffers.lua")
local Strings = Ext.Require("Core/Strings.lua")
local Entities = Ext.Require("Game/Entities.lua")
local Player = Ext.Require("Game/Player.lua")
local Combat = Ext.Require("Game/Combat.lua")
local Travel = Ext.Require("Exploration/Travel.lua")

local L = Strings.Get

local Harm = {}

local POLL_MS = 250
local GATHER_MS = 500 -- hits within this time are one volley

-- A tracker (pure: tests drive it). tracker:Update(party, now) with party = { { uuid, name, hp, max } }
-- returns the volley { { name, lost, hp, max } } once it has gathered, else nil. tracker:Reset()
-- forgets the hit points (after a fight: the narrator spoke those losses).
function Harm.Tracker()
    local t = { last = {}, volley = nil }
    function t:Reset()
        self.last, self.volley = {}, nil
    end
    function t:Update(party, now)
        local present = {}
        for _, m in ipairs(party) do
            present[m.uuid] = true
            local before = self.last[m.uuid]
            if type(m.hp) == "number" then
                if type(before) == "number" and m.hp < before then
                    if not self.volley then self.volley = { since = now, order = {}, by = {} } end
                    local entry = self.volley.by[m.uuid]
                    if not entry then
                        entry = { name = m.name, lost = 0 }
                        self.volley.by[m.uuid] = entry
                        self.volley.order[#self.volley.order + 1] = m.uuid
                    end
                    entry.lost = entry.lost + (before - m.hp)
                    entry.hp, entry.max = m.hp, m.max
                end
                self.last[m.uuid] = m.hp
            end
        end
        for uuid in pairs(self.last) do
            if not present[uuid] then self.last[uuid] = nil end
        end
        local v = self.volley
        if not v or now - v.since < GATHER_MS then return nil end
        self.volley = nil
        local out = {}
        for _, uuid in ipairs(v.order) do out[#out + 1] = v.by[uuid] end
        return out
    end
    return t
end

-- "Walk stopped. Tav: minus 7, 5 of 12 hit points." (pure: tests).
function Harm.Text(volley, walkStopped)
    -- One sentence each: "Tav: minus 7, 5 of 12 hit points. Gale: ..." (a list would run the
    -- members' own commas together).
    local sentences = { walkStopped and L("harm_walk_stopped") or false }
    for _, m in ipairs(volley) do
        local left = (m.hp and m.hp <= 0) and L("hp_none") or (m.hp and m.max and L("hp", { value = m.hp, max = m.max })) or nil
        sentences[#sentences + 1] = L("harm_member", { name = m.name or "?", n = m.lost, left = left or "" })
    end
    return Strings.Sentences(sentences)
end

local tracker = Harm.Tracker()

local function poll()
    if Combat.Current() then
        tracker:Reset()
        return
    end
    local party = {}
    for _, m in ipairs(Player.Party()) do
        local hp, max = Entities.Health(m.uuid)
        party[#party + 1] = { uuid = m.uuid, name = m.name, hp = hp, max = max }
    end
    local volley = tracker:Update(party, Ext.Timer.MonotonicTime())
    if not volley then return end
    local walking = Travel.IsActive()
    if walking then Travel.Cancel() end
    local text = Harm.Text(volley, walking)
    Speech.Say(text, { interrupt = true })
    Buffers.Add("events", text)
end

function Harm.Start()
    Poll.Every("harm", POLL_MS, poll)
end

return Harm

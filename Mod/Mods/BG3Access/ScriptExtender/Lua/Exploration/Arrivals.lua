-- Characters coming into view: a sighted player sees the guarded gate long before arriving there
-- (session audit 2026-12-04: nine checkpoint guards and worgs came into view at the goblin camp,
-- nothing was said, and the party walked into a fight). Every second, the living characters
-- outside the party within RADIUS meters who were not around before are said once, grouped by name
-- with the nearest one's direction: "Nearby: Goblin Guard, 2 Worg, 14 meters, ahead left".
-- Left out: what a sighted player cannot see either (off stage, invisible, sneaking). Quiet in
-- combat and in conversations (their own announcements take over); the first reading after a
-- load is the baseline. Config notices.arrivals = false switches it off.
local Poll = Ext.Require("Core/Poll.lua")
local Speech = Ext.Require("Core/Speech.lua")
local Strings = Ext.Require("Core/Strings.lua")
local Config = Ext.Require("Core/Config.lua")
local Entities = Ext.Require("Game/Entities.lua")
local Interactables = Ext.Require("Game/Interactables.lua")
local Combat = Ext.Require("Game/Combat.lua")
local Ui = Ext.Require("Game/Ui.lua")
local Direction = Ext.Require("Exploration/Direction.lua")

local L = Strings.Get

local Arrivals = {}

local POLL_MS = 1000
local RADIUS = 20
local MAX_DY = 6
local FORGET_MS = 120 * 1000 -- someone away this long is new again when they come back
local MAX_NAMES = 5

-- { "Goblin Guard", "2 Worg" } from arrivals { { name } } in order, at most max names (pure: tests).
function Arrivals.Group(list, max)
    local order, counts = {}, {}
    for _, a in ipairs(list) do
        local n = a.name or "?"
        if not counts[n] then order[#order + 1] = n end
        counts[n] = (counts[n] or 0) + 1
    end
    local out = {}
    for i, n in ipairs(order) do
        if i > max then
            out[#out + 1] = L("arrivals_more", { n = #order - max })
            break
        end
        out[#out + 1] = counts[n] > 1 and L("arrivals_count", { n = counts[n], name = n }) or n
    end
    return out
end

local seenAt = {}  -- uuid -> last time seen within the radius
local baseline = false

local function visible(c)
    if c.dead or not c.name then return false end
    if not Interactables.OnStage(c.uuid) then return false end
    if Entities.HasStatus(c.uuid, "INVISIBLE") or Entities.HasStatus(c.uuid, "SNEAKING") then return false end
    return true
end

local function poll()
    if Config.Get("notices.arrivals") == false then return end
    local me = Entities.Position(Entities.Controlled())
    if not me then
        baseline = false -- loading: the next reading is a new baseline
        return
    end
    local now = Ext.Timer.MonotonicTime()
    local quiet = Combat.Current() ~= nil or Ui.FrontBlockingWidget() ~= nil
    local new = {}
    for _, c in ipairs(Entities.CharactersNear(me, RADIUS, MAX_DY)) do
        if visible(c) then
            local last = seenAt[c.uuid]
            if not last or now - last > FORGET_MS then new[#new + 1] = c end
            seenAt[c.uuid] = now
        end
    end
    if not baseline then
        baseline = true
        return
    end
    if quiet or #new == 0 then return end
    local first = Entities.Position(new[1].uuid)
    Speech.Event(L("arrivals", {
        names = Strings.List(Arrivals.Group(new, MAX_NAMES)),
        where = Strings.List({ L("meters", { n = math.max(1, math.floor(new[1].d + 0.5)) }), first and Direction.Words(me, first) }),
    }))
end

function Arrivals.Start()
    Poll.Every("arrivals", POLL_MS, poll)
end

return Arrivals

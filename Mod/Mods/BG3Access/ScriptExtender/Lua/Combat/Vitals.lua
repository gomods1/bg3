-- A party member going down, their death saving throws, getting back up. A sighted player sees
-- the portrait turn grey and the overhead tally of saves; nothing read it before (widget audit
-- 2026-12-04). The party view models (CurrentPlayer.AssignedCharacters[]) carry DownedInfo
-- { Active, RollSuccesses, RollFailures } (verified readable 2026-12-04, Sunlit Wetlands: all 0).
local Poll = Ext.Require("Core/Poll.lua")
local Speech = Ext.Require("Core/Speech.lua")
local Strings = Ext.Require("Core/Strings.lua")
local Vm = Ext.Require("Game/Vm.lua")
local Player = Ext.Require("Game/Player.lua")

local L = Strings.Get

local Vitals = {}

local POLL_MS = 300

-- What to say when a member's state goes from before to now ({ down, s, f }), or nil. Pure (tests).
function Vitals.Change(name, before, now)
    if not before then return nil end
    if now.down and not before.down then return L("vitals_down", { name = name }) end
    if before.down and not now.down then return L("vitals_up", { name = name }) end
    if now.down and (now.s ~= before.s or now.f ~= before.f) then
        return L("vitals_saves", { name = name, s = now.s, f = now.f })
    end
    return nil
end

local last = {} -- name -> { down, s, f }

local function poll()
    local seen = {}
    for _, c in ipairs(Vm.List(Player.Current(), "AssignedCharacters")) do
        local name = Vm.Text(c, "Name")
        local d = Vm.Get(c, "DownedInfo")
        if name and d then
            seen[name] = true
            local now = { down = Vm.Get(d, "Active") == true, s = Vm.Get(d, "RollSuccesses") or 0, f = Vm.Get(d, "RollFailures") or 0 }
            local text = Vitals.Change(name, last[name], now)
            if text then Speech.Event(text, "combat") end
            last[name] = now
        end
    end
    for name in pairs(last) do
        if not seen[name] then last[name] = nil end
    end
end

-- Names of the party members lying downed now (DownedInfo.Active).
function Vitals.Downed()
    local out = {}
    for _, c in ipairs(Vm.List(Player.Current(), "AssignedCharacters")) do
        local d = Vm.Get(c, "DownedInfo")
        if d and Vm.Get(d, "Active") == true then out[#out + 1] = Vm.Text(c, "Name") or "?" end
    end
    return out
end

-- Why the game refuses camp and fast travel when a member is down (it says only "No puedes hacer un
-- viaje rápido en este momento"; a sighted player sees the grey portrait; Shadowheart downed in
-- the chapel ruins blocked the long rest until Tav used Help on her, 2026-12-06), or nil.
function Vitals.TravelBlock()
    local down = Vitals.Downed()
    if #down == 0 then return nil end
    return L("vitals_blocks_travel", { names = Strings.List(down), n = #down })
end

function Vitals.Start()
    Poll.Every("vitals", POLL_MS, poll)
end

return Vitals

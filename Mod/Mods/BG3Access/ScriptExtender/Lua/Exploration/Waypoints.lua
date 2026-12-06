-- Waypoints (mod menu): the places the party can travel to at once (Game/Map.Waypoints), as the
-- world map offers them; in camp the first is "Abandonar el campamento". Enter travels there.
local Map = Ext.Require("Game/Map.lua")
local Speech = Ext.Require("Core/Speech.lua")
local Strings = Ext.Require("Core/Strings.lua")
local ListScreen = Ext.Require("Screens/ListScreen.lua")
local Controls = Ext.Require("Screens/Controls.lua")
local Vitals = Ext.Require("Combat/Vitals.lua")

local L = Strings.Get

local Waypoints = ListScreen.Extend()

function Waypoints.New(onClose)
    local self = setmetatable(ListScreen.New("(waypoints)", L("screen_waypoints")), Waypoints)
    self.onClose = onClose
    return self
end

function Waypoints:Build()
    local out = {}
    for i, w in ipairs(Map.Waypoints()) do
        local button = Controls.Button({
            label = w.name,
            activate = function(done)
                -- A downed member keeps the party from travelling: say who (Combat/Vitals).
                local blocked = Vitals.TravelBlock()
                if blocked then
                    Speech.Say(blocked, { interrupt = true })
                    done(true)
                    return
                end
                if Map.GoToWaypoint(i) then
                    Speech.Say(L("travelling_to", { name = w.name }), { interrupt = true })
                    if self.onClose then self.onClose() end
                else
                    done(false, "reason_unavailable")
                end
            end,
        })
        -- Ctrl+D: the region the waypoint is in.
        button.Details = function() return w.region and L("waypoint_region", { region = w.region }) or nil end
        out[#out + 1] = button
    end
    if #out == 0 then out[1] = Controls.Text(L("waypoints_none")) end
    return out
end

return Waypoints

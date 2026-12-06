-- Turn order list (mod menu, a mod screen over the HUD): every combatant in turn order with
-- relation, HP and distance. The list starts with those acting now ("acting now"; the controlled
-- one "controlled"), then whoever comes next ("next") and so on round the round: the game's bar
-- starts at the round's first, so the list opened on an enemy whose turn had passed (2026-12-05).
-- Read-only (template_rpg rule 7): targeting is a separate, explicit feature.
local Combat = Ext.Require("Game/Combat.lua")
local Details = Ext.Require("Exploration/Details.lua")
local Words = Ext.Require("Combat/Words.lua")
local Entities = Ext.Require("Game/Entities.lua")
local Speech = Ext.Require("Core/Speech.lua")
local Strings = Ext.Require("Core/Strings.lua")
local ListScreen = Ext.Require("Screens/ListScreen.lua")
local Controls = Ext.Require("Screens/Controls.lua")

local L = Strings.Get

local TurnOrder = ListScreen.Extend()

function TurnOrder.New(onClose)
    local self = setmetatable(ListScreen.New("(turnorder)", L("screen_turn_order")), TurnOrder)
    self.onClose = onClose
    return self
end

-- The combatants from the first of those acting now round to the one before it.
local function fromNow(all)
    local first = 1
    for i, c in ipairs(all) do
        if c.currentTurn then
            first = i
            break
        end
    end
    local out = {}
    for k = 0, #all - 1 do out[#out + 1] = all[(first - 1 + k) % #all + 1] end
    return out
end

function TurnOrder:Build()
    local out = {}
    local ordered = fromNow(Combat.Combatants())
    -- The first one after those acting now.
    local nextUuid = nil
    for _, c in ipairs(ordered) do
        if not c.currentTurn then
            nextUuid = c.uuid
            break
        end
    end
    for _, c in ipairs(ordered) do
        local uuid = c.uuid
        out[#out + 1] = Controls.Item({
            kind = "text",
            detailsAsync = function(done) Details.Get({ uuid = uuid }, done) end,
            describe = function()
                -- Re-read: HP and turns change while the list is open.
                for _, now in ipairs(Combat.Combatants()) do
                    if now.uuid == uuid then
                        return Strings.List({
                            Words.Combatant(now),
                            uuid == Entities.Controlled() and L("party_controlled") or nil,
                            now.currentTurn and L("turn_now") or (uuid == nextUuid and L("turn_next")) or nil,
                        })
                    end
                end
                return L("option_gone")
            end,
        })
    end
    return out
end

return TurnOrder

-- Combat announcements (template_rpg 17.1), polled from the turn order (Game/Combat): combat start
-- ("Combat: 3 enemies"), whose turn it is (the party acts together: "Turn: Tav, Lae'zel", with the
-- controlled character's resources on the party's turn), combat end. Never interrupts.
-- Also the switch to another party member (F1-F4, [ ], a portrait): "Now Lae'zel", or her status
-- line in combat.
local Combat = Ext.Require("Game/Combat.lua")
local Characters = Ext.Require("Game/Characters.lua")
local Player = Ext.Require("Game/Player.lua")
local Words = Ext.Require("Combat/Words.lua")
local Narrator = Ext.Require("Combat/Narrator.lua")
local Speech = Ext.Require("Core/Speech.lua")
local Strings = Ext.Require("Core/Strings.lua")
local Poll = Ext.Require("Core/Poll.lua")
local Threads = Ext.Require("Core/Threads.lua")
local Entities = Ext.Require("Game/Entities.lua")

local L = Strings.Get

local Tracker = {}

local POLL_MS = 200
local END_DELAY_MS = 600
local SURPRISE_CHECK_MS = 1200

local state = { combat = nil, turnKey = nil, selected = nil, switchAt = nil, turnAt = 0, expectUntil = 0 }

-- The game selects a party member itself when the party's turn starts; the turn line already says
-- who it is, so a switch within SWITCH_QUIET_MS of a turn line is not announced separately. A
-- switch the player asked for (a key let through to the game, the party list) is said at once.
local SWITCH_QUIET_MS = 800
local EXPECT_MS = 1500

-- The player just did something that may change the controlled character (pressed a key the mod
-- let through, chose one in the party list): the next switch is said without the quiet wait.
function Tracker.ExpectSwitch()
    state.expectUntil = Ext.Timer.MonotonicTime() + EXPECT_MS
end

local function pollSelected(now)
    local vm = Player.SelectedCharacter()
    local me = vm and Characters.Snapshot(vm)
    local uuid = me and me.uuid
    if not uuid then return end -- loading, menus: keep the last one (no announcement on return)
    if state.selected and uuid ~= state.selected then
        state.switchAt = now < state.expectUntil and now - SWITCH_QUIET_MS or now
    end
    state.selected = uuid
    if state.switchAt and now - state.switchAt >= SWITCH_QUIET_MS then
        state.switchAt = nil
        if now - state.turnAt < 2 * SWITCH_QUIET_MS then return end
        -- In combat the status line starts with the name.
        local line = Combat.Current() and Words.Status(me) or L("now_controlling", { name = me.name or "?" })
        Speech.Say(line, { interrupt = true })
    end
end

local function poll()
    local now = Ext.Timer.MonotonicTime()
    -- A hidden HUD says nothing about the fight: wait until it shows again.
    if not Combat.HudShown() then return end
    local id = Combat.Current()
    if id ~= state.combat then
        if id then
            local enemies = 0
            for _, c in ipairs(Combat.Combatants()) do
                if c.relation == "Enemy" then enemies = enemies + 1 end
            end
            Speech.Event(L("combat_started", { n = enemies }), "combat")
            -- Surprise (status SURPRISED: no turn in the first round): the game shows it as a
            -- picture on the initiative banner. Checked a moment later, once statuses are set.
            Threads.After(SURPRISE_CHECK_MS, function()
                local party, enemies = {}, 0
                for _, c in ipairs(Combat.Combatants()) do
                    if c.uuid and Entities.HasStatus(c.uuid, "SURPRISED") then
                        if c.relation == "Player" then party[#party + 1] = c.name or "?" elseif c.relation == "Enemy" then enemies = enemies + 1 end
                    end
                end
                if #party > 0 then Speech.Event(L("combat_surprised_party", { names = Strings.List(party) }), "combat") end
                if enemies > 0 then Speech.Event(L("combat_surprised_enemies", { n = enemies }), "combat") end
            end)
        elseif state.combat then
            -- After the narrator has spoken the last log lines (the kill that ended the fight).
            Threads.After(END_DELAY_MS, function() Speech.Event(L("combat_ended"), "combat") end)
        end
        state.combat, state.turnKey = id, nil
    end
    if id then
        local names, partyTurn, acting = {}, false, {}
        for _, c in ipairs(Combat.Combatants()) do
            if c.currentTurn then
                names[#names + 1] = c.name or "?"
                if c.relation == "Player" then
                    partyTurn = true
                    acting[#acting + 1] = c
                end
            end
        end
        local key = table.concat(names, ",")
        if key ~= state.turnKey and #names > 0 then
            state.turnKey = key
            Narrator.Flush() -- the last actor's gathered log lines come before the new turn
            local line = L("turn_of", { names = Strings.List(names) })
            if partyTurn then
                -- The status of the selected character when it is one of those acting, else of
                -- the first of them ("Turn: Gale" once read Tav's status: the game had not
                -- switched the selection yet, gate fight 2026-09-24).
                local selected = Characters.Snapshot(Player.SelectedCharacter())
                local me = acting[1]
                for _, c in ipairs(acting) do
                    if selected and c.uuid == selected.uuid then me = selected end
                end
                if me then line = Strings.Sentences({ line, Words.Status(me) }) end
                state.turnAt = now
            end
            Speech.Event(line, "combat")
        end
    end
    pollSelected(now)
end

function Tracker.Start()
    Poll.Every("combat tracker", POLL_MS, poll)
end

return Tracker

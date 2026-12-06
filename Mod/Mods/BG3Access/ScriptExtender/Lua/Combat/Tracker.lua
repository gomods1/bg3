-- Combat announcements (template_rpg 17.1), polled from the turn order (Game/Combat): combat start
-- ("Combat: 3 enemies"), whose turn it is, combat end. Never interrupts.
-- The party's turn says that it is the player's and, when several party members act at once (the
-- game gives adjacent party members in the initiative one shared turn), that they act together and
-- whom the player controls: "Your turn: Shadowheart and Tav, together. You control Shadowheart."
-- with that character's resources (a player could not tell whose turn it was nor whom they were
-- moving, 2026-12-05).
-- Also the switch to another party member (F1-F4, [ ], a portrait): "Now Lae'zel", or her status
-- line in combat, with "not her turn" when she is not one of those acting.
-- And once per turn, when the controlled character has spent both its action and its bonus action:
-- what movement is left, who in the party can still act, and that Space ends the turn.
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
-- Spent action and bonus action are said once they have stayed spent this long: the combat log
-- of the attack that spent them is spoken first.
local SPENT_SETTLE_MS = 1500

local MAIN_RESOURCES = { ActionPoint = true, BonusActionPoint = true }

local state = {
    combat = nil, turnKey = nil, selected = nil, switchAt = nil, turnAt = 0, expectUntil = 0,
    spent = {},        -- uuid -> true: "out of actions" said this turn
    spentSince = nil,  -- { uuid, at }: the controlled character found spent at this time
    hinted = false,    -- the shared-turn hint was said this session
}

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

-- Names of the main resources (action, bonus action) s still has, and whether it has any at all.
local function mainLeft(s)
    local left, any = {}, false
    for _, r in ipairs(s.resources or {}) do
        if MAIN_RESOURCES[r.id or ""] then
            any = true
            if (r.value or 0) > 0 then left[#left + 1] = r.name or r.id end
        end
    end
    return left, any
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
        local line
        if Combat.Current() then
            line = Words.Status(me)
            if not me.currentTurn then
                line = Strings.Sentences({ line, Words.NotTheirTurn(me.name, Combat.Combatants()) })
            end
        else
            line = L("now_controlling", { name = me.name or "?" })
        end
        Speech.Say(line, { interrupt = true })
    end
end

-- "Tav has no action or bonus action left. 3 meters of movement left. Shadowheart can still use:
-- bonus action. Space ends Tav's turn." Once per character and turn.
local function pollSpent(now, combatants)
    local me = Characters.Snapshot(Player.SelectedCharacter())
    if not (me and me.uuid and me.currentTurn) or state.spent[me.uuid] then
        state.spentSince = nil
        return
    end
    local left, any = mainLeft(me)
    if not any or #left > 0 then
        state.spentSince = nil
        return
    end
    if not (state.spentSince and state.spentSince.uuid == me.uuid) then
        state.spentSince = { uuid = me.uuid, at = now }
        return
    end
    if now - state.spentSince.at < SPENT_SETTLE_MS then return end
    state.spent[me.uuid] = true
    state.spentSince = nil
    local parts = { L("turn_spent", { name = me.name or "?" }) }
    local move = math.floor((me.movement or 0) + 0.5)
    parts[#parts + 1] = move > 0 and L("turn_movement_left", { n = move }) or L("turn_no_movement")
    for _, c in ipairs(combatants) do
        if c.currentTurn and c.relation == "Player" and c.uuid ~= me.uuid then
            local theirs = mainLeft(c)
            if #theirs > 0 then
                parts[#parts + 1] = L("turn_other_can_act", { name = c.name or "?", left = Strings.List(theirs) })
            end
        end
    end
    parts[#parts + 1] = L("turn_end_hint", { name = me.name or "?" })
    Speech.Event(Strings.Sentences(parts), "combat")
end

-- The turn line: "Turn: Stimk" for others; for the party "Your turn: Tav" or "Your turn:
-- Shadowheart and Tav, together. You control Shadowheart." with the controlled one's status.
local function turnLine(names, acting)
    if #acting == 0 then return L("turn_of", { names = Strings.List(names) }) end
    local partyNames = {}
    for _, c in ipairs(acting) do partyNames[#partyNames + 1] = c.name or "?" end
    -- The status of the selected character when it is one of those acting, else of the first of
    -- them ("Turn: Gale" once read Tav's status: the game had not switched the selection yet,
    -- gate fight 2026-09-24).
    local selected = Characters.Snapshot(Player.SelectedCharacter())
    local me = acting[1]
    for _, c in ipairs(acting) do
        if selected and c.uuid == selected.uuid then me = selected end
    end
    local parts = {}
    if #acting == 1 then
        parts[#parts + 1] = L("turn_party_one", { name = partyNames[1] })
    else
        parts[#parts + 1] = L("turn_party_together", { names = Strings.List(partyNames) })
        parts[#parts + 1] = L("controlling", { name = me.name or "?" })
    end
    -- Others acting at the same time (allies the game gives the same turn).
    if #names > #acting then parts[1] = Strings.Sentences({ L("turn_of", { names = Strings.List(names) }), parts[1] }) end
    parts[#parts + 1] = Words.Status(me)
    if #acting > 1 and not state.hinted then
        state.hinted = true
        parts[#parts + 1] = L("turn_together_hint")
    end
    return Strings.Sentences(parts)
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
        local combatants = Combat.Combatants()
        local names, acting = {}, {}
        for _, c in ipairs(combatants) do
            if c.currentTurn then
                names[#names + 1] = c.name or "?"
                if c.relation == "Player" then acting[#acting + 1] = c end
            end
        end
        local key = table.concat(names, ",")
        if key ~= state.turnKey and #names > 0 then
            state.turnKey = key
            state.spent, state.spentSince = {}, nil
            Narrator.Flush() -- the last actor's gathered log lines come before the new turn
            if #acting > 0 then state.turnAt = now end
            Speech.Event(turnLine(names, acting), "combat")
        end
        pollSpent(now, combatants)
    end
    pollSelected(now)
end

function Tracker.Start()
    Poll.Every("combat tracker", POLL_MS, poll)
end

return Tracker

-- Actions list (mod menu, a mod screen): the controlled character's hotbar (Game/Hotbar) as a list:
-- name, cost, count for items, unavailable. Enter arms the action like a click on its slot, then by
-- the game's targeting type (for items: the type of the spell the item casts, Game/Spells):
--   Target                 targeting mode (Combat/Targeting): creatures, the character included;
--   Shout                  confirmed at once on the character itself through the game's targeting
--                          command (verified with Rage: bonus action and a Rage charge spent);
--   Projectile, Throw      targeting mode with "a place on the ground" as the last entry;
--   any other type (Zone, Jump's Projectile_Jump, a scroll's Teleportation...)  the place cursor
--                          (Combat/Place);
--   potions                the game uses them at once (verified: the healing potion was drunk,
--                          "Tav ha usado Poción de curación."; the combat log narrates it);
--   other items without a spell  the place cursor if the game armed them (untested).
-- Levelled spells: Left/Right choose the spell slot level to cast with (upcasting: the game's
-- variant of the spell for that level, Game/Hotbar.UseAt), with the slots left at that level.
local Hotbar = Ext.Require("Game/Hotbar.lua")
local Combat = Ext.Require("Game/Combat.lua")
local Entities = Ext.Require("Game/Entities.lua")
local Speech = Ext.Require("Core/Speech.lua")
local Strings = Ext.Require("Core/Strings.lua")
local SpellWords = Ext.Require("Screens/SpellWords.lua")
local Loca = Ext.Require("Game/Loca.lua")
local ListScreen = Ext.Require("Screens/ListScreen.lua")
local Controls = Ext.Require("Screens/Controls.lua")
local Targeting = Ext.Require("Combat/Targeting.lua")
local Place = Ext.Require("Combat/Place.lua")
local Hud = Ext.Require("Screens/Hud.lua")
local Threads = Ext.Require("Core/Threads.lua")
local Player = Ext.Require("Game/Player.lua")
local Characters = Ext.Require("Game/Characters.lua")
local Words = Ext.Require("Combat/Words.lua")
local Config = Ext.Require("Core/Config.lua")

local L = Strings.Get

local Actions = ListScreen.Extend()

local COSTS = { Action = "cost_action", BonusAction = "cost_bonus", Reaction = "cost_reaction" }
local HOW = { Target = "creature", Shout = "self", Projectile = "creatureOrPlace", Throw = "creatureOrPlace" }
-- Actions whose type says otherwise but that only make sense on a place.
local PLACE_ONLY = { Projectile_Jump = true }
local ARM_SETTLE_MS = 150 -- UseSlotCommand is deferred: confirm on a later frame
local USE_SETTLE_MS = 400 -- an item used at once: the game has cleared or set the armed slot by then

-- open(handler): shows another mod screen in this one's place (the router's OpenModScreen).
function Actions.New(open, onClose)
    -- Titled with whose actions they are: the player may be controlling another party member
    -- than they think (Gale out of turn, 2026-12-05).
    local me = Characters.Snapshot(Player.SelectedCharacter())
    local title = me and me.name and L("screen_actions_of", { name = me.name }) or L("screen_actions")
    local self = setmetatable(ListScreen.New("(actions)", title), Actions)
    self.open, self.onClose = open, onClose
    return self
end

-- The slot level chosen for a (Left/Right), else its own.
function Actions:LevelOf(a)
    return self.levels[a.bar .. ":" .. a.slot] or a.spellLevel
end

-- "level 2, 2 slots left" for a levelled spell at level.
local function levelWords(level)
    local slots = Hotbar.SpellSlots()[level]
    return Strings.List({ L("cast_level", { n = level }), slots and L("spell_slots_left", { n = slots.value }) })
end

-- "unavailable" with the reason when the game's rules give one ("no disponible, solo en combate";
-- "no disponible, sin Furia"), or nil when the action can be used.
local function unavailableWords(a)
    local why = Hotbar.Shortfall(a.bar, a.slot)
    if not why then return nil end
    local parts = { L("unavailable") }
    -- In combat a party member out of turn can use nothing; the game gives no other reason.
    if Combat.Current() and not Player.IsCurrentTurn() then
        parts[#parts + 1] = L("unavailable_not_turn")
        return Strings.List(parts)
    end
    if why.combat == "only" then parts[#parts + 1] = L("unavailable_combat_only") end
    if why.combat == "never" then parts[#parts + 1] = L("unavailable_outside_combat") end
    for _, status in ipairs(why.statuses) do
        if status == "SG_Rage" then
            parts[#parts + 1] = L("unavailable_needs_rage")
        else
            -- Internal statuses carry placeholder names ("%%% Rage Bear heal toggle"): not said.
            local name = Loca.StatName(status)
            if name and not name:find("%%%%%%") then parts[#parts + 1] = L("unavailable_needs_status", { name = name }) end
        end
    end
    if #why.missing > 0 then parts[#parts + 1] = L("unavailable_missing", { names = Strings.List(why.missing) }) end
    return Strings.List(parts)
end

function Actions:Describe(a)
    local parts = { a.name or a.id or "?" }
    if a.count and a.count > 1 then parts[#parts + 1] = L("item_count_only", { n = a.count }) end
    if a.levels then
        parts[#parts + 1] = levelWords(self:LevelOf(a))
    elseif (a.spellLevel or 0) > 0 then
        parts[#parts + 1] = L("spell_level", { n = a.spellLevel })
    end
    if COSTS[a.cost or ""] then parts[#parts + 1] = L(COSTS[a.cost]) end
    parts[#parts + 1] = unavailableWords(a)
    return Strings.List(parts)
end

-- Left/Right on a levelled spell: the next slot level it can be cast with (a variant the game
-- marks unusable is said so).
function Actions:ChangeLevel(a, delta)
    local at = 1
    for i, v in ipairs(a.levels) do
        if v.level == self:LevelOf(a) then at = i end
    end
    local v = a.levels[math.max(1, math.min(#a.levels, at + delta))]
    self.levels[a.bar .. ":" .. a.slot] = v.level
    Speech.Say(Strings.List({ levelWords(v.level), not v.canUse and L("unavailable") }), { interrupt = true })
end

-- The game's hotbars, one section each (NAVIGATION.md: Tab between them).
local BAR_SECTIONS = { "hotbar_common", "hotbar_class", "hotbar_items", "hotbar_custom" }

-- Whether a can be used now at some slot level (a levelled spell with no slot left at its own
-- level can still be cast with a higher one).
local function usable(a)
    if a.canUse then return true end
    for _, v in ipairs(a.levels or {}) do
        if v.canUse then return true end
    end
    return false
end

-- Why nothing can be used now, when the list hides what cannot (config combat.hideUnavailable):
-- out of turn, action and bonus action spent, or none of the hotbar's actions apply here.
local function nothingWords(hidden)
    local me = Characters.Snapshot(Player.SelectedCharacter())
    local name = me and me.name
    local why
    if Combat.Current() and not Player.IsCurrentTurn() then
        why = Words.NotTheirTurn(name, Combat.Combatants())
    elseif Combat.Current() and me then
        local spent = true
        for _, r in ipairs(me.resources or {}) do
            if (r.id == "ActionPoint" or r.id == "BonusActionPoint") and (r.value or 0) > 0 then spent = false end
        end
        if spent then why = L("turn_spent", { name = name or "?" }) end
    end
    return Strings.Sentences({ L("actions_none_usable", { n = hidden }), why, L("actions_show_all_hint") })
end

function Actions:Build()
    self.levels = self.levels or {}
    local out = {}
    -- Unusable actions are left out by default: a list of 24 where 20 read "unavailable" hid the
    -- four that mattered (user request, 2026-12-05).
    local hide = Config.Get("combat.hideUnavailable")
    local hidden = 0
    for _, a in ipairs(Hotbar.Actions()) do
        if hide and not usable(a) then
            hidden = hidden + 1
        else
            local item = Controls.Item({
                kind = "button",
                describe = function() return self:Describe(a) end,
                -- Ctrl+D: the spell's (or the item's spell's) numbers and description.
                details = function()
                    return Strings.Sentences({ not a.canUse and unavailableWords(a) or nil, a.id and SpellWords.Details(a.id) or nil })
                end,
                activate = function() self:Use(a) end,
                change = a.levels and function(delta) self:ChangeLevel(a, delta) end or nil,
            })
            item.section = L(BAR_SECTIONS[a.barOrder] or "hotbar_custom")
            out[#out + 1] = item
        end
    end
    if #out == 0 and hidden > 0 then out[1] = Controls.Text(nothingWords(hidden)) end
    return out
end

local function refuse(name, a)
    local reason = a and unavailableWords(a) or L("reason_unavailable")
    Speech.Say(L("could_not_activate", { label = name or "?", reason = reason }), { interrupt = true })
end

-- Opens the mod's targeting for an armed action by the game's targeting type (see the top):
-- open(screen) shows it, onClose ends it; name is the title, id the spell. confirmSelf: a Shout is
-- confirmed on the character at once (armed from the list); otherwise it gets the creature list
-- with the character in it (armed by the game's own key: the player confirms).
function Actions.OpenTargeting(open, onClose, name, id, targeting, confirmSelf)
    Hud.Followed()
    local function place() open(Place.New(name, onClose, { spell = id })) end
    local how = PLACE_ONLY[id or ""] and "place" or HOW[targeting or ""] or "place"
    if how == "self" and not confirmSelf then how = "creature" end
    if how == "creature" then
        open(Targeting.New(name, onClose, nil, { spell = id }))
    elseif how == "creatureOrPlace" then
        open(Targeting.New(name, onClose, place, { spell = id }))
    elseif how == "self" then
        if onClose then onClose() end
        Threads.After(ARM_SETTLE_MS, function()
            if not Combat.TargetArmedAction(Entities.Controlled()) then refuse(name) end
        end)
    else
        place()
    end
end

-- Targeting for an action the game armed by itself (Screens/Hud: its number keys, an item's
-- "Lanzar"); a throw with its object chosen is titled with it ("Lanzar: Tenedor").
function Actions.FollowArmed(open, onClose, a)
    local name = a.object and L("label_value", { label = a.name or "?", value = a.object.name or "?" }) or a.name
    Actions.OpenTargeting(open, onClose, name, a.id, a.targeting, false)
end

function Actions:Use(a)
    -- A levelled spell at another slot level is the game's variant for that level (its own id:
    -- Projectile_MagicMissile_2 throws four darts).
    local level, spell = self:LevelOf(a), a.id
    local variant = nil
    for _, v in ipairs(a.levels or {}) do
        if v.level == level and level ~= a.spellLevel then variant = v end
    end
    if variant then spell = variant.id or spell end
    local armed = variant and (variant.canUse and Hotbar.UseAt(a.bar, a.slot, level)) or (not variant and Hotbar.CanUse(a.bar, a.slot) and Hotbar.Use(a.bar, a.slot))
    if not armed then
        refuse(a.name, a)
        return
    end
    Hud.Followed() -- this list follows it (potions and items too)
    local function place() self.open(Place.New(a.name, self.onClose, { spell = spell })) end
    if a.useType == "Potion" then
        if self.onClose then self.onClose() end -- drunk at once; the combat log says so
        return
    end
    if a.item and not a.targeting then
        Threads.After(USE_SETTLE_MS, function()
            if Hotbar.Armed() then place() elseif self.onClose then self.onClose() end
        end)
        return
    end
    Actions.OpenTargeting(self.open, self.onClose, a.name, spell, a.targeting, true)
end

function Actions:Help()
    local lines = ListScreen.Help(self)
    lines[#lines + 1] = L("help_actions_levels")
    if Config.Get("combat.hideUnavailable") then lines[#lines + 1] = L("actions_show_all_hint") end
    return lines
end

function Actions:OnKey(combo)
    if combo == "SPACE" then return false end
    return ListScreen.OnKey(self, combo)
end

return Actions

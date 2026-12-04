-- Pickpocketing (Game/Pickpocket): the target's items. Enter on an item chooses it and says the
-- Sleight of Hand check it needs (chance, DC); Enter again on the same item steals it (a crime:
-- failing gets the character noticed), then the roll and its outcome are said. Ctrl+D describes
-- the item. Escape (the game's) closes.
local Game = Ext.Require("Game/Pickpocket.lua")
local Loca = Ext.Require("Game/Loca.lua")
local Speech = Ext.Require("Core/Speech.lua")
local Strings = Ext.Require("Core/Strings.lua")
local Timer = Ext.Require("Core/Timer.lua")
local ListScreen = Ext.Require("Screens/ListScreen.lua")
local Controls = Ext.Require("Screens/Controls.lua")
local ItemWords = Ext.Require("Screens/ItemWords.lua")

local L = Strings.Get

local Pickpocket = ListScreen.Extend()
Pickpocket.Widgets = { Game.Widget }

local SELECT_SETTLE_MS = 250 -- the check is filled a few frames after the selection
local ROLL_POLL_MS, ROLL_WAIT_MS = 200, 8000 -- the dice animate before Finished is set
local CLOSE_LABEL = "hff1685e4g3845g4846g99bfg219ae73ce55d" -- "Cerrar" (Pickpocket.xaml)

function Pickpocket.New(widget)
    local self = setmetatable(ListScreen.New(widget.name, L("screen_pickpocket")), Pickpocket)
    self.selected = nil -- uuid of the item whose check was said
    return self
end

local function checkText(roll)
    local mods = {}
    for _, m in ipairs(roll.modifiers) do
        mods[#mods + 1] = L(m.value < 0 and "pickpocket_modifier_minus" or "pickpocket_modifier_plus", { name = m.name, n = math.abs(m.value) })
    end
    return Strings.List({ L("pickpocket_chance", { n = roll.chance, dc = roll.dc }), #mods > 0 and Strings.List(mods) or nil })
end

-- Waits for the roll of a steal attempt on item, then says how it went.
function Pickpocket:AwaitRoll(item, waited)
    local roll = Game.Roll()
    if not roll then return end -- the window closed (noticed: a scene or a fight takes over)
    if roll.finished then
        Speech.Say(L(roll.success and "pickpocket_stolen" or "pickpocket_failed",
            { name = item.name or "?", rolled = roll.rolled, dc = roll.dc }), { interrupt = true })
        self.selected = nil
        Timer.After(SELECT_SETTLE_MS, function() if Game.Read() then self:Refresh() end end)
        return
    end
    if waited >= ROLL_WAIT_MS then return end
    Timer.After(ROLL_POLL_MS, function() self:AwaitRoll(item, waited + ROLL_POLL_MS) end)
end

function Pickpocket:Choose(item)
    if self.selected ~= item.uuid then
        if not Game.Select(item.uuid) then
            Speech.Say(L("could_not_activate", { label = item.name or "?", reason = L("reason_unavailable") }), { interrupt = true })
            return
        end
        Timer.After(SELECT_SETTLE_MS, function()
            local roll = Game.Roll()
            if not roll then return end
            if not roll.canSteal then
                Speech.Say(L("pickpocket_cannot", { name = item.name or "?" }), { interrupt = true })
                return
            end
            self.selected = item.uuid
            Speech.Say(Strings.Sentences({ checkText(roll), L("pickpocket_enter_again") }), { interrupt = true })
        end)
        return
    end
    if not Game.Steal(item.uuid) then
        Speech.Say(L("could_not_activate", { label = item.name or "?", reason = L("reason_unavailable") }), { interrupt = true })
        return
    end
    Speech.Say(L("pickpocket_trying", { name = item.name or "?" }), { interrupt = true })
    Timer.After(ROLL_POLL_MS, function() self:AwaitRoll(item, ROLL_POLL_MS) end)
end

function Pickpocket:Build()
    local p = Game.Read()
    if not p then return {} end
    self.title = L("screen_pickpocket_target", { target = p.target })
    local out = {}
    for _, item in ipairs(p.items) do
        item.isNew = false
        out[#out + 1] = Controls.Item({
            kind = "button",
            describe = function()
                if self.selected == item.uuid then
                    local roll = Game.Roll()
                    if roll then return Strings.List({ ItemWords.Line(item), checkText(roll) }) end
                end
                return ItemWords.Line(item)
            end,
            details = function() return ItemWords.Details(item) end,
            activate = function() self:Choose(item) end,
        })
    end
    if #out == 0 then out[1] = Controls.Text(L("container_empty")) end
    out[#out + 1] = Controls.Button({
        label = Loca.Text(CLOSE_LABEL) or "Close",
        activate = function(done) done(Game.Close(), "reason_unavailable") end,
    })
    return out
end

function Pickpocket:Help()
    local lines = ListScreen.Help(self)
    lines[#lines + 1] = L("help_pickpocket")
    return lines
end

return Pickpocket

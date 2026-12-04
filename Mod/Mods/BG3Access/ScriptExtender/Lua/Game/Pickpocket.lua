-- Pickpocketing (widget Pickpocket, Pickpocket.xaml). Facts (verified 2026-12-04, Tav hidden
-- behind the sleeping Sharp-Eye Raagg in the goblin camp):
--  * The context menu's "Pickpocket" is enabled only while the character is hidden (the game's
--    tutorial: "While next to but hidden from a character"); IsLegal is false (a crime).
--  * DC.Container = the target's character VM (Name handle, EntityUUID), its Inventory.Slots[]
--    = { Index, Object = ls.VMItem } (Shovel, Gold x4).
--  * DC.SelectItemCommand(slot) chooses the item (the ListBox selection: the parameter is the
--    slot, not the item; with the item nothing changes). Then DC.CanSteal and DC.Roll
--    { Chance (0..1), DifficultyCheck, Modifiers[] { Name handle, Value, BoostType }, Finished,
--    Success, RolledNumber, RollDescription "Sleight of Hand Check" } describe the check:
--    Gold x4: 70 percent, DC 7, Dexterity +1.
--  * DC.TakeItemCommand(slot) steals it (the Steal button; a double click does the same).
--  * DC.CloseWidgetCommand closes (also the game's cancel key).
local Vm = Ext.Require("Game/Vm.lua")
local Items = Ext.Require("Game/Items.lua")
local Loca = Ext.Require("Game/Loca.lua")
local Entities = Ext.Require("Game/Entities.lua")

local Pickpocket = {}

Pickpocket.Widget = "Pickpocket"

local function dc() return Vm.WidgetDc(Pickpocket.Widget) end

local function slots(d)
    return Vm.List(Vm.Get(Vm.Get(d, "Container"), "Inventory"), "Slots")
end

-- The slot holding the item with uuid, or nil.
local function slotOf(d, uuid)
    for _, slot in ipairs(slots(d)) do
        local object = Vm.Get(slot, "Object")
        if object and Vm.Get(object, "EntityUUID") == uuid then return slot end
    end
    return nil
end

-- { target, targetUuid, items = { Items.Read results } } or nil when the window is closed.
function Pickpocket.Read()
    local d = dc()
    if not d then return nil end
    local c = Vm.Get(d, "Container")
    local uuid = Vm.Get(c, "EntityUUID")
    local out = { target = Entities.Name(uuid) or Vm.Text(c, "Name") or "?", targetUuid = uuid, items = {} }
    for _, slot in ipairs(slots(d)) do
        local item = Items.Read(Vm.Get(slot, "Object"))
        if item then out.items[#out.items + 1] = item end
    end
    return out
end

-- The check for the chosen item: { canSteal, chance (0..100), dc, finished, success, rolled,
-- modifiers = { { name, value } } } or nil.
function Pickpocket.Roll()
    local d = dc()
    local r = d and Vm.Get(d, "Roll")
    if not r then return nil end
    local mods = {}
    for _, m in ipairs(Vm.List(r, "Modifiers")) do
        if Vm.Get(m, "IsDisabled") ~= true then
            local v = Vm.Get(m, "Value") or 0
            v = v >= 0 and math.floor(v + 0.5) or -math.floor(-v + 0.5)
            mods[#mods + 1] = { name = Loca.Text(Vm.Get(m, "Name")) or Vm.Get(m, "IDString") or "?", value = v }
        end
    end
    return {
        canSteal = Vm.Get(d, "CanSteal") == true,
        chance = math.floor((Vm.Get(r, "Chance") or 0) * 100 + 0.5),
        dc = Vm.Get(r, "DifficultyCheck") or 0,
        finished = Vm.Get(r, "Finished") == true,
        success = Vm.Get(r, "Success") == true,
        rolled = Vm.Get(r, "RolledNumber") or 0,
        modifiers = mods,
    }
end

-- Chooses the item with uuid (fills Pickpocket.Roll). Returns ok.
function Pickpocket.Select(uuid)
    local d = dc()
    local slot = d and slotOf(d, uuid)
    return slot ~= nil and Vm.Run(d, "SelectItemCommand", slot)
end

-- Tries to steal the item with uuid (the Sleight of Hand check rolls). Returns ok.
function Pickpocket.Steal(uuid)
    local d = dc()
    local slot = d and slotOf(d, uuid)
    return slot ~= nil and Vm.Run(d, "TakeItemCommand", slot)
end

function Pickpocket.Close()
    return Vm.Run(dc(), "CloseWidgetCommand", nil)
end

return Pickpocket

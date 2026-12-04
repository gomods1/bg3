-- The game's context menu on items (a right click on an inventory slot: Beber (Tav), Dividir
-- objeto, Soltar objeto, Lanzar, Añadir al acceso rápido, Enviar al campamento, Enviar a
-- <companion>, Examinar...). Facts (verified 2026-09-24, Tav's healing potion in the character
-- panel): each slot element (invCellBase) carries a ContextMenu whose IsOpen is true while it is
-- open (false after, even though it keeps its size); its entries are elements whose Header is a
-- view model { Header (text), ActionId (0...), IsTitle ("Enviar a"), IsIndented, IsEnabled,
-- TargetActionType }. The DC's ContextActionPressed(ActionId) takes a number, which Lua cannot
-- pass, so an entry is chosen with a verified click; the menu opens at the cursor, entries
-- top-down. Escape closes it.
local Ui = Ext.Require("Game/Ui.lua")
local Vm = Ext.Require("Game/Vm.lua")
local Activate = Ext.Require("Game/Activate.lua")
local Timer = Ext.Require("Core/Timer.lua")
local Input = Ext.Require("Game/Input.lua")
local Entities = Ext.Require("Game/Entities.lua")

local ContextMenu = {}

-- Where the first entry's centre lies from the menu's top left corner, which is the right-click
-- point unless the menu was flipped (fractions of the client area; measured at 2560 x 1600).
ContextMenu.FIRST_OFFSET = { 0.039, 0.0275 }

-- The open context menu element under widget widgetName, or nil (valid this tick).
local function openMenu(widgetName)
    local found = nil
    local function walk(el, depth)
        if found or depth > 80 then return end
        local cm = Ui.Prop(el, "ContextMenu")
        if cm and Ui.Prop(cm, "IsOpen") == true then
            found = cm
            return
        end
        for _, k in ipairs(Ui.Kids(el)) do walk(k, depth + 1) end
    end
    walk(Ui.FindWidget(widgetName), 0)
    return found
end

-- The entry elements of menu, top-down.
local function entryElements(menu)
    local out = {}
    local function walk(el, depth)
        if depth > 30 then return end
        local h = Ui.Prop(el, "Header")
        if h and Vm.Get(h, "Header") ~= nil then out[#out + 1] = el end
        for _, k in ipairs(Ui.Kids(el)) do walk(k, depth + 1) end
    end
    if menu then walk(menu, 0) end
    return out
end

function ContextMenu.IsOpen(widgetName)
    return openMenu(widgetName) ~= nil
end

-- { { text, title, indented, enabled } } of the open menu (empty when none is open).
function ContextMenu.Read(widgetName)
    local out = {}
    for _, el in ipairs(entryElements(openMenu(widgetName))) do
        local h = Ui.Prop(el, "Header")
        out[#out + 1] = {
            text = tostring(Vm.Get(h, "Header") or "?"),
            title = Vm.Get(h, "IsTitle") == true,
            indented = Vm.Get(h, "IsIndented") == true,
            enabled = Vm.Get(h, "IsEnabled") ~= false,
            -- false for Pickpocket and attacks on a neutral (the game shows them in red)
            legal = Vm.Get(h, "IsLegal") ~= false,
            actionType = Vm.Get(h, "TargetActionType"), -- 15 Pickpocket, 10 Talk, 22 Examine
        }
    end
    return out
end

-- The first entry's centre of menu, opened by a right click at at = { fx, fy }. The menu opens
-- below and to the right of the click, flipped to its left where it would leave the screen
-- (verified 2026-09-25: Chock's menu, clicked at x 0.92, had its right edge at the click);
-- flipped above near the bottom edge (hypothesis, not seen yet). Its size is ActualWidth/Height.
local function firstEntry(menu, at)
    local scale, w, h = Ui.Scale()
    local mw = (Ui.Prop(menu, "ActualWidth") or 0) * scale / w
    local mh = (Ui.Prop(menu, "ActualHeight") or 0) * scale / h
    local left = at[1] + mw > 1 and at[1] - mw or at[1]
    local top = at[2] + mh > 1 and at[2] - mh or at[2]
    return { left + ContextMenu.FIRST_OFFSET[1], top + ContextMenu.FIRST_OFFSET[2] }
end

-- Clicks entry index of the open menu, which opened at point at = { fx, fy } (the right click).
-- onDone(ok, reasonKey).
function ContextMenu.Click(widgetName, index, at, onDone)
    local menu = openMenu(widgetName)
    if not menu then
        onDone(false, "reason_gone")
        return
    end
    Activate.ClickListItem(function() return entryElements(openMenu(widgetName)) end, index, firstEntry(menu, at), onDone)
end

local WORLD_MENU = "WorldContextMenu"
local ENTRIES_WAIT_MS, ENTRIES_POLL_MS = 2000, 100

-- The uuid of the thing the open world menu belongs to, or nil. UIData.WorldContextMenu
-- { Visible, EntityHandle, Placement } (WorldContextMenu.xaml); EntityHandle reads as a boxed
-- string holding the entity handle as an integer (verified 2026-12-04: Tav's handle).
function ContextMenu.WorldTarget()
    local m = Vm.Get(Vm.Get(Vm.Get(Vm.WidgetDc(WORLD_MENU), "CurrentPlayer"), "UIData"), "WorldContextMenu")
    if not m or Vm.Get(m, "Visible") ~= true then return nil end
    local boxed = Vm.Get(m, "EntityHandle")
    local n = boxed and math.tointeger(tonumber(Vm.Get(boxed, "Str") or ""))
    if not n then return nil end
    local ok, uuid = pcall(function() return Ext.Entity.Get(Ext.Utils.IntegerToHandle(n)).Uuid.EntityUuid end)
    return ok and uuid or nil
end

-- Opens the world menu of thing uuid by a verified right click, and checks whose menu opened: a
-- party member walking in under the cursor during the click took it (Tav's "Ungroup" menu instead
-- of Sharp-Eye Aggy's, goblin camp 2026-12-04). The wrong menu is closed and the click made once
-- more. onDone(ok, reasonKey, fx, fy, detail) with the entries in place.
local RETRY_MS = 600
function ContextMenu.OpenWorld(uuid, onDone, tried)
    Activate.ContextClick(uuid, function(ok, reason, fx, fy)
        if not ok then
            onDone(false, reason)
            return
        end
        local waited = 0
        local function check()
            local target = ContextMenu.WorldTarget()
            if target and #ContextMenu.Read(WORLD_MENU) > 0 then
                if target == uuid then
                    onDone(true, nil, fx, fy)
                    return
                end
                ContextMenu.Close(WORLD_MENU)
                if tried then
                    onDone(false, "reason_menu_on_other", nil, nil, { other = Entities.Name(target) or "?" })
                else
                    Timer.After(RETRY_MS, function() ContextMenu.OpenWorld(uuid, onDone, true) end)
                end
                return
            end
            waited = waited + ENTRIES_POLL_MS
            if waited >= ENTRIES_WAIT_MS then
                ContextMenu.Close(WORLD_MENU)
                onDone(false, "reason_menu_not_open")
                return
            end
            Timer.After(ENTRIES_POLL_MS, check)
        end
        Timer.After(ENTRIES_POLL_MS, check)
    end)
end

-- The world context menu's first usable entry on thing uuid, chosen as a player does (a verified
-- right click, then a verified click on the entry). onDone(ok, reasonKey, entryText). Used where
-- the game's plain click fails: the worg pens' entrance from inside the Shattered Sanctum answered
-- a left click with "No puedes llegar", while its menu's "Usar (Tav)" walked Tav 120 m round and
-- went in (2026-09-25).
function ContextMenu.UseFirst(uuid, onDone)
    ContextMenu.OpenWorld(uuid, function(ok, reason, fx, fy)
        if not ok then
            onDone(false, reason)
            return
        end
        local waited = 0
        local function pick()
            for i, entry in ipairs(ContextMenu.Read(WORLD_MENU)) do
                if entry.enabled and not entry.title then
                    ContextMenu.Click(WORLD_MENU, i, { fx, fy }, function(clicked, why) onDone(clicked, why, entry.text) end)
                    return
                end
            end
            waited = waited + ENTRIES_POLL_MS
            if waited >= ENTRIES_WAIT_MS then
                ContextMenu.Close(WORLD_MENU)
                onDone(false, "reason_unavailable")
                return
            end
            Timer.After(ENTRIES_POLL_MS, pick)
        end
        Timer.After(ENTRIES_POLL_MS, pick)
    end)
end

-- Closes the open menu with the game's cancel key.
function ContextMenu.Close(widgetName)
    if not ContextMenu.IsOpen(widgetName) then return end
    local key = Input.ScancodeFor("UICancel")
    if key then Ext.Input.InjectKeyPress(key) end
end

return ContextMenu

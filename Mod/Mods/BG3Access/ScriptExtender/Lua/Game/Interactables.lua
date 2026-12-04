-- Things near a point that a sighted player could click, beyond what the game's highlight shows
-- (Game/Highlights leaves out scenery: 23 usable items within 30 m of the nautiloid's brain-tank
-- room, none highlighted; measured 2026-09-24). Sources (client components):
--   items with a UseAction component (chairs, tanks, tablets, levers, containers...);
--   items that can be picked up (CanBeInInventory) lying in the world;
--   both only when not inside an inventory (InventoryMember) and with a display name;
--   characters (ClientCharacter), party members included (clicking a companion talks to them:
--   the camp's conversations), except the character the player controls.
-- Categories (Interactables.Category): character, door (IsDoor), trap (Disarmable: Game/Traps),
-- container (InventoryOwner: barrels, backpacks, pouches on the beach), loot (can be picked up),
-- other.
-- Rule from the user (2026-09-24): nothing a sighted player can reach may be left out because the
-- highlight skips it. OPEN QUESTION: how the client marks objects that are hidden until found
-- (perception checks, secret doors, traps); until that is known these are listed like the rest.
-- Off stage (component OffStage; server Osi.IsOnStage 0) is not in the world at all: a buried
-- chest under a dirt mound until it is dug up (Sunlit Wetlands 2026-12-04: the only OffStage
-- entity loaded, 0.2 m from its mound). Never listed; the mound above it is a buried treasure
-- (Interactables.BuriedUnder).
local Entities = Ext.Require("Game/Entities.lua")

local Interactables = {}

-- Names the game uses for internal helpers ("%%% Brain Reader"): never listed.
local function playerFacing(name)
    return name and name ~= "" and not name:find("^%%")
end

local function has(e, component)
    local ok, c = pcall(function() return e[component] end)
    return ok and c and true or false -- not "~= nil": engine objects compare through __eq
end

-- "character", "door", "trap", "container", "loot" or "other" for the entity with this UUID.
function Interactables.Category(uuid)
    local e = Entities.Get(uuid)
    if not e then return "other" end
    if has(e, "ClientCharacter") then return "character" end
    if has(e, "IsDoor") then return "door" end
    if has(e, "Disarmable") then return "trap" end
    if has(e, "InventoryOwner") then return "container" end
    if has(e, "CanBeInInventory") then return "loot" end
    return "other"
end

local function collect(out, seen, component, p, radius, maxDy, accept)
    for _, e in ipairs(Ext.Entity.GetAllEntitiesWithComponent(component)) do
        local ok, uuid = pcall(function() return e.Uuid.EntityUuid end)
        local pos = ok and uuid and not seen[uuid] and Entities.Position(uuid)
        if pos and Entities.Distance(pos, p) <= radius and math.abs(pos[2] - p[2]) <= maxDy and not has(e, "OffStage") and accept(e) then
            local name = Entities.Name(uuid)
            if playerFacing(name) then
                seen[uuid] = true
                out[#out + 1] = { uuid = uuid, name = name, position = pos, category = Interactables.Category(uuid) }
            end
        end
    end
end

-- { { uuid, name, position, category } } within radius meters (ground distance) of p and maxDy
-- meters above or below it. Doors are left to Game/Doors (their state comes from the server).
function Interactables.Near(p, radius, maxDy)
    local out, seen = {}, {}
    local function worldItem(e)
        return not has(e, "InventoryMember") and not has(e, "ClientCharacter") and not has(e, "IsDoor")
    end
    collect(out, seen, "UseAction", p, radius, maxDy, worldItem)
    collect(out, seen, "CanBeInInventory", p, radius, maxDy, worldItem)
    local me = Entities.Controlled()
    collect(out, seen, "ClientCharacter", p, radius, maxDy, function(e)
        local ok, uuid = pcall(function() return e.Uuid.EntityUuid end)
        return not (ok and uuid == me)
    end)
    return out
end

-- Every named item lying in the world near p, decorative ones included (for describing a place,
-- not for interacting: Near above already lists everything usable or pickable). Not in an
-- inventory, and never a trap: an undiscovered trap is invisible to a sighted player and
-- discovered ones are Nearby's (Game/Traps); the Invisibility component cannot tell (a visible
-- chest and a bag carry it, 2026-11-30). Facts: every item has IsItem and a DisplayName (207
-- within 20 m of the chapel ruins' refectory, 110 in the world); Data.StatsId names its kind;
-- Visual.Visual.WorldBound its size. Returns { { uuid, name, stats, size (m), position } }.
function Interactables.WorldItems(p, radius, maxDy)
    local out = {}
    for _, e in ipairs(Ext.Entity.GetAllEntitiesWithComponent("IsItem")) do
        if not has(e, "InventoryMember") and not has(e, "Disarmable") and not has(e, "OffStage") then
            local ok, t = pcall(function() return e.Transform.Transform.Translate end)
            if ok and t and math.abs(t[2] - p[2]) <= maxDy
                and math.sqrt((t[1] - p[1]) ^ 2 + (t[3] - p[3]) ^ 2) <= radius then
                local okn, name = pcall(function() return Ext.Loca.GetTranslatedString(e.DisplayName.NameKey.Handle.Handle) end)
                if okn and playerFacing(name) then
                    local stats, size = "", 0
                    pcall(function() stats = tostring(e.Data.StatsId or "") end)
                    pcall(function()
                        local b = e.Visual.Visual.WorldBound
                        size = math.max(b.Max[1] - b.Min[1], b.Max[2] - b.Min[2], b.Max[3] - b.Min[3])
                    end)
                    local uuid
                    pcall(function() uuid = e.Uuid.EntityUuid end)
                    out[#out + 1] = { uuid = uuid, name = name, stats = stats, size = size, position = { t[1], t[2], t[3] } }
                end
            end
        end
    end
    return out
end

-- false for a thing that is not in the world (OffStage: a buried chest before it is dug up).
function Interactables.OnStage(uuid)
    local e = Entities.Get(uuid)
    return e ~= nil and not has(e, "OffStage")
end

local BURIED_METERS = 1.0 -- an off-stage container this close under a thing is buried there
local BURIED_MAX_DY = 2.0

-- The uuid of an off-stage container buried at the thing uuid (a dirt mound over a chest), or nil.
function Interactables.BuriedUnder(uuid)
    local p = Entities.Position(uuid)
    if not p then return nil end
    -- (GetAllEntitiesWithComponent("OffStage") does not return the chest: one entity without a
    -- Uuid came back. 72 of the 94 inventory owners loaded in the Sunlit Wetlands were off stage,
    -- 0.1 ms to go through them.)
    for _, e in ipairs(Ext.Entity.GetAllEntitiesWithComponent("InventoryOwner")) do
        local ok, u = pcall(function() return e.Uuid.EntityUuid end)
        if ok and u and u ~= uuid and has(e, "OffStage") and has(e, "IsItem") then
            local q = Entities.Position(u)
            if q and Entities.Distance(p, q) <= BURIED_METERS and math.abs(q[2] - p[2]) <= BURIED_MAX_DY then return u end
        end
    end
    return nil
end

-- Objects that can be attacked (a destructible with a Health component and hit points left,
-- lying in the world): { { uuid, name, position } } within radius of p. E.g. "Base debilitada"
-- (5 hp) under Lae'zel's cage: breaking it lets the cage down (verified 2026-09-24, it is not a
-- UseAction item, so the other lists leave it out).
function Interactables.Attackable(p, radius, maxDy)
    local out, seen = {}, {}
    collect(out, seen, "Health", p, radius, maxDy, function(e)
        if has(e, "InventoryMember") or has(e, "ClientCharacter") then return false end
        local ok, hp = pcall(function() return e.Health.Hp end)
        return ok and hp and hp > 0
    end)
    return out
end

return Interactables

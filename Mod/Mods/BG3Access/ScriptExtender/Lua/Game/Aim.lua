-- **Experimental, not yet verified in this mod's game.** Aiming without moving the mouse: the game
-- rebuilds its hover (Game/Picking) from the pointer each frame in the PickingHelper system;
-- writing the target into it right after that system runs makes the game's previews (hit chance,
-- damage, Game/Preview) describe the aimed creature, wherever the pointer is. Another BG3
-- accessibility mod (MIT, its lua/a11y-combat-host.lua, verified there 2026-11-20 on an imp: 85%
-- and the damage range with the pointer elsewhere) wrote the fields below. Point of interest for
-- this mod: previews of targets off screen or hidden behind others, where the verified hover
-- (Activate.Hover) fails. Whether a real click then acts on the aimed target is unknown.
-- Names checked in SE's source (v33): Ext.Entity.OnSystemPostUpdate, PickingHelper fields
-- Inner (Position..., PlaceableEntity, field_154_Flags, Inner[1..2] hits), TargetOverride.
-- Test from the dev channel: BG3Access.Aim.Set(uuid), read Preview, BG3Access.Aim.Clear().
local Entities = Ext.Require("Game/Entities.lua")
local Log = Ext.Require("Core/Log.lua")

local Aim = {}

local PLAYER = 1
local target = nil -- uuid
local subscription = nil
local lastError = nil

local function write()
    local ph = Ext.UI.GetPickingHelper(PLAYER)
    if not (ph and target) then return end
    local entity = Ext.Entity.Get(target)
    local p = Entities.Position(target)
    if not (entity and p) then return end
    local inner = ph.Inner
    inner.Position, inner.WorldPosition, inner.PlaceablePosition, inner.SceneryPosition = p, p, p, p
    local up = { 0, 1, 0 }
    inner.Normal, inner.WorldNormal, inner.PlaceableNormal, inner.SceneryNormal = up, up, up, up
    inner.PlaceableObject, inner.PlaceableEntity = entity, entity
    inner.field_154_Flags = inner.field_154_Flags | 1
    local dead = Entities.IsDead(target)
    for i = 1, 2 do
        local hit = inner.Inner[i]
        hit.GameObject, hit.Item = entity, nil
        if dead then
            hit.DeadCharacter, hit.DeadCharacterPosition = entity, p
            hit.Character, hit.Tooltip, hit.Flags = nil, nil, 2
        else
            hit.Character, hit.Tooltip, hit.CharacterPosition, hit.TooltipPosition = entity, entity, p, p
            hit.DeadCharacter, hit.Flags = nil, 0
        end
    end
    ph.TargetOverride = p
end

local function onPickingUpdated()
    local ok, err = pcall(write)
    if not ok and tostring(err) ~= lastError then
        lastError = tostring(err)
        Log.Error("aim: " .. lastError)
    end
end

-- Aims the game's hover at the creature uuid until Aim.Clear.
function Aim.Set(uuid)
    target = uuid
    if not subscription then
        local ok, sub = pcall(Ext.Entity.OnSystemPostUpdate, "PickingHelper", onPickingUpdated)
        if ok then subscription = sub else Log.Error("aim: no PickingHelper hook: " .. tostring(sub)) end
    end
end

function Aim.Clear()
    target = nil
    if subscription then
        pcall(Ext.Entity.Unsubscribe, subscription)
        subscription = nil
    end
    pcall(function() Ext.UI.GetPickingHelper(PLAYER).TargetOverride = nil end)
end

function Aim.Target()
    return target
end

return Aim

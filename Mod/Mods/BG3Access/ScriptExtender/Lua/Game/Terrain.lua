-- Terrain facts for the combat scanner (Combat/Scanner): heights, movement, line of sight.
--
-- Line of sight is a physics ray between the tops of two characters' AI bounds (static scenery,
-- terrain and items; characters and see-through shapes ignored). Measured 2026-12-06 at the goblin
-- camp against the game's own Osiris HasLineOfSight on 272 character pairs: 260 agreed; the other
-- 12 were all 24 m or more apart, where the game also applies its sight range. Eye heights of
-- 1.5 -> 1.2 m (a fixed guess) agreed on 249: a 1.5 m wall the game sees over blocked them.
--
-- Rays run on the SERVER only (Server/Queries, channel Sightlines): the client's UI thread races
-- the physics scene (SE v33 runs Noesis in parallel; see CLAUDE.md). Heights and movement are
-- components, readable on either side.
local Terrain = {}

-- PhysicsGroupFlags: terrain, scenery, items and the unnamed low groups hit; characters (0x200),
-- see-through (0x20000, 0x800000) and shoot-through (0x400000) shapes ignored.
local RAY_INCLUDE = 0x10 | 0x800 | 0x400 | 0xF
local RAY_EXCLUDE = 0x200 | 0x20000 | 0x400000 | 0x800000
local RAY_PHYSICS = 1 | 4 -- static and dynamic

local DEFAULT_HEIGHT = 1.8
local MOVEMENT_RESOURCE = "d6b2369d-84f0-4ca4-a3a7-62d2d192a185" -- ActionResource "Movement"

-- The height of an entity's AI bound (meters): 2.0 for humans and hobgoblins, 1.5 for goblins,
-- 3.7 for an ogre (measured at the goblin camp).
function Terrain.Height(entity)
    local h = DEFAULT_HEIGHT
    pcall(function()
        for _, bd in pairs(entity.Bound.Bound.AIBounds) do
            h = bd.ActualHeight or bd.Height or h
            break
        end
    end)
    return h
end

-- A character's full movement per turn (meters), from its ActionResources (the turn order's VM
-- reads 0 for enemies). nil when unknown.
function Terrain.MaxMovement(entity)
    local out = nil
    pcall(function()
        for id, list in pairs(entity.ActionResources.Resources) do
            if tostring(id) == MOVEMENT_RESOURCE then
                for _, r in ipairs(list) do out = r.MaxAmount end
            end
        end
    end)
    return out
end

-- The game's high ground rule (ExtraData): { threshold = meters above the target (2.3), bonus = +2,
-- penalty = -2 } on attack rolls.
function Terrain.HighGround()
    local out = { threshold = 2.3, bonus = 2, penalty = -2 }
    pcall(function()
        local ed = Ext.Stats.GetStatsManager().ExtraData
        out.threshold = ed["HighGroundThreshold"] or out.threshold
        out.bonus = ed["HighGroundAttackRollBonus"] or out.bonus
        out.penalty = ed["LowGroundAttackRollPenalty"] or out.penalty
    end)
    return out
end

-- SERVER ONLY. Whether nothing static stands between two points.
function Terrain.Clear(a, b)
    local ok, hit = pcall(Ext.Level.RaycastClosest, a, b, RAY_PHYSICS, RAY_INCLUDE, RAY_EXCLUDE, 0)
    return ok and hit == nil
end

return Terrain

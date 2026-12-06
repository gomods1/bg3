-- The game's origin companions (static data "Origin": Astarion, Lae'zel, Gale, Corazón Sombrío,
-- Wyll, Karlach, Jaheira, Minthara, Minsc, Halsin, Alfira, the hirelings...) by their names in the
-- game's language, and which of them are not around the controlled character, for
-- Describe/Presence (scene descriptions written for any party).
local Entities = Ext.Require("Game/Entities.lua")

local Origins = {}

local names = nil

-- The companions' display names in the game's language (read once).
function Origins.Names()
    if names then return names end
    names = {}
    local ok = pcall(function()
        for _, guid in ipairs(Ext.StaticData.GetAll("Origin")) do
            local o = Ext.StaticData.Get(guid, "Origin")
            local id = tostring(o.Name or "")
            -- "Generic" is the custom character; the Dark Urge is the player's own character.
            if id ~= "Generic" and not id:find("DarkUrge", 1, true) then
                local dn = o.DisplayName
                local text = dn and (dn.Get and dn:Get() or tostring(dn))
                if text and text ~= "" then names[#names + 1] = text end
            end
        end
    end)
    if not ok then names = {} end
    return names
end

-- Companion names with no character of that name within radius meters of the controlled character
-- (party members included).
function Origins.Absent(radius)
    local me = Entities.Position(Entities.Controlled())
    if not me then return {} end
    local near = {}
    for _, e in ipairs(Ext.Entity.GetAllEntitiesWithComponent("ClientCharacter")) do
        local ok, uuid = pcall(function() return e.Uuid.EntityUuid end)
        local p = ok and Entities.Position(uuid)
        if p and Entities.Distance(p, me) <= radius then
            local n = Entities.Name(uuid)
            if n then near[n] = true end
        end
    end
    local out = {}
    for _, n in ipairs(Origins.Names()) do
        if not near[n] then out[#out + 1] = n end
    end
    return out
end

return Origins

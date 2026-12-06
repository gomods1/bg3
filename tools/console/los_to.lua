-- Dev probe (server): the game's HasLineOfSight / CanSee from every enemy-looking character within
-- 30 m to the character named NAME (set by the caller), for checking Combat/Scanner's "here" line.
local target, tp
for _, e in ipairs(Ext.Entity.GetAllEntitiesWithComponent("ServerCharacter")) do
    local u = e.Uuid and e.Uuid.EntityUuid
    if u and Osi.ResolveTranslatedString(Osi.GetDisplayName(u)) == NAME then target = u end
end
if not target then return "no " .. tostring(NAME) end
local tx, ty, tz = Osi.GetPosition(target)
local out = {}
for _, e in ipairs(Ext.Entity.GetAllEntitiesWithComponent("ServerCharacter")) do
    local u = e.Uuid and e.Uuid.EntityUuid
    if u and u ~= target and Osi.IsDead(u) == 0 and Osi.IsEnemy(u, target) == 1 then
        local x, y, z = Osi.GetPosition(u)
        local d = math.sqrt((x - tx) ^ 2 + (z - tz) ^ 2)
        if d < 30 then
            out[#out + 1] = string.format("%s %.0fm los=%s", Osi.ResolveTranslatedString(Osi.GetDisplayName(u)), d, tostring(Osi.HasLineOfSight(u, target)))
        end
    end
end
return table.concat(out, " | ")

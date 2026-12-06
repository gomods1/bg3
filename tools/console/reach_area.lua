-- Dev probe (server): which points around CENTER = {x,y,z} (rings up to RADIUS, every STEP m) the
-- host can reach by the engine's routes: count, and the nearest reachable with its route length.
local host = Osi.GetHostCharacter()
local ent = Ext.Entity.Get(host)
local tried, ok, best = 0, 0, nil
for r = 0, RADIUS, STEP do
    local n = r == 0 and 1 or math.max(6, math.floor(2 * math.pi * r / STEP))
    for k = 0, n - 1 do
        local a = 2 * math.pi * k / n
        local x, z = CENTER[1] + math.sin(a) * r, CENTER[3] + math.cos(a) * r
        for _, h in ipairs(Ext.Level.GetHeightsAt(x, z) or {}) do
            tried = tried + 1
            local path = Ext.Level.BeginPathfindingImmediate(ent, { x, h, z })
            path.CanUseLadders = true
            path.CanUsePortals = true
            path.SearchHorizon = 512000
            if IGNORE_DOORS then path.CheckLockedDoors = false end
            if Ext.Level.FindPath(path) then
                ok = ok + 1
                local cps = path.Checkpoints
                local last = cps[#cps].Position
                local len, prev = 0, nil
                for _, c in ipairs(cps) do
                    local p = c.Position
                    if prev then len = len + math.sqrt((p[1] - prev[1]) ^ 2 + (p[3] - prev[3]) ^ 2) end
                    prev = p
                end
                if not best or r < best.r then best = { r = r, x = x, h = h, z = z, len = len } end
            end
            Ext.Level.ReleasePath(path)
        end
    end
    if best then break end
end
return string.format("tried %d, reachable %d%s", tried, ok,
    best and string.format("; nearest %.0f m from centre at %.1f,%.1f,%.1f, route %.0f m", best.r, best.x, best.h, best.z, best.len) or "")

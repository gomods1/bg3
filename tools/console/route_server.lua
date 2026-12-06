-- Dev probe (server): the engine's route from the host to TARGET = {x,y,z} (snapped to the nearest
-- walkable height in its column), its length and a few checkpoints as distance@bearing from the
-- host (0 N, 90 E). Compare with the client's Game/Paths.Find.
local host = Osi.GetHostCharacter()
local hx, hy, hz = Osi.GetPosition(host)
local best
for _, h in ipairs(Ext.Level.GetHeightsAt(TARGET[1], TARGET[3]) or {}) do
    if not best or math.abs(h - TARGET[2]) < math.abs(best - TARGET[2]) then best = h end
end
local to = { TARGET[1], best or TARGET[2], TARGET[3] }
local path = Ext.Level.BeginPathfindingImmediate(Ext.Entity.Get(host), to)
path.CanUseLadders = true
path.CanUsePortals = true
path.SearchHorizon = 512000
local found = Ext.Level.FindPath(path)
local out = { "found=" .. tostring(found) .. " err=" .. tostring(path.ErrorCause) }
if found then
    local len, prev = 0, nil
    local pts = {}
    for _, c in ipairs(path.Checkpoints) do
        local p = c.Position
        if prev then len = len + math.sqrt((p[1] - prev[1]) ^ 2 + (p[3] - prev[3]) ^ 2) end
        prev = p
        pts[#pts + 1] = p
    end
    out[#out + 1] = string.format("len %.0f, %d checkpoints", len, #pts)
    local step = math.max(1, #pts // 10)
    for i = 1, #pts, step do
        local p = pts[i]
        local dx, dz = p[1] - hx, p[3] - hz
        out[#out + 1] = string.format("%.0fm@%.0f", math.sqrt(dx * dx + dz * dz), math.deg(math.atan(dx, dz)) % 360)
    end
end
Ext.Level.ReleasePath(path)
return table.concat(out, " ")

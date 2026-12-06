-- Dev probe (client): where the walkable ground reached from the controlled character (grid flood,
-- Game/SafeRoute.Flood, A_RADIUS m) comes nearest the ground reached from point B (B_RADIUS m):
-- the closest pairs as "a -> b: gap m, dy" (a jump candidate when the gap is a few meters).
-- Optional MIN_GAP, MAX_UP, MAX_DROP (meters) filter the pairs.
local SR, E = BG3Access.SafeRoute, BG3Access.Entities
local me = E.Position(E.Controlled())
local t0 = Ext.Utils.MonotonicTime()
local A = SR.Flood(me, A_RADIUS)
local B = SR.Flood(B_POINT, B_RADIUS)
local hash = {}
for _, b in ipairs(B) do
    local k = math.floor(b[1] / 4) .. ":" .. math.floor(b[3] / 4)
    hash[k] = hash[k] or {}
    table.insert(hash[k], b)
end
local inA = {}
for _, a in ipairs(A) do inA[math.floor(a[1] + 0.5) .. ":" .. math.floor(a[3] + 0.5) .. ":" .. math.floor(a[2] / 3)] = true end
local pairs_ = {}
for _, a in ipairs(A) do
    local cx, cz = math.floor(a[1] / 4), math.floor(a[3] / 4)
    for dx = -2, 2 do
        for dz = -2, 2 do
            for _, b in ipairs(hash[(cx + dx) .. ":" .. (cz + dz)] or {}) do
                local d = math.sqrt((a[1] - b[1]) ^ 2 + (a[3] - b[3]) ^ 2)
                if d <= 8 and d >= (MIN_GAP or 0) and (b[2] - a[2]) <= (MAX_UP or 99) and (a[2] - b[2]) <= (MAX_DROP or 99) and not inA[math.floor(b[1] + 0.5) .. ":" .. math.floor(b[3] + 0.5) .. ":" .. math.floor(b[2] / 3)] then
                    pairs_[#pairs_ + 1] = { a = a, b = b, d = d, dy = b[2] - a[2] }
                end
            end
        end
    end
end
table.sort(pairs_, function(x, y) return x.d + math.max(0, x.dy) < y.d + math.max(0, y.dy) end)
local out = { string.format("A %d cells, B %d cells, %d ms", #A, #B, Ext.Utils.MonotonicTime() - t0) }
for i = 1, math.min(8, #pairs_) do
    local p = pairs_[i]
    out[#out + 1] = string.format("%.1f,%.1f,%.1f -> %.1f,%.1f,%.1f gap %.1f dy %.1f (A cost %.0f)", p.a[1], p.a[2], p.a[3], p.b[1], p.b[2], p.b[3], p.d, p.dy, p.a.cost)
end
return table.concat(out, "\n")

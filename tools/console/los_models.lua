-- Dev probe (server, `game.py lua-server-file`): how well do physics rays reproduce the game's
-- Osiris HasLineOfSight? Every pair of characters within 30 m of the host, both directions, against
-- several eye-height models. Answers the agreement count per model and the disagreements of the
-- best one. Written 2026-12-06 for the terrain scanner (Combat/Scanner).
local host = Osi.GetHostCharacter()
local hx, hy, hz = Osi.GetPosition(host)
local INC = 0x10 | 0x800 | 0x400 | 0xF
local EXC = 0x200 | 0x20000 | 0x400000 | 0x800000

local chars = {}
for _, e in ipairs(Ext.Entity.GetAllEntitiesWithComponent("ServerCharacter")) do
    local u = e.Uuid and e.Uuid.EntityUuid
    if u and Osi.IsDead(u) == 0 then
        local x, y, z = Osi.GetPosition(u)
        if x and math.sqrt((x - hx) ^ 2 + (z - hz) ^ 2) < 30 then
            -- The AI bound's height (AIBounds: a map of bound type -> BoundData).
            local h = 1.8
            local b = e.Bound and e.Bound.Bound
            for _, bd in pairs(b and b.AIBounds or {}) do
                h = bd.ActualHeight or bd.Height or h
                break
            end
            chars[#chars + 1] = {
                u = u, p = { x, y, z },
                h = h,
                name = Osi.ResolveTranslatedString(Osi.GetDisplayName(u)) or u,
            }
        end
    end
end

local function clear(a, b)
    return Ext.Level.RaycastClosest(a, b, 5, INC, EXC, 0) == nil
end

local MODELS = {
    fixed15_12 = function(s, t) return clear({ s.p[1], s.p[2] + 1.5, s.p[3] }, { t.p[1], t.p[2] + 1.2, t.p[3] }) end,
    top90 = function(s, t) return clear({ s.p[1], s.p[2] + 0.9 * s.h, s.p[3] }, { t.p[1], t.p[2] + 0.9 * t.h, t.p[3] }) end,
    top100 = function(s, t) return clear({ s.p[1], s.p[2] + s.h, s.p[3] }, { t.p[1], t.p[2] + t.h, t.p[3] }) end,
    eyeToAny = function(s, t)
        local eye = { s.p[1], s.p[2] + 0.9 * s.h, s.p[3] }
        for _, f in ipairs({ 0.9, 0.5, 0.2 }) do
            if clear(eye, { t.p[1], t.p[2] + f * t.h, t.p[3] }) then return true end
        end
        return false
    end,
}

local score, wrong = {}, {}
local pairs_n = 0
for i, s in ipairs(chars) do
    for j, t in ipairs(chars) do
        if i ~= j then
            pairs_n = pairs_n + 1
            local los = Osi.HasLineOfSight(s.u, t.u) == 1
            for name, m in pairs(MODELS) do
                if m(s, t) == los then
                    score[name] = (score[name] or 0) + 1
                else
                    wrong[name] = wrong[name] or {}
                    local w = wrong[name]
                    if #w < 6 then
                        local d = math.sqrt((s.p[1] - t.p[1]) ^ 2 + (s.p[3] - t.p[3]) ^ 2)
                        w[#w + 1] = string.format("%s->%s %.0fm game=%s", s.name, t.name, d, tostring(los))
                    end
                end
            end
        end
    end
end
local out = { #chars .. " chars, " .. pairs_n .. " pairs" }
local heights = {}
for _, c in ipairs(chars) do heights[#heights + 1] = string.format("%s %.2f", c.name, c.h) end
out[#out + 1] = "heights: " .. table.concat(heights, ", ")
for name in pairs(MODELS) do
    out[#out + 1] = name .. " " .. (score[name] or 0) .. " ok; wrong: " .. table.concat(wrong[name] or {}, "; ")
end
return table.concat(out, "\n")

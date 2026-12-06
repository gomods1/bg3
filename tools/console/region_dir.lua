-- Dev probe (server): direction and distance from the host to the story sub-region whose key
-- contains KEY (DB_Subregion triggers), as map words (north = +z). Usage: lua-server "KEY='MountainPass'" + this file.
local host = Osi.GetHostCharacter()
local hx, hy, hz = Osi.GetPosition(host)
local out = {}
for _, row in ipairs(Osi.DB_Subregion:Get(nil, nil, nil, nil) or {}) do
    local trig, key = row[1], row[2]
    if tostring(key):find(KEY, 1, true) then
        local x, y, z = Osi.GetPosition(trig)
        if x then
            local dx, dz = x - hx, z - hz
            local ang = math.deg(math.atan(dx, dz)) % 360 -- 0 = north, 90 = east
            out[#out + 1] = string.format("%s: %.0f m, bearing %.0f (0 N, 90 E), dy %.0f", key, math.sqrt(dx * dx + dz * dz), ang, y - hy)
        end
    end
end
return table.concat(out, " | ")

-- The open mod list's entries as spoken, one per line (dev harness: what a player would arrow
-- through). Usage: python tools/game.py lua-file tools/console/options.lua
local h = BG3Access.Router.handler
if not h then return "no screen" end
local out = { tostring(h.title) }
for i, c in ipairs(h.controls or {}) do
    local ok, text = pcall(c.Describe)
    out[#out + 1] = i .. " " .. tostring(ok and text or "?")
end
return table.concat(out, "\n")

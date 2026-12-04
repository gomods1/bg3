-- No module requires itself through a chain of others (Hud -> Details -> DescribePlace -> Explore
-- -> Nearby -> PlaceList -> Place -> Hud overflowed the stack, 2026-12-04). Static: the mod
-- requires everything at the top of each module (CLAUDE.md), so the graph is read from the
-- source's Ext.Require("...") calls; loading the modules in the stub would stop at the first
-- engine call long before a cycle shows.
local root = Test.luaRoot

local function modules()
    local out = {}
    local p = io.popen('dir /s /b "' .. root:gsub("/", "\\") .. '\\*.lua"')
    for line in p:lines() do
        out[#out + 1] = line:sub(#root + 2):gsub("\\", "/")
    end
    p:close()
    return out
end

local function requiresOf(rel)
    local f = io.open(root .. "/" .. rel, "r")
    if not f then return {} end
    local src = f:read("a")
    f:close()
    local out = {}
    for dep in src:gmatch('Ext%.Require%("([^"]+)"%)') do out[#out + 1] = dep end
    return out
end

T.case("no require cycles", function()
    local graph = {}
    for _, rel in ipairs(modules()) do graph[rel] = requiresOf(rel) end
    local state, cycles = {}, {}
    local stack = {}
    local function visit(m)
        if state[m] == "done" then return end
        if state[m] == "open" then
            local from = 1
            for i, s in ipairs(stack) do if s == m then from = i end end
            local chain = {}
            for i = from, #stack do chain[#chain + 1] = stack[i] end
            chain[#chain + 1] = m
            cycles[#cycles + 1] = table.concat(chain, " -> ")
            return
        end
        state[m] = "open"
        stack[#stack + 1] = m
        for _, d in ipairs(graph[m] or {}) do visit(d) end
        stack[#stack] = nil
        state[m] = "done"
    end
    for m in pairs(graph) do visit(m) end
    T.eq(cycles, {})
end)

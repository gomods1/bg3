-- Exploration/Arrivals: grouping of the characters coming into view.
local Arrivals = Ext.Require("Exploration/Arrivals.lua")

T.case("Same names are counted, the rest summed up past the limit", function()
    T.eq(Arrivals.Group({ { name = "Goblin" }, { name = "Worg" }, { name = "Goblin" } }, 5), { "2 Goblin", "Worg" })
    T.eq(Arrivals.Group({ { name = "A" }, { name = "B" }, { name = "C" } }, 2), { "A", "B", "1 other" })
end)

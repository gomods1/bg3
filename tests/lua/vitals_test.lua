-- Combat/Vitals: going down, death saving throws, getting up.
local Vitals = Ext.Require("Combat/Vitals.lua")

T.case("Down, each save, up; nothing on the first reading or without change", function()
    local up, down = { down = false, s = 0, f = 0 }, { down = true, s = 0, f = 0 }
    T.eq(Vitals.Change("Gale", nil, down), nil, "the first reading is the baseline")
    T.eq(Vitals.Change("Gale", up, up), nil)
    T.eq(Vitals.Change("Gale", up, down), "Gale is down: death saving throws each turn until healed or helped")
    T.eq(Vitals.Change("Gale", down, { down = true, s = 1, f = 0 }), "Gale, death saving throws: 1 successes, 0 failures")
    T.eq(Vitals.Change("Gale", { down = true, s = 1, f = 0 }, up), "Gale is back up")
end)

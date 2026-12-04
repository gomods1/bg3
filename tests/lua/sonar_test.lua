-- Exploration/Sonar: which cue, and where it sounds.
Ext.Net = Ext.Net or { CreateChannel = function() return { SetHandler = function() end, Broadcast = function() end } end }
ModuleUUID = ModuleUUID or "test"
local Sonar = Ext.Require("Exploration/Sonar.lua")

T.case("Each kind has its cue; the party is left out", function()
    T.eq(Sonar.Cue("character", { party = true }), nil)
    T.eq(Sonar.Cue("character", { relation = "enemy" }), "interactables/units-enemy")
    T.eq(Sonar.Cue("character", { dead = true, relation = "enemy" }), "interactables/loot-corpse")
    T.eq(Sonar.Cue("character", {}), "interactables/units-neutral")
    T.eq(Sonar.Cue("door", { open = true }), "interactables/door_open")
    T.eq(Sonar.Cue("other", { passage = true }), "interactables/transition")
    T.eq(Sonar.Cue("container"), "interactables/loot-chest")
    T.eq(Sonar.Cue("whatever"), "interactables/unknown")
end)

T.case("Right is right, far is quiet, up is higher, behind is lower", function()
    local me, right, forward = { 0, 0, 0 }, { 1, 0 }, { 0, 1 }
    local pan, gain, pitch = Sonar.Place(me, { 10, 0, 0 }, right, forward)
    T.truthy(pan > 0.99 and gain < 1 and gain > 0.25 and pitch == 1)
    pan, gain = Sonar.Place(me, { -1, 0, 0 }, right, forward)
    T.truthy(pan < -0.99 and gain > 0.9)
    local _, far = Sonar.Place(me, { 0, 0, 100 }, right, forward)
    T.eq(far, 0.25)
    local _, _, up = Sonar.Place(me, { 0, 5, 3 }, right, forward)
    T.eq(up, 1.25)
    local _, _, behind = Sonar.Place(me, { 0, 0, -5 }, right, forward)
    T.eq(behind, 0.9)
end)

local Targeting = Ext.Require("Combat/Targeting.lua")

T.case("Harm to someone not hostile needs a warning first", function()
    T.truthy(Targeting.NeedsCrimeWarning({ relation = "Neutral" }, { damages = true }, false, false, nil))
    T.truthy(Targeting.NeedsCrimeWarning({}, nil, false, false, "neutral"), "a throw (no spell info) at a neutral")
    T.falsy(Targeting.NeedsCrimeWarning({ relation = "Enemy" }, { attack = true }, false, false, nil))
    T.falsy(Targeting.NeedsCrimeWarning({}, { damages = true }, false, false, "enemy"))
    T.falsy(Targeting.NeedsCrimeWarning({}, { heals = true }, false, false, "neutral"), "a heal is no crime")
    T.falsy(Targeting.NeedsCrimeWarning({}, { damages = true }, true, false, nil), "the party")
    T.falsy(Targeting.NeedsCrimeWarning({}, { damages = true }, false, true, nil), "a crate or a body")
end)

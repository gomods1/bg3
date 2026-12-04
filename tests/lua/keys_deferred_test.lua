-- Core/Keys with SE v33's Ext.UI.Defer: router keys are claimed at once (Keys.Claims), handled on
-- the UI side, and a declined key goes back to the game.
local deferred = {}
Ext.UI = { Defer = function(fn) deferred[#deferred + 1] = fn end }
local function uiUpdate()
    local fns = deferred
    deferred = {}
    for _, fn in ipairs(fns) do fn() end
end

local Keys = Ext.Require("Core/Keys.lua")
local Config = Ext.Require("Core/Config.lua")
Config.Load()

local handled = {}
Keys.Router = function(combo)
    handled[#handled + 1] = combo
    return combo ~= "F" -- the handler declines F
end
Keys.Claims = function(combo) return combo ~= "W" end -- W is never claimed (a camera key)
Keys.Start()

T.case("A claimed key is swallowed now and handled on the UI side", function()
    T.truthy(Test.key({ Key = "DOWN" }))
    T.eq(#handled, 0, "not inside the key event")
    uiUpdate()
    T.eq(handled, { "DOWN" })
    T.truthy(Test.key({ Key = "DOWN", Pressed = false }), "its release is swallowed")
end)

T.case("A declined key is given back to the game", function()
    Test.injected = {}
    T.truthy(Test.key({ Key = "F" }))
    uiUpdate()
    T.eq(Test.injected, { "F" })
end)

T.case("Unclaimed keys and bare modifiers pass straight through", function()
    T.falsy(Test.key({ Key = "W" }))
    T.falsy(Test.key({ Key = "LSHIFT" }))
    uiUpdate()
    T.eq(handled[#handled], "F", "the router saw neither")
end)

T.case("Modifiers for re-injection", function()
    T.eq(Keys.InjectModifiers("CTRL+SHIFT+TAB"), { "LCtrl", "LShift" })
    T.eq(Keys.InjectModifiers("TAB"), nil)
end)

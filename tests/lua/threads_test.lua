-- Core/Threads on SE v33+ (Ext.UI.Defer present): UI work waits for the UI update, net sends and
-- other game-thread work go back to the Tick, pollers and timers run deferred.
local deferred = {}
Ext.UI = { Defer = function(fn) deferred[#deferred + 1] = fn end }
local function uiUpdate()
    local fns = deferred
    deferred = {}
    for _, fn in ipairs(fns) do fn() end
end

local Threads = Ext.Require("Core/Threads.lua")
local Poll = Ext.Require("Core/Poll.lua")
local Timer = Ext.Require("Core/Timer.lua")

T.case("Ui work waits for the UI update and shares one Defer", function()
    local ran = {}
    Threads.Ui("a", function() ran[#ran + 1] = "a" end)
    Threads.Ui("b", function() ran[#ran + 1] = "b" end)
    T.eq(#ran, 0, "nothing runs on the game thread")
    T.eq(#deferred, 1, "one Defer for the queue")
    uiUpdate()
    T.eq(ran, { "a", "b" })
    T.falsy(Threads.OnUi())
end)

T.case("Ui work from the UI side runs at once; Main work from it waits for the Tick", function()
    local ran = {}
    Threads.Ui("outer", function()
        T.truthy(Threads.OnUi())
        Threads.Ui("inner", function() ran[#ran + 1] = "inner" end)
        Threads.Main("send", function() ran[#ran + 1] = "main" end)
        ran[#ran + 1] = "outer"
    end)
    uiUpdate()
    T.eq(ran, { "inner", "outer" })
    Test.tick()
    T.eq(ran, { "inner", "outer", "main" })
end)

T.case("Main work from the game thread runs at once", function()
    local ran = false
    Threads.Main("send", function() ran = true end)
    T.truthy(ran)
end)

T.case("Errors are logged with the name and do not stop the queue", function()
    local ran = false
    Threads.Ui("bad", function() error("boom") end)
    Threads.Ui("good", function() ran = true end)
    uiUpdate()
    T.truthy(ran)
    T.truthy(Test.errors[#Test.errors]:find("bad"))
end)

T.case("UiFn passes the arguments through", function()
    local got
    Threads.UiFn("reply", function(a, b) got = { a, b } end)("x", 2)
    T.eq(got, nil)
    uiUpdate()
    T.eq(got, { "x", 2 })
end)

T.case("A Defer that never ran is asked again after a while", function()
    Threads.Ui("first", function() end)
    T.eq(#deferred, 1)
    deferred = {} -- dropped by the game
    Test.clock = Test.clock + 2500
    local ran = false
    Threads.Ui("second", function() ran = true end)
    T.eq(#deferred, 1, "asked again")
    uiUpdate()
    T.truthy(ran)
end)

T.case("Pollers run on the UI side, queued once per due tick", function()
    local calls = 0
    Poll.Every("p", 100, function()
        T.truthy(Threads.OnUi())
        calls = calls + 1
    end)
    Test.clock = Test.clock + 1000
    Test.tick()
    Test.tick() -- a second tick before the UI update queues nothing more
    T.eq(calls, 0)
    uiUpdate()
    T.eq(calls, 1)
    Test.tick()
    uiUpdate()
    T.eq(calls, 1, "not due yet")
    Test.clock = Test.clock + 100
    Test.tick()
    uiUpdate()
    T.eq(calls, 2)
end)

T.case("Short timers and realtime waits run on the UI side", function()
    local timer, realtime = false, false
    Timer.After(50, function() timer = Threads.OnUi() end)
    Threads.After(50, function() realtime = Threads.OnUi() end)
    Test.advance(60)
    uiUpdate()
    T.truthy(timer)
    T.truthy(realtime)
end)

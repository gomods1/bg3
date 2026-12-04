-- Where mod code runs. Since SE v33 the game renders its Noesis UI in parallel with the game thread,
-- and reading UI elements or view models from a Tick, a timer or a net message can catch them half
-- destroyed: a session crashed that way (2026-12-03, SE v33 build 1fa0e10, game 4.76.31.656:
-- access violation in SE's FrameworkElement property getter under ecl::ScriptExtender::OnUpdate,
-- right after the mod's Party list). SE's answer is Ext.UI.Defer(fn): fn runs once, at the start of
-- the next UI update, on the UI thread, holding the Lua lock, where Noesis can be read and written
-- safely. SE advises against changing game state from there, and net sends go into the game's
-- network manager unlocked, so those go back to the game thread (Threads.Main).
--
-- Threads.Ui(name, fn)   runs fn where the UI is safe: deferred on v33+, at once on v32 (no Defer)
--                        or when already on the UI thread. Every poller, timer, key action and net
--                        reply of the mod's client goes through it.
-- Threads.Main(name, fn) runs fn on the game thread: at once when not on the UI thread, else on the
--                        next Tick. Ext.Input.InjectKeyPress is safe from both (SE locks its queue).
-- Errors are logged with the name (Log.Guard), never raised.
local Log = Ext.Require("Core/Log.lua")

local Threads = {}

local canDefer = Ext.UI ~= nil and type(Ext.UI.Defer) == "function"
local STUCK_MS = 2000 -- a Defer not run by then is asked again (the UI update stalled or dropped it)

local uiQueue, uiPendingSince, inUi = {}, nil, false
local mainQueue, mainSubscribed = {}, false

local function drainUi()
    uiPendingSince = nil
    local jobs = uiQueue
    uiQueue = {}
    inUi = true
    for _, job in ipairs(jobs) do Log.Guard(job.name, job.fn) end
    inUi = false
end

function Threads.Ui(name, fn)
    if not canDefer or inUi then
        Log.Guard(name, fn)
        return
    end
    uiQueue[#uiQueue + 1] = { name = name, fn = fn }
    local now = Ext.Timer.MonotonicTime()
    if not uiPendingSince or now - uiPendingSince > STUCK_MS then
        uiPendingSince = now
        Ext.UI.Defer(drainUi)
    end
end

-- Wraps fn (and its arguments) so that calling the result runs it through Threads.Ui.
function Threads.UiFn(name, fn)
    return function(...)
        local args = table.pack(...)
        Threads.Ui(name, function() fn(table.unpack(args, 1, args.n)) end)
    end
end

-- Ext.Timer.WaitForRealtime with the callback on the UI side.
function Threads.After(ms, fn)
    Ext.Timer.WaitForRealtime(ms, function() Threads.Ui("timer", fn) end)
end

local function drainMain()
    if #mainQueue == 0 then return end
    local jobs = mainQueue
    mainQueue = {}
    for _, job in ipairs(jobs) do Log.Guard(job.name, job.fn) end
end

function Threads.Main(name, fn)
    if not inUi then
        Log.Guard(name, fn)
        return
    end
    if not mainSubscribed then
        mainSubscribed = true
        Ext.Events.Tick:Subscribe(drainMain)
    end
    mainQueue[#mainQueue + 1] = { name = name, fn = fn }
end

-- True while running deferred UI code.
function Threads.OnUi()
    return inUi
end

return Threads

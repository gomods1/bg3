-- Descriptions of cinematic dialogue scenes, spoken as each node plays. The server half
-- (Server/Scenes) broadcasts the dialogue and node the player watches (Net/Channels SceneNode);
-- the words come from set "scenes/<dialog file name>" (Describe/Data), written offline from the
-- scene's timeline and the writers' notes (tools/scenes/describe_scenes.py):
--   "_start"       what is seen as the scene opens (said with the first node);
--   "<node uuid>"  a text said when that node starts, or { { seconds, text }, ... } said along a
--                  long cinematic staging, timed from the node's start.
-- A timed track keeps running while the following nodes share its staging (they have no entry of
-- their own); it stops when another node with its own words starts, or the dialogue ends.
local Channels = Ext.Require("Net/Channels.lua")
local Threads = Ext.Require("Core/Threads.lua")
local Data = Ext.Require("Describe/Data.lua")
local Describer = Ext.Require("Describe/Describer.lua")
local Timer = Ext.Require("Core/Timer.lua")
local Log = Ext.Require("Core/Log.lua")

local Scenes = {}

local started = {}  -- instance id -> true once "_start" was handled
local track = {}    -- instance id -> generation of the running timed track
local current = {}  -- instance id -> { dialog, node } (for the dev channel and tests)

local function set(dialog)
    return "scenes/" .. dialog
end

-- A node of instance inst started (message from the server).
function Scenes.OnNode(msg)
    local inst = msg.inst
    if msg.ended then
        started[inst], track[inst], current[inst] = nil, nil, nil
        return
    end
    if not msg.dialog or not msg.node then return end
    current[inst] = { dialog = msg.dialog, node = msg.node }
    if not started[inst] then
        started[inst] = true
        local opening = Data.Get(set(msg.dialog), "_start")
        if opening then Describer.Say(opening, "scenes", msg.dialog .. ":_start") end
    end
    local entry = Data.Get(set(msg.dialog), msg.node)
    if entry == nil then return end
    track[inst] = (track[inst] or 0) + 1
    if type(entry) == "string" then
        Describer.Say(entry, "scenes", msg.node)
        return
    end
    -- A timed track: { { seconds, text }, ... } in order.
    local gen = track[inst]
    for k, beat in ipairs(entry) do
        local at, text = tonumber(beat[1]) or 0, beat[2]
        local function say()
            if track[inst] ~= gen then return end
            Describer.Say(text, "scenes", msg.node .. ":" .. k)
        end
        if at <= 0 then say() else Timer.After(at * 1000, say) end
    end
end

function Scenes.Current()
    return current
end

function Scenes.Start()
    -- Net messages arrive on the game thread; what they start reads the UI (Core/Threads).
    Channels.SceneNode:SetHandler(Threads.UiFn("scenes", Scenes.OnNode))
end

return Scenes

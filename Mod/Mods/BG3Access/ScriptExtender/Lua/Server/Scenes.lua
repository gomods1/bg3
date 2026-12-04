-- Which dialogue scene node is playing (server half of Describe/Scenes). Read-only: it never acts
-- for the player. Facts (SE v32 on game 4.1.1.7631656, verified 2026-11-30 talking to Gale in
-- the chapel ruins): Ext.Utils.GetDialogManager().Dialogs maps instance ids to dlg::DialogInstance
-- with DialogResourceUUID (the running dialog, a nested one included: "Gale_InParty2_Nested_
-- TopicalGreetings"), ActiveDialog.FileName (its .lsj path), CurrentNode.UUID (the node playing:
-- it changed with each line, matching the dialog file's node ids), IsTimelineEnabled and
-- IsPlayerWatchingTimeline (true in that cinematic talk). Ambient dialogues (barks) are
-- instances too: they carry no descriptions and are skipped by the client.
local Channels = Ext.Require("Net/Channels.lua")
local Log = Ext.Require("Core/Log.lua")

local Scenes = {}

local POLL_MS = 100
local last = {} -- instance id -> "dialog|node"
local lastPoll = 0

local function dialogName(inst)
    local name
    pcall(function()
        local fn = inst.ActiveDialog and inst.ActiveDialog.FileName
        name = fn and tostring(fn):match("([^/\\]+)%.lsj$")
    end)
    return name
end

local function poll()
    local ok, dm = pcall(Ext.Utils.GetDialogManager)
    if not ok or not dm then return end
    local seen = {}
    for id, inst in pairs(dm.Dialogs) do
        seen[id] = true
        local okNode, node = pcall(function() return inst.CurrentNode and tostring(inst.CurrentNode.UUID) end)
        local watching = false
        pcall(function() watching = inst.IsTimelineEnabled and inst.IsPlayerWatchingTimeline end)
        if okNode and node and node ~= "" and watching then
            local name = dialogName(inst)
            local key = tostring(name) .. "|" .. node
            if name and last[id] ~= key then
                last[id] = key
                Channels.SceneNode:Broadcast({ inst = id, dialog = name, node = node })
            end
        end
    end
    for id in pairs(last) do
        if not seen[id] then
            last[id] = nil
            Channels.SceneNode:Broadcast({ inst = id, ended = true })
        end
    end
end

function Scenes.Start()
    Ext.Events.Tick:Subscribe(function()
        local now = Ext.Timer.MonotonicTime()
        if now - lastPoll < POLL_MS then return end
        lastPoll = now
        local ok, err = pcall(poll)
        if not ok then Log.Error("scenes: " .. tostring(err)) end
    end)
end

return Scenes

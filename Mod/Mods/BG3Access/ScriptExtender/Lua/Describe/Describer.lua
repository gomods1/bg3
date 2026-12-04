-- Visual descriptions for blind players (what a sighted player sees in cinematic scenes, films
-- and pictures), spoken as ordinary announcements: queued, never interrupting, and recorded in
-- the Events and Scenes review buffers (Core/Buffers). The words come from Describe/Data; the
-- modules that know when something is on screen (Describe/Scenes, Describe/Video, the loading
-- screen) call Describer.Say. Config: describe.enabled (all of it), describe.images,
-- describe.scenes, describe.videos.
local Speech = Ext.Require("Core/Speech.lua")
local Config = Ext.Require("Core/Config.lua")
local Data = Ext.Require("Describe/Data.lua")
local Recent = Ext.Require("Core/Recent.lua")

local Describer = {}

Describer.last = nil

-- The same description again within this time is a repeat of the same picture (a loading
-- screen entered twice, a node replayed): kept quiet.
local REPEAT_MS = 30000
local recent = Recent.New(REPEAT_MS)

function Describer.Enabled(kind)
    if Config.Get("describe.enabled") == false then return false end
    if kind and Config.Get("describe." .. kind) == false then return false end
    return true
end

-- Speaks text as a description of kind ("images", "scenes", "videos"). id: a stable key for
-- the repeat filter (defaults to the text). Returns true when it was spoken.
function Describer.Say(text, kind, id)
    if not text or text == "" or not Describer.Enabled(kind) then return false end
    local key = id or text
    if recent:Take(key) then return false end
    Describer.last = text
    Speech.Event(text, "scenes")
    return true
end

-- Picture id of set "images" (a file stem), if described.
function Describer.Image(id)
    return Describer.Say(Data.Get("images", id), "images", "image:" .. tostring(id))
end

-- The last description again, at once (the player asked).
function Describer.Repeat()
    if Describer.last then
        Speech.Say(Describer.last, { interrupt = true })
        return true
    end
    return false
end

return Describer

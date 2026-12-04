-- Sound cues through the native bridge's mixer (Native/bridge/src/sound.rs): WAV files under
-- bin\BG3Access\sounds, named without ".wav" ("interactables/door"). pan -1 (left) .. 1 (right),
-- gain 0..1, pitch 1 = as recorded. Config sound.enabled switches every cue off; sound.volume is
-- the master volume.
local Bridge = Ext.Require("Core/Bridge.lua")
local Config = Ext.Require("Core/Config.lua")

local Sound = {}

local sentVolume = nil

local function ready()
    if Config.Get("sound.enabled") == false then return false end
    local volume = tonumber(Config.Get("sound.volume")) or 0.8
    if volume ~= sentVolume then
        sentVolume = volume
        Bridge.Send(string.format("sound volume %.3f", volume))
    end
    return true
end

local function clamp(x, lo, hi, default)
    x = tonumber(x) or default
    if x < lo then return lo end
    if x > hi then return hi end
    return x
end

local function valid(name)
    return type(name) == "string" and name:match("^[%w_%-/]+$") ~= nil
end

function Sound.Play(name, pan, gain, pitch)
    if not (valid(name) and ready()) then return end
    Bridge.Send(string.format("sound play %s %.3f %.3f %.3f", name, clamp(pan, -1, 1, 0), clamp(gain, 0, 1, 1), clamp(pitch, 0.25, 4, 1)))
end

-- A looping cue in a named slot (the same cue again only moves it: pan, gain, pitch).
function Sound.Loop(slot, name, pan, gain, pitch)
    if not (valid(slot) and valid(name) and ready()) then return end
    Bridge.Send(string.format("sound loop %s %s %.3f %.3f %.3f", slot, name, clamp(pan, -1, 1, 0), clamp(gain, 0, 1, 1), clamp(pitch, 0.25, 4, 1)))
end

function Sound.Stop(slot)
    if valid(slot) then Bridge.Send("sound stop " .. slot) end
end

function Sound.StopAll()
    Bridge.Send("sound stopall")
end

return Sound

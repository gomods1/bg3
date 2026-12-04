-- The pre-rendered films (Bink 2, no subtitles in any language; tools/scenes/IMAGES.md):
--   GUS_CGI01_Part1  1 min 50 s, New Game, before character creation;
--   GUS_CGI01_Part2  4 min 4.5 s, after character creation, before the nautiloid.
-- (The Larian logo plays before the mod's Lua starts.) A film hides every widget: the router
-- opens "(none)" about 1.5 s after it starts (Screens/Router NO_WIDGET_SETTLE_TICKS). Which film:
-- Part2 when character creation was the last real screen, else Part1 (Video.NoteScreen; verified
-- 2026-11-30 for Part1 from the difficulty screen). Its description track (set "videos": { film = { { at = ms, text
-- = "..." }, ... } }, ms from the film's first frame) is spoken entry by entry as the film's time
-- passes, as ordinary descriptions (Describe/Describer). Escape skips a film: the track stops
-- when the screen changes.
local Data = Ext.Require("Describe/Data.lua")
local Describer = Ext.Require("Describe/Describer.lua")

local Video = {}

-- The router sees the film this long after it starts.
local DETECT_DELAY_MS = 1500

local playing = nil -- { film, started, next }

-- Which film comes next follows from the last real screen: the HUD shows for an instant between
-- character creation and the second film (verified 2026-11-30: "(hud)" then "(none)"), so the
-- screen right before the film is not enough. Screens that pass in between (HUD, loading,
-- saving, the film itself) do not change it.
local PASSING = { ["(hud)"] = true, ["(none)"] = true, root = true, Saving = true }
local afterCreation = false

function Video.NoteScreen(name)
    if not name or PASSING[name] then return end
    afterCreation = name:find("CharacterCreation", 1, true) ~= nil
end

function Video.FilmAfter()
    return afterCreation and "GUS_CGI01_Part2" or "GUS_CGI01_Part1"
end

function Video.Start()
    local film = Video.FilmAfter()
    afterCreation = false
    playing = { film = film, started = Ext.Timer.MonotonicTime() - DETECT_DELAY_MS, next = 1 }
end

function Video.Stop()
    playing = nil
end

function Video.Film()
    return playing and playing.film or nil
end

-- Speaks the entries whose time has come (call often while the film plays).
function Video.Tick()
    if not playing then return end
    local track = Data.Set("videos")
    track = track and track[playing.film]
    if type(track) ~= "table" then return end
    local elapsed = Ext.Timer.MonotonicTime() - playing.started
    while track[playing.next] and (tonumber(track[playing.next].at) or 0) <= elapsed do
        local e = track[playing.next]
        playing.next = playing.next + 1
        Describer.Say(Data.FillNames(e.text), "videos", playing.film .. ":" .. tostring(e.at))
    end
end

return Video

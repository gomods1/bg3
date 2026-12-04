-- Describe/Video: which film plays, from the screens before it.
local Video = Ext.Require("Describe/Video.lua")

T.case("difficulty screen, then a film: the first film", function()
    Video.NoteScreen("MainMenu")
    Video.NoteScreen("DMSettings")
    Video.NoteScreen("root")
    T.eq(Video.FilmAfter(), "GUS_CGI01_Part1")
end)

T.case("character creation, a flash of HUD, then a film: the second film", function()
    Video.NoteScreen("CharacterCreation")
    Video.NoteScreen("(hud)")
    T.eq(Video.FilmAfter(), "GUS_CGI01_Part2")
    Video.Start()
    T.eq(Video.Film(), "GUS_CGI01_Part2")
    Video.Stop()
    T.eq(Video.FilmAfter(), "GUS_CGI01_Part1", "a film consumes the choice")
end)

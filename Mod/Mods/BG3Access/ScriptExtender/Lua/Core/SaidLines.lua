-- Character lines (barks, ambient subtitles) spoken lately, shared by the readers that can see the
-- same line: the combat log's barks (Combat/Narrator) and the subtitles under the screen
-- (Exploration/Subtitles). Whichever sees a line first speaks it; the other finds it here.
local Recent = Ext.Require("Core/Recent.lua")

-- Five minutes, as the narrator's own bark repeat window (Volo sings ten lines in a loop).
return Recent.New(5 * 60 * 1000)

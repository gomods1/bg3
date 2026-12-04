-- The loading screen (widget "root", ls.LoadingScreen). Facts (verified 2026-09-24, quick load in
-- act 1): LoadingHints[] of { CtxTransText } (context strings), VisibileHintIndex (the game's
-- spelling; 0-based) = the hint on screen; the hints rotate during a long load. Also LevelName,
-- LoadingState ("Level"), Progress.
local Vm = Ext.Require("Game/Vm.lua")

local Loading = {}

local Ui = Ext.Require("Game/Ui.lua")

-- The painting behind the loading screen (LoadingScreen.xaml, read 2026-11-30): one fixed
-- picture for the first load (15), the nautiloid tutorial (13), character creation and the
-- lobby (14) and the githyanki creche level (4); otherwise an LSImageSequence of the act's set
-- that cycles at random, holding each picture 20 s. The fixed cases come from the view model;
-- for a sequence, the ls.LSImageSequence under "LoadingImages" holds the picture on screen in its
-- own Source (verified 2026-11-30, act 1 quick load: UriSource ".../loadScreen_BGartwork_7.png";
-- its Opacity read 0.0 during the fade: animated values do not read, so opacity is ignored).
-- Returns the file stem ("loadScreen_BGartwork_5") or nil.
local FIXED_STATE = { Initial = 15, Tutorial = 13, CharacterCreation = 14, MultiplayerLobby = 14 }
local FIXED_LEVEL = { CRE_Main_A = 4 }

function Loading.Painting()
    local dc = Vm.WidgetDc("root")
    if not dc then return nil end
    local state = Vm.Enum(dc, "LoadingState") or (Vm.Get(dc, "LoadingState") and tostring(Vm.Get(dc, "LoadingState")))
    local level = Vm.Get(dc, "LevelName") and tostring(Vm.Get(dc, "LevelName"))
    local n = FIXED_STATE[state or ""] or FIXED_LEVEL[level or ""]
    if n then return "loadScreen_BGartwork_" .. n end
    for _, img in ipairs(Ui.Images(Ui.FindElement("root", "LoadingImages"))) do
        if img.source:match("^loadScreen_BGartwork_%d+$") then return img.source end
    end
    return nil
end

-- The hint on screen, or nil.
function Loading.Hint()
    local dc = Vm.WidgetDc("root")
    local i = Vm.Get(dc, "VisibileHintIndex")
    local hint = i and Vm.List(dc, "LoadingHints")[i + 1]
    return hint and Vm.ContextText(Vm.Get(hint, "CtxTransText")) or nil
end

return Loading

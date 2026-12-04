-- Pictures on game screens, described when the screen opens (after its own announcement):
--   TadpolePowersTree (the illithid powers, the game's B key): a brain drawing; one area of it
--     turns infected for each power the selected character has (26 overlays bound to
--     CurrentPlayer.SelectedCharacter.PlayerCharacterProperties.TadpolePowers, TadpolePowersTree.xaml).
--     Verified 2026-11-30 (nautiloid start): the brain is described when B opens the screen
--     (the count: Player.ActiveTadpolePowers).
-- The newspaper's pictures are described by the book reader (Screens/Book).
local Player = Ext.Require("Game/Player.lua")
local Data = Ext.Require("Describe/Data.lua")
local Describer = Ext.Require("Describe/Describer.lua")
local Strings = Ext.Require("Core/Strings.lua")

local Pictures = {}

local TADPOLE_AREAS = 26

local HANDLERS = {
    TadpolePowersTree = function()
        local brain = Data.Get("images", "tadpole_brain")
        if not brain then return end
        local n = math.min(Player.ActiveTadpolePowers(), TADPOLE_AREAS)
        local infection = n > 0 and Strings.Get("tadpole_infected", { n = n, total = TADPOLE_AREAS })
            or Strings.Get("tadpole_infected_none")
        -- The repeat filter keys on the count: the same brain again within 30 s stays quiet.
        Describer.Say(Strings.Sentences({ brain, infection }), "images", "tadpole:" .. n)
    end,
}

function Pictures.OnOpen(widgetName)
    local fn = HANDLERS[widgetName]
    if fn then fn() end
end

return Pictures

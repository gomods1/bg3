-- "Describe this place" (mod menu, default key Ctrl+L): what a sighted player takes in when
-- looking around, built from what the game knows about the surroundings, in the game's own
-- words (item and character names come from the game in the player's language):
--   the area's name, inside or outdoors and how it is lit, the furniture and big objects by kind,
--   the smaller things summed up by kind (tableware, food, books, weapons...), people and bodies,
--   surfaces on the ground (blood, water, fire...), the ground itself and the ways out.
-- The engine is read through Game/ (Interactables.WorldItems, Paths.Shelter / SurfacesAround /
-- MaterialAt, Entities.CharactersNear); the kinds come from Exploration/PlaceKinds.
-- Verified 2026-11-30: the chapel ruins' refectory (indoors, lit, furniture, 5 bodies, blood) and
-- the Sunlit Wetlands (partly covered by trees, herbs, no traps named).
local Entities = Ext.Require("Game/Entities.lua")
local Notification = Ext.Require("Game/Notification.lua")
local Explore = Ext.Require("Exploration/Explore.lua")
local Surroundings = Ext.Require("Exploration/Surroundings.lua")
local Strings = Ext.Require("Core/Strings.lua")

local L = Strings.Get

local DescribePlace = {}

local OPEN_REACH = 6 -- meters walked to call a direction a way out

function DescribePlace.Text()
    local here = Entities.Position(Entities.Controlled())
    local area = Notification.AreaName()
    local parts = { area and L("you_are_in", { name = area }) or L("area_unknown") }
    if not here then return Strings.Sentences(parts) end
    parts[#parts + 1] = Surroundings.TextAt(here)
    local open = Explore.OpenDirections(OPEN_REACH)
    if #open > 0 then parts[#parts + 1] = L("place_open", { dirs = Strings.List(open) }) end
    return Strings.Sentences(parts)
end

return DescribePlace

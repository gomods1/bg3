-- Map markers list (gate.md 8.4, first version, Ctrl+G): quest objectives and the other markers of
-- the world map (Game/Map), objectives first (Map.TypeRank), then nearest first. Enter walks there (Exploration/Travel): to the marked
-- character or object, or to the marked point for objectives.
local Map = Ext.Require("Game/Map.lua")
local Strings = Ext.Require("Core/Strings.lua")
local Text = Ext.Require("Core/Text.lua")
local Log = Ext.Require("Core/Log.lua")
local ListScreen = Ext.Require("Screens/ListScreen.lua")
local PlaceList = Ext.Require("Exploration/PlaceList.lua")

local L = Strings.Get

local Markers = ListScreen.Extend(PlaceList)

local function kindWords(e)
    local key = "marker_" .. tostring(e.type)
    if Strings.Has(key) then return L(key) end
    Log.Info("marker type without a string: " .. tostring(e.type))
    return L("marker_other")
end

-- Ctrl+D on a quest marker: its quests and their objectives ("Quest: Rescue the Druid Halsin.
-- Find Halsin in the goblin camp...").
-- The marker lists a quest view several times (Halsin's marker: each quest six times, 2026-12-04):
-- each quest and objective is said once.
local function questWords(e)
    local out, said = {}, {}
    local function add(text)
        if text and not said[text] then
            said[text] = true
            out[#out + 1] = text
        end
    end
    for _, q in ipairs(e.quests or {}) do
        add(L("marker_quest", { title = Text.StripStop(q.title) }))
        for _, o in ipairs(q.objectives) do add(o.text) end
    end
    return #out > 0 and Strings.Sentences(out) or nil
end

function Markers.New(onClose, open)
    local entries = {}
    for _, m in ipairs(Map.Markers()) do
        entries[#entries + 1] = {
            name = m.name, type = m.type, uuid = m.uuid, position = m.position, rank = Map.TypeRank(m.type),
            describeExtra = kindWords, -- the arrival at a point is said by PlaceList (it was said twice)
            quests = m.quests,
            details = questWords,
        }
    end
    return setmetatable(PlaceList.New("(markers)", L("screen_markers"), entries, onClose, open), Markers)
end

function Markers:Help()
    local lines = ListScreen.Help(self)
    lines[#lines + 1] = L("help_markers")
    return lines
end

return Markers

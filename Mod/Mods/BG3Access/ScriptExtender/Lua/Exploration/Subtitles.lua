-- Ambient and inner-dialogue subtitles: the lines shown at the bottom of the screen while
-- characters talk among themselves or to the party outside a conversation (OverheadInfo.xaml's
-- InnerDialogSubtitle: CurrentSpeaker, CurrentSubtitle on the widget's gui::DCOverheads; the DC
-- verified 2026-12-04, both empty between lines). Not every such line reaches the combat log
-- (widget audit 2026-12-04), so they are read here, by the speech.barks setting, and once:
-- Core/SaidLines is shared with the narrator's barks.
local Poll = Ext.Require("Core/Poll.lua")
local Speech = Ext.Require("Core/Speech.lua")
local Strings = Ext.Require("Core/Strings.lua")
local Config = Ext.Require("Core/Config.lua")
local Text = Ext.Require("Core/Text.lua")
local SaidLines = Ext.Require("Core/SaidLines.lua")
local Ui = Ext.Require("Game/Ui.lua")
local Vm = Ext.Require("Game/Vm.lua")
local Loca = Ext.Require("Game/Loca.lua")
local Player = Ext.Require("Game/Player.lua")

local Subtitles = {}

local POLL_MS = 200

local function readable(v)
    if v == nil then return nil end
    v = tostring(v)
    if v:find("^h%x+g%x+g%x+g%x+g%x+$") then return Loca.Text(v) end
    return Text.Clean(v)
end

local function dc()
    local root = Ui.FindByName(Ext.UI.GetRoot(), "ContentRoot")
    local w = root and Ui.FindByName(root, "OverheadInfo")
    return w and w.DataContext or nil
end

local lastKey = nil

local function poll()
    local d = dc()
    if not d then return end
    local said = readable(Vm.Get(d, "CurrentSubtitle"))
    if not said then
        lastKey = nil
        return
    end
    local speaker = readable(Vm.Get(d, "CurrentSpeaker"))
    local key = tostring(speaker) .. "|" .. said
    if key == lastKey then return end
    lastKey = key
    local mode = Config.Get("speech.barks") or "all"
    if mode == "none" then return end
    if mode == "party" and not (speaker and Player.PartyNames()[speaker]) then return end
    if SaidLines:Take(said) then return end
    Speech.Event(speaker and Strings.Get("subtitle_line", { who = speaker, text = said }) or said)
end

function Subtitles.Start()
    Poll.Every("subtitles", POLL_MS, poll)
end

return Subtitles

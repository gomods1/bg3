-- The tutorial popup (TutorialPopup.xaml, widget TutorialPopup, ContextName TutorialPopupContext):
-- a centred card with a title, a text and two buttons (open in the journal, close). Its words are
-- bound (DataContext.Tutorials[0].Title / .Description, a context string with key names in it),
-- which the generic reader cannot see (widget audit 2026-12-04): this reads them first, then the
-- buttons as the generic reader does, plus the mod's own keyboard hint for that tutorial.
local Generic = Ext.Require("Screens/Generic.lua")
local ListScreen = Ext.Require("Screens/ListScreen.lua")
local Controls = Ext.Require("Screens/Controls.lua")
local Strings = Ext.Require("Core/Strings.lua")
local Vm = Ext.Require("Game/Vm.lua")
local Tutorial = Ext.Require("Game/Tutorial.lua")
local TutorialHints = Ext.Require("Screens/TutorialHints.lua")

local TutorialPopup = ListScreen.Extend(Generic)
TutorialPopup.Widgets = { "TutorialPopup" }

local function readCard()
    local t = Vm.List(Vm.WidgetDc("TutorialPopup"), "Tutorials")[1]
    if not t then return nil end
    local titleHandle = Vm.Get(t, "Title")
    local title = Vm.Text(t, "Title")
    local desc = Vm.Get(t, "Description")
    local text = type(desc) == "string" and Vm.Text(t, "Description") or Vm.ContextText(desc)
    return { title = title, text = text, name = Tutorial.NameForTitle(titleHandle), shortcut = Vm.Text(t, "Shortcut") }
end

function TutorialPopup.New(widget, page)
    return setmetatable(Generic.New(widget, page, { buttonsOnly = true }), TutorialPopup)
end

function TutorialPopup:Build()
    local out = {}
    local card = readCard()
    if card then
        if card.title then self.title = card.title end
        out[#out + 1] = Controls.Text(Strings.Sentences({ card.text or "", card.shortcut, TutorialHints.For(card.name) }))
    end
    for _, c in ipairs(Generic.Build(self)) do out[#out + 1] = c end
    return out
end

return TutorialPopup

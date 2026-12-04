-- Books, notes and letters (widget Book). Facts (verified 2026-09-24, "Aventuras ilustradas de
-- Balduran" in El Hueco, opened by a click on it): the DC's BookFullText holds the whole text
-- (<br> between paragraphs, the game's own markup), SourceItem is the item (Name handle); the
-- pages the game shows are only a layout of that text (ls:LSBook, PrevPage/NextPage). Entries and
-- IllustrationNames were empty for this book.
local Vm = Ext.Require("Game/Vm.lua")
local Text = Ext.Require("Core/Text.lua")

local Book = {}

Book.Widget = "Book"

-- The pictures of a newspaper issue (the Baldur's Mouth Gazette, act 3 and the epilogue): DC
-- Edition > 0, IllustrationNames[1/2].Line = the picture's file stem (top, bottom), from
-- BookTemplates.xaml GazetteTemplate (tools/scenes/IMAGES.md; **not yet seen in game**).
local function pictures(dc)
    local out = {}
    if (tonumber(Vm.Get(dc, "Edition")) or 0) <= 0 then return out end
    for _, it in ipairs(Vm.List(dc, "IllustrationNames")) do
        local line = Vm.Get(it, "Line")
        local stem = line and tostring(line):match("([^/\\]+)$")
        if stem and stem ~= "" then out[#out + 1] = (stem:gsub("%.%a+$", "")) end
    end
    return out
end

-- { title, paragraphs = { text }, pictures = { file stem } } or nil when no book is open.
function Book.Read()
    local dc = Vm.WidgetDc(Book.Widget)
    if not dc then return nil end
    local text = Text.Clean(Vm.Get(dc, "BookFullText"))
    local paragraphs = {}
    for line in (text or ""):gmatch("[^\n]+") do
        local p = Text.Clean(line)
        if p then paragraphs[#paragraphs + 1] = p end
    end
    return { title = Vm.Text(Vm.Get(dc, "SourceItem"), "Name"), paragraphs = paragraphs, pictures = pictures(dc) }
end

return Book

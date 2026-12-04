-- Game/Glossary: the rule terms a description links, explained after it.
local Glossary = Ext.Require("Game/Glossary.lua")
local Index = Ext.Require("Game/GlossaryIndex.lua")

local RAW = 'You have <LSTag Tooltip="Advantage">Advantage</LSTag> on <LSTag Tooltip="SavingThrow">saving throws</LSTag>'
    .. ' against <LSTag Type="Status" Tooltip="FRIGHTENED">Frightened</LSTag>; <LSTag Tooltip="Advantage">again</LSTag>.'

T.case("Terms are found once each, in order; typed tags are left out", function()
    T.eq(Glossary.TermsIn(RAW), { "Advantage", "SavingThrow" })
    T.eq(Glossary.TermsIn(nil), {})
    T.eq(Glossary.TermsIn('<LSTag Tooltip="NotATerm">x</LSTag>'), {})
end)

T.case("Each term is said with its card", function()
    local texts = {
        [Index.Advantage[1]] = "Advantage", [Index.Advantage[2]] = "Roll two d20 and use the higher.",
        [Index.SavingThrow[1]] = "Saving Throw.", [Index.SavingThrow[2]] = "A roll to resist an effect.",
    }
    T.eq(Glossary.Explain(RAW, function(h) return texts[h] end),
        "Advantage: Roll two d20 and use the higher. Saving Throw: A roll to resist an effect.")
    T.eq(Glossary.Explain("no links", function() return "x" end), nil)
end)

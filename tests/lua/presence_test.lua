-- Describe/Presence: scene descriptions without the parts naming absent companions.
local Presence = Ext.Require("Describe/Presence.lua")

T.case("A later clause naming an absent companion goes alone", function()
    T.eq(Presence.Filter("Estira el cuello y abre los brazos. Tú retrocedes con miedo; Wyll lo fulmina con la mirada.", { "Wyll", "Karlach" }),
        "Estira el cuello y abre los brazos. Tú retrocedes con miedo.")
end)

T.case("A sentence opening with an absent companion goes whole", function()
    T.eq(Presence.Filter("Karlach se ríe; tú sonríes. Raphael desaparece.", { "Karlach" }), "Raphael desaparece.")
end)

T.case("Present companions and partial words stay", function()
    T.eq(Presence.Filter("Gale mira a Wyllem; Corazón Sombrío asiente.", { "Wyll" }), "Gale mira a Wyllem; Corazón Sombrío asiente.")
    T.eq(Presence.Filter("Nadie aquí.", {}), "Nadie aquí.")
end)

T.case("Names with accents and nothing left", function()
    T.eq(Presence.Filter("Corazón Sombrío frunce el ceño.", { "Corazón Sombrío" }), nil)
    T.eq(Presence.Filter("Lae'zel desenvaina! Tav espera", { "Lae'zel" }), "Tav espera")
end)

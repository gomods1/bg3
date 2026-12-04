-- Kinds of things around (Exploration/DescribePlace), from the item's stats id: pure, so the
-- table is tested offline (tests/lua/describe_place_test.lua) with stats ids met in the game.
local PlaceKinds = {}

local BIG = 1.4 -- meters: a thing one notices across the room

-- Kinds by stats id; the first kind with a matching word wins, so more specific kinds come first:
-- a potion shelf is furniture before it is a potion, a wine pitcher (CONS_Drink_Wine_Pitcher) is
-- a drink before it is tableware (tests/lua/describe_place_test.lua).
local KINDS = {
    { "light", { "Candle", "Candelabrum", "CoalBasket", "Campfire", "Torch", "Lantern", "Brazier", "Lamp", "Fire" } },
    { "body", { "Corpse", "Body", "Skeleton", "Bones" } },
    { "food", { "CONS_FOOD", "CONS_DRINK", "CONS_Drink", "Food" } },
    { "plant", { "Herb", "Mushroom", "Plant", "Flower", "Berry", "Bush", "Tree" } },
    { "furniture", { "Table", "Chair", "Stool", "Bench", "Bed", "Shelf", "Bookrow", "Bookcase", "Throne", "Desk",
        "Cabinet", "Wardrobe", "Pew", "Altar", "Statue", "Portrait", "Painting", "Banner", "Tapestry", "Rug",
        "Carpet", "Pillar", "Fountain", "Well", "Cart", "Tent", "Anvil", "Forge", "Cauldron" } },
    { "potion", { "Potion", "Elixir", "Poison" } },
    { "container", { "Chest", "Crate", "Barrel", "Bucket", "Sack", "Camp_Pack", "Basket", "Box", "Urn", "Coffin", "Sarcophag" } },
    { "door", { "Door", "Gate", "Hatch", "Portcullis" } },
    { "mechanism", { "Lever", "Button", "Mine", "Trap", "Switch" } },
    -- Whole words of the stats ids only: "Mug" is in "Mugwort", "Pan" in "Plant" (2026-11-30).
    { "tableware", { "Kitchen", "Plate", "Bowl", "Cup_", "Goblet", "Cutlery", "Bottle", "MilkCan", "Vase",
        "Jug", "Pitcher", "Tankard" } },
    { "book", { "Book", "Scroll", "Note", "Letter", "Map" } },
    { "weapon", { "WPN_", "ARM_", "Shield" } },
}
-- The order kinds are spoken in.
PlaceKinds.SPOKEN = { "furniture", "container", "door", "mechanism", "plant", "tableware", "food", "potion", "book",
    "weapon", "other" }

-- The kind of an item from its stats id and its size in meters: a KINDS name, "other" for a big
-- thing of no known kind, "small" for a small one (summed up by nothing: not spoken).
function PlaceKinds.KindOf(stats, size)
    for _, k in ipairs(KINDS) do
        for _, pat in ipairs(k[2]) do
            if stats:find(pat, 1, true) then return k[1] end
        end
    end
    return size >= BIG and "other" or "small"
end

return PlaceKinds

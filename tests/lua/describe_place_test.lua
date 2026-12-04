-- Exploration/PlaceKinds (used by DescribePlace): kinds of real stats ids met in the game (chapel ruins' refectory and
-- the Sunlit Wetlands, 2026-11-30).
local K = Ext.Require("Exploration/PlaceKinds.lua").KindOf

T.case("furniture, lights and containers", function()
    T.eq(K("OBJ_Table", 3.7), "furniture")
    T.eq(K("OBJ_Chair", 1.2), "furniture")
    T.eq(K("OBJ_PotionShelf", 1.9), "furniture", "a potion shelf is a shelf")
    T.eq(K("OBJ_Candle", 0.4), "light")
    T.eq(K("OBJ_CoalBasket", 1.3), "light")
    T.eq(K("WPN_Torch", 0.9), "light", "a torch lights the room before it is a weapon")
    T.eq(K("OBJ_Chest_Wood", 1.8), "container")
    T.eq(K("OBJ_Barrel_Filled_Oil", 1.6), "container")
end)

T.case("plants are not tableware (Mugwort, Plant)", function()
    T.eq(K("CONS_Herbs_Mugwort", 0.3), "plant")
    T.eq(K("CONS_Mushrooms_RoguesMorsel", 0.3), "plant")
    T.eq(K("OBJ_Kitchenware_Pan_B", 0.7), "tableware")
    T.eq(K("Cup_Metal_F", 0.2), "tableware")
    T.eq(K("OBJ_Bowl", 0.2), "tableware")
end)

T.case("potions, food, books, weapons, the rest by size", function()
    T.eq(K("OBJ_Potion_Healing", 0.3), "potion")
    T.eq(K("CONS_FOOD_Cheese_Piece", 0.3), "food")
    T.eq(K("CONS_Drink_Wine_Pitcher_A", 0.5), "food")
    T.eq(K("OBJ_Book", 0.6), "book")
    T.eq(K("WPN_Javelin", 1.7), "weapon")
    T.eq(K("OBJ_Lever_Action", 0.8), "mechanism")
    T.eq(K("OBJ_Door", 4.0), "door")
    T.eq(K("OBJ_GenericImmutableObjectHeavy", 2.4), "other", "a big thing of no known kind")
    T.eq(K("OBJ_GenericImmutableObject", 0.5), "small")
end)

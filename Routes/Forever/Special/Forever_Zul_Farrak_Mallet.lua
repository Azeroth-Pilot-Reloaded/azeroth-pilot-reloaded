local L = LibStub("AceLocale-3.0"):GetLocale("APR")
local map = APR.worldCoordinateConverter
local finished = { Collection = { itemID = 9240 } }
local acquired = { Collection = { itemID = 9241 } }
local carried = { ItemCount = { itemID = 9241, count = 1, includeBank = false } }

-- This item can be made without accepting the dungeon quest.
APR.RouteQuestStepList["Forever-Zul-Farrak-Mallet"] = {
    label = (DUNGEON_FLOOR_ZULFARRAK or L["Forever - Horde - The Hinterlands"]) .. " - " .. L["PICK_UP_MALLET"],
    expansion = APR.EXPANSIONS.Forever,
    gameVersion = APR.GAME_VERSIONS.Forever,
    category = APR.CATEGORIES.Dungeons,
    mapID = 1425,
    levelRange = { min = 48 },
    autoStartOnMap = false,
    steps = {
        {
            BankWithdraw = { items = { 9241 } },
            NoArrow = true,
            Collection = acquired.Collection,
            Not = { AnyOf = { finished, carried } },
        },
        {
            LootItems = { { itemID = 9241, quantity = 1, includeBank = false } },
            Note = { "HARD_STEP_GROUP" },
            Coord = { x = -3447.5, y = -285 },
            Range = 10,
            RaidIcon = { { npcID = 7996 } },
            Not = { AnyOf = { finished, acquired } },
            Zone = 1425,
        },
        {
            UseItem = { itemID = 9241, itemSpellID = 11435 },
            Note = { "CLEAR_ENEMIES_AROUND_CENTRAL_ALTAR" },
            Coord = { x = -3873.45, y = -530.46 },
            Range = 4,
            MapMarkers = {
                map:ConvertMapCoordinate(1425, 66.67, 66.75),
                map:ConvertMapCoordinate(1425, 65.07, 68.93),
                map:ConvertMapCoordinate(1425, 67.16, 73.31),
                map:ConvertMapCoordinate(1425, 62.17, 71.38),
                map:ConvertMapCoordinate(1425, 59.92, 70.16),
            },
            AllOf = { carried, { Not = finished } },
            Zone = 1425,
        },
        { RouteCompleted = true },
    },
}

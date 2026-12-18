local L = LibStub("AceLocale-3.0"):GetLocale("APR")

-- Only one guard is present at night. Keep all nine locations visible during
-- the search and hand in at the body the player found, wherever it spawned.
APR.RouteQuestStepList["Forever-Night-Watchmans-Torch"] = {
    label = L["Duskwood"] .. " - " .. L["PICK_UP_TORCH"],
    expansion = APR.EXPANSIONS.Forever,
    gameVersion = APR.GAME_VERSIONS.Forever,
    category = APR.CATEGORIES.Miscellaneous,
    mapID = 1431,
    autoStartOnMap = false,
    conditions = { IsQuestUncompleted = 98372 },
    steps = {
        {
            PickUp = { 98372 },
            Note = { "MULTIPLE_SPAWN_LOCATIONS" },
            Coord = { x = -951.5, y = -10328.5 },
            MapMarkers = {
                { x = -1024.5, y = -10971.5 },
                { x = -457.5, y = -10786 },
                { x = -397.5, y = -11141.5 },
                { x = 23.5, y = -10930 },
                { x = 244.5, y = -11023.5 },
                { x = 374.5, y = -10702 },
                { x = 269, y = -10336 },
                { x = 193.5, y = -10318 },
            },
            RaidIcon = { { npcID = 271866, questID = 98372 } },
            IsQuestNotOnQuest = 98372,
            IsQuestUncompleted = 98372,
            Not = { ItemCount = { itemID = 280612, count = 1, includeBank = true } },
            Zone = 1431,
        },
        {
            Done = { 98372 },
            NoArrow = true,
            RaidIcon = { { npcID = 271866, questID = 98372 } },
            IsQuestOnQuest = 98372,
        },
        { RouteCompleted = true },
    },
}

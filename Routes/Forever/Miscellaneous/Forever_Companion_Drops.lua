local L = LibStub("AceLocale-3.0"):GetLocale("APR")

local companions = {
    {
        key = "Forever-Pet-Baby-Crocolisk",
        location = STORMWIND or L["Elwynn Forest"],
        faction = "Alliance",
        level = 50,
        itemID = 282047,
        spellID = 1312880,
        Coord = { x = 487.5, y = -8783.5, z = 85.9 },
        Range = 30,
        MapMarkers = {
            { x = 486.5, y = -8560.5 },
        },
        RaidIcon = { { npcID = 3581 } },
        Note = { "LONG_RESPAWN_TIMER_SKIP_STEP_CANNOT_FIND" },
        Zone = 1453,
    },
    {
        key = "Forever-Pet-Minfernal",
        location = L["Felwood"],
        level = 56,
        itemID = 284214,
        spellID = 1315451,
        Coord = { x = -837.5, y = 5546.5, z = 357 },
        Range = 30,
        RaidIcon = { { npcID = 7137 } },
        Note = { "FOREVER_RIVERGLADES_ELITE_GROUP_ADVICE", "LONG_RESPAWN_TIMER_SKIP_STEP_CANNOT_FIND" },
        Zone = 1448,
    },
    {
        key = "Forever-Pet-Spawn-of-Grubthor",
        location = L["Silithus"],
        level = 58,
        itemID = 286604,
        spellID = 1320758,
        Coord = { x = 990, y = -7835, z = 5.5 },
        Range = 35,
        RaidIcon = { { npcID = 14477 } },
        Note = { "AVOID_NEARBY_ELITE_ENEMIES", "LONG_RESPAWN_TIMER_SKIP_STEP_CANNOT_FIND" },
        Zone = 1451,
    },
    {
        key = "Forever-Pet-Tiny-Azure-Whelpling",
        location = L["Winterspring"],
        level = 54,
        itemID = 268503,
        spellID = 10696,
        Coord = { x = -4417, y = 6084.5, z = 692.9 },
        Range = 25,
        MapMarkers = {
            { x = -4449.5, y = 5953 },
            { x = -4504, y = 6137.5 },
            { x = -4588, y = 6164.5 },
            { x = -4637, y = 6130.5 },
            { x = -4711, y = 6105.5 },
        },
        RaidIcon = { { npcID = 10659 }, { npcID = 10660 } },
        Note = { "AVOID_NEARBY_ELITE_ENEMIES" },
        Zone = 1452,
    },
}

-- A banked drop can be retrieved without returning to a rare spawn.
for _, pet in ipairs(companions) do
    local carried = { ItemCount = { itemID = pet.itemID, count = 1, includeBank = false } }
    APR.RouteQuestStepList[pet.key] = {
        label = L["Pet"] .. " - " .. pet.location,
        expansion = APR.EXPANSIONS.Forever,
        gameVersion = APR.GAME_VERSIONS.Forever,
        category = APR.CATEGORIES.Pet,
        mapID = pet.Zone,
        levelRange = { min = pet.level },
        autoStartOnMap = false,
        conditions = { Faction = pet.faction, DontHaveSpell = pet.spellID },
        steps = {
            {
                LootItems = { { itemID = pet.itemID, quantity = 1, includeBank = true } },
                Note = pet.Note,
                Coord = pet.Coord,
                Range = pet.Range,
                MapMarkers = pet.MapMarkers,
                RaidIcon = pet.RaidIcon,
                DontHaveSpell = pet.spellID,
                Not = { Collection = { itemID = pet.itemID } },
                Zone = pet.Zone,
            },
            {
                BankWithdraw = { items = { pet.itemID } },
                NoArrow = true,
                Collection = { itemID = pet.itemID },
                DontHaveSpell = pet.spellID,
                Not = carried,
            },
            {
                UseItem = { itemID = pet.itemID },
                NoArrow = true,
                DontHaveSpell = pet.spellID,
                ItemCount = carried.ItemCount,
            },
            { RouteCompleted = true },
        },
    }
end

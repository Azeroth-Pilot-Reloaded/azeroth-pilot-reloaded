local L = LibStub("AceLocale-3.0"):GetLocale("APR")

-- Stop at Zoram'gar before the group enters Blackfathom Deeps. The rogue's
-- solo run and the flight to Thunder Bluff belong to the outdoor route.
local ashenvale = {}
local forest = {
    {
        PickUp = { 98251 },
        Coord = { x = -632.7, y = 2311.5 },
        RaidIcon = { { npcID = 267214, questID = 98251 } },
        Zone = 1440,
    },
    {
        Qpart = { [98251] = { 1, 2 } },
        Coord = APR.worldCoordinateConverter:ConvertMapCoordinate(1440, 40.06, 66.16),
        Range = 140,
        Note = { "CARE_URSANGOUS_STRONG_LVL_25_PATROLS_AREA" },
        RaidIcon = {
            { npcID = 3817, questID = 98251, objectiveIndex = 1 },
            { npcID = 3809, questID = 98251, objectiveIndex = 2 },
        },
        IsQuestOnQuest = 98251,
        Zone = 1440,
    },
    {
        Done = { 98251 },
        Coord = { x = -632.7, y = 2311.5 },
        RaidIcon = { { npcID = 267214, questID = 98251 } },
        IsQuestOnQuest = 98251,
        IsQuestReadyForTurnIn = 98251,
        Zone = 1440,
    },
    {
        PickUp = { 98252 },
        Coord = { x = -632.7, y = 2311.5 },
        RaidIcon = { { npcID = 267214, questID = 98252 } },
        IsQuestCompleted = 98251,
        Zone = 1440,
    },
    {
        Qpart = { [98252] = { 1 } },
        Coord = { x = -545.2, y = 2446.6 },
        IsQuestOnQuest = 98252,
        Zone = 1440,
    },
    {
        Done = { 98252 },
        Coord = { x = -545.5, y = 2445.4 },
        RaidIcon = { { npcID = 271181, questID = 98252 } },
        IsQuestOnQuest = 98252,
        IsQuestReadyForTurnIn = 98252,
        Zone = 1440,
    },
}
for _, step in ipairs(APR.RouteQuestStepList["Forever-Horde-Ashenvale"].steps) do
    if step.PickUp and step.PickUp[1] == 6563 then break end
    table.insert(ashenvale, step)
    if step.PickUp and step.PickUp[1] == 23 then
        for _, task in ipairs(forest) do table.insert(ashenvale, task) end
    end
end
table.insert(ashenvale, { RouteCompleted = true })

-- Pick up both Mulgore dungeon quests on the way out of Thunder Bluff.
local stranglethorn = {
    {
        Waypoint = 96774,
        Coord = { x = 377.7, y = -592.8 },
        Range = 80,
        OnlyInZones = { 1412, 1456 },
        AnyOf = {
            { IsQuestNotOnQuest = 96774, IsQuestUncompleted = 96774 },
            { IsQuestNotOnQuest = 97196, IsQuestUncompleted = 97196 },
        },
        Zone = 1412,
    },
    {
        PickUp = { 96774 },
        Coord = { x = 480, y = -581 },
        RaidIcon = { { npcID = 264074, questID = 96774 } },
        OnlyInZones = { 1412, 1456 },
        Zone = 1412,
    },
    {
        PickUp = { 97196 },
        Coord = { x = 352.7, y = -675.9 },
        RaidIcon = { { npcID = 264078, questID = 97196 } },
        OnlyInZones = { 1412, 1456 },
        Zone = 1412,
    },
}
for _, step in ipairs(APR.RouteQuestStepList["Forever-Horde-Stranglethorn-Vale-First-Visit"].steps) do
    table.insert(stranglethorn, step)
end

-- Follow the usual Revantusk circuit, with a party for the Jintha'Alor climb.
-- Join on quest actions so outdoor waypoints can move without shifting the detour.
local hinterlands = {}
local village = {
    {
        PickUp = { 7861, 7862 },
        Coord = { x = -4619.58, y = -560.74 },
        Zone = 1425,
    },
    {
        PickUp = { 7849 },
        Coord = { x = -4620.35, y = -573.83 },
        RaidIcon = { { npcID = 14741, questID = 7849 } },
        Zone = 1425,
    },
    {
        PickUp = { 7845, 7850 },
        Coord = { x = -4585.7, y = -616.7 },
        Zone = 1425,
    },
}
local climb = {
    {
        Qpart = { [7849] = { 2 } },
        Coord = { x = -3965.85, y = -466.03 },
        Fillers = { [7850] = { 1 }, [7862] = { 1, 2, 3, 4 } },
        IsQuestOnQuest = 7849,
        Zone = 1425,
    },
    {
        Qpart = { [7849] = { 1 } },
        Coord = { x = -3831.1, y = -199.1 },
        Fillers = { [7850] = { 1 }, [7862] = { 1, 2, 3, 4 } },
        IsQuestOnQuest = 7849,
        Zone = 1425,
    },
    {
        Done = { 7845 },
        Coord = { x = -3869.6, y = -530.2 },
        IsQuestOnQuest = 7845,
        Zone = 1425,
    },
    {
        PickUp = { 7846 },
        Coord = { x = -3869.6, y = -530.2 },
        IsQuestCompleted = 7845,
        Zone = 1425,
    },
    {
        Qpart = { [7861] = { 1 } },
        Coord = { x = -3858.05, y = -540.47 },
        Fillers = { [7861] = { 2 }, [7850] = { 1 } },
        IsQuestOnQuest = 7861,
        Zone = 1425,
    },
    {
        Qpart = { [7846] = { 1 } },
        Coord = { x = -3800.3, y = -761.2 },
        Fillers = { [7861] = { 2 }, [7850] = { 1 } },
        IsQuestOnQuest = 7846,
        Zone = 1425,
    },
    {
        Qpart = { [7861] = { 2 } },
        Coord = { x = -3779.51, y = -740.15 },
        Range = 45,
        IsQuestOnQuest = 7861,
        Zone = 1425,
    },
    {
        Done = { 7846 },
        Coord = { x = -3869.6, y = -530.2 },
        IsQuestReadyForTurnIn = 7846,
        IsQuestOnQuest = 7846,
        Zone = 1425,
    },
    {
        PickUp = { 7847 },
        Coord = { x = -3869.6, y = -530.2 },
        IsQuestCompleted = 7846,
        Zone = 1425,
    },
    {
        Qpart = { [7862] = { 1, 2, 3, 4 } },
        Coord = { x = -3908.1, y = -211.93 },
        Range = 120,
        Fillers = { [7850] = { 1 } },
        IsQuestOnQuest = 7862,
        Zone = 1425,
    },
    {
        Qpart = { [7850] = { 1 } },
        Coord = { x = -4189.15, y = -417.27 },
        Range = 100,
        IsQuestOnQuest = 7850,
        Zone = 1425,
    },
}
local partyQuests = { [7845] = true, [7846] = true, [7849] = true, [7850] = true, [7861] = true, [7862] = true }
-- Keep the timed venom run and the PvP follow-up in the outdoor guide.
local outdoorOnly = { [2934] = true, [2935] = true, [7843] = true }
for _, step in ipairs(APR.RouteQuestStepList["Forever-Horde-The-Hinterlands"].steps) do
    if step.PickUp and step.PickUp[1] == 7828 then
        for _, pickup in ipairs(village) do table.insert(hinterlands, pickup) end
    elseif step.Done and step.Done[1] == 2742 then
        for _, objective in ipairs(climb) do table.insert(hinterlands, objective) end
    elseif step.Done and step.Done[1] == 7828 then
        table.insert(hinterlands, {
            Done = { 7849 },
            Coord = { x = -4622.66, y = -574.6 },
            RaidIcon = { { npcID = 14741, questID = 7849 } },
            IsQuestOnQuest = 7849,
            IsQuestReadyForTurnIn = 7849,
            Zone = 1425,
        })
    elseif step.Done and step.Done[1] == 7842 then
        for _, quest in ipairs({ 7847, 7850, 7861, 7862 }) do
            table.insert(hinterlands, {
                Done = { quest },
                Coord = { x = -4585.7, y = -616.95 },
                IsQuestOnQuest = quest,
                IsQuestReadyForTurnIn = quest,
                Zone = 1425,
            })
        end
    end

    -- Keep unfinished group quests and take the short stop at the Tanaris ruins.
    if step.UseFlightPath == 3123 then
        table.insert(hinterlands, {
            Done = { 3380 },
            Coord = APR.worldCoordinateConverter:ConvertMapCoordinate(1446, 52.7, 45.92),
            IsQuestOnQuest = 3380,
            IsQuestReadyForTurnIn = 3380,
            Zone = 1446,
        })
        table.insert(hinterlands, {
            PickUp = { 3444 },
            Coord = APR.worldCoordinateConverter:ConvertMapCoordinate(1446, 52.7, 45.92),
            IsQuestCompleted = 3380,
            Zone = 1446,
        })
        table.insert(hinterlands, step)
        table.insert(hinterlands, {
            Done = { 3123 },
            Coord = APR.worldCoordinateConverter:ConvertMapCoordinate(1444, 74.5, 43.4),
            RaidIcon = { { npcID = 8115, questID = 3123 } },
            IsQuestOnQuest = 3123,
            IsQuestReadyForTurnIn = 3123,
            Zone = 1444,
        })
    elseif step.Waypoint == 2934 then
        -- The pass still leads to the Tarren Mill flight master for Undercity.
        table.insert(hinterlands, {
            Waypoint = 2995,
            Coord = step.Coord,
            Range = step.Range,
            ZoneStepTrigger = step.ZoneStepTrigger,
            Zone = step.Zone,
            SkipInZones = { 1458 },
            AnyOf = { { ClassNot = "MAGE" }, { DontHaveSpell = 3563 }, { Not = { ItemCount = { itemID = 17031, count = 1 } } } },
        })
    elseif not (step.PickUp and outdoorOnly[step.PickUp[1]])
        and not (step.Done and outdoorOnly[step.Done[1]])
        and not (step.Qpart and (step.Qpart[7843] or step.Qpart[2934]))
        and not outdoorOnly[step.Waypoint]
        and not (step.LeaveQuests and (partyQuests[step.LeaveQuests[1]] or outdoorOnly[step.LeaveQuests[1]])) then
        table.insert(hinterlands, step)
    end
end

-- Sail from Ratchet after Alcaz instead of coming up through Stonard.
local gorge = {
    {
        PickUp = { 4502 },
        Coord = { x = -3710.42, y = -1002.17 },
        RaidIcon = { { npcID = 8496, questID = 4502 } },
        SkipInZones = { 1434, 1418, 1427, 1428 },
        Zone = 1413,
    },
    {
        Qpart = { [3444] = { 1 } },
        Coord = { x = -3710.42, y = -995.41 },
        Note = { "LOOT_MARVON_CHEST_OUTSIDE_BUILDING_STONE_CIRCLE" },
        IsQuestOnQuest = 3444,
        SkipInZones = { 1434, 1418, 1427, 1428 },
        Zone = 1413,
    },
    {
        Boat = true,
        Coord = { x = -3836.07, y = -999.47 },
        ZoneStepTrigger = APR.worldCoordinateConverter:ConvertMapTrigger(1434, 25.92, 73.15, 20),
        Range = 5,
        OnlyInZones = { 1413 },
        Zone = 1413,
    },
}
for _, quest in ipairs({ 648, 836, 2767 }) do
    table.insert(gorge, {
        Done = { quest },
        Coord = { x = 408.56, y = -14414.68 },
        IsQuestOnQuest = quest,
        IsQuestReadyForTurnIn = quest,
        OnlyInZones = { 1434 },
        Zone = 1434,
    })
end
table.insert(gorge, {
    PickUp = { 3721 },
    Coord = { x = 408.56, y = -14414.68 },
    IsQuestsCompleted = { 648, 836, 2767 },
    OnlyInZones = { 1434 },
    Zone = 1434,
})
for _, handoff in ipairs({
    { 3721, 408.56, -14414.68 },
    { 2874, 453.23, -14448.71 },
    { 580, 491.51, -14465.73 },
    { 1122, 491.51, -14457.22 },
}) do
    table.insert(gorge, {
        Done = { handoff[1] },
        Coord = { x = handoff[2], y = handoff[3] },
        IsQuestOnQuest = handoff[1],
        IsQuestReadyForTurnIn = handoff[1],
        OnlyInZones = { 1434 },
        Zone = 1434,
    })
end
table.insert(gorge, {
    BankWithdraw = { items = { 4306 } },
    Coord = { x = 526.61, y = -14426.16 },
    AllOf = {
        { ItemCount = { itemID = 4306, count = 15, operator = "<", includeBank = false } },
        { ItemCount = { itemID = 4306, count = 15, includeBank = true } },
    },
    IsQuestUncompleted = 4449,
    OnlyInZones = { 1434 },
    Zone = 1434,
})
table.insert(gorge, {
    UseFlightPath = 3441,
    NodeID = 21,
    Coord = { x = 506.19, y = -14448.29 },
    ZoneStepTrigger = { mapID = 1418 },
    OnlyInZones = { 1434 },
    Zone = 1434,
})
for _, step in ipairs(APR.RouteQuestStepList["Forever-Horde-Searing-Gorge"].steps) do
    if step.UseFlightPath ~= 3441 or step.NodeID ~= 21 then table.insert(gorge, step) end
end

-- The dungeon route reaches the crater for the first time at level 54.
-- Walk down from Tanaris, unlock the refuge, then finish the northern loop.
local crater = {}
for _, step in ipairs(APR.RouteQuestStepList["Forever-Horde-Un-Goro-Crater"].steps) do
    if step.UseFlightPath == 4289 then
        local entering = false
        for _, task in ipairs(APR.RouteQuestStepList["Forever-Horde-Feralas-Second-Visit"].steps) do
            if task.Waypoint == 3844 then entering = true end
            if entering and not task.DestroyItems then table.insert(crater, task) end
            if task.GetFP == 79 then break end
        end
    elseif step.RouteCompleted then
        -- Ratchet hand-ins and the Azshara handoff precede Blackrock Depths.
        for _, task in ipairs(APR.RouteQuestStepList["Forever-Horde-Felwood-Winterspring"].steps) do
            if task.UseFlightPath == 5159 then break end
            if not (task.PickUp and task.PickUp[1] == 5159) then table.insert(crater, task) end
        end
        table.insert(crater, step)
    else
        table.insert(crater, step)
    end
end

local variants = {
    {
        source = "Ashenvale",
        steps = ashenvale,
        index = 8,
        minLevel = 26,
        maxLevel = 27,
        nextRoute = "Forever-Shared-Dungeons-Blackfathom-Deeps",
    },
    {
        source = "Stranglethorn-Vale-First-Visit",
        steps = stranglethorn,
        index = 13,
        minLevel = 35,
        maxLevel = 37,
        nextRoute = "Forever-Horde-Swamp-of-Sorrows-First-Visit",
    },
    {
        source = "The-Hinterlands",
        steps = hinterlands,
        index = 25,
        minLevel = 49,
        maxLevel = 50,
        nextRoute = "Forever-Shared-Dungeons-Maraudon",
    },
    {
        source = "Searing-Gorge",
        steps = gorge,
        index = 28,
        minLevel = 52,
        maxLevel = 53,
        nextRoute = "Forever-Horde-Azshara",
    },
    {
        source = "Un-Goro-Crater",
        steps = crater,
        index = 31,
        minLevel = 54,
        maxLevel = 55,
        nextRoute = "Forever-Shared-Dungeons-Blackrock-Depths",
    },
}

-- Give each route independent mutable shopping, objective and progress data.
for _, variant in ipairs(variants) do
    local outdoor = APR.RouteQuestStepList["Forever-Horde-" .. variant.source]
    local steps, parallel = {}, {}
    local copies = { { variant.steps, steps }, { outdoor.parallelSteps, parallel } }
    for _, copy in ipairs(copies) do
        for key, value in pairs(copy[1]) do
            if type(value) == "table" then
                copy[2][key] = {}
                table.insert(copies, { value, copy[2][key] })
            else
                copy[2][key] = value
            end
        end
    end
    for index, step in ipairs(steps) do step._index = index end
    APR.RouteQuestStepList["Forever-Horde-Dungeons-" .. variant.source] = {
        label = outdoor.label .. " - " .. L["DUNGEON"],
        levelRange = { min = variant.minLevel, max = variant.maxLevel },
        expansion = APR.EXPANSIONS.Forever,
        gameVersion = APR.GAME_VERSIONS.Forever,
        category = APR.CATEGORIES.Dungeons,
        mapID = outdoor.mapID,
        conditions = { MinLevel = variant.minLevel, Faction = "Horde" },
        nextRoute = { variant.nextRoute },
        prefab = { [APR.PREFAB_TYPES.Dungeons] = { index = variant.index } },
        parallelSteps = parallel,
        steps = steps,
    }
end

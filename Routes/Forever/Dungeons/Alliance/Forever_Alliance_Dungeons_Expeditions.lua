local L = LibStub("AceLocale-3.0"):GetLocale("APR")
local routes = APR.RouteQuestStepList
local prefix = "Forever-Alliance-Dungeons-"
local instance = "Forever-Shared-Dungeons-"

-- Take the same route through Tanaris, the Hinterlands and Un'Goro. Save the
-- crossing to Booty Bay for the return from Maraudon. Skip deliveries to the
-- Blasted Lands, Donova and Feralas that the group will not turn in.
local tanaris, stranglethorn = {}, {}
for _, step in ipairs(routes["Forever-Alliance-Tanaris-Second-Visit"].steps) do
    local pickup = step.PickUp and step.PickUp[1]
    if step.UseFlightPath == 2874 and step.NodeID == 80 then
        tanaris[#tanaris + 1] = {
            UseFlightPath = 7028,
            NodeID = 37,
            Coord = step.Coord,
            OnlyInZones = { step.Zone },
            ZoneStepTrigger = { mapID = 1443 },
            Zone = step.Zone,
        }
    elseif step.Boat and step.Zone == 1413 then
        stranglethorn[#stranglethorn + 1] = {
            UseFlightPath = 2874,
            Coord = { x = 1326.33, y = 136.4 },
            NodeID = 80,
            OnlyInZones = { 1443 },
            ZoneStepTrigger = { mapID = 1413 },
            Zone = 1443,
        }
        stranglethorn[#stranglethorn + 1] = {
            Boat = true,
            Coord = step.Coord,
            Range = step.Range,
            ZoneStepTrigger = step.ZoneStepTrigger,
            OnlyInZones = { 1413 },
            Zone = 1413,
        }
    elseif not step.RouteCompleted and step.UseFlightPath ~= 96797 and pickup ~= 96797
        and pickup ~= 3908 and pickup ~= 4142 then
        tanaris[#tanaris + 1] = step
    end
end
for _, step in ipairs(routes["Forever-Alliance-Stranglethorn-Vale-Third-Visit"].steps) do
    if not step.RouteCompleted then stranglethorn[#stranglethorn + 1] = step end
end

-- Resume the shaman's Temple chain only with a ready or completed prerequisite.
local spiritTotem = {
    {
        Done = { 8410 },
        Coord = { x = -1470.67, y = 250.83 },
        RaidIcon = { { npcID = 6176, questID = 8410 } },
        Class = "SHAMAN",
        MinLevel = 50,
        IsQuestOnQuest = 8410,
        IsQuestReadyForTurnIn = 8410,
        Zone = 1416,
    },
    {
        Done = { 8411 },
        Coord = { x = -1470.67, y = 250.83 },
        RaidIcon = { { npcID = 6176, questID = 8411 } },
        Class = "SHAMAN",
        MinLevel = 50,
        IsQuestOnQuest = 8411,
        IsQuestReadyForTurnIn = 8411,
        Zone = 1416,
    },
    {
        PickUp = { 8412 },
        Coord = { x = -1470.67, y = 250.83 },
        RaidIcon = { { npcID = 6176, questID = 8412 } },
        Class = "SHAMAN",
        MinLevel = 50,
        AnyOf = { { IsQuestCompleted = 8410 }, { IsQuestCompleted = 8411 } },
        IsQuestNotOnQuest = 8412,
        IsQuestUncompleted = 8412,
        Zone = 1416,
    },
    {
        Qpart = { [8412] = { 1, 2 } },
        Coord = { x = -1045.33, y = 1595.07 },
        Range = 50,
        RaidIcon = {
            { npcID = 1809, questID = 8412, objectiveIndex = 1 },
            { npcID = 1822, questID = 8412, objectiveIndex = 1 },
            { npcID = 1815, questID = 8412, objectiveIndex = 2 },
            { npcID = 1809, questID = 8412, objectiveIndex = 2 },
        },
        Class = "SHAMAN",
        MinLevel = 50,
        IsQuestOnQuest = 8412,
        Zone = 1422,
    },
    {
        Done = { 8412 },
        Coord = { x = -1470.67, y = 250.83 },
        RaidIcon = { { npcID = 6176, questID = 8412 } },
        Class = "SHAMAN",
        MinLevel = 50,
        IsQuestOnQuest = 8412,
        IsQuestReadyForTurnIn = 8412,
        Zone = 1416,
    },
    {
        PickUp = { 8413 },
        Coord = { x = -1470.67, y = 250.83 },
        RaidIcon = { { npcID = 6176, questID = 8413 } },
        Class = "SHAMAN",
        MinLevel = 50,
        IsQuestCompleted = 8412,
        IsQuestNotOnQuest = 8413,
        IsQuestUncompleted = 8413,
        Zone = 1416,
    },
}
local chillwind = {}
for _, step in ipairs(routes["Forever-Alliance-Western-Plaguelands"].steps) do
    if step.PickUp and step.PickUp[1] == 5092 then
        for _, objective in ipairs(spiritTotem) do chillwind[#chillwind + 1] = objective end
    end
    if not step.RouteCompleted then chillwind[#chillwind + 1] = step end
end

-- Stop at the Felwood side of Timbermaw Hold. Return south for the quest
-- hand-ins instead of crossing to Everlook or flying back to Feralas.
local felwood, azshara, ungoro = {}, {}, {}
for _, step in ipairs(routes["Forever-Alliance-Felwood"].steps) do
    if step.UseHS == 4441 then break end
    local pickup = step.PickUp and step.PickUp[1]
    if step.Zone ~= 1452 and step.Waypoint ~= 3908 and step.Waypoint ~= 4441 and not step.RouteCompleted
        and step.IsQuestUncompleted ~= 2943 and pickup ~= 2943 and pickup ~= 978 and step.IsQuestUncompleted ~= 978 then
        felwood[#felwood + 1] = step
    end
end

-- The group does not collect feathers or visit Starfall before Hyjal. Keep
-- turn-ins for players who already picked up the quests independently.
for _, step in ipairs(routes["Forever-Alliance-Un-Goro-Crater"].steps) do
    local pickup = step.PickUp and step.PickUp[1]
    if pickup ~= 978 and pickup ~= 980 and pickup ~= 5250 and step.Waypoint ~= 5250 and not step.RouteCompleted then
        ungoro[#ungoro + 1] = step
    end
end

-- Meet the group at Alcaz after banking in Ratchet. Save Gadgetzan for Un'Goro.
for _, step in ipairs(routes["Forever-Alliance-Azshara"].steps) do
    if step.UseFlightPath and step.Zone == 1413 and step.NodeID == 39 then break end
    if not step.RouteCompleted then azshara[#azshara + 1] = step end
end

-- Complete the return to Azshara and the two Jaedenar visits. Use the same
-- quest instructions as the solo route and leave the Winterfall chain for later.
local felwoodReturn, north = {}, {}
local azsharaReturn = routes["Forever-Alliance-Azshara-II"]
if azsharaReturn then
    for _, step in ipairs(azsharaReturn.steps) do
        if not step.RouteCompleted then felwoodReturn[#felwoodReturn + 1] = step end
    end
end
local jaedenar = true
for _, step in ipairs(routes["Forever-Alliance-Felwood-Winterspring"].steps) do
    local pickup, done = step.PickUp and step.PickUp[1], step.Done and step.Done[1]
    if step.Waypoint == 8461 then jaedenar = false end
    if done == 5165 then jaedenar = true end
    if step.Waypoint == 8461 or pickup == 8461 or done == 8461 or (step.Qpart and step.Qpart[8461]) then
        north[#north + 1] = step
    elseif jaedenar and step.Zone ~= 1452 and not step.RouteCompleted
        and pickup ~= 4084 and pickup ~= 5249 and done ~= 3942 then
        felwoodReturn[#felwoodReturn + 1] = step
    end
    if done == 5385 then jaedenar = false end
end
for _, step in ipairs(north) do felwoodReturn[#felwoodReturn + 1] = step end

-- Keep the cauldrons and the lumber mill together. The only eastern excursion
-- is Flint's investigation. Rejoin Chillwind Camp for the final reports.
local west, mill, lastCauldron, east, reports = {}, {}, {}, {}, {}
local segment = west
for _, step in ipairs(routes["Forever-Alliance-Eastern-Plaguelands"].steps) do
    local pickup, done = step.PickUp and step.PickUp[1], step.Done and step.Done[1]
    if pickup == 4985 then segment = nil end
    if step.Waypoint == 6004 then segment = mill end
    if step.Qpart and step.Qpart[6185] then
        east[#east + 1] = step
    elseif done == 5223 or pickup == 5225 or (step.Qpart and step.Qpart[5225]) or done == 5225 or pickup == 5226 then
        lastCauldron[#lastCauldron + 1] = step
    elseif done == 6185 or pickup == 6186 or done == 5226 or pickup == 5237 or done == 5237 then
        reports[#reports + 1] = step
    elseif segment and not step.RouteCompleted and step.Zone ~= 1423
        and pickup ~= 5903 and pickup ~= 5142 and step.Waypoint ~= 5142
        and not step.LeaveQuests and not (step.Qpart and step.Qpart[5168]) then
        segment[#segment + 1] = step
    end
    if done == 6025 then segment = nil end
end
for _, section in ipairs({ mill, lastCauldron, east, reports }) do
    for _, step in ipairs(section) do west[#west + 1] = step end
end

local chapters = {
    { key = "Feralas", source = "Feralas-First-Visit", index = 26, min = 46, max = 48, next = instance .. "Zul-Farrak" },
    { key = "Tanaris", source = "Tanaris-Second-Visit", index = 27, min = 48, max = 50, next = instance .. "Maraudon", steps = tanaris },
    { key = "Stranglethorn-Vale", source = "Stranglethorn-Vale-Third-Visit", index = 28.5, min = 51, max = 51, next = prefix .. "Searing-Gorge", steps = stranglethorn },
    { key = "Searing-Gorge", source = "Searing-Gorge", index = 29, min = 51, max = 52, next = prefix .. "Western-Plaguelands" },
    { key = "Western-Plaguelands", source = "Western-Plaguelands", index = 31, min = 52, max = 52, next = prefix .. "Felwood", steps = chillwind },
    { key = "Felwood", source = "Felwood", index = 32, min = 52, max = 53, next = prefix .. "Azshara", steps = felwood },
    { key = "Azshara", source = "Azshara", index = 34, min = 53, max = 54, next = instance .. "Alcaz-Prison", steps = azshara },
    { key = "Un-Goro-Crater", source = "Un-Goro-Crater", index = 35, min = 54, max = 55, next = prefix .. "Felwood-II", steps = ungoro },
    {
        key = "Felwood-II", source = "Felwood-Winterspring", index = 36, min = 55, max = 56,
        next = instance .. "Sunken-Temple", steps = felwoodReturn, label = L["Felwood"] .. " II",
    },
    { key = "Burning-Steppes", source = "Burning-Steppes", index = 37, min = 56, max = 57, next = instance .. "Blackrock-Depths" },
    {
        key = "Western-Plaguelands-II", source = "Eastern-Plaguelands", index = 38, min = 56, max = 57,
        next = "Forever-Shared-Mount-Hyjal", steps = west, mapID = 1422, label = L["Western Plaguelands"] .. " II",
    },
    {
        key = "Western-Plaguelands-II", source = "Eastern-Plaguelands", index = 37.8, min = 56, max = 57,
        next = "Forever-Shared-Mount-Hyjal", steps = west, mapID = 1422, label = L["Western Plaguelands"] .. " II",
        leveling = true,
    },
}

for _, chapter in ipairs(chapters) do
    local base = routes["Forever-Alliance-" .. chapter.source]
    -- Every route owns its mutable steps, including parallel objectives.
    local source = { steps = chapter.steps or base.steps, parallelSteps = base.parallelSteps }
    local copy = {}
    local queue = { { source, copy } }
    for _, pair in ipairs(queue) do
        for key, value in pairs(pair[1]) do
            if type(value) == "table" then
                pair[2][key] = {}
                queue[#queue + 1] = { value, pair[2][key] }
            else
                pair[2][key] = value
            end
        end
    end
    if chapter.steps then copy.steps[#copy.steps + 1] = { RouteCompleted = true } end
    for index, step in ipairs(copy.steps) do
        step._index = index
        if chapter.key == "Western-Plaguelands-II" and step.Qpart and step.Qpart[6185] then
            step.Fillers = nil
        elseif chapter.key == "Felwood-II" and step.Fillers and step.Fillers[4084] then
            local fillers
            for questID, objectives in pairs(step.Fillers) do
                if questID ~= 4084 then
                    fillers = fillers or {}
                    fillers[questID] = objectives
                end
            end
            step.Fillers = fillers
        end
    end
    local routePrefix = chapter.leveling and "Forever-Alliance-" or prefix
    routes[routePrefix .. chapter.key] = {
        label = chapter.leveling and chapter.label or (chapter.label or base.label) .. " - " .. APR.CATEGORIES.Dungeons,
        expansion = APR.EXPANSIONS.Forever,
        gameVersion = APR.GAME_VERSIONS.Forever,
        category = chapter.leveling and APR.CATEGORIES.Leveling or APR.CATEGORIES.Dungeons,
        mapID = chapter.mapID or base.mapID,
        autoStartOnMap = false,
        levelRange = { min = chapter.min, max = chapter.max },
        conditions = { Faction = "Alliance", MinLevel = chapter.min },
        prefab = chapter.leveling and {
            [APR.PREFAB_TYPES.Speedrun] = { index = chapter.index },
            [APR.PREFAB_TYPES.Leveling] = { index = chapter.index },
        } or { [APR.PREFAB_TYPES.Dungeons] = { index = chapter.index } },
        nextRoute = { chapter.next },
        parallelSteps = copy.parallelSteps,
        steps = copy.steps,
    }
end

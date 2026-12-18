local stables = {
    {
        race = "Human", faction = "Alliance", zone = 1429,
        trainer = { id = 4732, x = -1391, y = -9441 },
        vendor = { id = 384, x = -1385.5, y = -9455.5 },
        apprentice = { lesson = 97170, choice = 97045, inspect = { x = -1391, y = -9441 }, mounts = { 267678, 267674, 267677 } },
        journeyman = { lesson = 99206, choice = 99213, inspect = { x = -1408, y = -9442 }, mounts = { 276785, 276786, 276787 } },
    },
    {
        race = "Dwarf", faction = "Alliance", zone = 1426,
        trainer = { id = 4772, x = -1347, y = -5522 },
        vendor = { id = 1261, x = -1324, y = -5537 },
        apprentice = { lesson = 97018, choice = 97017, inspect = { x = -1354, y = -5527 }, mounts = { 267474, 267473, 267475 } },
        journeyman = { lesson = 99209, choice = 99210, inspect = { x = -1359, y = -5532 }, mounts = { 276737, 276779, 276783 } },
    },
    {
        race = "Gnome", faction = "Alliance", zone = 1426,
        trainer = { id = 7954, x = -618.5, y = -5457.5 },
        vendor = { id = 7955, x = -617.5, y = -5451.5 },
        apprentice = { lesson = 97188, choice = 97046, mounts = { 267688, 267684, 267687, 267683 } },
        journeyman = { lesson = 99207, choice = 99212, mounts = { 276734, 276735, 276736 } },
    },
    {
        race = "NightElf", faction = "Alliance", zone = 1457,
        trainer = { id = 4753, x = 2529, y = 10126.5 },
        vendor = { id = 4730, x = 2533, y = 10130 },
        apprentice = { lesson = 97074, choice = 95511, mounts = { 261529, 261578, 261579, 265472 } },
        journeyman = { lesson = 99205, choice = 99214, mounts = { 276730, 276731, 276732 } },
    },
    {
        race = "Orc", faction = "Horde", zone = 1454,
        trainer = { id = 4752, x = -4654, y = 2151.5 },
        vendor = { id = 3362, x = -4653.5, y = 2159.5 },
        apprentice = { lesson = 97194, choice = 96994, mounts = { 267299, 267300, 267301, 267302 } },
        journeyman = { lesson = 99204, choice = 99215, mounts = { 276833, 276805, 276832 } },
    },
    {
        race = "Troll", faction = "Horde", zone = 1411,
        trainer = { id = 7953, x = -4885.5, y = -852.5 },
        vendor = { id = 7952, x = -4883, y = -858.5 },
        apprentice = { lesson = 97200, choice = 96989, mounts = { 267291, 267297, 267298 } },
        journeyman = { lesson = 99201, choice = 99218, mounts = { 276803, 276800, 276801 } },
    },
    {
        race = "Tauren", faction = "Horde", zone = 1412,
        trainer = { id = 3690, x = -400.5, y = -2275.5 },
        vendor = { id = 3685, x = -392, y = -2280 },
        apprentice = { lesson = 97204, choice = 96982, inspect = { x = -404, y = -2276 }, mounts = { 267226, 267227, 267216 } },
        journeyman = { lesson = 99202, choice = 99217, mounts = { 276877, 276876, 276879 } },
    },
    {
        race = "Scourge", faction = "Horde", zone = 1420,
        trainer = { id = 4773, x = 318.5, y = 2254 },
        vendor = { id = 4731, x = 328, y = 2250.5 },
        apprentice = { lesson = 97203, choice = 96997, mounts = { 267357, 267364, 267358, 267354 } },
        journeyman = { lesson = 99208, choice = 99211, mounts = { 276793, 276797, 276796 } },
    },
    {
        race = "Skyborne", zone = 2521,
        trainer = { id = 265756, x = 1237, y = 1940.5 },
        apprentice = { lesson = 97205, choice = 96996, inspect = { x = 1246, y = 1940 }, mounts = { 267304, 267305, 267306 } },
        journeyman = { lesson = 99203, choice = 99216, inspect = { x = 1223, y = 1966 }, mounts = { 265762, 265761, 265760 } },
    },
}

local classMounts = { "PALADIN", "WARLOCK" }
local allianceTrainers = { Human = 72, Dwarf = 47, Gnome = 54, NightElf = 69, Skyborne = 2779 }
local menethil, ironforge = {}, {}
for _, tier in ipairs({
    { key = "apprentice", label = MOUNTS .. " - I", level = 40 },
    { key = "journeyman", label = MOUNTS .. " - II", level = 60 },
}) do
    local steps, eligible = {}, {}
    for _, stable in ipairs(stables) do
        local riding = stable[tier.key]
        local lesson, choice = riding.lesson, riding.choice
        local trainer, vendor = stable.trainer, stable.vendor or stable.trainer
        -- Class mount quests grant riding. Resume at the vendor when the lesson has credit.
        eligible[#eligible + 1] = {
            Race = stable.race,
            Faction = stable.faction,
            IsQuestUncompleted = choice,
            AnyOf = {
                { ClassNot = classMounts },
                { IsQuestReadyForTurnIn = lesson },
                { IsQuestCompleted = lesson },
                { IsQuestOnQuest = choice },
            },
        }

        local objectives, targets = {}, {}
        for index, npcID in ipairs(riding.mounts) do
            objectives[index] = index
            targets[index] = { npcID = npcID, questID = choice, objectiveIndex = index }
        end
        local stableSteps = {
            { PickUp = { lesson }, ClassNot = classMounts, IsQuestNotOnQuest = choice },
            -- The player confirms the training cost, including reputation discounts.
            { Qpart = { [lesson] = { 1 } }, ClassNot = classMounts, IsQuestOnQuest = lesson },
            { Done = { lesson }, IsQuestOnQuest = lesson, IsQuestReadyForTurnIn = lesson },
            { PickUp = { choice }, IsQuestCompleted = lesson },
            { Qpart = { [choice] = objectives }, RaidIcon = targets, Coord = riding.inspect, IsQuestOnQuest = choice },
            { Done = { choice }, IsQuestOnQuest = choice, NoAutoTurnIn = true },
        }
        for index, step in ipairs(stableSteps) do
            local npc = index <= 2 and trainer or vendor
            local quest = index <= 3 and lesson or choice
            step.Race = stable.race
            step.Faction = stable.faction
            step.Zone = stable.zone
            step.Coord = step.Coord or { x = npc.x, y = npc.y }
            step.RaidIcon = step.RaidIcon or { { npcID = npc.id, questID = quest } }
            steps[#steps + 1] = step
        end

        -- Offer the first mount during leveling only when training is affordable.
        -- Keep the standalone itinerary available to players resuming either quest.
        local factionID = allianceTrainers[stable.race]
        if tier.key == "apprentice" and factionID then
            local itinerary = stable.race == "NightElf" and menethil or ironforge
            itinerary[#itinerary + 1] = { steps = stableSteps, level = tier.level, factionID = factionID }
        end
    end
    steps[#steps + 1] = { RouteCompleted = true }
    APR.RouteQuestStepList["Forever-Racial-Mounts-" .. tier.key] = {
        label = tier.label,
        expansion = APR.EXPANSIONS.Forever,
        gameVersion = APR.GAME_VERSIONS.Forever,
        category = APR.CATEGORIES.Mount,
        levelRange = { min = tier.level },
        mapID = 0,
        autoStartOnMap = false,
        conditions = { MinLevel = tier.level, AnyOf = eligible },
        steps = steps,
    }
end

-- Offer the night elf route at Menethil's docks in both branches. The other
-- riders can take the detour before flying to Loch Modan from Ironforge.
for _, stop in ipairs({
    { route = "Forever-Alliance-Dustwallow-Marsh", lessons = menethil },
    { route = "Forever-Alliance-Dustwallow-Marsh-Desolace", lessons = menethil },
    { route = "Forever-Alliance-Badlands", lessons = ironforge },
}) do
    local chapter = APR.RouteQuestStepList[stop.route]
    local insertion
    for index, travel in ipairs(chapter and chapter.steps or {}) do
        if (travel.Boat and travel.Zone == 1437) or (travel.UseFlightPath == 707 and travel.NodeID == 8) then
            insertion = index
            break
        end
    end
    if insertion then
        -- Each chapter needs its own mutable steps, independent of the manual guide.
        local lessons = {}
        local queue = { { stop.lessons, lessons } }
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
        for _, lesson in ipairs(lessons) do
            for index, step in ipairs(lesson.steps) do
                step.MinLevel = lesson.level
                step.ClassNot = classMounts
                step.Faction = "Alliance"
                if index <= 2 then
                    step.DontHaveSpell = 33388
                    step.AnyOf = {
                        { Money = { copper = 1000000 } },
                        {
                            Money = { copper = 900000 },
                            ReputationLevel = {
                                factionID = lesson.factionID,
                                level = APR.REPUTATION_STANDING.Honored,
                                type = APR.REPUTATION_TYPE.Standard,
                            },
                        },
                    }
                    step.Note = { "NOT_WANT_CANNOT_SKIP_STEP" }
                end
                if index == 1 then step.NoAutoAccept = true end
                if index == 4 then step.OnlyInZones = { step.Zone } end
                table.insert(chapter.steps, insertion, step)
                insertion = insertion + 1
            end
        end
    end
end

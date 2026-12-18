local map = APR.worldCoordinateConverter

-- In each row, the four exchange quests are in the same order as the four sets
-- of required pieces. The two new faction/class combinations use separate IDs.
local exchanges = {
    { class = "DRUID",   Alliance = { 84147, 84163, 84179, 84195 }, Horde = { 84155, 84171, 84187, 84203 },
      pieces = { { 16714 }, { 16716, 16717 }, { 16715, 16719, 16718 }, { 16720, 16706 } } },
    { class = "HUNTER",  Alliance = { 84148, 84164, 84180, 84196 }, Horde = { 84156, 84172, 84188, 84204 },
      pieces = { { 16681 }, { 16680, 16676 }, { 16675, 16678, 16679 }, { 16677, 16674 } } },
    { class = "MAGE",    Alliance = { 84149, 84165, 84181, 84197 }, Horde = { 84157, 84173, 84189, 84205 },
      pieces = { { 16683 }, { 16685, 16684 }, { 16682, 16687, 16689 }, { 16686, 16688 } } },
    { class = "PALADIN", Alliance = { 84150, 84166, 84182, 84198 }, Horde = { 97411, 97412, 97413, 97414 },
      pieces = { { 16722 }, { 16723, 16724 }, { 16725, 16728, 16729 }, { 16727, 16726 } } },
    { class = "PRIEST",  Alliance = { 84151, 84167, 84183, 84199 }, Horde = { 84158, 84174, 84190, 84206 },
      pieces = { { 16697 }, { 16696, 16692 }, { 16691, 16694, 16695 }, { 16693, 16690 } } },
    { class = "ROGUE",   Alliance = { 84152, 84168, 84184, 84200 }, Horde = { 84159, 84175, 84191, 84207 },
      pieces = { { 16710 }, { 16713, 16712 }, { 16711, 16709, 16708 }, { 16707, 16721 } } },
    { class = "SHAMAN",  Alliance = { 97447, 97448, 97449, 97450 }, Horde = { 84160, 84176, 84192, 84208 },
      pieces = { { 16671 }, { 16673, 16672 }, { 16670, 16668, 16669 }, { 16667, 16666 } } },
    { class = "WARLOCK", Alliance = { 84153, 84169, 84185, 84201 }, Horde = { 84161, 84177, 84193, 84209 },
      pieces = { { 16703 }, { 16702, 16705 }, { 16704, 16699, 16701 }, { 16698, 16700 } } },
    { class = "WARRIOR", Alliance = { 84154, 84170, 84186, 84202 }, Horde = { 84162, 84178, 84194, 84210 },
      pieces = { { 16735 }, { 16736, 16737 }, { 16734, 16732, 16733 }, { 16731, 16730 } } },
}

local gadgetzan = map:ConvertMapCoordinate(1446, 52.47, 27.23)
local mux = { { npcID = 16014 } }
local rod = map:ConvertMapCoordinate(1452, 58.87, 78.40)
local anthion = { x = -3379.5, y = 3367.5 }
local bodley = { x = -1211, y = -7535.5 }
local spirit = { { npcID = 16016 } }
local ghost = { { npcID = 16033 } }
local falrin = { { npcID = 16032 } }
local east = "entrance-9005-from-1444-at-6485-2954"
local north = "entrance-9005-from-1444-at-6282-2446"
local west = "entrance-9005-from-1444-at-5949-2935"
local mainGate = "entrance-9018-from-1423-at-3134-1578"
local serviceGate = "entrance-9018-from-1423-at-4823-2188"

-- Each summon has two different class groups. Keep the two halves independent.
local summons = {
    {
        left = { 8962, 8966, { "WARRIOR", "MAGE" } }, right = { 8986, 8989, { "DRUID", "PALADIN", "SHAMAN" } },
        zone = 1451, coord = map:ConvertMapCoordinate(1451, 54.55, 82.84),
        mobs = { { npcID = 11730 }, { npcID = 11731 }, { npcID = 11732 }, { npcID = 11733 } },
        instance = "INSTANCE_229", brazier = 22049, bosses = { 16080 },
    },
    {
        left = { 8963, 8967, { "DRUID", "WARLOCK" } }, right = { 8985, 8990, { "ROGUE", "WARRIOR" } },
        zone = 1452, coord = map:ConvertMapCoordinate(1452, 58.2, 67.59),
        mobs = { { npcID = 7428 }, { npcID = 7429 } },
        instance = "INSTANCE_429", entrance = east, brazier = 22050, bosses = { 16097 },
    },
    {
        left = { 8964, 8968, { "HUNTER", "ROGUE" } }, right = { 8987, 8991, { "MAGE", "PRIEST" } },
        zone = 1423, coord = { x = -5474.5, y = 1537.5 }, mobs = { { npcID = 9448 } },
        instance = "INSTANCE_329", entrance = mainGate, brazier = 22051, bosses = { 16101, 16102 },
    },
    {
        left = { 8965, 8969, { "PALADIN", "PRIEST", "SHAMAN" } }, right = { 8988, 8992, { "HUNTER", "WARLOCK" } },
        zone = 1424, coord = map:ConvertMapCoordinate(1424, 15.72, 81.41),
        mobs = { { npcID = 7071 }, { npcID = 7075 } },
        instance = "INSTANCE_289", brazier = 22052, bosses = { 16118 },
    },
}

local chapters = {
    { key = "Bracers", slots = WRISTSLOT or "I" },
    { key = "Belt-Gloves", slots = WAISTSLOT and HANDSSLOT and (WAISTSLOT .. " / " .. HANDSSLOT) or "II" },
    { key = "Boots-Legs-Shoulders", slots = FEETSLOT and LEGSSLOT and SHOULDERSLOT and (FEETSLOT .. " / " .. LEGSSLOT .. " / " .. SHOULDERSLOT) or "III" },
    { key = "Helm-Chest", slots = HEADSLOT and CHESTSLOT and (HEADSLOT .. " / " .. CHESTSLOT) or "IV" },
}

-- Each follow-up has one preceding exchange per class. Use these
-- templates for the matching stages in the instance guides as well.
local beforeQuest = {}
local classBranches, summonTrips = {}, {}
local timedRescue, library, westWing, arena = {}, {}, {}, {}

for _, faction in ipairs({ "Alliance", "Horde" }) do
    local alliance = faction == "Alliance"
    local city = alliance and 1455 or 1454
    local home = alliance and { x = -1058, y = -4847 } or { x = -4171, y = 1916 }
    local exchange = { { npcID = alliance and 230319 or 230317 } }
    local vendor = { { npcID = alliance and 16013 or 16012 }, exchange[1] }
    local device = alliance and 8922 or 8923
    local delivery = alliance and 8977 or 8978
    local search = alliance and 8929 or 8930
    local fate = alliance and 8960 or 9032
    local returnHome = alliance and 8997 or 8998
    local prefix = "Forever-" .. faction .. "-Dungeon-Set-2-"

    local distiller = {
        { PickUp = { device }, Coord = home, RaidIcon = vendor, Zone = city },
        { Done = { device }, Coord = gadgetzan, RaidIcon = mux, IsQuestOnQuest = device, Zone = 1446 },
        { PickUp = { 8921 }, Coord = gadgetzan, RaidIcon = mux, IsQuestCompleted = device, Zone = 1446 },
        {
            LootItems = {
                { itemID = 16006, quantity = 1, questID = 8921, includeBank = false },
                { itemID = 16203, quantity = 4, questID = 8921, includeBank = false },
                { itemID = 13423, quantity = 10, questID = 8921, includeBank = false },
            },
            IsQuestOnQuest = 8921, NoArrow = true,
        },
        {
            LootItems = { { itemID = 22338, quantity = 25, questID = 8921, includeBank = false } },
            Coord = map:ConvertMapCoordinate(1428, 55.26, 47.9), Range = 60, IsQuestOnQuest = 8921, Zone = 1428,
        },
        { LootMoney = { copper = 400000, junkOnly = true, includeEquipped = false }, IsQuestOnQuest = 8921, NoArrow = true },
        { Done = { 8921 }, Coord = gadgetzan, RaidIcon = mux, NoAutoTurnIn = true, IsQuestOnQuest = 8921, Zone = 1446 },
        { PickUp = { 8924 }, Coord = gadgetzan, RaidIcon = mux, IsQuestCompleted = 8921, Zone = 1446 },
        {
            UseItem = { itemID = 22320 }, ItemCount = { itemID = 22320, count = 1, includeBank = false },
            IsQuestOnQuest = 8924, Not = { IsQuestReadyForTurnIn = 8924 }, Note = { "OPEN_BAG" }, NoArrow = true,
        },
        {
            LootItems = { { itemID = 9061, quantity = 1, includeBank = false } }, NoArrow = true,
            IsQuestOnQuest = 8924, Not = { IsQuestReadyForTurnIn = 8924 },
        },
        {
            Qpart = { [8924] = { 1 } }, Button = { ["8924-1"] = 21946 },
            Coord = map:ConvertMapCoordinate(1451, 62.8, 53.2), RaidIcon = { { npcID = 12178 }, { npcID = 12179 } },
            IsQuestOnQuest = 8924, Zone = 1451,
        },
        {
            Qpart = { [8924] = { 2 } }, Button = { ["8924-2"] = 21946 },
            Coord = map:ConvertMapCoordinate(1452, 52.9, 42.8), RaidIcon = { { npcID = 7523 }, { npcID = 7524 } },
            IsQuestOnQuest = 8924, Zone = 1452,
        },
        -- Carry the rod back from Winterspring when possible. Leave the expensive purchase manual.
        {
            LootItems = { { itemID = 21939, quantity = 1, includeBank = false } },
            Coord = rod, RaidIcon = { { npcID = 16015 } }, Money = { operator = ">=", copper = 400000 },
            OnlyInZones = { 1452 }, IsQuestOnQuest = 8924, Zone = 1452,
        },
        {
            Qpart = { [8924] = { 3 } }, Button = { ["8924-3"] = 21946 },
            Coord = { x = -4462, y = 1968 }, RaidIcon = { { npcID = 8538 }, { npcID = 8541 } },
            IsQuestOnQuest = 8924, Zone = 1423,
        },
        { Done = { 8924 }, Coord = gadgetzan, RaidIcon = mux, IsQuestOnQuest = 8924, Zone = 1446 },
        { PickUp = { 8925 }, Coord = gadgetzan, RaidIcon = mux, IsQuestCompleted = 8924, Zone = 1446 },
        {
            Qpart = { [8925] = { 1 } }, Coord = { x = -1303.5, y = -8159 },
            RaidIcon = { { npcID = 16043 } }, IsQuestOnQuest = 8925, Zone = 1428,
        },
        { Done = { 8925 }, Coord = gadgetzan, RaidIcon = mux, IsQuestOnQuest = 8925, Zone = 1446 },
        { PickUp = { 8928 }, Coord = gadgetzan, RaidIcon = mux, IsQuestCompleted = 8925, Zone = 1446 },
        {
            LootItems = { { itemID = 21939, quantity = 1, includeBank = false, questID = 8928 } },
            Coord = rod, RaidIcon = { { npcID = 16015 } }, IsQuestOnQuest = 8928, Zone = 1452,
        },
        { Done = { 8928 }, Coord = gadgetzan, RaidIcon = mux, IsQuestOnQuest = 8928, Zone = 1446 },
        { PickUp = { delivery }, Coord = gadgetzan, RaidIcon = mux, IsQuestCompleted = 8928, Zone = 1446 },
        { Done = { delivery }, Coord = home, RaidIcon = vendor, IsQuestOnQuest = delivery, Zone = city },
    }

    local rescue = {
        { PickUp = { search }, Coord = home, RaidIcon = vendor, Zone = city },
        { Done = { search }, Coord = anthion, RaidIcon = spirit, Button = { [tostring(search)] = 22115 }, IsQuestOnQuest = search, Zone = 1423 },
        { PickUp = { 8945 }, Coord = anthion, RaidIcon = spirit, Button = { ["8945"] = 22115 }, IsQuestCompleted = search, Zone = 1423 },
        {
            EnterInstance = { dungeonKey = "INSTANCE_329", entranceID = serviceGate, questID = 8945 },
            Note = { "DUNGEON_GROUP_REQUIRED", "TIMED_QUEST_KEEP_MOVING" }, IsQuestOnQuest = 8945,
            ItemCount = { itemID = 12382, count = 1, includeBank = false },
        },
        {
            EnterInstance = { dungeonKey = "INSTANCE_329", entranceID = mainGate, questID = 8945 },
            Note = { "DUNGEON_GROUP_REQUIRED", "TIMED_QUEST_KEEP_MOVING" }, IsQuestOnQuest = 8945,
            Not = { ItemCount = { itemID = 12382, count = 1, includeBank = false } },
        },
        { Qpart = { [8945] = { 1 } }, Dungeon = "INSTANCE_329", RaidIcon = { { npcID = 10440 } }, IsQuestOnQuest = 8945 },
        { Done = { 8945 }, Dungeon = "INSTANCE_329", RaidIcon = { { npcID = 16031 } }, IsQuestOnQuest = 8945 },
        { PickUp = { 8946 }, Dungeon = "INSTANCE_329", RaidIcon = { { npcID = 16031 } }, IsQuestCompleted = 8945 },
        { LeaveInstance = { dungeonKey = "INSTANCE_329", questID = 8946 }, IsQuestOnQuest = 8946 },
        { Done = { 8946 }, Coord = anthion, RaidIcon = spirit, Button = { ["8946"] = 22115 }, IsQuestOnQuest = 8946, Zone = 1423 },
        { PickUp = { 8947 }, Coord = anthion, RaidIcon = spirit, Button = { ["8947"] = 22115 }, IsQuestCompleted = 8946, Zone = 1423 },
        {
            LootItems = {
                { itemID = 11371, quantity = 3, questID = 8947, includeBank = false },
                { itemID = 12810, quantity = 20, questID = 8947, includeBank = false },
                { itemID = 14342, quantity = 3, questID = 8947, includeBank = false },
                { itemID = 15407, quantity = 4, questID = 8947, includeBank = false },
            },
            IsQuestOnQuest = 8947, NoArrow = true,
        },
        { Done = { 8947 }, Coord = anthion, RaidIcon = spirit, Button = { ["8947"] = 22115 }, IsQuestOnQuest = 8947, Zone = 1423 },
        { PickUp = { 8948 }, Coord = anthion, RaidIcon = spirit, Button = { ["8948"] = 22115 }, IsQuestCompleted = 8947, Zone = 1423 },
        {
            LootItems = {
                { itemID = 20520, quantity = 4, includeBank = false },
                { itemID = 14344, quantity = 8, includeBank = false },
            },
            IsQuestOnQuest = 8948, NoArrow = true,
        },
        {
            EnterInstance = { dungeonKey = "INSTANCE_429", entranceID = north, questID = 8948 },
            Note = { "DUNGEON_GROUP_REQUIRED", "DUNGEON_SHARED_KEY" },
            AnyOf = {
                { IsQuestOnQuest = 8948 }, { IsQuestOnQuest = 8949 },
                { IsQuestCompleted = 8948, IsQuestUncompleted = 8950, Not = { IsQuestOnQuest = 8950 } },
            },
        },
        { Done = { 8948 }, Dungeon = "INSTANCE_429", RaidIcon = falrin, IsQuestOnQuest = 8948 },
        { PickUp = { 8949 }, Dungeon = "INSTANCE_429", RaidIcon = falrin, IsQuestCompleted = 8948 },
        {
            Qpart = { [8949] = { 1 } }, Dungeon = "INSTANCE_429", IsQuestOnQuest = 8949,
            RaidIcon = { { npcID = 11440 }, { npcID = 11441 }, { npcID = 11442 }, { npcID = 11443 } },
        },
        { Done = { 8949 }, Dungeon = "INSTANCE_429", RaidIcon = falrin, IsQuestOnQuest = 8949 },
        { PickUp = { 8950 }, Dungeon = "INSTANCE_429", RaidIcon = falrin, IsQuestCompleted = 8949 },
        {
            LeaveInstance = { dungeonKey = "INSTANCE_429", questID = 8950 }, IsQuestOnQuest = 8950,
            Not = { ItemCount = { itemID = 22224, count = 1, includeBank = false } },
        },
        {
            EnterInstance = { dungeonKey = "INSTANCE_429", entranceID = west, questID = 8950 }, IsQuestOnQuest = 8950,
            Not = { ItemCount = { itemID = 22224, count = 1, includeBank = false } },
        },
        {
            Qpart = { [8950] = { 1 } }, Dungeon = "INSTANCE_429", IsQuestOnQuest = 8950,
            RaidIcon = { { npcID = 11470 }, { npcID = 11471 }, { npcID = 11472 }, { npcID = 11473 }, { npcID = 11475 } },
        },
        {
            LootItems = {
                { itemID = 20520, quantity = 4, questID = 8950, includeBank = false },
                { itemID = 14344, quantity = 8, questID = 8950, includeBank = false },
            },
            IsQuestOnQuest = 8950, NoArrow = true,
        },
        {
            LeaveInstance = { dungeonKey = "INSTANCE_429", questID = 8950 },
            IsQuestOnQuest = 8950, IsQuestReadyForTurnIn = 8950,
        },
        {
            EnterInstance = { dungeonKey = "INSTANCE_429", entranceID = north, questID = 8950 },
            IsQuestOnQuest = 8950, IsQuestReadyForTurnIn = 8950,
        },
        { Done = { 8950 }, Dungeon = "INSTANCE_429", RaidIcon = falrin, IsQuestOnQuest = 8950 },
        { PickUp = { 9015 }, Dungeon = "INSTANCE_429", RaidIcon = falrin, IsQuestCompleted = 8950 },
        { LeaveInstance = { dungeonKey = "INSTANCE_429", questID = 9015 }, IsQuestOnQuest = 9015 },
        {
            EnterInstance = { dungeonKey = "INSTANCE_230", questID = 9015 }, IsQuestOnQuest = 9015,
            Not = { IsQuestReadyForTurnIn = 9015 }, Note = { "DUNGEON_GROUP_REQUIRED" },
        },
        {
            Qpart = { [9015] = { 1, 2 } }, Dungeon = "INSTANCE_230", Button = { ["9015-1"] = 21986 },
            RaidIcon = { { npcID = 16059 } }, IsQuestOnQuest = 9015,
        },
        { LeaveInstance = { dungeonKey = "INSTANCE_230", questID = 9015 }, IsQuestOnQuest = 9015, IsQuestReadyForTurnIn = 9015 },
        { Done = { 9015 }, Coord = anthion, RaidIcon = spirit, Button = { ["9015"] = 22115 }, IsQuestOnQuest = 9015, Zone = 1423 },
    }

    -- Reuse the complete trips in the other dungeon guides. Each segment
    -- ends before the next outdoor hand-in or the next instance visit.
    if alliance then
        local segment
        for _, task in ipairs(rescue) do
            local pickup = task.PickUp and task.PickUp[1]
            if task.Done and (task.Done[1] == 8946 or task.Done[1] == 9015) then segment = nil end
            if task.EnterInstance and task.EnterInstance.questID == 9015 then segment = arena end
            if segment then table.insert(segment, task) end
            if pickup == 8945 then
                segment = timedRescue
            elseif pickup == 8948 then
                segment = library
            elseif pickup == 8950 then
                segment = westWing
            end
        end
    end

    local finale = {
        { PickUp = { fate }, Coord = home, RaidIcon = vendor, Zone = city },
        { Done = { fate }, Coord = bodley, RaidIcon = ghost, Button = { [tostring(fate)] = 22115 }, IsQuestOnQuest = fate, Zone = 1428 },
        { PickUp = { 8961 }, Coord = bodley, RaidIcon = ghost, Button = { ["8961"] = 22115 }, IsQuestCompleted = fate, Zone = 1428 },
        {
            Waypoint = 8961, Coord = { x = -2426.5, y = -8329.2 }, Range = 8, IsQuestOnQuest = 8961, Zone = 1428,
            Not = { ItemCount = { itemID = 279415, count = 1, includeBank = false } },
        },
        {
            Qpart = { [8961] = { 3 } }, Coord = { x = -2392.5, y = -8377 },
            RaidIcon = { { npcID = 270451 } }, Note = { "GROUP", "CLICK_BRAZIER" }, IsQuestOnQuest = 8961, Zone = 1428,
        },
        {
            EnterInstance = { dungeonKey = "INSTANCE_230", questID = 8961 }, IsQuestOnQuest = 8961,
            Not = { ItemCount = { itemID = 21987, count = 1, includeBank = false } }, Note = { "DUNGEON_GROUP_REQUIRED" },
        },
        { Qpart = { [8961] = { 1 } }, Dungeon = "INSTANCE_230", RaidIcon = { { npcID = 9017 } }, IsQuestOnQuest = 8961 },
        { LeaveInstance = { dungeonKey = "INSTANCE_230", questID = 8961 }, IsQuestOnQuest = 8961 },
        {
            EnterInstance = { dungeonKey = "INSTANCE_229", questID = 8961 }, IsQuestOnQuest = 8961,
            Not = { ItemCount = { itemID = 21988, count = 1, includeBank = false } }, Note = { "DUNGEON_GROUP_REQUIRED" },
        },
        { Qpart = { [8961] = { 2 } }, Dungeon = "INSTANCE_229", RaidIcon = { { npcID = 9816 } }, IsQuestOnQuest = 8961 },
        { LeaveInstance = { dungeonKey = "INSTANCE_229", questID = 8961 }, IsQuestOnQuest = 8961 },
        {
            Reputation = { factionID = 529, level = 6, type = APR.REPUTATION_TYPE.Standard },
            IsQuestOnQuest = 8961, Not = { ItemCount = { itemID = 22014, count = 1, includeBank = false } },
            NoArrow = true,
        },
        {
            LootItems = { { itemID = 22014, quantity = 1, includeBank = false, questID = 8961 } },
            Coord = alliance and { x = -1425.5, y = 966.5 } or { x = -5344.5, y = 2251 },
            RaidIcon = { { npcID = alliance and 10857 or 11536 } }, IsQuestOnQuest = 8961, Zone = alliance and 1422 or 1423,
        },
        { Done = { 8961 }, Coord = bodley, RaidIcon = ghost, Button = { ["8961"] = 22115 }, IsQuestOnQuest = 8961, Zone = 1428 },
    }

    for _, half in ipairs({ "left", "right" }) do
        for _, summon in ipairs(summons) do
            local component, fight, classes = summon[half][1], summon[half][2], summon[half][3]
            local targets, objectives = {}, {}
            for index, npc in ipairs(summon.bosses) do
                targets[index] = { npcID = npc, questID = fight, objectiveIndex = index }
                objectives[index] = index
            end
            local piece = #objectives + 1
            objectives[piece] = piece
            local buttons = { [fight .. "-1"] = summon.brazier }
            if half == "right" then
                buttons[fight .. "-" .. piece] = { 21984, 22047, 22046 }
            end
            table.insert(finale, {
                PickUp = { component }, Class = classes, IsQuestCompleted = half == "left" and 8961 or 8970,
                Coord = bodley, RaidIcon = ghost, Button = { [tostring(component)] = 22115 }, Zone = 1428,
            })
            table.insert(finale, {
                Qpart = { [component] = { 1 } }, IsQuestOnQuest = component, Coord = summon.coord,
                RaidIcon = summon.mobs, Note = { "GROUP" }, Zone = summon.zone,
            })
            table.insert(finale, {
                Done = { component }, IsQuestOnQuest = component, Coord = bodley,
                RaidIcon = ghost, Button = { [tostring(component)] = 22115 }, Zone = 1428,
            })
            table.insert(finale, {
                PickUp = { fight }, Class = classes, IsQuestCompleted = component, Coord = bodley,
                RaidIcon = ghost, Button = { [tostring(fight)] = 22115 }, Zone = 1428,
            })
            table.insert(finale, {
                EnterInstance = { dungeonKey = summon.instance, entranceID = summon.entrance, questID = fight },
                IsQuestOnQuest = fight, Not = { IsQuestReadyForTurnIn = fight }, Note = { "DUNGEON_GROUP_REQUIRED" },
            })
            table.insert(finale, {
                Qpart = { [fight] = objectives }, Dungeon = summon.instance, RaidIcon = targets,
                IsQuestOnQuest = fight, Button = buttons,
            })
            table.insert(finale, { LeaveInstance = { dungeonKey = summon.instance, questID = fight }, IsQuestOnQuest = fight, IsQuestReadyForTurnIn = fight })
            -- The summon and the component are class-specific in either faction.
            classBranches[component], classBranches[fight] = classes, classes
            summonTrips[fight] = { finale[#finale - 2], finale[#finale - 1], finale[#finale] }
            table.insert(finale, {
                Done = { fight }, IsQuestOnQuest = fight, Coord = bodley, RaidIcon = ghost,
                Button = { [tostring(fight)] = 22115 }, Zone = 1428,
            })
        end
        if half == "left" then
            table.insert(finale, {
                PickUp = { 8970 }, IsOneOfQuestsCompleted = { 8966, 8967, 8968, 8969 },
                Coord = bodley, RaidIcon = ghost, Button = { ["8970"] = 22115 }, Zone = 1428,
            })
            table.insert(finale, {
                Qpart = { [8970] = { 1 } }, Coord = map:ConvertMapCoordinate(1445, 75.49, 21.75),
                RaidIcon = { { npcID = 4364 }, { npcID = 4366 }, { npcID = 4368 }, { npcID = 4370 }, { npcID = 4371 } },
                IsQuestOnQuest = 8970, Note = { "GROUP" }, Zone = 1445,
            })
            table.insert(finale, { Done = { 8970 }, Coord = bodley, RaidIcon = ghost, Button = { ["8970"] = 22115 }, IsQuestOnQuest = 8970, Zone = 1428 })
        end
    end

    local valthalak = {
        {
            PickUp = { 8994 }, IsOneOfQuestsCompleted = { 8989, 8990, 8991, 8992 },
            Coord = bodley, RaidIcon = ghost, Button = { ["8994"] = 22115 }, Zone = 1428,
        },
        { LootItems = { { itemID = 13512, quantity = 1, questID = 8994, includeBank = false } }, IsQuestOnQuest = 8994, NoArrow = true },
        {
            EnterInstance = { dungeonKey = "INSTANCE_229", questID = 8994 }, IsQuestOnQuest = 8994,
            Not = { ItemCount = { itemID = 22138, count = 40, includeBank = false } }, Note = { "DUNGEON_GROUP_REQUIRED" },
        },
        {
            Qpart = { [8994] = { 1 } }, IsQuestOnQuest = 8994, Dungeon = "INSTANCE_229",
            RaidIcon = { { npcID = 9044 }, { npcID = 9045 }, { npcID = 9097 }, { npcID = 9098 }, { npcID = 9257 }, { npcID = 9258 } },
        },
        { LeaveInstance = { dungeonKey = "INSTANCE_229", questID = 8994 }, IsQuestOnQuest = 8994 },
        { Done = { 8994 }, Coord = bodley, RaidIcon = ghost, Button = { ["8994"] = 22115 }, IsQuestOnQuest = 8994, Zone = 1428 },
        { PickUp = { 8995 }, Coord = bodley, RaidIcon = ghost, Button = { ["8995"] = 22115 }, IsQuestCompleted = 8994, Zone = 1428 },
        { EnterInstance = { dungeonKey = "INSTANCE_229", questID = 8995 }, IsQuestOnQuest = 8995, Note = { "DUNGEON_GROUP_REQUIRED" } },
        {
            Qpart = { [8995] = { 1, 2 } }, Dungeon = "INSTANCE_229", Button = { ["8995-1"] = 22056 },
            RaidIcon = { { npcID = 16042 } }, IsQuestOnQuest = 8995,
        },
        { Done = { 8995 }, Dungeon = "INSTANCE_229", Button = { ["8995"] = 22048 }, RaidIcon = { { npcID = 16073 } }, IsQuestOnQuest = 8995 },
        { PickUp = { 8996 }, Dungeon = "INSTANCE_229", RaidIcon = { { npcID = 16073 } }, IsQuestCompleted = 8995 },
        { LeaveInstance = { dungeonKey = "INSTANCE_229", questID = 8996 }, IsQuestOnQuest = 8996 },
        { Done = { 8996 }, Coord = bodley, RaidIcon = ghost, Button = { ["8996"] = 22115 }, IsQuestOnQuest = 8996, Zone = 1428 },
        { PickUp = { returnHome }, Coord = bodley, RaidIcon = ghost, Button = { [tostring(returnHome)] = 22115 }, IsQuestCompleted = 8996, Zone = 1428 },
        { Done = { returnHome }, Coord = home, RaidIcon = vendor, IsQuestOnQuest = returnHome, Zone = city },
    }
    for _, step in ipairs(valthalak) do
        table.insert(finale, step)
    end

    local paths = { {}, distiller, rescue, finale }
    local prerequisites = { [2] = delivery, [3] = 9015, [4] = returnHome }
    local followUps = { device, search, fate }
    for phase, chapter in ipairs(chapters) do
        local steps = paths[phase]
        local conditions = { MinLevel = 58, Faction = faction }
        local unlocked = {}
        local exchangeSteps = { steps = {}, required = {}, bracers = {}, faction = faction }
        if followUps[phase] then beforeQuest[followUps[phase]] = exchangeSteps end
        for _, gear in ipairs(exchanges) do
            if phase > 1 then
                table.insert(unlocked, { Class = gear.class, IsQuestCompleted = gear[faction][phase - 1] })
            end
            local quest = gear[faction][phase]
            local start = #steps + 1
            -- Anthion gives the third exchange in the Plaguelands. All four finish in the capital.
            table.insert(steps, {
                PickUp = { quest }, Class = gear.class, IsQuestCompleted = prerequisites[phase],
                Coord = phase == 3 and anthion or home, Zone = phase == 3 and 1423 or city,
                RaidIcon = phase == 3 and spirit or exchange, Button = phase == 3 and { [tostring(quest)] = 22115 } or nil,
            })
            if phase == 1 then
                table.insert(steps, {
                    LootItems = { { itemID = alliance and 21928 or 22381, quantity = 15, questID = quest, includeBank = false } },
                    Coord = alliance and map:ConvertMapCoordinate(1452, 50.54, 14.27) or map:ConvertMapCoordinate(1451, 68.58, 45.70),
                    RaidIcon = alliance and { { npcID = 7432 }, { npcID = 7433 } } or { { npcID = 11735 }, { npcID = 11738 } },
                    Zone = alliance and 1452 or 1451, IsQuestOnQuest = quest, Range = alliance and 90 or 75,
                })
                table.insert(steps, {
                    LootMoney = { copper = 200000, junkOnly = true, includeEquipped = false },
                    IsQuestOnQuest = quest, ExtraLineText = { "KEEP_QUEST_GOLD_MATERIALS" }, NoArrow = true,
                })
            end
            local items = {}
            for _, item in ipairs(gear.pieces[phase]) do
                table.insert(items, { itemID = item, quantity = 1, includeBank = false, questID = quest })
            end
            table.insert(steps, { LootItems = items, IsQuestOnQuest = quest, NoArrow = true })
            table.insert(steps, { Done = { quest }, Coord = home, Zone = city, RaidIcon = exchange, NoAutoTurnIn = true, IsQuestOnQuest = quest })
            for index = start + 1, #steps do
                steps[index].Class = gear.class
            end
            if followUps[phase] then
                table.insert(exchangeSteps.required, { IsQuestCompleted = quest })
                if phase == 1 then exchangeSteps.bracers[quest] = gear.pieces[1][1] end
                for index = start, #steps do
                    table.insert(exchangeSteps.steps, steps[index])
                end
            end
        end
        if phase > 1 then
            conditions.AnyOf = unlocked
        end
        table.insert(steps, { RouteCompleted = true })
        APR.RouteQuestStepList[prefix .. chapter.key] = {
            label = APR.CATEGORIES.Dungeons .. " T0.5 - " .. chapter.slots,
            expansion = APR.EXPANSIONS.Forever,
            gameVersion = APR.GAME_VERSIONS.Forever,
            category = APR.CATEGORIES.Class,
            mapID = city,
            levelRange = { min = 58 },
            conditions = conditions,
            autoStartOnMap = false,
            nextRoute = chapters[phase + 1] and { prefix .. chapters[phase + 1].key } or nil,
            steps = steps,
        }
    end
end

-- The standalone instance guides are loaded before this file. Keep their
-- dungeon-specific objectives in place and use the same exchanges as above.
for _, dungeon in ipairs({ "Blackrock-Depths", "Blackrock-Spire", "Dire-Maul", "Scholomance", "Stratholme" }) do
    local guide = APR.RouteQuestStepList["Forever-Shared-Dungeons-" .. dungeon]
    local steps = {}
    for _, original in ipairs(guide.steps) do
        local step = original
        local pickup = step.PickUp and step.PickUp[1]
        if classBranches[pickup] then
            step.Class = {}
            for _, class in ipairs(classBranches[pickup]) do table.insert(step.Class, class) end
        end
        local trip = step.Qpart and summonTrips[step.IsQuestOnQuest]
        local followUp, beforeHandIn
        if pickup == 8945 and dungeon ~= "Stratholme" then
            followUp = { timedRescue }
        elseif pickup == 8948 and dungeon ~= "Dire-Maul" then
            followUp = { library, westWing }
            if dungeon ~= "Blackrock-Depths" then table.insert(followUp, arena) end
        elseif pickup == 8950 and dungeon == "Dire-Maul" then
            -- The guide already has an unconditional exit from the library.
            local visit = {}
            for _, task in ipairs(westWing) do
                if not (task.LeaveInstance and task.LeaveInstance.questID == 9015) then
                    table.insert(visit, task)
                end
            end
            followUp = { visit }
        elseif dungeon == "Dire-Maul" and step.Done and step.Done[1] == 9015 then
            followUp, beforeHandIn = { arena }, true
        end
        local block = trip or followUp or beforeQuest[pickup]
        if block then
            -- Each guide owns its mutable item, button and objective tables.
            local copy = {}
            local queue = { { block, copy } }
            for _, pair in ipairs(queue) do
                for key, value in pairs(pair[1]) do
                    if type(value) == "table" then
                        pair[2][key] = {}
                        table.insert(queue, { value, pair[2][key] })
                    else
                        pair[2][key] = value
                    end
                end
            end
            if followUp then
                if not beforeHandIn then table.insert(steps, step) end
                for _, segment in ipairs(copy) do
                    for _, task in ipairs(segment) do table.insert(steps, task) end
                end
            elseif trip then
                -- A local summon already sits between the guide's entrance and exit.
                -- The other class branches must travel to their own instance.
                if step.Dungeon == copy[2].Dungeon then
                    step.Button, step.RaidIcon = copy[2].Button, copy[2].RaidIcon
                else
                    table.insert(steps, copy[1])
                    table.insert(steps, copy[2])
                    step = copy[3]
                end
            else
                step.AnyOf = copy.required
                for _, task in ipairs(copy.steps) do
                    task.MinLevel = 58
                    task.Faction = copy.faction
                    -- Only propose starting the chain to players with the bracers.
                    local bracers = task.PickUp and copy.bracers[task.PickUp[1]]
                    if bracers then task.ItemCount = { itemID = bracers, count = 1, includeBank = true } end
                    table.insert(steps, task)
                end
            end
        end
        if not followUp or beforeHandIn then table.insert(steps, step) end
    end
    for index, step in ipairs(steps) do step._index = index end
    guide.steps = steps
end

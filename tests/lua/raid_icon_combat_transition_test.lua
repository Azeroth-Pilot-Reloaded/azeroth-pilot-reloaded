-- Drive the actual quest journal and combat event handlers. Inspect the
-- protected action before any timer, hover or click can repair a stale button.
local function journey(version, step, expectedQuest, action, late)
    local env = dofile("tests/lua/addon_journey_quest_env.lua")
    dofile("APR-Core/utils/TargetUtils.lua")
    dofile("APR-Core/utils/DungeonUtils.lua")
    dofile("APR-Core/utils/OutdoorKillUtils.lua")
    dofile("APR-Core/features/questing/RouteActions.lua")
    function APR:GetGameVersion() return version end
    function GetLocale() return "frFR" end
    function GetRaidTargetIndex() end
    function UnitExists() return false end
    function UnitIsPlayer() return false end
    function UnitGUID() end
    function C_QuestLog.ReadyForTurnIn() return false end
    C_Spell = { GetSpellInfo = function(id) return { spellID = id, iconID = 32, name = "Test" } end }
    format, BOSS = string.format, "Boss"
    function APR:IsSpellKnown() return false end
    function APR:GetSpellName() return "Spell" end
    APR.Services = {
        GetStep = function() end,
        PeekTraining = function(_, current)
            if current == APR:GetCurrentStep() and (current.LearnProfession or current.LearnSkill) then
                return { record = { npcID = 202 }, target = {} }
            end
        end,
    }
    local ui = APR.currentStep
    ui.UpdateStepButtonCooldowns, ui.UpdateStepButtonUsability = function() end, function() end
    local data = APR.RouteQuestStepList.journey
    data.parallelSteps = nil
    data.steps = { { Qpart = { [123] = { 1 } }, RaidIcon = 101 }, step, { Done = { 124 } } }
    APRData.NPCList[101], APRData.NPCList[303] = "Avant", "Autre"
    if not late then APRData.NPCList[202] = "Après" end
    H.quest(123, "Avant 0/1")
    H.quest(124, "Objets 0/3")
    H.quest(125, "Cible 0/5")
    APR.ActiveRoute, APRCustomPath.player[1], APRData.player.journey = "journey", data.label, 1
    APR:UpdateQuestAndStep()
    H.settle()
    local old = ui.raidIconButton
    assert(old and old:GetAttribute("macrotext"):find("Avant", 1, true))
    env.setCombat(true)
    H.objective(123, "Avant 1/1", true)
    H.emit("QUEST_LOG_UPDATE")
    H.settle()
    assert(APRData.player.journey == 2, "Do not skip the new objective")
    assert(old:GetAttribute("macrotext"):find("Avant", 1, true), "Do not mutate a protected action")
    env.setCombat(false)
    H.emit("PLAYER_REGEN_ENABLED")
    local button = ui.raidIconButton
    assert(not APR.RaidIconButtons.pendingTargets and not next(ui.pendingButtonRequests))
    if expectedQuest == false then
        assert(not button and not old:IsShown() and not old:GetAttribute("type1"))
        return ui, env
    end
    assert(button and button:IsShown() and button.npcID == 202)
    if expectedQuest then assert(button.questID == expectedQuest, "Use the displayed quest variant") end
    if action then
        local icon = button.questHost.IconButton
        assert(icon and icon:IsShown() and icon.itemID == action)
        assert(select(2, button:GetPoint()) == icon, "Target and action must not overlap after combat")
    end
    if late then
        assert(not button:GetAttribute("type1") and button:GetAttribute("macrotext") == "")
        H.settle()
        function UnitExists(unit) return unit == "mouseover" end
        function UnitCreatureID() return 202 end
        function UnitName() return "Après" end
        function UnitCanAttack() return true end
        H.emit("UPDATE_MOUSEOVER_UNIT")
    end
    assert(button:GetAttribute("type1") == "macro" and button:GetAttribute("macrotext"):find("/targetexact Après", 1, true))
    assert(not button:GetAttribute("apr-target-all-macro"):find("Avant", 1, true))
    H.settle()
    assert(ui.raidIconButton == button and button.npcID == 202 and button:GetAttribute("type1") == "macro")
    return ui
end

for _, client in ipairs({ "retail", "forever" }) do
    local bound = { npcID = 202, questID = 124 }
    local ui = journey(client, { Qpart = { [124] = { 1 } }, RaidIcon = { 202, 303 }, Button = { ["124-1"] = 301 } }, 124, 301)
    assert(#ui.raidIconButtons == 2 and ui.raidIconButtons[2].anchorAdjacent == ui.raidIconButton)
    journey(client, { QpartPart = { [124] = { 1 } }, RaidIcon = bound }, 124)
    local filler = { npcID = 202, questID = 125, objectiveIndex = 1 }
    ui = journey(client, { Qpart = { [124] = { 1 } }, Fillers = { [125] = { 1 } }, RaidIcon = { filler } }, 125)
    assert(ui.raidIconButton.questHost == ui.fillersList["125-1"])
    local env
    -- Start without any live button, then traverse two targets in one fight.
    ui, env = journey(client, { Qpart = { [124] = { 1 } } }, false)
    local route = APR.RouteQuestStepList.journey
    route.steps[3] = { Qpart = { [125] = { 1 } }, RaidIcon = { 101, 303 } }
    route.steps[4] = { Qpart = { [126] = { 1 } }, RaidIcon = 202, SpellButton = { ["126-1"] = 302 } }
    H.quest(126, "Last 0/1")
    env.setCombat(true)
    H.objective(124, "Objets 3/3", true)
    H.emit("QUEST_LOG_UPDATE")
    H.settle()
    assert(APRData.player.journey == 3 and not ui.raidIconButton)
    H.objective(125, "Cible 5/5", true)
    H.emit("QUEST_LOG_UPDATE")
    H.settle()
    assert(APRData.player.journey == 4 and not ui.raidIconButton)
    env.setCombat(false)
    H.emit("PLAYER_REGEN_ENABLED")
    local last = ui.raidIconButton
    assert(#ui.raidIconButtons == 1 and last.npcID == 202 and last.questID == 126)
    assert(last:GetAttribute("macrotext"):find("/targetexact Après", 1, true))
    assert(last.anchorAdjacent == ui.questsList["126-1"].IconButton and last.anchorAdjacent.itemID == 302)
    journey(client, { PickUp = { 128 }, PickUpDB = { 128, 129 }, RaidIcon = { npcID = 202, questID = 128 } }, 129)
    journey(client, { Done = { 126 }, DoneDB = { 126, 124 }, RaidIcon = { npcID = 202, questID = 126 } }, 124)
    for _, key in ipairs({ 1, 126 }) do
        journey(client, { Qpart = { [key] = { 1 } }, QpartDB = { 126, 124 },
            RaidIcon = { npcID = 202, questID = key, objectiveIndex = 1 } }, 124)
    end
    local item = { itemID = 404, quantity = 3, questID = 124 }
    journey(client, { LootItems = { item }, RaidIcon = bound }, 124)
    journey(client, { BuyMerchant = { item }, RaidIcon = bound }, 124)
    journey(client, { Waypoint = 124, RaidIcon = bound }, 124)
    journey(client, { Note = "Instruction", RaidIcon = 202 })
    journey(client, { KillNPC = { npcID = 202 }, Zone = 10 })
    journey(client, { KillNPC = { npcID = 202, dungeonKey = "test" } })
    journey(client, { DroppableQuest = { MobId = 202, Qid = 127, Text = "Monster" } }, 127)
    journey(client, { TameBeast = { npcID = 202, spellID = 500 } }, "TameBeast", 500)
    journey(client, { Repair = { npcID = 202 } }, "Repair")
    journey(client, { Repair = { npcID = 202 } }, "Repair", nil, true)
    journey(client, { LearnSkill = { allAvailable = true } }, "LearnSkill")
    ui = journey(client, { LearnProfession = 301, RaidIcon = { 202, 303 } }, "LEARN_PROFESSION")
    assert(#ui.raidIconButtons == 2 and ui.raidIconButtons[2].npcID == 303)
end

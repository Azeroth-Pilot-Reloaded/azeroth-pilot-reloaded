-- NPC pickup eligibility follows the live character, including while a detail is open.
for _, client in ipairs({ "retail", "forever" }) do
    local env = dofile("tests/lua/route_prefab_test_env.lua")
    env.gameVersion = client
    local profile = { enableAddon = true, autoAcceptQuestRoute = true, pickupQuestLookahead = 5 }
    APR.settings = { profile = profile }
    function APR:GetSettingsProfile() return profile end
    dofile("APR-Core/utils/RouteConditions.lua")
    dofile("APR-Core/utils/QuestUtils.lua")
    dofile("APR-Core/utils/StepUtils.lua")
    dofile("APR-Core/utils/SojournerUtils.lua")
    dofile("APR-Core/features/questing/StepTransitions.lua")
    dofile("APR-Core/features/questing/NPCInteraction.lua")
    APR.event = { TalkToDenyNpcLogic = function() end }
    APR.gossip = { HandleGossip = function() return false end }
    function APR:Debug() end
    local available, selected, offered, accepted, callback
    local prerequisite = false
    C_QuestLog = { IsQuestFlaggedCompleted = function(id) return id == 600 and prerequisite end }
    function IsModifierKeyDown() return false end
    function QuestGetAutoAccept() return false end
    function GetQuestID() return offered end
    function AcceptQuest() accepted = offered end
    C_Timer = { After = function(_, action) callback = action end }
    C_GossipInfo = {
        GetOptions = function() return {} end,
        GetAvailableQuests = function() return available end,
        GetActiveQuests = function() return {} end,
        SelectAvailableQuest = function(id) selected = id end,
    }
    function GetNumAvailableQuests() return #available end
    function GetAvailableQuestInfo(i) return "Test", 1, false, false, available[i].questID end
    function SelectAvailableQuest(i) selected = available[i].questID end

    local route = env.route("example", "Example")
    route.expansion, route.gameVersion = APR.EXPANSIONS.Custom, client
    route.steps = {
        { PickUp = { 101 } },
        { PickUp = { 102, 105 }, Class = "PRIEST" },
        { PickUp = { 103, 105 }, NoAutoAccept = true },
        { PickUp = { 104 }, AllOf = { { IsQuestCompleted = 600 } } },
        { PickUp = { 105 }, Class = "WARRIOR", IsCampaignQuest = true },
        { PickUp = { 1 }, PickUpDB = { 106, 107 } },
        { PickUp = { 108 } },
    }
    APR.ActiveRoute, APRData.player.example = "example", 1
    APR:EnsureQuestPool()
    assert(not APR:IsQuestInPool(102) and not APR:IsQuestInPool(103) and APR:IsQuestInPool(105))
    local function detail(id, expected, beforeAccept)
        offered, accepted, callback = id, nil, nil
        APR.npcInteraction:HandleQuestDetail("QUEST_DETAIL", APR:GetCurrentStep())
        if beforeAccept then beforeAccept() end
        if callback then callback() end
        assert(accepted == expected, client .. " incorrect acceptance for " .. id)
    end
    detail(101, 101)
    detail(102, nil)
    detail(103, nil)
    detail(103, 103, function() route.steps[3].NoAutoAccept = false end)
    detail(103, nil, function() route.steps[3].NoAutoAccept = true end)
    detail(104, nil)
    detail(105, 105)
    detail(106, 106)
    detail(107, 107)
    detail(1, nil)
    detail(108, nil)

    -- Both NPC lists must bypass unavailable offers to select the first allowed one.
    available = { { questID = 102 }, { questID = 103 }, { questID = 104 }, { questID = 105 } }
    APR.npcInteraction:HandleGossip("GOSSIP_SHOW", APR:GetCurrentStep())
    assert(selected == 105)
    selected = nil
    APR.npcInteraction:HandleQuestGreeting("QUEST_GREETING", APR:GetCurrentStep())
    assert(selected == 105)

    prerequisite = true
    detail(104, 104)
    detail(104, nil, function() prerequisite = false end)
    detail(104, 104, function() prerequisite = true end)
    route.category, route.sojournerAchievementID = APR.CATEGORIES.Sojourner, 800
    function APR:HasAchievement(id) return id == 800 end
    detail(105, nil, function() profile.sojournerSkipCampaign = true end)
    profile.sojournerSkipCampaign = false
    detail(105, nil, function() profile.pickupQuestLookahead = 0 end)
    detail(101, 101)
    profile.pickupQuestLookahead = 5
    detail(105, 105)
    detail(105, nil, function()
        -- Replace the effective list without changing the route, index or active pickup.
        route.steps = { route.steps[1], { PickUp = { 109 } } }
    end)
    detail(109, 109)
    profile.autoAccept, profile.autoAcceptQuestRoute = true, false
    detail(999, 999)
    route.steps = { { PickUp = { 110 }, NoAutoAccept = true } }
    detail(110, nil)
end

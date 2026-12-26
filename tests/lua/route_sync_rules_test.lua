-- Real route filters and prerequisite resolution over two invented accounts.
local env = dofile("tests/lua/route_prefab_test_env.lua")
dofile("APR-Core/utils/PlayerUtils.lua")
dofile("APR-Core/utils/QuestUtils.lua")
dofile("APR-Core/utils/RouteConditions.lua")
dofile("APR-Core/utils/SojournerUtils.lua")
dofile("APR-Core/features/group/PathSharingProtocol.lua")
dofile("APR-Core/features/group/RouteSyncRules.lua")
APR.nativeGameType = "standard"
local sync = APR.RouteSync
local owner = {
    achievements = { [11] = true, [12] = true, [13] = true },
    account = { [21] = true, [22] = true, [23] = true },
    completed = { Entry = true }, profile = { sojournerSkipCampaign = true },
}
local guest = {
    achievements = { [12] = true, [13] = true },
    account = { [21] = true, [24] = true },
    completed = {}, profile = { sojournerSkipCampaign = true },
}
local current, unreadable, reads = owner, {}, {}
local function use(player)
    current, APRZoneCompleted.player = player, player.completed
end
function APR:GetSettingsProfile() return current.profile end
function APR:CanAccessValue(value) return value ~= unreadable end
function GetAchievementInfo(id)
    reads[id] = (reads[id] or 0) + 1
    if id == 91 then error("Missing optional data") end
    return id, nil, nil, current.achievements[id]
end
C_QuestLog = {
    IsQuestFlaggedCompletedOnAccount = function(id) return current.account[id] end,
    IsQuestFlaggedCompleted = function(id) return id == 31 and current == owner end,
}
local callbacks = {}
C_Timer = { After = function(delay, callback)
    assert(delay == 0)
    callbacks[#callbacks + 1] = callback
end }
local function drain()
    while #callbacks > 0 do table.remove(callbacks, 1)() end
end

local function route(key, label, conditions)
    local data = env.route(key, label, conditions)
    data.expansion = APR.EXPANSIONS.Custom
    return data
end
route("entry", "Entry", { DontHaveAchievement = 11 })
route("other", "Other", { Faction = "Alliance" })
local normal = route("normal", "Trail", { Not = { HasAchievement = 11 } })
normal.requiredRoute = { "entry", "other" }
local quick = route("quick", "Bypass", { HasAchievement = 11 })
quick.syncFallback = "normal"
local optional = route("optional", "Optional", { IsQuestsCompletedOnAccount = { 21, 22 } })
optional.category, optional.sojournerAchievementID = APR.CATEGORIES.Sojourner, 13
local one = { IsOneOfQuestsCompletedOnAccount = { 23, 24 } }
route("sparse", "Sparse", { IsOneOfQuestsCompletedOnAccount = { 23, 24, [10] = 25 } })
-- 256 three-digit IDs plus the prefix and separators fill a 1024-byte key.
local limit = {}
for id = 100, 355 do limit[#limit + 1] = id end
owner.account[100], guest.account[100] = true, true
route("boundary", "Boundary", { IsOneOfQuestsCompletedOnAccount = limit })
local mixed = { AllOf = {
    { HasAchievement = 12 }, { Not = { IsQuestsCompletedOnAccount = { 21, 22 } } },
    { AnyOf = { one, { Class = "MAGE" } } },
} }
normal.parallelSteps = { { conditions = mixed, steps = { { HasAchievement = 91 } } } }
normal.steps = {
    { IsQuestsUncompletedOnAccount = { 21, 22 } },
    { IsOneOfQuestsUncompletedOnAccount = { 23, 24 } },
    { Achievement = { achievementID = 99 } },
    { BuyMerchant = { { conditions = { HasAchievement = 14 } } } },
}
normal.prefab = { example = { conditions = { HasAchievement = 15 } } }
normal.nextRoute = { { route = "optional", conditions = { HasAchievement = 16 } } }
optional.scenarios = { { steps = { { HasAchievement = 17 } } } }
route("temporary", "Temporary", { HasAchievement = 18 }).temporary = true
env.route("incompatible", "Elsewhere", { HasAchievement = 19 })
local branch = route("branch", "Saved branch")
branch.parallelSteps = { {
    conditions = { Not = { AnyOf = { { DontHaveAchievement = 11 }, { IsQuestCompleted = 31 } } } },
    steps = { { PickUp = { 51 } }, { Done = { 51 } } },
} }
APRData.player["branch-ParallelStepsState"] = {
    activationSequence = 1, groups = { { activationOrder = 1, effectiveBeforeIndex = 1 } },
}
local session = { player = "player", members = { owner = true, guest = true }, responses = {} }
sync.session = session
local function read(player)
    use(player)
    session.profile = player.profile
    local snapshot
    sync:Work(session, function() return sync:ReadUnlocks(session) end, function(result) snapshot = result end)
    drain()
    return assert(snapshot)
end
local function negotiate()
    session.responses.guest = read(guest)
    session.mine = read(owner)
    session.responses.owner = session.mine
    APR.routeSyncFlags = assert(sync:CommonFlags(session))
end
local function path(labels, ...)
    local keys = assert(sync:ResolvePath(labels))
    assert(table.concat(keys, ",") == table.concat({ ... }, ","), table.concat(keys, ","))
end

use(owner)
assert(APR:CanStartRoute("quick") and not APR:CanStartRoute("normal"))
assert(APR:CanStartRoute("optional") and not APR:StepFilterQoL(mixed))
reads = {}
session.mine = read(owner)
session.responses.owner = session.mine
assert(not sync:CommonFlags(session), "Never decide before all participants answer")
assert(reads[11] == 1 and reads[12] == 1 and reads[13] == 1)
assert(reads[14] == 1 and reads[15] == 1 and reads[16] == 1 and reads[17] == 1)
assert(not reads[18] and not reads[19] and not reads[99], "Exclude temporary guides, other clients and actions")
session.responses.declined = {}
negotiate()
assert(not APR:CanStartRoute("quick") and APR:GetRouteVisibility("normal") == "visible")
assert(not APR:CanStartRoute("optional"))
assert(APR:StepFilterQoL(mixed) and APR:StepFilterQoL(one), "Different alternatives satisfy the same gate")
assert(not APR:CanStartRoute("sparse"), "Malformed lists cannot borrow a valid prefix's unlock")
assert(APR:CanStartRoute("boundary"))
local oversized = APR.PathSharingProtocol.Copy(limit)
oversized[256] = 1000
setmetatable(APR.routeSyncFlags, { __index = function() error("Invalid keys must not query the snapshot") end })
for _, ids in ipairs({ {}, { 21, "22" }, { 23, 24, extra = 25 }, oversized }) do
    assert(APR:MeetsRouteUnlocks({ IsQuestsCompletedOnAccount = ids }) == false)
    assert(APR:StepFilterQoL({ IsOneOfQuestsCompletedOnAccount = ids }) == false)
end
setmetatable(APR.routeSyncFlags, nil)
assert(APR:StepFilterQoL(normal.steps[1]) and not APR:StepFilterQoL(normal.steps[2]))
assert(APR:AreConditionalFiltersMet({ DontHaveAchievement = 11, Class = "WARRIOR", IsQuestCompleted = 31 }))
assert(not APR:AreConditionalFiltersMet({ DontHaveAchievement = 11, Class = "MAGE" }))
assert(not APR:AreConditionalFiltersMet({ HasAchievement = 91 }))
assert(APR:HasAchievement(11) and APR:IsQuestsCompletedOnAccount({ 21, 22 }), "Unrelated API consumers remain local")
assert(not APR:IsRequiredRouteApplicable("entry"), "The host completed this prerequisite")
path({ "Bypass", "Trail" }, "entry", "normal")
local projected = APR:GetRouteSteps("branch")
assert(#projected == 4 and not APR:StepFilterQoL(projected[1]) and not APR:StepFilterQoL(projected[2]))
assert(projected[3] == branch.steps[1] and not branch.parallelSteps[1].steps[1].AllOf)
assert(APR:GetGroupRouteProgress("branch", 2).id == "parallel:1:2")
use(guest)
assert(not APR:AreConditionalFiltersMet({ IsQuestCompleted = 31 }))
assert(APR:AreConditionalFiltersMet({ IsQuestUncompleted = 31 }))
path({ "Bypass" }, "entry", "normal")
guest.completed.Entry = true
negotiate()
path({ "Bypass" }, "normal")
guest.achievements[11], guest.account[22] = true, true
path({ "Bypass" }, "normal")
assert(not APR:CanStartRoute("optional"), "Unlocks stay fixed until a new snapshot")
negotiate()
assert(APR:CanStartRoute("optional") and not APR:StepFilterQoL(normal.steps[1]))
path({ "Entry", "Trail" }, "quick")
path({ "Bypass" }, "quick")
assert(not APR:AreConditionalFiltersMet(branch.parallelSteps[1].conditions), "The trigger was consumed earlier")
assert(APR:StepFilterQoL(APR:GetRouteSteps("branch")[1]), "Shared eligibility revives the saved activation")
assert(APR:GetGroupRouteProgress("branch", 3).id == "main:1")
assert(not sync:ResolvePath({ "Missing" }))
assert(not sync:ResolvePath({ "Temporary" }))

APR.ActiveRoute = "optional"
local campaign = { IsCampaignQuest = true }
assert(APR:IsSojournerSkipActive() and APR:ShouldSojournerSkipStep(campaign))
owner.profile.sojournerSkipCampaign = false
assert(APR:IsSojournerSkipActive() and APR:ShouldSojournerSkipStep(campaign))
negotiate()
assert(not APR:IsSojournerSkipActive() and not APR:ShouldSojournerSkipStep(campaign))
owner.profile.sojournerSkipCampaign, guest.achievements[13] = true, unreadable
negotiate()
assert(not APR:IsSojournerSkipActive())
APR:MaybeSojournerPrompt(campaign)
APR:CheckSojournerPartySync()
local accountAPI = C_QuestLog.IsQuestFlaggedCompletedOnAccount
C_QuestLog.IsQuestFlaggedCompletedOnAccount = nil
negotiate()
assert(not APR:CanStartRoute("optional") and not APR:StepFilterQoL(one))
C_QuestLog.IsQuestFlaggedCompletedOnAccount = accountAPI
APR.routeSyncFlags = nil
assert(APR:IsSojournerSkipActive() and APR:CanStartRoute("optional"))

-- Replacement and stale work are isolated. A later selection reuses the
-- declaration index but samples the local account again.
local large = route("large", "Many actions")
for i = 1, 2000 do large.steps[i] = { HasAchievement = 41 } end
APR._routeLookupRevision = 1
owner.achievements[41] = true
sync:Work(session, function() return sync:ReadUnlocks(session) end, function() error("Obsolete scan published") end)
assert(session.worker and #callbacks == 1 and not reads[41])
local first = read(owner)
assert(first.a41 and reads[41] == 1)
owner.achievements[41] = false
assert(not read(owner).a41 and first.a41 and reads[41] == 2)

-- A reload restores the original queue, including variant choices, and
-- invalidates only totals that depended on a negotiated selection.
local data = APRData.player
APRCustomPath.player, data.RouteChoices = { "Bypass" }, { Bypass = "quick" }
sync:Backup(session, { "entry", "normal" })
APRCustomPath.player[1], data.RouteChoices.Bypass = "Trail", "normal"
sync:Backup(session, { "optional" })
data["normal-TotalSteps"], data["optional-TotalSteps"], data["quick-TotalSteps"] = 3, 5, 9
data.normal, data["normal-RawTotalSteps"] = 3, 8
data.TemporaryRouteState = { previousRouteKey = "normal", parentStartIndex = 3, replaceStepIndex = 4 }
sync:Restore("player")
assert(APRCustomPath.player[1] == "Bypass" and data.RouteChoices.Bypass == "quick")
assert(not data.RouteSyncBackup and not data["normal-TotalSteps"] and not data["optional-TotalSteps"])
assert(data.normal == 3 and data["normal-RawTotalSteps"] == 8 and data["quick-TotalSteps"] == 9)
assert(data.TemporaryRouteState.resumePrimaryPath and data.TemporaryRouteState.parentStartIndex == 3
    and data.TemporaryRouteState.replaceStepIndex == 4)

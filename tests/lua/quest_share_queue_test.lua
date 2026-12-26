-- Quest acceptance can precede both the log update and the end of combat.
local function noop() end
function LibStub() return { GetLocale = function() return { Q_ACCEPTED = "Accepted %d" } end } end
function CreateFrame() return { RegisterEvent = noop, SetScript = noop } end
function wipe(t) for k in pairs(t) do t[k] = nil end end
local profile = { enableAddon = true, autoShareQuestWithFriend = true }
local grouped, friend, combat, eligible = true, true, true, true
local sent, dialog, confirm, decline = {}
function IsInGroup() return grouped end
function InCombatLockdown() return combat end
C_Timer = { After = noop }
APR = {
    PlayerID = "player", NewModule = function() return {} end,
    GetSettingsProfile = function() return profile end, Debug = noop,
    HandleTemporaryRouteTriggerQuestAccepted = noop,
    questionDialog = {
        CreateQuestionPopup = function(_, name, _, accept, cancel)
            dialog, confirm, decline = name, accept, cancel
        end,
        HideQuestionPopup = function(_, name)
            if name == dialog then dialog, confirm, decline = nil, nil, nil end
        end,
    },
    versionCheck = { ScheduleBroadcast = noop },
    party = {
        CheckIfPartyMemberIsFriend = function() return friend end,
        Delete = noop, RefreshPartyFrameAnchor = noop, SendGroupMessage = noop,
        RequestData = noop, PopulateMissingGroupMembers = noop, SyncGroupRoster = noop,
    },
}
local log = { [8101] = 3, [8102] = 8 }
C_QuestLog = {
    IsPushableQuest = function(id) return eligible and log[id] ~= nil end,
    GetLogIndexForQuestID = function(id) return log[id] end,
    SetSelectedQuest = function() error("Sharing must leave the player's selection alone") end,
}
local rejected = 0
function QuestLogPushQuest(index)
    if rejected > 0 then
        rejected = rejected - 1
        error("Simulated client rejection")
    end
    sent[#sent + 1] = index or false
end
dofile("APR-Core/core/Event.lua")
APR.event.ObserveStartupQuestState, APR.event.DebouncedUpdateQuest = noop, noop
local events = APR.event.functions
local function accept(id) events.accept("QUEST_ACCEPTED", id) end
local function flush() events.updateQuest("QUEST_LOG_UPDATE") end
local function regroup()
    grouped = false
    events.group("GROUP_LEFT")
    grouped = true
    events.group("GROUP_JOINED")
end
accept(8101)
flush()
assert(#sent == 0, "Combat defers sharing")
regroup()
friend, combat = false, false
flush()
assert(#sent == 0, "A queued share must not follow the player into another group")
friend = true
accept(8101)
regroup()
flush()
assert(#sent == 0, "Even a new group with friends needs a new acceptance")

-- Group changes must retire old shares even when gameplay callbacks are suppressed.
local groupFrame = { tag = "group", callback = events.group }
accept(8101)
profile.enableAddon = false
APR.event.EventHandler(groupFrame, "GROUP_LEFT")
profile.enableAddon = true
flush()
assert(#sent == 0, "Leaving while disabled retires queued shares")

APR.StartPerformanceSample, APR.FinishPerformanceSample = noop, noop
APR.IsInstanceWithUI = function() return false end
APR.RefreshInstanceUIVisibility, APR.MaybePromptInstanceUIPreference = noop, noop
function IsInInstance() return true, "pvp" end
accept(8101)
APR.event.EventHandler(groupFrame, "GROUP_JOINED")
flush()
assert(#sent == 0, "Joining a battleground must retire queued shares")

accept(8101)
friend = false
events.group("GROUP_ROSTER_UPDATE")
friend = true
flush()
assert(#sent == 0, "Losing the friend retires the request at roster change")

accept(8101)
friend = false
flush()
friend = true
flush()
assert(#sent == 0, "Friendship must also be checked without a roster event")

accept(8101)
profile.autoShareQuestWithFriend = false
flush()
profile.autoShareQuestWithFriend = true
flush()
assert(#sent == 0, "Re-enabling sharing cannot revive a cancelled request")

accept(8101)
eligible = false
flush()
eligible = true
flush()
accept(8101)
log[8101] = nil
flush()
log[8101] = 3
flush()
assert(#sent == 0, "Retire invalid requests instead of reviving them on another update")

profile.firstAutoShareQuestWithFriend, profile.autoShareQuestWithFriend = true, false
accept(8102)
local stale = assert(confirm)
regroup()
assert(not dialog, "A new group must not inherit the previous prompt")
accept(8101)
stale()
flush()
assert(not profile.autoShareQuestWithFriend and #sent == 0, "Old consent cannot affect a different group")
assert(decline)()
accept(8102)
flush()
assert(not profile.firstAutoShareQuestWithFriend and #sent == 0, "A current refusal is final")

profile.autoShareQuestWithFriend, combat = true, true
accept(8102)
accept(8102)
events.group("GROUP_ROSTER_UPDATE")
flush()
combat, log[8102] = false, 9
flush()
flush()
assert(#sent == 1 and sent[1] == 9, "Push the current log index once in the original group")

profile.firstAutoShareQuestWithFriend, profile.autoShareQuestWithFriend = true, false
accept(8101)
assert(confirm)()
rejected = 1
flush()
assert(rejected == 0 and #sent == 1, "Consent queues the accepted quest")
log[8101] = 4
flush()
flush()
assert(#sent == 2 and sent[2] == 4, "A failed client call retries once with the current index")

accept(8102)
rejected = 1
flush()
regroup()
flush()
assert(rejected == 0 and #sent == 2, "A failed call cannot retry in the new group")

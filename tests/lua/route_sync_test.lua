-- Several isolated APR clients communicating over a simulated party channel.
-- Deliver serialized addon messages asynchronously, including fragmented plans.
local featureLoader = dofile("tests/lua/feature_loader.lua")
strmatch = string.match
dofile("APR-Core/libs/HereBeDragons/LibStub/LibStub.lua")
dofile("APR-Core/libs/AceSerializer-3.0/AceSerializer-3.0.lua")
local function noop() end

local function party(...)
    local group = { names = { ... }, clients = {}, now = 0, messages = {} }
    local timers = {}
    local function timer(delay, callback)
        local entry = { at = group.now + delay, callback = callback }
        function entry:Cancel() self.cancelled = true end
        timers[#timers + 1] = entry
        return entry
    end
    group.clock = { NewTimer = timer, After = timer }
    function group:run(seconds)
        local limit = self.now + (seconds or 0)
        for _ = 1, 10000 do
            local index
            for i, t in ipairs(timers) do
                if t.at <= limit and (not index or t.at < timers[index].at) then index = i end
            end
            if not index then self.now = limit; return end
            local t = table.remove(timers, index)
            self.now = t.at
            if not t.cancelled then t.callback() end
        end
        error("Unbounded timer loop")
    end
    function group:send(sender, prefix, payload, channel)
        assert(#payload <= 255)
        self.messages[#self.messages + 1] = { sender = sender, payload = payload, channel = channel }
        timer(0, function()
            for _, client in ipairs(self.clients) do
                if client.name ~= sender and not (self.drop and self.drop(sender, client.name, payload)) then
                    client.APR.PathSharing:OnAddonMessage("CHAT_MSG_ADDON", prefix, payload, channel, sender .. "-Home")
                end
            end
        end)
        return 0
    end
    return group
end

local function client(group, name, version)
    local c = setmetatable({ name = name, achievements = {}, quests = {}, profile = { enableAddon = true } },
        { __index = _G })
    group.clients[#group.clients + 1] = c
    c._G, c.C_Timer = c, group.clock
    c.dofile = featureLoader(function(path) return setfenv(assert(loadfile(path)), c)() end, c)
    local env = c.dofile("tests/lua/route_prefab_test_env.lua")
    local apr, data = c.APR, c.APRData.player
    local labels = { GROUP_ROUTE_SYNC_INVITE = "Invite from %s", GROUP_ROUTE_SYNC_WAIT = "Helping %s" }
    local locale = setmetatable(labels, { __index = function(_, k) return k end })
    function c.LibStub(lib)
        if lib == "AceLocale-3.0" then return { GetLocale = function() return locale end } end
        return LibStub(lib)
    end
    c.LE_PARTY_CATEGORY_INSTANCE = 2
    function c.GetTime() return group.now end
    function c.wipe(t) for k in pairs(t) do t[k] = nil end; return t end
    function c.InCombatLockdown() return c.combat end
    function c.GetNormalizedRealmName() return "Home" end
    function c.IsInGroup(category) return #group.names > 1 and (not category or group.instance) end
    function c.IsInRaid() return group.raid end
    function c.GetAchievementInfo(id) return id, nil, nil, c.achievements[id] or false end
    c.C_QuestLog = { IsQuestFlaggedCompletedOnAccount = function(id) return c.quests[id] or false end }
    c.C_ChatInfo = { SendAddonMessage = function(...) return group:send(name, ...) end }
    apr.Username = name
    apr.MissingQuests = {}
    function apr:SafeUnitName(unit)
        if unit == "player" then return name, "Home" end
        local i = 0
        for _, peer in ipairs(group.names) do
            if peer ~= name then
                i = i + 1
                if unit == "party" .. i then return peer, "Home" end
            end
        end
    end
    function apr:GetSettingsProfile() return c.profile end
    function apr:NewModule()
        return {
            RegisterMessage = function(self, key, fn) self[key] = fn end,
            SendMessage = function(self, key) self[key]() end,
            UnregisterAllEvents = noop,
        }
    end
    -- Keep native widgets and navigation inert. Drive their actual dialog callbacks.
    local function dialog(options, text, accept, cancel)
        assert(not c.dialog)
        local frame = { options = options, text = text, onAccept = accept, onCancel = cancel, dialogGeneration = 1 }
        function frame:Hide() c.dialog = nil end
        c.dialog = frame
        return frame
    end
    apr.UI = {
        ShowConfirmationDialog = function(_, settings, accept, cancel)
            return dialog(nil, settings.description, accept, cancel)
        end,
        ShowSelectionDialog = function(_, _, text, options, select) return dialog(options, text, select) end,
    }
    function c:choose(action)
        local d = assert(self.dialog)
        d:Hide()
        if action == "accept" then d.onAccept(); return end
        if action == "decline" then d.onCancel(); return end
        for _, option in ipairs(d.options) do
            if option.value == action and option.enabled ~= false then d.onAccept(option); return end
        end
        error("Missing dialog action " .. action)
    end
    local function action(step)
        c.actions = (c.actions or 0) + 1
        c.action = step
    end
    apr.stepHandlers = { PickUp = action, Done = action, HandleExtraLine = noop,
        RenderScenarioTravel = noop, RenderRequirements = noop, CheckCooldownSkips = noop, RenderScenarioProgress = noop }
    for _, file in ipairs({
        "utils/ClientUtils", "utils/PlayerUtils", "utils/QuestUtils", "utils/StepUtils",
        "features/questing/StepTransitions", "features/questing/DelveRoutes", "features/questing/StepRenderer",
        "config/Config_Route", "config/Config_Route_Prefabs",
        "features/group/PartyProtocol", "features/group/PartyFinderProtocol", "features/group/PathSharingProtocol",
        "features/group/PathSharing", "features/group/PathSharingImport", "features/group/RouteSyncRules",
        "features/group/RouteSync", "features/group/RouteSyncProgress", "features/group/RouteSyncUI",
    }) do
        c.dofile("APR-Core/" .. file .. ".lua")
    end
    function apr:GetGameVersion() return apr.GAME_VERSIONS[version or "Retail"] end
    function apr:GetPlayerParentMapID() return 51 end
    apr.GetMapInfoCached = noop
    function apr:GetPlayerEffectiveLevel() return 1 end
    c.UnitIsDeadOrGhost, apr.SetButton, apr.SkipStepCondition = noop, noop, noop
    apr.ShouldSojournerSkipStep, apr.MaybeSojournerPrompt, apr.CheckSojournerPartySync = noop, noop, noop
    apr.settings, apr.AFK = { profile = c.profile }, { HideFrame = noop }
    apr.currentStepImagePreview = { ClearPreviewImages = noop }
    apr.SendMessage, apr.Debug, apr.PrintInfo = noop, noop, noop
    apr.InitRouteTriggersSuggestion = noop
    apr.UpdateMapId, apr.InvalidatePlayerZoneCache = noop, noop
    apr.Arrow = { SetArrowActive = noop, SetCoord = noop }
    apr.currentStep = {
        previousState = {}, ButtonEnable = noop, PrepareRaidIcon = noop, SetProgressBar = noop,
        Reset = noop, RemoveStepContentPreservingNavigationUi = noop, AddExtraLineText = noop,
        AddQuestSteps = function(_, _, text) c.message = text end, ProgressBar = noop,
    }
    apr.party = { GetStepDescription = function(_, key, id) return key .. ":" .. id end, SendGroupMessage = noop }
    apr.party.RefreshPartyFrameAnchor = noop
    apr.navigation = { ScheduleRouteCheck = noop, Render = noop, ForceRefresh = noop }
    apr.StartPerformanceSample, apr.FinishPerformanceSample, apr.IsSojournerSkipActive = noop, noop, noop
    apr.XPBuffOverlay, apr.questOrderList = { QueueRefresh = noop }, { AddStepFromRoute = noop, DelayedUpdate = noop }
    apr.Buff, apr.RouteSelection = { RemoveAllBuffIcon = noop }, { RefreshFrameAnchor = noop }
    apr.map = { RemoveMapLine = noop, RemoveMinimapLine = noop }
    apr.routeconfig.SchedulePathUiRefresh = noop
    apr.routeconfig:InitRouteConfig()
    apr.UpdateStep = apr.RenderCurrentStep
    c.sync, c.data = apr.RouteSync, data
    function c:route(key, label, conditions)
        local route = env.route(key, label, conditions or {})
        route.expansion = apr:GetGameVersion() == apr.GAME_VERSIONS.Retail and apr.EXPANSIONS.Custom
            or apr.EXPANSIONS.Forever
        route.mapID = 51
        return route
    end
    function c:path(...)
        self.APRCustomPath.player = { ... }
        apr.routeconfig:SendCustomPathUpdate()
    end
    return c
end

local function guides(c)
    c:route("personal", "Original")
    local fast = c:route("fast", "Shortcut", { HasAchievement = 17 })
    fast.syncFallback = "walk"
    local normal = c:route("walk", "Walk", { DontHaveAchievement = 17 })
    normal.steps = {
        { PickUp = { 41 }, Coord = { x = 33, y = 44, mapID = 51 } },
        { Done = { 41 }, Coord = { x = 55, y = 66, mapID = 51 } },
        { RouteCompleted = true },
    }
    c:route("last", "Final")
end

local group = party("Leader", "Visitor", "Other")
local host, guest, other = client(group, "Leader"), client(group, "Visitor"), client(group, "Other")
for _, c in ipairs(group.clients) do guides(c) end
host.achievements[17] = true
host.data.walk = 2
host:path("Shortcut", "Final")
guest:path("Original")
other:path("Original")
assert(host.APR.ActiveRoute == "fast" and guest.APR.ActiveRoute == "personal")
host.sync:Open()
group:run()
assert(guest.dialog.text:find("Leader") and other.dialog)
guest:choose("accept")
other:choose("decline")
group:run()
assert(host.sync.session and guest.sync.session and not other.sync.session)
assert(host.APR.ActiveRoute == "walk" and guest.APR.ActiveRoute == "walk")
assert(host.sync.waiting and host.sync.waiting.peer == "Visitor-Home")
assert(not host.action, "Initial positions must arrive before running an advanced character's local action")
assert(host.message == "Helping Visitor" and host.sync.waiting.index == 1)
local initialPosition
for _, message in ipairs(group.messages) do
    if message.sender == "Visitor" and message.payload:find("|P|") then initialPosition = message.payload end
end
assert(initialPosition)
assert(other.APR.ActiveRoute == "personal" and not other.data.RouteSyncBackup and not other.APR.routeSyncFlags)
assert(guest.APRCustomPath.player[2] == "Final" and guest.data.walk == 1 and host.data.walk == 2)
assert(not guest.sync:CanEdit() and host.sync:CanEdit())
host.sync:Open()
assert(host.dialog.text:find("Visitor") and host.dialog.text:find("Leader") and not host.dialog.text:find("Other"))
-- A borrowed step can drive the arrow and shared display but cannot accept a
-- quest, run a quest action, or advance the saved character cursor.
local projection = host.APR:GetCurrentStep()
assert(projection.Coord.x == 33 and projection.Coord.y == 44 and projection.Zone == 51)
assert(projection.NoAutoAccept and projection.NoAutoTurnIn and not projection.PickUp)
local before = host.actions
host.APR:UpdateStep()
assert(not host.APR:AdvanceStep() and host.data.walk == 2 and host.actions == before)
host:choose("personal")
assert(not host.sync.waiting and host.APR:GetCurrentStep().Done[1] == 41)
assert(host.action and host.action.Done, "Leaving the waiting view renders the player's own objective")
host.sync:Open()
host:choose("follow")
assert(host.sync.waiting and host.sync.waiting.id == "main:1")
assert(guest.APR:AdvanceStep())
group:run(0.3)
assert(not host.sync.waiting and guest.data.walk == 2 and host.data.walk == 2)
for _, sender in ipairs({ "Visitor", "Other", "Outsider" }) do
    group:send(sender, host.APR.PathSharingProtocol.PREFIX, initialPosition, "PARTY")
end
group:run()
assert(not host.sync.waiting and not host.sync.session.positions["Other-Home"],
    "An old position, a non-participant and a non-member cannot rewind the companion view")
-- Both characters reach the terminal step before either peer's position is
-- broadcast. Completion must resume unaided when their positions arrive.
assert(host.APR:AdvanceStep() and guest.APR:AdvanceStep())
group:run(1)
assert(host.APR.ActiveRoute == "last" and guest.APR.ActiveRoute == "last",
    "Both participants should leave the waiting view and reach the next chapter")
assert(host.APRZoneCompleted.player.Walk and guest.APRZoneCompleted.player.Walk)
guest.sync:Open()
guest:choose("leave")
group:run()
assert(not host.sync.session and not guest.sync.session)
assert(host.APR.ActiveRoute == "fast" and guest.APR.ActiveRoute == "personal")
assert(not host.APR.routeSyncFlags and not guest.APR.routeSyncFlags)
assert(host.data.walk == 3 and guest.data.walk == 3, "Restoring personal queues preserves earned progress")

-- Instance chat works even when an older client never answers. An empty
-- initial path is allowed. Only the inviter can push a new selection.
local lobby = party("One", "Two", "Legacy")
lobby.instance = true
local one, two = client(lobby, "One"), client(lobby, "Two")
guides(one)
guides(two)
one.achievements[17], two.achievements[17] = true, true
two.data.RouteChoices = { Original = "personal" }
two:path("Original")
one.sync:Open()
lobby:run()
assert(#lobby.messages == 1 and lobby.messages[1].channel == "INSTANCE_CHAT")
two:choose("accept")
lobby:run(29)
assert(not one.sync.session.active and not two.data.RouteSyncBackup)
lobby:run(1)
assert(one.sync.session.active and two.sync.session.active)
assert(not one.sync.session.members["Legacy-Home"] and not two.sync.session.members["Legacy-Home"])
assert(not one.APR.ActiveRoute and not two.APR.ActiveRoute and not next(two.APRCustomPath.player))
two:path("Original")
assert(not next(two.APRCustomPath.player) and not two.APR.ActiveRoute, "A guest cannot replace the shared list")
one:path("Shortcut")
lobby:run()
assert(one.APR.ActiveRoute == "fast" and two.APR.ActiveRoute == "fast",
    "Everyone who accepted has the unlock, regardless of the older peer")
two.achievements[17] = false
lobby:run(65)
assert(two.APR:CanStartRoute("fast"), "The eligibility snapshot survives keepalives")
one:path("Shortcut", "Final")
lobby:run()
assert(one.APR.ActiveRoute == "walk" and two.APR.ActiveRoute == "walk",
    "A new host selection refreshes unlocks for all participants")
assert(not one.sync.waiting and not two.sync.waiting)
lobby.names = { "Legacy", "Two" }
two.APR.PathSharing:RefreshRoster()
assert(not two.sync.session and two.APR.ActiveRoute == "personal" and not two.data.RouteSyncBackup)
assert(two.data.RouteChoices.Original == "personal" and not two.data.RouteChoices.Walk
    and not two.data.RouteChoices.Shortcut, "Restoration must use the pre-session choices, even after reselection")

-- Consent is necessary even when clients are compatible. Declines and a
-- missing reply cannot turn an invitation into a one-player sync.
local lone = party("Solo", "Away", "Declines")
local inviter, away, declines = client(lone, "Solo"), client(lone, "Away"), client(lone, "Declines")
guides(inviter)
inviter:path("Original")
inviter.sync:Open()
lone:run()
local staleAccept = away.dialog.onAccept
declines:choose("decline")
lone:run(31)
staleAccept()
lone:run()
assert(not inviter.sync.session and not away.sync.session and not declines.sync.session)
assert(not inviter.data.RouteSyncBackup and inviter.APR.ActiveRoute == "personal")
for _, message in ipairs(lone.messages) do
    assert(not message.payload:match("|[FBP]|"), "Unaccepted invitations disclose no flags, plans or positions")
end

-- Once a player leaves, follow the new slowest player. A participant in
-- personal mode can finish their own chapter and switch back to help.
local trio = party("First", "Second", "Third")
local first, second, third = client(trio, "First"), client(trio, "Second"), client(trio, "Third")
for _, c in ipairs(trio.clients) do guides(c) end
first.data.walk, second.data.walk = 2, 2
first:path("Walk", "Final")
second:path("Original")
first.sync:Open()
trio:run()
second:choose("accept")
third:choose("accept")
trio:run()
assert(first.sync.waiting.peer == "Third-Home" and second.sync.waiting.peer == "Third-Home")
first.sync:Open()
first:choose("personal")
assert(first.APR:AdvanceStep())
trio:run(1)
assert(first.APR.ActiveRoute == "last" and second.APR.ActiveRoute == "walk")
first.sync:Open()
first:choose("follow")
assert(first.sync.waiting.key == "walk" and first.sync.waiting.peer == "Third-Home")
third.sync:Open()
third:choose("leave")
trio:run()
assert(not second.sync.waiting and first.sync.waiting.peer == "Second-Home")
assert(first.APR:GetCurrentStep().Coord.x == 55 and first.data.last == 1)
local detour = second:route("detour", "Detour")
detour.temporary = true
assert(second.APR:ActivateTemporaryRoute("detour", { kind = "instance" }))
trio:run(1)
assert(not first.sync.waiting and second.APR.ActiveRoute == "detour")
assert(second.APR:ClearTemporaryRoute())
trio:run(1)
assert(first.sync.waiting.peer == "Second-Home" and second.APR.ActiveRoute == "walk")
assert(second.APR:ActivateTemporaryRoute("detour", { kind = "instance" }))
first.sync:Open()
first:choose("leave")
trio:run()
assert(not second.sync.session and second.APRCustomPath.player[1] == "Original")
assert(second.APR:ClearTemporaryRoute())
assert(second.APR.ActiveRoute == "personal", "Leaving during a detour must restore the personal parent route")

-- A host's explicit variant choice can change without altering a single label.
local variants = party("Picker", "Follower")
local picker, follower = client(variants, "Picker"), client(variants, "Follower")
for _, c in ipairs(variants.clients) do
    c:route("old", "Same label")
    c:route("new", "Same label")
end
picker.data.RouteChoices = { ["Same label"] = "old" }
picker:path("Same label")
picker.sync:Open()
variants:run()
follower:choose("accept")
variants:run()
assert(picker.APR.ActiveRoute == "old" and follower.APR.ActiveRoute == "old")
picker.data.RouteChoices["Same label"] = "new"
picker.APR:ActivateRoute("new", "quest_log_suggestion")
picker.APR.routeconfig:SendCustomPathUpdate()
variants:run(1)
assert(picker.APR.ActiveRoute == "new" and follower.APR.ActiveRoute == "new",
    "The host must publish a new route key even when the path labels are identical")
local revision = picker.sync.session.rev
picker.APR.routeconfig:SendCustomPathUpdate()
variants:run()
assert(picker.sync.session.rev == revision, "An unchanged path does not restart the session")
picker.sync:Stop()
variants:run()
assert(picker.APR.ActiveRoute == "old" and picker.data.RouteChoices["Same label"] == "old")

-- Only one player stops receiving the slowest member's position updates.
-- Losing contact as the host ends the session. A guest leaves individually.
for _, observer in ipairs({ "Lead", "Companion" }) do
    local lag = party("Lead", "Companion", "Learner")
    local lead, companion, learner = client(lag, "Lead"), client(lag, "Companion"), client(lag, "Learner")
    for _, c in ipairs(lag.clients) do guides(c) end
    lead.data.walk, companion.data.walk = 2, 2
    lead:path("Walk")
    companion:path("Original")
    learner:path("Final")
    lead.sync:Open()
    lag:run()
    companion:choose("accept")
    learner:choose("accept")
    lag:run(1)
    assert(lead.sync.waiting.peer == "Learner-Home" and companion.sync.waiting.peer == "Learner-Home")
    lag.drop = function(sender, receiver, payload)
        return sender == "Learner" and receiver == observer and payload:find("|P|", 1, true)
    end
    lag:run(59)
    assert(lead.sync.waiting and companion.sync.waiting, "Allow a full heartbeat timeout")
    lag:run(6)
    if observer == "Companion" then
        assert(not companion.sync.session and companion.APR.ActiveRoute == "personal")
        assert(lead.sync.waiting.peer == "Learner-Home" and learner.sync.session,
            "An isolated guest must not end the session for the other players")
        assert(not lead.sync.session.members["Companion-Home"] and not learner.sync.session.members["Companion-Home"],
            "The remaining players must both receive the guest's departure")
        lead.sync:Stop()
        lag:run()
    end
    assert(not lead.sync.session and not companion.sync.session and not learner.sync.session,
        "The host must notify everyone when it loses contact with a current member")
    assert(lead.APR.ActiveRoute == "walk" and companion.APR.ActiveRoute == "personal" and learner.APR.ActiveRoute == "last")
    assert(not lead.sync.waiting and not companion.sync.waiting and lead.data.walk == 2 and learner.data.walk == 1)
end

-- Force the receiver's fingerprint job to yield after the host has already
-- announced its position. Initial guidance must not wait for a heartbeat.
local delayed = party("Slow", "Ahead")
local slow, ahead = client(delayed, "Slow", "Forever"), client(delayed, "Ahead", "Forever")
for _, c in ipairs(delayed.clients) do
    local long = c:route("long", "Long")
    for i = 1, 200 do long.steps[i] = { PickUp = { 1000 + i }, Coord = { mapID = 51, x = i % 99, y = 2 } } end
end
slow:path("Long")
ahead.data.long = 43
slow.sync:Open()
delayed:run()
ahead:choose("accept")
delayed:run(1)
assert(ahead.sync.waiting and ahead.sync.waiting.peer == "Slow-Home"
    and ahead.APR:GetCurrentStep().Coord.x == 1 and ahead.data.long == 43,
    "The host's first progress message should survive deferred plan verification")
assert(not ahead.action and slow.action.PickUp[1] == 1001)

-- Simulate /reload with only the saved character tables carried over.
local reloaded = client(party("Ahead"), "Ahead", "Forever")
reloaded.APRData = ahead.APR.PathSharingProtocol.Copy(ahead.APRData)
reloaded.APRCustomPath = ahead.APR.PathSharingProtocol.Copy(ahead.APRCustomPath)
reloaded.sync:Restore("player")
assert(not next(reloaded.APRCustomPath.player) and not reloaded.APRData.player.RouteSyncBackup)
assert(reloaded.APRData.player.long == 43, "Reload must only restore the queue and route choices")
delayed.raid = true
slow.APR.PathSharing:RefreshRoster()
ahead.APR.PathSharing:RefreshRoster()
assert(not slow.sync.session and not ahead.sync.session and not ahead.sync.waiting)
assert(not ahead.APR.ActiveRoute and slow.APR.ActiveRoute == "long")
local sent = #delayed.messages
delayed:run(120)
assert(#delayed.messages == sent, "Ending a session retires pending progress and heartbeat sends")

-- Matching labels do not imply matching guide definitions. Both clients must
-- return to their own list when the only other peer rejects a changed guide.
local conflict = party("Left", "Right")
local left, right = client(conflict, "Left"), client(conflict, "Right")
guides(left)
guides(right)
left:path("Walk")
right:path("Original")
right.APR.RouteQuestStepList.walk.steps[1].PickUp[1] = 92
left.sync:Open()
conflict:run()
right:choose("accept")
conflict:run(1)
assert(not left.sync.session and not right.sync.session)
assert(left.APR.ActiveRoute == "walk" and right.APR.ActiveRoute == "personal" and not right.data.walk)
assert(not left.data.RouteSyncBackup and not right.data.RouteSyncBackup)

-- Accepting a session alone must not install a custom guide. A superseded
-- import dialog cannot import anything after the host changes the selection.
local custom = party("Maker", "Reader")
local maker, reader = client(custom, "Maker"), client(custom, "Reader")
guides(maker)
guides(reader)
local recording = { label = "Recording", mapID = 51, steps = { { PickUp = { 89 } }, { RouteCompleted = true } } }
assert(maker.APR:RegisterCustomRoute("recorded", recording, true))
maker:path("Recording")
reader:path("Original")
maker.sync:Open()
custom:run()
reader:choose("accept")
custom:run()
assert(reader.dialog and reader.APR.ActiveRoute == "personal" and not reader.APRData.CustomRoute)
local oldImport = reader.dialog.onAccept
maker:path("Final")
custom:run()
oldImport()
assert(not reader.dialog and reader.APR.ActiveRoute == "last" and not reader.APRData.CustomRoute)
maker:path("Recording")
custom:run()
reader:choose("accept")
custom:run()
assert(reader.APR.ActiveRoute == "recorded" and reader.APRData.CustomRoute.recorded.steps[1].PickUp[1] == 89)
reader.APR.PathSharing:OnDisable()
custom:run()
assert(not maker.sync.session and not reader.sync.session)
assert(reader.APR.ActiveRoute == "personal" and maker.APR.ActiveRoute == "recorded")

-- Selecting a preset after consenting starts a fresh eligibility round.
-- A chapter already completed by the host is still needed by the guest.
local presets = party("Maker", "Member")
local leader, member = client(presets, "Maker"), client(presets, "Member")
for _, c in ipairs(presets.clients) do
    guides(c)
    local apr = c.APR
    apr.Level, apr.MaxLevelChromie, apr.PreviousMaxLvl = 30, 20, 25
    c.C_QuestLog.IsQuestFlaggedCompleted = function() return true end
    for _, key in ipairs({ "fast", "walk" }) do
        local route = apr.RouteQuestStepList[key]
        route.expansion = apr.EXPANSIONS.Midnight
        route.prefab = { [apr.PREFAB_TYPES.Speedrun] = 4 }
    end
    apr.RouteQuestStepList.walk.requiredRoute = { "personal" }
    apr.RouteQuestStepList.personal.conditions = { DontHaveAchievement = 17 }
end
leader.achievements[17] = true
leader.APRZoneCompleted.player.Original = true
leader.data.personal = 2
leader.sync:Open()
presets:run()
member:choose("accept")
presets:run()
member.APR.routeconfig:GetSpeedRunPrefab()
assert(not next(member.APRCustomPath.player))
leader.APR.routeconfig:GetSpeedRunPrefab()
presets:run(1)
assert(leader.APR.ActiveRoute == "personal" and member.APR.ActiveRoute == "personal")
assert(leader.sync.waiting and leader.sync.waiting.peer == "Member-Home")
assert(leader.APRCustomPath.player[2] == "Walk" and member.APRCustomPath.player[2] == "Walk")
member.achievements[17] = true
leader.APR.routeconfig:GetSpeedRunPrefab()
presets:run(1)
assert(leader.APR.ActiveRoute == "fast" and member.APR.ActiveRoute == "fast")
assert(not leader.sync.waiting and #member.APRCustomPath.player == 1)
leader.sync:Stop()
presets:run()
assert(not next(leader.APRCustomPath.player) and not next(member.APRCustomPath.player))
assert(leader.data.personal == 2 and member.data.personal == 1)

-- A refused Retail preset must not synchronize an empty replacement.
presets:run(11) -- Let the previous invitation expire.
member.achievements[17] = nil
leader:path("Final")
member:path("Original")
assert(member.APR.ActiveRoute == "personal")
leader.sync:Open()
presets:run()
member:choose("accept")
presets:run()
assert(leader.APR.ActiveRoute == "last" and member.APR.ActiveRoute == "last")
leader.APR.RouteQuestStepList.fast.prefab, leader.APR.RouteQuestStepList.walk.prefab = nil, nil
leader.APR.routeconfig:GetSpeedRunPrefab()
presets:run(1)
assert(leader.APRCustomPath.player[1] == "Final" and leader.APR.ActiveRoute == "last")
assert(member.APRCustomPath.player[1] == "Original" and member.APR.ActiveRoute == "personal")

-- Two consecutive actions in the same optional branch share a main-step
-- anchor. The later action must still wait for the earlier one.
local optional = party("Ahead", "Behind")
local early, late = client(optional, "Ahead"), client(optional, "Behind")
for _, c in ipairs(optional.clients) do
    local branch = c:route("bonus", "Bonus")
    branch.parallelSteps = { {
        conditions = {},
        steps = { { PickUp = { 53 } }, { Done = { 53 } } },
    } }
    c.data["bonus-ParallelStepsState"] = {
        activationSequence = 1, groups = { { activationOrder = 1, effectiveBeforeIndex = 1 } },
    }
end
early.data.bonus = 2
early:path("Bonus")
early.sync:Open()
optional:run()
late:choose("accept")
optional:run(1)
assert(early.sync.waiting and early.sync.waiting.id == "parallel:1:1" and early.sync.waiting.index == 1)
assert(not late.sync.waiting and early.data.bonus == 2 and late.data.bonus == 1)
assert(late.APR:AdvanceStep())
optional:run(1)
assert(not early.sync.waiting and early.action.Done[1] == 53)
-- Simulate losing a peer without a native roster update or an explicit leave.
optional.clients = { early }
optional:run(70)
assert(not early.sync.session and not early.data.RouteSyncBackup and early.data.bonus == 2)

print("Route sync: consent, common paths, companion views, position exchange and restoration passed")

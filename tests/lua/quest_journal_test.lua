-- Invented quests, routes and native frame lifecycle.
local locale = {
    QUEST_JOURNAL_ACTIVE_ROUTE_HEADING = "Active route",
    QUEST_JOURNAL_OTHER_ROUTES = "Other routes",
    QUEST_JOURNAL_ASSOCIATED_ROUTES = "Associated routes",
    QUEST_JOURNAL_ACCEPTED_VIA_APR = "APR provenance",
    QUEST_JOURNAL_OUTSIDE_APR_ROUTES = "Outside provenance",
    QUEST_JOURNAL_GUIDES = "APR Guides",
    QUEST_JOURNAL_START_ROUTE = "Start at this quest",
}
function LibStub()
    return { GetLocale = function() return locale end }
end
SOURCE, UNKNOWN = "Source", "Unknown"

local clock, timers = 0, {}
function GetTime() return clock end
C_Timer = { After = function(_, callback) timers[#timers + 1] = callback end }
local function Drain()
    while #timers > 0 do table.remove(timers, 1)() end
end

local frame, CreateTexture, trackerTip
function CreateFrame(kind, _, parent)
    if kind == "GameTooltip" then return trackerTip end
    if parent then
        local widget = {
            GetPoint = function(self) return unpack(self.point or {}) end,
            ClearAllPoints = function(self) self.point = nil end,
            SetPoint = function(self, ...) self.point = { ... } end,
            SetSize = function(self, width, height) self.width, self.height = width, height end,
            SetNormalTexture = function(self, file) self.file = file end,
            SetHighlightTexture = function(self, file) self.highlight = file end,
            SetMouseMotionEnabled = function(self, enabled) self.mouseMotionEnabled = enabled end,
            SetMouseClickEnabled = function(self, enabled) self.mouseClickEnabled = enabled end,
            SetScript = function(self, script, fn) self[script] = fn end,
            Show = function(self) self.shown = true end,
            Hide = function(self)
                local wasShown = self.shown
                self.shown = false
                if wasShown and self.OnHide then self:OnHide() end
            end,
            IsVisible = function(self) return self.shown end,
            textures = {},
            CreateTexture = CreateTexture,
        }
        if kind == "Button" then parent.button = widget else parent.hoverFrame = widget end
        return widget
    end
    frame = {
        registered = {},
        RegisterEvent = function(self, event) self.registered[event] = true end,
        UnregisterEvent = function(self, event) self.registered[event] = nil end,
        SetScript = function(self, _, callback) self.dispatch = callback end,
    }
    return frame
end
local function Send(event, ...)
    if frame.registered[event] then frame:dispatch(event, ...) end
end

local hooked = setmetatable({}, { __mode = "k" })
function hooksecurefunc(object, method, callback)
    if type(object) == "string" then object, method, callback = _G, object, method end
    hooked[object] = hooked[object] or {}
    local native = hooked[object][method] or object[method]
    hooked[object][method] = native
    object[method] = function(...)
        local result = native(...)
        callback(...)
        return result
    end
end

GameTooltip = {
    IsOwned = function(self, row) return row == self.owner end,
    IsShown = function(self) return self.shown end,
    SetOwner = function(self, owner, anchor)
        assert(anchor == "ANCHOR_LEFT")
        self.owner = owner
        self:ClearLines()
    end,
    ClearLines = function(self) self.lines, self.lineColors = {}, {} end,
    AddLine = function(self, value, r, g, b)
        self.lines[#self.lines + 1] = value
        self.lineColors[value] = { r, g, b }
    end,
    AddTexture = function(self, asset)
        assert(self.lines[#self.lines] == " " and asset:match("UI%-TooltipDivider%-Transparent$"))
        self.lines[#self.lines] = "divider"
    end,
    AddDoubleLine = function(self, label, value) self.lines[#self.lines + 1] = label .. " " .. value end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.owner, self.shown = nil, false end,
}
trackerTip = {}
for key, method in pairs(GameTooltip) do trackerTip[key] = method end
local callback, owner
EventRegistry = {
    RegisterCallback = function(_, event, fn, target)
        assert(event == "QuestMapLogTitleButton.OnEnter")
        callback, owner = fn, target
    end,
}
local function Hover(row)
    GameTooltip.owner, GameTooltip.shown = row, true
    GameTooltip.lines, GameTooltip.lineColors = { "Native quest title" }, {}
    callback(owner, row, row.questID)
    return table.concat(GameTooltip.lines, "|")
end

function CreateTexture(self)
    local texture = {
        GetPoint = function(self) return unpack(self.point or {}) end,
        ClearAllPoints = function(self) self.point = nil end,
        SetPoint = function(self, ...) self.point = { ... } end,
        SetAllPoints = function(self) self.fillsParent = true end,
        SetSize = function(self, width, height) self.width, self.height = width, height end,
        SetColorTexture = function(self, ...) self.color = { ... } end,
        SetTexture = function(self, value) self.file = value end,
        Show = function(self) self.shown = true end,
        Hide = function(self) self.shown = false end,
        SetShown = function(self, shown) self.shown = shown end,
    }
    self.textures[#self.textures + 1] = texture
    return texture
end
local title = {
    value = "Native quest title",
    GetText = function(self) return self.value end,
    SetText = function(self, value) self.value = value end,
    IsVisible = function() return true end,
    GetWidth = function() return 230 end,
    GetWrappedWidth = function(self) return self.wrappedWidth or 110 end,
    GetLineHeight = function() return 14 end,
    GetRect = function() return 20, 80, 230, 28 end,
    CalculateScreenAreaFromCharacterSpan = function(self, first, last)
        assert(first == 1 and last == #self.value)
        return self.lines
    end,
}
local row = { Text = title, Checkbox = {}, textures = {}, CreateTexture = CreateTexture }
local hudTitle = setmetatable({
    value = "Tracked quest",
    GetWidth = function(self) return self.layoutWidth end,
}, { __index = title })
local hudBlock = {
    HeaderText = hudTitle, HeaderButton = {},
    IsVisible = function() return true end,
    AdjustRightEdgeOffset = function(self, offset) self.rightEdgeOffset = self.rightEdgeOffset + offset end,
}
local trackerVisible, inCombat = false, false
function InCombatLockdown() return inCombat end
local function CreateTracker(isVisible)
    return {
        IsVisible = isVisible or function() return trackerVisible end,
        HookScript = function(self, script, fn) self[script] = fn end,
        EnumerateActiveBlocks = function(self, fn) if self.block then fn(self.block) end end,
        GetBlock = function(self, id)
            assert(self.block.id == id)
            self.block.rightEdgeOffset = 0
        end,
        GetExistingBlock = function(self, id) return self.block.id == id and self.block end,
        EndLayout = function(self, block)
            self.block = block
            self:GetBlock(block.id)
            block.HeaderText.layoutWidth = 230 + block.rightEdgeOffset - (block.itemButtonWidth or 0)
        end,
        MarkDirty = function(self) self:EndLayout(self.block) end,
        OnFreeBlock = function(self) self.block = nil end,
    }
end
local nativeCalls, visible, detailsVisible = 0, true, false
local header = { textures = {}, CreateTexture = CreateTexture }
local details = {
    Bg = {},
    BackFrame = header,
    IsVisible = function() return detailsVisible end,
    HookScript = function(self, event, fn) self[event] = fn end,
}
local adjacentBadge = {
    IsShown = function(self) return self.shown end,
    GetPoint = function() return "RIGHT", details.Bg, "TOPRIGHT", -6, -22 end,
}
UIParent = {}
local map = {
    DetailsFrame = details,
    GetParent = function() return UIParent end,
    GetChildren = function() return adjacentBadge end,
}
details.GetParent = function() return map end

local function ShowJournal()
    QuestScrollFrame = {
        IsVisible = function() return visible end,
        HookScript = function(self, _, fn) self.onShow = fn end,
        titleFramePool = {
            EnumerateActive = function()
                local active = row
                return function() local current = active; active = nil; return current end
            end,
        },
    }
    function QuestLogQuests_Update(questID)
        nativeCalls = nativeCalls + 1
        row.questID = questID
    end
    QuestMapFrame = map
    function QuestMapFrame_ShowQuestDetails(questID)
        details.questID = questID
        visible, detailsVisible = false, true
    end
    QuestObjectiveTracker, CampaignQuestObjectiveTracker = CreateTracker(), CreateTracker()
end

local activeQuests = { [501] = true, [510] = true, [521] = true }
C_QuestLog = { IsOnQuest = function(id) return activeQuests[id] == true end }
local current, immediate, autoOffer, noAutoAccept
function GetQuestID() return current end
function QuestGetAutoAccept() return autoOffer end
local function Receive(id)
    activeQuests[id] = true
    Send("QUEST_ACCEPTED", id)
end
function AcceptQuest()
    if immediate then Receive(current) end
end
C_GossipInfo = {
    SelectAvailableQuest = function(id)
        current = id
        Send("QUEST_DETAIL")
        if autoOffer and immediate then Receive(id) end
    end,
}

local character, profile = {}, { enableAddon = true }
local messages = {}
local scannedQuest
APR = {
    PlayerID = "Character A",
    ActiveRoute = "first",
    RouteQuestStepList = {
        first = {
            label = "Active guide",
            steps = { { PickUp = { 501 }, Qpart = { [502] = { 1 } } }, { IsQuestCompleted = 521 } },
            parallelSteps = { { steps = { { DroppableQuest = { Qid = 503 } } } } },
        },
        second = { label = "Another guide", scenarios = { { scenarioID = 4, steps = { { DoneDB = { 515 } } } } } },
        other = { label = "Another guide", steps = { { Done = { 502 } } } },
        duplicate = { label = "Another guide", steps = { { Done = { 502 } } } },
        imported = { { QpartPart = { [516] = { 1 } } } },
        incompatible = { gameVersion = "other", steps = { { PickUp = { 521 } } } },
    },
    GetGameVersion = function() return "current" end,
    GetCharacterSettings = function() return character end,
    GetSettingsProfile = function() return profile end,
    RegisterMessage = function(_, event, fn) messages[event] = fn end,
    QuestLogSuggestions = { Run = function(_, id) scannedQuest = id end },
    UI = { Tooltip = function(_, button, name, description) button.tooltip = { name, description } end },
}
APRData = { [APR.PlayerID] = { first = 1 } }
dofile("APR-Core/utils/SecretUtils.lua")
dofile("APR-Core/features/questing/Constants.lua")
dofile("APR-Core/utils/StepUtils.lua")
dofile("APR-Core/utils/QuestUtils.lua")
dofile("APR-Core/features/questing/RouteManager.lua")
dofile("APR-Core/features/questing/DelveRoutes.lua")
dofile("APR-Core/features/questing/StepTransitions.lua")
dofile("APR-Core/utils/ClientUtils.lua")
dofile("APR-Core/features/questing/QuestJournal.lua")
APR.GetStep = function() return { NoAutoAccept = noAutoAccept } end
APR.CanStartRoute = function() return true end
local journal = APR.QuestJournal
journal:Initialize()
assert(frame.registered.ADDON_LOADED)
ShowJournal()
Send("ADDON_LOADED", "NativeInterfaces")
assert(not frame.registered.ADDON_LOADED, "Demand-loaded hooks register once")

-- The optional details frame is created at login, after the native hooks are ready.
local alternateNotice = { IsShown = function(self) return self.shown end }
local alternateHeader = { AccountCompletedNotice = alternateNotice }
local alternateDetails = {
    BackFrame = alternateHeader,
    IsVisible = function(self) return self.shown end,
    HookScript = details.HookScript,
}
KT_QuestMapFrame = { DetailsFrame = alternateDetails }
function KT_QuestMapFrame_ShowQuestDetails(questID)
    alternateDetails.questID = questID
    if not alternateDetails.shown then
        alternateDetails.shown = true
        if alternateDetails.OnShow then alternateDetails:OnShow() end
    end
end

QuestLogQuests_Update(501)
trackerVisible = true
hudBlock.id = 501
QuestObjectiveTracker:EndLayout(hudBlock)
Drain()
assert(Hover(row) == "Native quest title| |APR Guides| |Active route|Active guide|divider|Source Unknown")
local logo = row.textures[1]
local hudLogo = hudBlock.HeaderButton.hoverFrame
assert(logo.shown and hudLogo.shown and not character.questJournalOrigins)
local task = {}
GameTooltip.owner, GameTooltip.lines = task, { "Map task" }
callback(owner, row, row.questID)
hudLogo:OnEnter()
assert(table.concat(trackerTip.lines, "|") == "APR Guides| |Active route|Active guide|divider|Source Unknown")
hudLogo:OnLeave()
assert(GameTooltip:IsOwned(task) and GameTooltip:IsShown() and table.concat(GameTooltip.lines, "|") == "Map task",
    "A stale journal event and tracker hover leave the world map tooltip alone")
assert(select(1, journal:GetStatus(503)), "The active declaration includes parallel steps and item starters")

-- A fresh snapshot belongs to the hovered quest. The native journal supplies its own tags.
do
    local normal = "Native quest title| |APR Guides| |Active route|Active guide|divider|Source Unknown"
    local secret = setmetatable({}, { __index = function() error("Inspected a restricted timer") end })
    local entries, elite, nativeTime, reads = {}, true, false, 0
    TIME_REMAINING, ELITE = "Remaining:", "Elite"
    function canaccessvalue(value) return not rawequal(value, secret) end
    function SecondsToTime(seconds)
        assert(seconds == 68 or seconds == 5, "Only format the matching, readable, live timer")
        return seconds .. "s"
    end
    function C_QuestLog.GetQuestTimers()
        reads = reads + 1
        return entries
    end
    function C_QuestLog.ShouldDisplayTimeRemaining(id)
        assert(id == 501)
        return nativeTime
    end
    function C_QuestLog.IsEliteQuest(id)
        assert(id == 501)
        return elite
    end
    local match = { questID = 501, questTimer = 68 }
    entries = { secret, { questID = secret, questTimer = 30 }, { questID = 502, questTimer = 20 }, match }
    assert(Hover(row) == "Native quest title| |APR Guides|Remaining: 68s| |Active route|Active guide|divider|Source Unknown")
    nativeTime = true
    assert(Hover(row) == normal and reads == 1, "The native timer takes precedence")
    nativeTime = secret
    assert(Hover(row) == normal and reads == 1, "Skip the timer if the native display flag is restricted")
    match.questTimer = 5
    hudLogo:OnEnter()
    assert(table.concat(trackerTip.lines, "|") == "APR Guides|Elite|Remaining: 5s| |Active route|Active guide|divider|Source Unknown")
    hudLogo:OnLeave()
    nativeTime, elite, match.questTimer = false, secret, secret
    hudLogo:OnEnter()
    assert(table.concat(trackerTip.lines, "|") == "APR Guides| |Active route|Active guide|divider|Source Unknown")
    hudLogo:OnLeave()
    for _, seconds in ipairs({ 0, -1, "68", secret }) do
        match.questTimer = seconds
        assert(Hover(row) == normal)
    end
    entries = { { questID = 502, questTimer = 20 } }
    assert(Hover(row) == normal, "Timers for other quests never appear")
    entries = secret
    assert(Hover(row) == normal)
    entries = nil
    assert(Hover(row) == normal)
    local before = reads
    GameTooltip.IsProtected = function() return true end
    inCombat = true
    assert(Hover(row) == "Native quest title" and reads == before, "Leave protected tooltips alone")
    inCombat, GameTooltip.IsProtected = false, nil
    C_QuestLog.GetQuestTimers, C_QuestLog.IsEliteQuest, C_QuestLog.ShouldDisplayTimeRemaining = nil, nil, nil
    canaccessvalue, TIME_REMAINING, ELITE, SecondsToTime = nil, nil, nil, nil
end

current, immediate = 502, true
APR:AcceptQuest()
QuestLogQuests_Update(502)
title.value = "Titre long avec une marque |A:quest-marker:14:14|a"
title.lines = { { right = 212, top = 108, bottom = 94 }, { right = 85, top = 94, bottom = 80 } }
Drain()
assert(Hover(row) ==
    "Native quest title| |APR Guides| |Active route|Active guide| |Other routes|Another guide|divider|APR provenance")
assert(table.concat(GameTooltip.lineColors["Active guide"], ",") == "1,1,1")
local gray = GameTooltip.lineColors["Another guide"]
assert(gray[1] > 0 and gray[1] < 1 and gray[1] == gray[2] and gray[2] == gray[3])
local nativeAddTexture = GameTooltip.AddTexture
GameTooltip.AddTexture = nil
assert(Hover(row) ==
    "Native quest title| |APR Guides| |Active route|Active guide| |Other routes|Another guide| |APR provenance")
GameTooltip.AddTexture = nativeAddTexture
assert(logo.shown and logo.file:match("APR_logo%.blp$") and #row.textures == 1)
assert(logo.point[1] == "LEFT" and logo.point[2] == title and logo.point[4] == 69 and logo.point[5] == 7)
assert(title.value == "Titre long avec une marque |A:quest-marker:14:14|a")
title.lines = { { right = 69, top = 94, bottom = 80 } }
title:SetText("Titre long sans marque")
Drain()
assert(logo.point[4] == 53, "A removed inline icon moves the existing logo")
title.lines, title.wrappedWidth = nil, 226
QuestLogQuests_Update(502)
Drain()
assert(logo.shown and logo.point[2] == row.Checkbox, "A full title leaves the logo by the tracking control")
title.wrappedWidth = nil

hudBlock.id = 502
QuestObjectiveTracker:EndLayout(hudBlock)
Drain()
assert(hudLogo.shown and hudLogo.point[2] == hudTitle and hudLogo.point[4] == 114)
assert(hudLogo.textures[1].fillsParent and hudLogo.textures[1].file == logo.file)
assert(hudLogo.mouseMotionEnabled and hudLogo.mouseClickEnabled == false and not hudLogo.OnClick)
local expectedHUDTooltip = "APR Guides| |Active route|Active guide| |Other routes|Another guide|divider|APR provenance"
hudLogo:OnEnter()
assert(trackerTip:IsOwned(hudLogo) and trackerTip:IsShown() and table.concat(trackerTip.lines, "|") == expectedHUDTooltip)
hudLogo:OnLeave()
assert(not trackerTip:IsShown(), "Leaving the logo closes its tooltip")
hudLogo:OnEnter()
Hover(row)
hudLogo:OnLeave()
assert(GameTooltip:IsOwned(row) and GameTooltip:IsShown() and not trackerTip:IsShown(),
    "Leaving the logo preserves another frame's tooltip")
hudLogo:OnEnter()
hudTitle.wrappedWidth = 128
hudTitle:SetText("Tracked quest |A:marker:12:12|a")
Drain()
assert(hudLogo.point[4] == 132)
assert(trackerTip:IsOwned(hudLogo) and table.concat(trackerTip.lines, "|") == expectedHUDTooltip,
    "Refreshing the logo does not append another copy of the tooltip")
hudTitle.wrappedWidth = nil
hudTitle:SetText("Tracked quest")
Drain()
assert(hudLogo.point[4] == 114)
hudBlock.itemButtonWidth = 20
hudBlock.poiButton = { IsShown = function() return true end }
hudTitle.wrappedWidth = 194
QuestObjectiveTracker:EndLayout(hudBlock)
Drain()
assert(hudTitle:GetWidth() == 194, "The title leaves room for both the logo and the native action button")
assert(hudLogo.point[1] == "LEFT" and hudLogo.point[2] == hudTitle and hudLogo.point[4] == 198)
assert(hudLogo.point[4] + hudLogo.width == 210, "The full title and logo fit before the action button")
hudBlock.poiButton = nil
hudTitle.lines = { { right = 214, top = 108, bottom = 94 }, { right = 75, top = 94, bottom = 80 } }
QuestObjectiveTracker:EndLayout(hudBlock)
Drain()
assert(hudLogo.point[2] == hudTitle and hudLogo.point[4] == 59 and hudLogo.point[5] == 7,
    "A wrapped title keeps the logo after its last line")
hudTitle.wrappedWidth, hudTitle.lines = nil, nil
profile.currentStepShowQuestTrackerLogo = false
journal:QueueRefresh()
Drain()
assert(not hudLogo.shown and logo.shown and not trackerTip:IsShown())
assert(hudTitle:GetWidth() == 210, "Disabling the logo returns its space to the title")
profile.currentStepShowQuestTrackerLogo = true
journal:QueueRefresh()
Drain()
assert(hudLogo.shown and #hudLogo.textures == 1 and hudBlock.HeaderButton.hoverFrame == hudLogo)
hudBlock.IsProtected = function() return true end
inCombat, hudTitle.wrappedWidth = true, 120
hudTitle:SetText("Tracked quest plus icon")
Drain()
assert(frame.registered.PLAYER_REGEN_ENABLED and hudLogo.point[4] == 114)
inCombat = false
Send("PLAYER_REGEN_ENABLED")
Drain()
assert(not frame.registered.PLAYER_REGEN_ENABLED and hudLogo.point[4] == 124)
hudLogo:OnEnter()
QuestObjectiveTracker:OnFreeBlock(hudBlock)
assert(not hudLogo.shown and not trackerTip:IsShown(), "A pooled HUD block releases its logo and tooltip")
CampaignQuestObjectiveTracker:EndLayout(hudBlock)
Drain()
assert(hudLogo.shown)
hudLogo:OnEnter()
current, immediate = 503, true
APR:AcceptQuest()
hudBlock.id = 503
CampaignQuestObjectiveTracker:EndLayout(hudBlock)
Drain()
assert(trackerTip:IsOwned(hudLogo) and table.concat(trackerTip.lines, "|") == "APR Guides| |Active route|Active guide|divider|APR provenance",
    "The open tooltip follows the quest represented by the reused block")
hudBlock.id = 515
CampaignQuestObjectiveTracker:EndLayout(hudBlock)
Drain()
assert(not hudLogo.shown and not trackerTip:IsShown(), "A reused HUD block reflects the new quest")
assert(hudTitle:GetWidth() == 210, "A reused block for an unmarked quest recovers its title width")
trackerVisible = false

-- Tracker providers can finish loading after the native journal has installed its hooks.
visible = false
local alternateVisible = true
local alternate = CreateTracker(function() return alternateVisible end)
KT_QuestObjectiveTracker = alternate
local alternateTitle = setmetatable({ value = "Alternate title", GetWidth = hudTitle.GetWidth }, { __index = title })
local alternateBlock = {
    id = 501, HeaderText = alternateTitle, HeaderButton = {}, IsVisible = hudBlock.IsVisible,
    AdjustRightEdgeOffset = hudBlock.AdjustRightEdgeOffset,
}
local lineTitle = setmetatable({ value = "Pooled title |A:quest-marker:14:14|a" }, { __index = title })
local pooledLine = { mode = "quest", Quest = { Id = 502 }, label = lineTitle, IsVisible = hudBlock.IsVisible }
local objectiveLine = { mode = "objective", Quest = pooledLine.Quest, label = title, IsVisible = hudBlock.IsVisible }
local lineTracker = { UpdateFormatting = function() end }
APR.QuestTracker = {
    GetPooledQuestTracker = function()
        local rows = { pooledLine, objectiveLine }
        return lineTracker, { GetHighestIndex = function() return #rows end, GetLine = function(i) return rows[i] end }
    end,
}
Send("PLAYER_ENTERING_WORLD")
alternate:EndLayout(alternateBlock)
Drain()
local alternateLogo = alternateBlock.HeaderButton.hoverFrame
assert(alternateLogo.shown and alternateTitle:GetWidth() == 214, "The alternate block reserves title space")

TrackedQuests = { IsVisible = function() return true end }
lineTracker:UpdateFormatting()
Drain()
local pooledLogo = pooledLine.hoverFrame
assert(pooledLogo.shown and pooledLogo.point[2] == lineTitle and not objectiveLine.hoverFrame)
assert(lineTitle.value == "Pooled title |A:quest-marker:14:14|a")
pooledLogo:OnEnter()
assert(table.concat(trackerTip.lines, "|") == expectedHUDTooltip, "The pooled title uses its own quest ID for hover")
pooledLine.mode = "objective"
lineTracker:UpdateFormatting()
Drain()
assert(not pooledLogo.shown and not trackerTip:IsShown(), "Reusing a quest title for an objective clears its logo")
pooledLine.mode, pooledLine.Quest = "quest", { Id = 515 }
lineTracker:UpdateFormatting()
Drain()
assert(not pooledLogo.shown, "A title outside the active route and acceptance receipts stays unmarked")
pooledLine.Quest.Id = 501
lineTracker:UpdateFormatting()
Drain()
assert(pooledLogo.shown and pooledLine.hoverFrame == pooledLogo and #pooledLogo.textures == 1)
profile.currentStepShowQuestTrackerLogo = false
journal:QueueRefresh()
Drain()
assert(not pooledLogo.shown and not alternateLogo.shown and alternateTitle:GetWidth() == 230)
profile.currentStepShowQuestTrackerLogo = true
alternate:OnFreeBlock(alternateBlock)
alternateVisible = false
TrackedQuests, KT_QuestObjectiveTracker = nil, nil
visible = true

QuestMapFrame_ShowQuestDetails(502)
Drain()
local detailsLogo = header.button
assert(detailsLogo.shown and detailsLogo.file == logo.file and detailsLogo.point[2] == header)
assert(detailsLogo.tooltip[1] == "APR" and detailsLogo.tooltip[2] == "Start at this quest")
detailsLogo:OnClick()
assert(scannedQuest == 502)
QuestMapFrame_ShowQuestDetails(502)
adjacentBadge.shown = true
Drain()
assert(detailsLogo.shown and detailsLogo.point[2] == adjacentBadge and detailsLogo.point[3] == "LEFT")
assert(adjacentBadge.shown and header.button == detailsLogo)
adjacentBadge.shown = false
details:OnShow()
Drain()
assert(detailsLogo.point[2] == header)
QuestMapFrame_ShowQuestDetails(501)
Drain()
assert(detailsLogo.shown, "Route search is available for quests accepted by the player")
detailsLogo:OnClick()
assert(scannedQuest == 501, "The button reads the current detail quest")
APR.RouteSync = { CanEdit = function() return false end }
scannedQuest = nil
detailsLogo:OnClick()
assert(not scannedQuest, "An already visible button cannot start a guest search")
journal:QueueRefresh()
Drain()
assert(not detailsLogo.shown, "Guests cannot select a route from the native journal")
APR.RouteSync = nil
journal:QueueRefresh()
Drain()
assert(detailsLogo.shown, "Leaving sync restores the shortcut even if the quest did not change")
QuestMapFrame_ShowQuestDetails(502)
Drain()
profile.enableAddon = false
journal:QueueRefresh()
Drain()
assert(not detailsLogo.shown, "A settings change refreshes details while the list is hidden")
profile.enableAddon = true
journal:QueueRefresh()
Drain()
assert(detailsLogo.shown)
visible, detailsVisible = true, false
details:OnHide()
assert(not detailsLogo.shown)

visible = false
KT_QuestMapFrame_ShowQuestDetails(502)
Drain()
local alternateDetailsLogo = alternateHeader.button
assert(alternateDetailsLogo and alternateDetailsLogo.shown and alternateDetailsLogo.file == detailsLogo.file,
    "The optional details panel has its own APR button even with all native surfaces hidden")
assert(alternateDetailsLogo.point[2] == alternateHeader and not detailsLogo.shown)
alternateDetailsLogo:OnClick()
assert(scannedQuest == 502)
alternateNotice.shown = true
KT_QuestMapFrame_ShowQuestDetails(501)
Drain()
assert(alternateHeader.button == alternateDetailsLogo and alternateDetailsLogo.point[2] == alternateNotice,
    "A quest change refreshes the header even while the panel stays visible")
alternateDetailsLogo:OnClick()
assert(scannedQuest == 501)
profile.enableAddon = false
journal:QueueRefresh()
Drain()
assert(not alternateDetailsLogo.shown)
profile.enableAddon = true
journal:QueueRefresh()
Drain()
assert(alternateDetailsLogo.shown)
alternateDetails.shown = false
alternateDetails:OnHide()
assert(not alternateDetailsLogo.shown)
visible = true

Receive(515)
QuestLogQuests_Update(515)
trackerVisible = true
Drain()
assert(Hover(row) == "Native quest title| |APR Guides| |Associated routes|Another guide" and not logo.shown)
assert(not hudLogo.shown)
assert(APR:ActivateRoute("second"))
Drain()
assert(logo.shown and #row.textures == 1
    and Hover(row) == "Native quest title| |APR Guides| |Active route|Another guide")
assert(table.concat(GameTooltip.lineColors["Another guide"], ",") == "1,1,1", "Activating a route turns its label white")
assert(hudLogo.shown and character.questJournalOrigins[515] == "outside")
hudLogo:OnEnter()
assert(table.concat(trackerTip.lines, "|") == "APR Guides| |Active route|Another guide")
assert(APR:ActivateRoute("first"))
Drain()
assert(not logo.shown and not hudLogo.shown and not trackerTip:IsShown(), "Logos follow the active route on both surfaces")
trackerVisible = false
Receive(516)
assert(select(2, journal:GetStatus(516)) == nil, "Flat imported routes are part of the catalog")
QuestLogQuests_Update(521)
Receive(521)
Drain()
assert(Hover(row) == "Native quest title| |APR Guides|Outside provenance")
local outsideMarker = row.textures[2]
assert(not logo.shown and outsideMarker.shown and outsideMarker.width == 10)
APR.RouteQuestStepList.new = { label = "New guide", steps = { { Done = { 521 } } } }
APR._routeLookupRevision = 1
messages.APR_Route_Catalog_Update()
Drain()
assert(Hover(row) == "Native quest title| |APR Guides| |Associated routes|New guide" and not outsideMarker.shown)

current, immediate = 510, false
APR:AcceptQuest()
current = 529
APR:AcceptQuest()
Receive(522)
Receive(510)
Receive(529)
Drain()
assert(select(2, journal:GetStatus(510)) == "apr")
assert(select(2, journal:GetStatus(529)) == "apr", "Overlapping requests retain distinct receipts")
assert(select(2, journal:GetStatus(522)) == "outside")

current, immediate = 523, false
APR:AcceptQuest()
immediate = true
AcceptQuest()
Drain()
assert(select(2, journal:GetStatus(523)) == "outside", "A manual retry owns its confirmation")

current, immediate = 524, false
APR:AcceptQuest()
Receive(524)
Send("QUEST_REMOVED", 524, false)
Drain()
assert(select(2, journal:GetStatus(524)) == "unknown", "A deferred receipt cannot revive an abandoned quest")
Receive(524)
assert(select(2, journal:GetStatus(524)) == "outside")
Send("QUEST_TURNED_IN", 524)
assert(select(2, journal:GetStatus(524)) == "unknown")

current, immediate = 525, false
APR:AcceptQuest()
clock = clock + 60
Receive(525)
assert(select(2, journal:GetStatus(525)) == "outside")

immediate, autoOffer = true, false
journal:RequestAcceptance(526, true, C_GossipInfo.SelectAvailableQuest, 526)
AcceptQuest()
assert(select(2, journal:GetStatus(526)) == "outside", "Selecting an offer does not accept it")
autoOffer = true
journal:RequestAcceptance(527, true, C_GossipInfo.SelectAvailableQuest, 527)
assert(select(2, journal:GetStatus(527)) == "apr", "An automatic selection can accept the quest itself")

current, noAutoAccept = 528, true
APR:AcceptQuest()
assert(not activeQuests[528] and select(2, journal:GetStatus(528)) == "unknown")

QuestLogQuests_Update(502)
profile.enableAddon = false
journal:QueueRefresh()
Drain()
assert(Hover(row) == "Native quest title" and not logo.shown and not outsideMarker.shown)
profile.enableAddon = true
visible = false
local calls = nativeCalls
assert(APR:ActivateRoute(nil))
assert(#timers == 0)
visible = true
QuestScrollFrame:onShow()
Drain()
assert(Hover(row) == "Native quest title| |APR Guides| |Associated routes|Active guide|Another guide|divider|APR provenance")
assert(nativeCalls == calls and logo.shown and not outsideMarker.shown)

-- Reload addon state while keeping only character SavedVariables.
for object, methods in pairs(hooked) do
    for key, fn in pairs(methods) do object[key] = fn end
end
hooked = setmetatable({}, { __mode = "k" })
row.textures = {}
activeQuests[510] = nil
dofile("APR-Core/features/questing/QuestJournal.lua")
journal = APR.QuestJournal
journal:Initialize()
Send("PLAYER_ENTERING_WORLD", false, true)
assert(frame.registered.QUEST_LOG_UPDATE)
Send("QUEST_LOG_UPDATE")
assert(not frame.registered.QUEST_LOG_UPDATE and not character.questJournalOrigins[510])
assert(character.questJournalOrigins[502] == "apr")
assert(Hover(row) == "Native quest title| |APR Guides| |Associated routes|Active guide|Another guide|divider|APR provenance")
character = {}
assert(Hover(row) == "Native quest title| |APR Guides| |Associated routes|Active guide|Another guide|divider|Source Unknown",
    "Provenance belongs to the character")

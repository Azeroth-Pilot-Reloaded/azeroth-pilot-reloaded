-- Invented quests, routes and native frame lifecycle.
local locale = {
    QUEST_JOURNAL_ACTIVE_ROUTE = "Route membership",
    QUEST_JOURNAL_ACCEPTED_VIA_APR = "APR provenance",
    QUEST_JOURNAL_OUTSIDE_APR_ROUTES = "Outside provenance",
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

local frame
function CreateFrame()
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

local ownedRow, lines
GameTooltip = {
    IsOwned = function(_, row) return row == ownedRow end,
    AddLine = function(_, value) lines[#lines + 1] = value end,
    AddDoubleLine = function(_, label, value) lines[#lines + 1] = label .. " " .. value end,
    Show = function() end,
}
local callback, owner
EventRegistry = {
    RegisterCallback = function(_, event, fn, target)
        assert(event == "QuestMapLogTitleButton.OnEnter")
        callback, owner = fn, target
    end,
}
local function Hover(row)
    ownedRow, lines = row, { "Native quest title" }
    callback(owner, row, row.questID)
    return table.concat(lines, "|")
end

local row = { Text = {}, textures = {} }
function row:CreateTexture()
    local texture = {
        SetPoint = function() end,
        SetSize = function(self, width, height) self.width, self.height = width, height end,
        SetColorTexture = function() end,
        Show = function(self) self.shown = true end,
        Hide = function(self) self.shown = false end,
    }
    self.textures[#self.textures + 1] = texture
    return texture
end
local nativeCalls, visible = 0, true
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
APR = {
    PlayerID = "Character A",
    ActiveRoute = "first",
    RouteQuestStepList = {
        first = {
            steps = { { PickUp = { 501 }, Qpart = { [502] = { 1 } } }, { IsQuestCompleted = 521 } },
            parallelSteps = { { steps = { { DroppableQuest = { Qid = 503 } } } } },
        },
        second = { scenarios = { { scenarioID = 4, steps = { { DoneDB = { 515 } } } } } },
        imported = { { QpartPart = { [516] = { 1 } } } },
        incompatible = { gameVersion = "other", steps = { { PickUp = { 521 } } } },
    },
    GetGameVersion = function() return "current" end,
    GetCharacterSettings = function() return character end,
    GetSettingsProfile = function() return profile end,
    RegisterMessage = function(_, event, fn) messages[event] = fn end,
}
APRData = { [APR.PlayerID] = { first = 1 } }
dofile("APR-Core/utils/SecretUtils.lua")
dofile("APR-Core/features/questing/Constants.lua")
dofile("APR-Core/utils/StepUtils.lua")
dofile("APR-Core/utils/QuestUtils.lua")
dofile("APR-Core/features/questing/RouteManager.lua")
dofile("APR-Core/features/questing/DelveRoutes.lua")
dofile("APR-Core/features/questing/StepTransitions.lua")
dofile("APR-Core/features/questing/QuestJournal.lua")
APR.GetStep = function() return { NoAutoAccept = noAutoAccept } end
APR.CanStartRoute = function() return true end
local journal = APR.QuestJournal
journal:Initialize()
assert(frame.registered.ADDON_LOADED)
ShowJournal()
Send("ADDON_LOADED", "NativeInterfaces")
assert(not frame.registered.ADDON_LOADED, "Demand-loaded hooks register once")

QuestLogQuests_Update(501)
assert(Hover(row) == "Native quest title|Route membership|Source Unknown")
assert(row.textures[1].shown and row.textures[2].width == 4 and not character.questJournalOrigins)
assert(select(1, journal:GetStatus(503)), "The active declaration includes parallel steps and item starters")

current, immediate = 502, true
APR:AcceptQuest()
QuestLogQuests_Update(502)
assert(Hover(row) == "Native quest title|Route membership|APR provenance")
assert(row.textures[1].shown and row.textures[2].width == 6 and #row.textures == 2)

Receive(515)
QuestLogQuests_Update(515)
assert(Hover(row) == "Native quest title" and not row.textures[1].shown and not row.textures[2].shown)
assert(APR:ActivateRoute("second"))
Drain()
assert(row.textures[1].shown and not row.textures[2].shown and Hover(row) == "Native quest title|Route membership")
Receive(516)
assert(select(2, journal:GetStatus(516)) == nil, "Flat imported routes are part of the catalog")
QuestLogQuests_Update(521)
Receive(521)
Drain()
assert(Hover(row) == "Native quest title|Outside provenance")
assert(not row.textures[1].shown and row.textures[2].width == 10)
APR.RouteQuestStepList.new = { steps = { { Done = { 521 } } } }
APR._routeLookupRevision = 1
messages.APR_Route_Catalog_Update()
Drain()
assert(Hover(row) == "Native quest title" and not row.textures[2].shown)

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

assert(APR:ActivateRoute("first"))
current, noAutoAccept = 528, true
APR:AcceptQuest()
assert(not activeQuests[528] and select(2, journal:GetStatus(528)) == "unknown")

QuestLogQuests_Update(502)
profile.enableAddon = false
journal:QueueRefresh()
Drain()
assert(Hover(row) == "Native quest title" and not row.textures[1].shown and not row.textures[2].shown)
profile.enableAddon = true
visible = false
local calls = nativeCalls
assert(APR:ActivateRoute(nil))
assert(#timers == 0)
visible = true
QuestScrollFrame:onShow()
Drain()
assert(Hover(row) == "Native quest title|APR provenance")
assert(nativeCalls == calls and not row.textures[1].shown and row.textures[2].shown)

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
assert(Hover(row) == "Native quest title|APR provenance")
character = {}
assert(Hover(row) == "Native quest title|Source Unknown", "Provenance belongs to the character")

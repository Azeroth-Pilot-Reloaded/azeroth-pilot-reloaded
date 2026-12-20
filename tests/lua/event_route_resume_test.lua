-- A saved Retail path has only a localized title shared by both factions.
local env = dofile("tests/lua/route_prefab_test_env.lua")
env.gameVersion = APR.GAME_VERSIONS.Retail
QUESTS_LABEL = "Quests"
dofile("APR-Core/features/questing/StepTransitions.lua")
dofile("APR-Core/features/questing/DelveRoutes.lua")
dofile("APR-Core/features/questing/EventRoutes.lua")
dofile("APR-Core/config/Config_Route.lua")

local function noop() end
function APR:CanAccessValue() return true end
function CreateFrame()
    return {
        SetScript = function(self, _, handler) self.dispatch = handler end,
        RegisterEvent = noop, UnregisterAllEvents = noop,
    }
end
C_Timer = { NewTimer = function(_, callback) return { fire = callback, Cancel = noop } end }
local function date(hour)
    return { year = 2041, month = 3, monthDay = 7, hour = hour, minute = 0 }
end
local count
function GetServerTime() return 72000 end
C_DateAndTime = { GetCurrentCalendarTime = function() return date(10) end }
C_Calendar = {
    GetMonthInfo = function() return date(10) end,
    GetNumDayEvents = function() return count end,
    GetDayEvent = function()
        return { calendarType = "HOLIDAY", eventID = 35, title = "Festival", startTime = date(9), endTime = date(11) }
    end,
}

-- Use the real path receiver so a catalogue-only update cannot pass as a resume.
local messages, renders = {}, 0
function APR.routeconfig:RegisterMessage(name, callback) messages[name] = callback end
function APR.routeconfig:SendMessage(name) messages[name]() end
function APR.routeconfig:SchedulePathUiRefresh() end
APR.currentStep, APR.Buff, APR.XPBuffOverlay = { Reset = noop }, { RemoveAllBuffIcon = noop }, { QueueRefresh = noop }
APR.questOrderList = { AddStepFromRoute = noop }
function APR:GetSettingsProfile() return { enableAddon = true } end
APR.InvalidatePlayerZoneCache, APR.UpdateMapId = noop, noop
function APR:UpdateStep() renders = renders + 1 end
APR.routeconfig:InitRouteConfig()

local events, title = APR.EventRoutes, "Festival - Quests"
for _, faction in ipairs({ "Alliance", "Horde" }) do
    local route = env.route(faction, title, { Faction = faction })
    route.expansion, route.mapID = APR.EXPANSIONS.Vanilla, 72
    route.schedule = { holidayID = 35, reset = "occurrence" }
    route.steps[2] = { Done = { 7 } }
    route.steps[3] = { RouteCompleted = true }
end

for _, faction in ipairs({ "Horde", "Alliance" }) do
    local other = faction == "Horde" and "Alliance" or "Horde"
    APR.Faction, count, renders = faction, nil, 0
    APRData.player = { [faction] = 2, [other] = 1 }
    APRCustomPath.player = { title, "Later" }
    events:Start()
    events.timer.fire()
    assert(select(3, APR:GetCurrentRouteMapIDsAndName()) == "")
    assert(not APR.ActiveRoute and not APR:CanStartRoute(faction))
    count = 1
    events.frame:dispatch("CALENDAR_UPDATE_EVENT_LIST")
    events.timer.fire()
    assert(APR.ActiveRoute == faction, "Late calendar data must resume the " .. faction .. " guide")
    assert(APR:CaptureStepContext().index == 2 and APRData.player[other] == 1)
    assert(not APR:CanStartRoute(other) and not APR._blockedRouteKey)
    events:Refresh()
    assert(renders == 1, "An unchanged calendar must not restart guidance")
    count = 0
    events:Refresh()
    assert(not APR.ActiveRoute and APR._blockedRouteKey == faction)
    assert(APRCustomPath.player[1] == title and APRCustomPath.player[2] == "Later")
    events:Stop()
end

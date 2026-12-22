-- Independent realm calendar, player and map. No shipped itinerary is required.
local locale = setmetatable({}, { __index = function(_, k) return k end })
function LibStub() return { GetLocale = function() return locale end } end
DAILY, WEEKLY, QUESTS_LABEL = "Journalier", "Hebdomadaire", "Quêtes"
HOUSING_DASHBOARD_LOCATION_LABEL = "Emplacement\194\160:"
local client, secret = "retail", {}
local player, completed, path = { ordinary = 7 }, { Ordinary = true }, {}
APRData, APRZoneCompleted, APRCustomPath = { test = player }, { test = completed }, { test = path }
APR = { PlayerID = "test", Faction = "Alliance", RouteQuestStepList = {}, routeconfig = {} }
dofile("APR-Core/utils/RouteUtils.lua")
function APR:GetGameVersion() return client end
function APR:CanAccessValue(value) return value ~= secret end
function APR:IsDelveRoute() return false end
function APR:GetPlayerEffectiveLevel() return 55 end
function APR:IsInScenarioMap(id) return id == 72 end
function APR:RegisterSupportedEvent(frame, event) frame.events[event] = true end
function CreateFrame()
    return {
        events = {},
        SetScript = function(self, _, handler) self.dispatch = handler end,
        UnregisterAllEvents = function(self) self.events = {} end,
    }
end
local epoch, missing, opened, daily, weekly = 60001, true, 0, 60120, 60240
function GetServerTime() return epoch end
local function date(hour, minute, day)
    return { year = 2041, month = 1, monthDay = day or 1, hour = hour, minute = minute }
end
local today = date(7, 59)
local entries = {
    { calendarType = "PLAYER", eventID = 22, title = "Other", startTime = date(6, 0), endTime = date(20, 0) },
    { calendarType = "HOLIDAY", eventID = 22, title = "Fête", startTime = date(8, 0), endTime = date(8, 5) },
}
C_DateAndTime = {
    GetCurrentCalendarTime = function() return today end,
    GetSecondsUntilDailyReset = function() if daily then return daily - epoch end end,
    GetSecondsUntilWeeklyReset = function() return weekly - epoch end,
}
C_Calendar = {
    OpenCalendar = function() opened = opened + 1 end,
    GetMonthInfo = function() return { year = 2040, month = 12 } end,
    GetNumDayEvents = function(offset, day)
        assert(offset == 1 and day == today.monthDay)
        if not missing then return #entries end
    end,
    GetDayEvent = function(_, _, index) return entries[index] end,
}
C_Map = { GetMapInfo = function(id) return { name = "Zone " .. id } end }
local poi, nearby, ridge, remaining, scenario
C_AreaPoiInfo = {
    GetAreaPOIForMap = function(id) assert(id == 72) return poi and { 78, 77, 79, 80 } or {} end,
    GetAreaPOIInfo = function(_, id)
        if id == 78 then return nearby end
        if id == 80 then return ridge end
        assert(id == 77)
        return poi
    end,
    GetAreaPOISecondsLeft = function() return remaining end,
}
C_ScenarioInfo = { GetScenarioInfo = function() return { scenarioID = scenario } end }
C_Timer = {
    NewTimer = function(delay, callback)
        return { delay = delay, fire = callback, Cancel = function(self) self.cancelled = true end }
    end,
}

dofile("APR-Core/data/models/Enums.lua")
dofile("APR-Core/features/questing/StepTransitions.lua")
dofile("APR-Core/features/questing/RouteManager.lua")
dofile("APR-Core/features/questing/EventRoutes.lua")
local routes = APR.EventRoutes
local data = APR.RouteQuestStepList
for _, mode in ipairs({ "daily", "weekly", "once", "occurrence", "repeatable" }) do
    data[mode] = {
        label = "Placeholder " .. mode, mapID = 72,
        schedule = { holidayID = 22, reset = mode },
        steps = { { PickUp = { 7 } }, { Done = { 7 } }, { RouteCompleted = true } },
    }
end
data.once.schedule.titleMapID = 93
data.repeatable.label = "Basin - Zone 72"
data.repeatable.schedule = { areaPoiID = 77, reset = "repeatable", scenarioID = 87, locationIndex = 1 }
data.repeatable.steps = { { DoScenario = { mapID = 72 }, Zone = 72 }, { RouteCompleted = true } }
data.nearby = {
    label = "Basin - Zone 72", mapID = 72,
    schedule = { areaPoiID = 78, reset = "repeatable", scenarioID = 81, locationIndex = 2 },
    steps = { { PickUp = { 9 } }, { DoScenario = { mapID = 72 } }, { RouteCompleted = true } },
}
data.ridge = {
    label = "Ridge", mapID = 72,
    schedule = { areaPoiID = 80, reset = "once", scenarioID = 83 },
    steps = { { DoScenario = { mapID = 72 } }, { RouteCompleted = true } },
}
data.lake = {
    label = "Lake - Zone 72", mapID = 72,
    schedule = { areaPoiID = 85, reset = "repeatable" },
    steps = { { DoScenario = { mapID = 72 }, Coord = { x = 25, y = 110 } }, { RouteCompleted = true } },
}
data.other = { label = "Other", conditions = { Faction = "Horde" }, schedule = { holidayID = 22, reset = "daily" } }
data.ordinary = { label = "Ordinary" }
local pathUpdates = 0
function APR.routeconfig:SendMessage(message)
    if message == "APR_Custom_Path_Update" then
        pathUpdates = pathUpdates + 1
        if not APR:CanStartRoute("daily") then APR:ActivateRoute(nil) end
    else
        assert(message == "APR_Route_Catalog_Update")
    end
end

routes:Start()
local firstBasin, secondBasin = "Basin - Zone 72 - Emplacement 1", "Basin - Zone 72 - Emplacement 2"
assert(data.repeatable.label == firstBasin and data.nearby.label == secondBasin)
local frame = routes.frame
assert(frame.events.AREA_POIS_UPDATED and frame.events.CALENDAR_UPDATE_EVENT_LIST and opened == 1)
routes.timer.fire()
assert(routes.timer.delay == 60 and not APR:ActivateRoute("daily"))
assert(APR:GetRouteVisibility("ordinary") == "visible")
missing = false
local stale = routes.timer
frame:dispatch("CALENDAR_UPDATE_EVENT_LIST")
stale.fire()
assert(stale.cancelled and routes.timer.delay == 0)
routes.timer.fire()
assert(routes.timer.delay == 59 and APR:GetRouteVisibility("daily") == "hidden")
assert(not APR:AddRouteToCustomPathByKey("daily") and #path == 0)
epoch, today = 60060, date(8, 0)
routes.timer.fire()
assert(APR:GetRouteVisibility("daily") == "visible" and APR:ActivateRoute("daily"))
assert(APR:GetRouteVisibility("other") == "hidden")
assert(routes.timer.delay == 60 and data.daily.label == "Fête - Journalier")
path[1] = data.daily.label
player.daily, player.weekly, player.once, player.occurrence = 2, 3, 3, 3
player["daily-SkippedStep"], player["daily-ParallelStepsState"] = 1, { enabled = true }
completed[data.weekly.label], completed[data.once.label], completed[data.occurrence.label] = true, true, true
assert(not APR:CanStartRoute("weekly") and APR:GetRouteVisibility("weekly") == "disabled")
local captured = APR:CaptureStepContext()
local before = pathUpdates
routes:Refresh()
assert(player.daily == 2 and pathUpdates == before and APR:IsStepContextCurrent(captured))
epoch, today, daily = 60120, date(8, 1), 146520
assert(not routes:IsActive("daily") and routes:IsActive("weekly"))
routes.timer.fire()
assert(player.daily == 1 and player["daily-SkippedStep"] == 0 and not player["daily-ParallelStepsState"])
assert(not APR:IsStepContextCurrent(captured) and pathUpdates == before + 1)
assert(player.weekly == 3 and routes.timer.delay == 120)
-- A reload after a weekly reset must use the previous saved deadline.
routes:Stop()
data.daily.label = "Placeholder daily"
-- Both forms existed: titles cached by route key and titles only saved in the path.
local oldFirst, oldSecond, oldRidge = "Basin - Zone 72 (12.5, 75.0)", "Basin - Zone 72 (50.0, 25.0)", "Ridge - Zone 72 (8.5, 30.0)"
player.EventRoutes.nearby = { label = oldSecond }
player.EventRoutes.ridge = { label = oldRidge }
player.EventRoutes.repeatable = {}
player.EventRoutes.lake = {}
path[2], path[3], path[4], path[5] = oldFirst, oldSecond, oldRidge, "Lake - Zone 72 (31.7, 42.8)"
function APR:GetPlayerMapPos(map, x, y)
    assert(map == 72 and x == 110 and y == 25)
    return 0.317, 0.428
end
player.RouteChoices = { [oldSecond] = "nearby", [oldFirst] = "repeatable" }
player.nearby, completed[oldRidge] = 2, true
epoch, today, weekly = 60240, date(8, 3), 665040
routes:Start()
assert(data.nearby.label == secondBasin and path[3] == secondBasin and player.nearby == 2)
assert(player.EventRoutes.nearby.label == secondBasin and player.RouteChoices[secondBasin] == "nearby")
assert(not player.RouteChoices[oldSecond] and not completed[oldRidge])
assert(path[4] == "Ridge - Zone 72" and completed[path[4]] and data.ridge.label == path[4])
assert(path[5] == "Lake - Zone 72" and not routes:IsActive("lake"))
assert(data.daily.label == path[1] and not routes:IsActive("daily"))
routes.timer.fire()
assert(player.weekly == 1 and APR:CanStartRoute("weekly") and not completed[data.weekly.label])
assert(player.once == 3 and player.occurrence == 3 and routes.timer.delay == 120)
epoch, today = 60360, date(8, 5)
assert(not APR:CanStartRoute("daily"))
routes.timer.fire()
assert(not APR.ActiveRoute and path[1] == data.daily.label and APR:GetRouteVisibility("daily") == "hidden")
-- New occurrence, same localized name. Permanent progress stays complete.
entries[2].startTime, entries[2].endTime = date(8, 5), date(8, 8)
routes:Refresh()
assert(player.occurrence == 1 and not completed[data.occurrence.label])
assert(player.once == 3 and completed[data.once.label])
assert(player.ordinary == 7 and completed.Ordinary)
entries[2].eventID = secret
routes:Refresh()
assert(not routes:IsActive("daily"))
entries[2].eventID, entries[2].startTime, daily = 22, date(8, 5), nil
routes:Refresh()
assert(not routes:IsActive("daily") and routes:IsActive("weekly"))
daily = 146520
entries[2].title = "New name"
routes:Refresh()
assert(path[1] == "New name - Journalier" and completed["New name - Zone 93"])

poi = { name = "Basin", isCurrentEvent = false }
frame:dispatch("AREA_POIS_UPDATED")
routes.timer.fire()
assert(not APR:CanStartRoute("repeatable"))
poi.isCurrentEvent, remaining = true, 20
routes:Refresh()
assert(not APR:CanStartRoute("repeatable"))
poi.position, poi.isLocked = { x = 0.125, y = 0.75 }, true
routes:Refresh()
assert(not APR:CanStartRoute("repeatable"))
poi.isLocked = false
nearby = { name = "Basin", position = { x = 0.5, y = 0.25 }, isCurrentEvent = true }
ridge = { name = "Ridge", position = { x = 0.085, y = 0.3 }, isCurrentEvent = true }
routes:Refresh()
assert(APR:CanStartRoute("repeatable") and routes.timer.delay == 20)
assert(APR:CanStartRoute("nearby") and data.nearby.label == secondBasin)
assert(path[2] == firstBasin and data.repeatable.label == firstBasin and player.EventRoutes.repeatable.label == firstBasin)
assert(player.RouteChoices[firstBasin] == "repeatable" and not player.RouteChoices[oldFirst])
assert(data.ridge.label == "Ridge - Zone 72" and not APR:CanStartRoute("ridge"))
poi.isCurrentEvent, nearby.position, nearby.name = false, { x = 0.19, y = 0.41 }, nil
routes:Refresh()
assert(not routes:IsActive("repeatable") and routes:IsActive("nearby"))
assert(data.nearby.label == secondBasin and path[3] == secondBasin and player.nearby == 2)
poi.isCurrentEvent, nearby.name = true, "Basin"
routes:Refresh()
assert(APR:ActivateRoute("repeatable"))
APR.stepHandlers, APR.worldCoordinateConverter, APR.Arrow, APR.currentStep = {}, {}, {}, {}
dofile("APR-Core/utils/StepUtils.lua")
dofile("APR-Core/features/questing/StepTravelHandlers.lua")
function APR:GetRouteSteps(key) return data[key].steps end
function APR:GetScenarioZoneInfo() end
function APR:GetMapInfoCached() return { name = "Zone" } end
function APR.worldCoordinateConverter:ConvertMapCoordinate(map, x, y)
    assert(map == 72 and x == 12.5 and y == 75)
    return { x = 100, y = 200 }
end
local arrows = 0
function APR.Arrow:SetCoord() arrows = arrows + 1 end
function APR.currentStep:AddQuestSteps(_, _, title) assert(title == firstBasin) end
local step = APR:GetStep(1)
APR.stepHandlers.RenderScenarioTravel(step, 1)
assert(arrows == 1 and not step.NoArrow and step.Coord.y == 200 and not data.repeatable.steps[1].Coord)
scenario = 81
assert(not routes:MatchesScenario("repeatable", 72))
scenario = 87
assert(routes:MatchesScenario("repeatable", 72) and not routes:MatchesScenario("repeatable", 75))
player.repeatable, completed[data.repeatable.label] = 3, true
routes:FinishRun("repeatable")
assert(player.repeatable == 1 and APR:CanStartRoute("repeatable"))
epoch = epoch + 20
assert(not APR:GetStep(1))
remaining = 0
routes.timer.fire()
assert(not routes:IsActive("repeatable"))
-- The addon can be disabled while the player still has a route selected.
assert(APR:ActivateRoute("daily"))
routes:Stop()
today, epoch = date(8, 9), 60600
routes:Start()
routes.timer.fire()
assert(not APR.ActiveRoute and path[1] == data.daily.label)
assert(path[2] == firstBasin and data.repeatable.label == firstBasin and data.nearby.label == secondBasin)
-- The full holiday range can cross a year boundary even when the daily
-- calendar entry only describes today's portion of the event.
local started = { year = 2040, month = 12, monthDay = 31, hour = 22, minute = 30 }
today, epoch = date(23, 59), 116345
function C_Calendar.GetHolidayInfo(_, _, index)
    assert(index == 2)
    return { startTime = started, endTime = date(9, 0, 2), name = "Festival" }
end
routes:Refresh()
assert(routes:IsActive("occurrence") and routes.timer.delay == 55)
player.occurrence = 2
today, epoch = date(0, 0, 2), 116400
routes.timer.fire()
assert(player.occurrence == 2 and data.occurrence.label == "Festival - Quêtes")
stale = routes.timer
routes:Stop()
stale.fire()
assert(stale.cancelled and not routes.timer and not next(frame.events) and not frame.dispatch)
client, before = "forever", opened
routes:Start()
assert(not routes.running and opened == before and not routes:IsActive("weekly"))

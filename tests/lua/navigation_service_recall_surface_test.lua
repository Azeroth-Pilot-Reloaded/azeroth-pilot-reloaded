local lib = dofile("tests/lua/navigation_engine_fixture.lua")
function LibStub() return lib end
dofile("APR-Core/libs/LibAPRNavigation-1.0/Services.lua")

local function point(x, z)
    return {instanceID = 1, uiMapID = 1, region = "test", x = x, y = 0, z = z}
end
local function recall(start, goal)
    return {kind = "item", sourceFree = true, hearthstone = true, seconds = 5, from = start, to = goal}
end
local function finish(job)
    for _ = 1, 1000 do
        local status, result, reason = job:Step(1, 1)
        if status ~= "planning" then return status, result, reason end
    end
    error("Service search did not finish")
end

-- Each floor is walkable, but there is no connection between floors.
local provider = {}
function provider:CreateCostJob(from, targets)
    local costs = {}
    for i, to in ipairs(targets) do
        if from.z == nil then
            costs[i] = {state = "unavailable", unresolvedSurface = true, unresolvedFrom = true}
        elseif from.z ~= to.z then
            costs[i] = {state = "no_path"}
        else
            costs[i] = {state = "ready", seconds = math.abs(to.x - from.x) / 7}
        end
    end
    return {Step = function() return "ready", {costs = costs} end}
end
function provider:CreatePathJob(from, to)
    assert(from.z and from.z == to.z)
    return {Step = function() return "ready", {path = {from, to}, seconds = math.abs(to.x - from.x) / 7} end}
end

for _, profile in ipairs({"retail", "forever"}) do
    local nav = setmetatable({profile = profile, env = {}}, lib.Instance)
    local recallSearches = 0
    function nav:CreateSearch(options)
        if not options.excludeHearthstones then recallSearches = recallSearches + 1 end
        return lib.Instance.CreateSearch(self, options)
    end

    local options = {start = point(0), goal = point(4200, 10), walkingProvider = provider, walkingSpeedCeiling = 7}
    local function expectWait()
        local job = nav:CreateServiceRouteSearch(options)
        local status, result = finish(job)
        assert(status == "waiting_data" and result == nil, "An unknown floor cannot justify a recall")
        assert(job.unresolvedSurface and job.unresolvedStartSurface)
    end
    expectWait()
    options.edges = {recall(options.start, options.goal)}
    expectWait()
    options.waitingData = true
    expectWait()
    assert(recallSearches == 0, "Wait before starting a second search")

    -- A new observation lets a fresh search distinguish a walk from a dead end.
    local function route(z, x)
        options.start, options.goal = point(0, z), point(x, 10)
        options.edges = {recall(options.start, options.goal)}
        return finish(nav:CreateServiceRouteSearch(options))
    end
    options.waitingData = nil
    local status, result = route(10, 4200)
    assert(status == "ready" and result.totalSeconds == 600 and result.withoutHearthstoneSeconds == 600)
    assert(result.segments[1].kind == "walk" and not result.hearthstoneAllowed)
    status, result = route(10, 4207)
    assert(status == "ready" and result.totalSeconds == 5 and result.withoutHearthstoneSeconds == 601)
    assert(result.segments[1].hearthstone and result.hearthstoneAllowed)
    status, result = route(20, 4200)
    assert(status == "ready" and result.totalSeconds == 5 and result.withoutHearthstoneSeconds == math.huge)
    assert(result.segments[1].hearthstone and result.hearthstoneAllowed)

    -- The inn is at the farther bank. Replanning must still end at the closer one.
    nav.serviceLocations = {{service = "bank", x = 80, y = 0}, {service = "bank", x = 70, y = 0}}
    function nav:NormalizeLocation(p) return point(p.x * 7000, 10) end
    function nav:CanWalk(a, b) return a.instanceID == b.instanceID end
    function nav:CreateEdgeBuild(context)
        local stone = recall(context.start, point(5600, 10))
        return {Step = function() return "ready", {stone}, {} end}
    end
    local function findBank(start)
        return finish(nav:CreateServiceSearch({query = {service = "bank"}, start = start,
            walkingProvider = provider, walkingSpeedCeiling = 7}))
    end
    local state, bank, reason = findBank(point(0))
    assert(state == "waiting_data" and not bank and reason == "origin_surface")
    state, bank = findBank(point(0, 10))
    assert(state == "ready" and bank.record == nav.serviceLocations[2] and bank.target.x == 4900)
    local trip = bank.itinerary
    assert(trip.goalIndex == 2 and trip.withoutHearthstoneSeconds == 700 and trip.totalSeconds == 105)
    assert(trip.hearthstoneAllowed and trip.segments[1].hearthstone and trip.segments[2].to.x == 4900)
end

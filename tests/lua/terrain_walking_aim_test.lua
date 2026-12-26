-- Verify what the player is sent toward, independently of the route's score.
local F = dofile("tests/lua/terrain_walking_cost_fixture.lua")
local active, notices, walkingProvider
local function distance(a, b)
    return math.sqrt((b.x - a.x)^2 + (b.y - a.y)^2)
end
local function copy(point)
    local result = {}
    for key, value in pairs(point) do result[key] = value end
    return result
end
local function yes() return true end
function IsIndoors() return false end
APR = {navigation = {
    GetActiveStep = function() return active end,
    IsObjectiveCurrent = yes,
    _helpers = {
        Enabled = yes, ContextCurrent = yes,
        WalkingProvider = function() return walkingProvider end,
        HasWalkingPath = function(step) return step and step.path and #step.path >= 2 end,
        Distance = distance, CopyLocation = copy, ReadableLocationValue = yes,
        TargetMapReached = yes, SameAccess = yes,
        SameLocationFields = function(a,b) return a.x == b.x and a.y == b.y and a.z == b.z end,
    },
}}
dofile("APR-Core/features/navigation/Constants.lua")
dofile("APR-Core/features/navigation/controller/NavigationWalking.lua")
dofile("APR-Core/features/navigation/controller/NavigationDisplay.lua")
local nav = APR.navigation
function nav:Notify() notices = notices + 1 end

for _, retail in ipairs({false, true}) do
    local provider, register, point, unit, engine = F.walking(retail)
    walkingProvider = provider
    APR.NavigationData = {profile = retail and "retail" or "forever"}
    APR.Arrow = {Active=true, x=1, y=1}
    local function plan(start, goal, faction, style)
        local job = provider:CreatePathJob(start, goal, {faction=faction, style=style, walkSpeed=7})
        local state, result = F.finish(job)
        assert(state == "ready", job.error or state)
        return result.path
    end
    local function follow(path, position, publishing)
        active = {kind="walk", instanceID=position.instanceID, from=path[1], to=path[#path], pathCursor=2, path=path}
        notices = 0
        local _, joined = nav:AdvanceWalkingPath(active, position, provider, publishing)
        if publishing then assert(joined and notices == 0) end
        return assert(nav:GetGuidanceTarget(), "The verified next turn stays visible")
    end

    -- An open field containing a hostile strip across the direct chord.
    register(function(x,y) return y == 5 and x >= 3 and x <= 6 and 16 or 0 end)
    local origin, goal = point(1,5), point(8,5)
    local path = plan(origin, goal, "Alliance", "balanced")
    assert(provider:CanFollowWalkingSegment(origin, goal, "outdoor"), "The chord is physically open")
    local aim = follow(path, origin)
    assert(aim ~= goal and aim.x < goal.x and math.abs(aim.y - origin.y) >= unit * .99)
    -- Clip against the rectangle independently of the terrain sampler.
    local function interval(a, b, low, high)
        if a == b then
            if a > low and a < high then return 0, 1 end
            return 1, 0
        end
        local t, u = (low - a) / (b - a), (high - a) / (b - a)
        return math.min(t, u), math.max(t, u)
    end
    local function clearsCamp(start, target)
        local x1, x2 = interval(start.x, target.x, 3 * unit, 7 * unit)
        local y1, y2 = interval(start.y, target.y, 5 * unit, 6 * unit)
        return math.max(x1, y1, 0) >= math.min(x2, y2, 1) - 1e-6
    end
    assert(clearsCamp(origin, aim), "The arrow must preserve the safe detour")
    local checks, measure = 0, engine.SegmentCost
    function engine.SegmentCost(world, a, b, options, work)
        assert(not work, "Steering may only inspect resident pages")
        checks = checks + 1
        return measure(world, a, b, options, work)
    end
    for _ = 1, 50 do nav:AdvanceWalkingPath(active, copy(origin), provider) end
    assert(notices == 0 and checks == 0, "Identical observations reuse the verified target")
    local halfway = copy(origin)
    halfway.x, halfway.y = (origin.x + aim.x) / 2, (origin.y + aim.y) / 2
    nav:AdvanceWalkingPath(active, halfway, provider)
    assert(clearsCamp(halfway, nav:GetGuidanceTarget()) and checks > 0)
    nav.retainedArrow = assert(nav:CaptureRetainedArrow(halfway))
    local moved = point(2.375,4.375)
    local retained = assert(nav:GetRetainedArrow(moved))
    assert(clearsCamp(moved, retained.walkPoint) and retained.Coord.x == retained.walkPoint.y
        and retained.Coord.y == retained.walkPoint.x, "Movement must refresh the displayed bearing while planning")
    checks = 0
    assert(nav:GetRetainedArrow(copy(moved)) == retained and checks == 0)
    nav.retainedArrow = nil
    engine.SegmentCost = measure

    -- Even a sub-yard deviation can clip a corner of the camp. The nearest
    -- projection may also lie across the strip, or the cursor be far behind.
    for _, sample in ipairs({point(2.375,5.375), point(2.625,4.25), point(2.75,4.375),
        point(3.125,4.375), point(6.125,3.125), point(7.375,4.375)}) do
        follow(path, origin)
        nav:AdvanceWalkingPath(active, sample, provider)
        local target = assert(nav:GetGuidanceTarget())
        assert(distance(sample, target) > 0 and clearsCamp(sample, target), "Rejoin the detour on safe ground")
    end

    -- Only the untravelled fraction of a leg can justify a new crossing.
    local clipped = {origin, copy(goal), point(6,6), walkingCosts=path.walkingCosts}
    clipped[2].walkingCost, clipped[2].hostileDistance = 83 * unit, 4 * unit
    clipped[3].walkingCost = math.sqrt(5) * unit
    assert(not provider:CanShortcutWalkingPath(point(6.6,5), clipped, 2, .8, 3, clipped[3]))

    local friendly = plan(origin, goal, "Horde", "balanced")
    assert(follow(friendly, origin).x == goal.x, "Friendly ground keeps the direct bearing")
    local long = plan(origin, point(15,5), "Alliance", "balanced")
    assert(clearsCamp(origin, follow(long, origin)), "An interpolated aim cannot cut across the camp")
    -- A prepared join describes an earlier observation. An updated position
    -- must be tested before using it, even when the final chord is walkable.
    path.liveJoinIndex = #path
    assert(clearsCamp(halfway, follow(path, halfway, true)))
    assert(follow(path, path[#path - 1], true).x == goal.x, "A late plan can still rejoin beyond the camp")

    register(function(_,y) return y == 6 and 1 or 0 end)
    local road = plan(origin, goal, "Alliance", "roads")
    assert(follow(road, origin).y > origin.y, "Guidance preserves a preferred road even without enemies")
    local straight = plan(origin, goal, "Alliance", "fastest")
    assert(follow(straight, origin).x == goal.x)
end

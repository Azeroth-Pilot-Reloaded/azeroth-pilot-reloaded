local fixture = dofile("tests/lua/navigation_fixture.lua")

local function point(map, x, y)
    return { instanceID = 1, uiMapID = map, x = x or 0, y = y or 0, region = "area:" .. map }
end

local a, b, c = point(101), point(102), point(103)
local function portal(id, seconds, requirements)
    return { id = id, kind = "portal", from = a, to = b, seconds = seconds, requirements = requirements }
end

local function route(nav, start, goal, expected, options)
    local request = options or {}
    request.start, request.goal = start, goal
    local job = nav:CreateZoneRoute(request)
    for _ = 1, 200 do
        local status, result, metadata = job:Step(1, 1)
        assert(job.workLastStep <= 1)
        if status ~= "planning" then
            assert(status == expected, "Expected " .. expected .. ", got " .. status)
            if status == "ready" then return result end
            assert(result == nil)
            return metadata
        end
    end
    error("Zone route never finished")
end

for _, profile in ipairs({ "retail", "forever" }) do
    fixture.profile = profile
    fixture:Load({})
    local lib = LibStub("LibAPRNavigation-1.0")
    local revision, completed = 0, false
    local function navigator(connections, config)
        revision = revision + 1
        lib:RegisterData(profile, "directions", { connections = connections, config = config }, revision)
        return lib:New({ profile = profile, environment = {
            getCharacter = function() return { mapID = 109 } end,
            getMapInfo = function() return { mapType = 3, parentMapID = 0 } end,
            isQuestCompleted = function() return completed end,
        } })
    end
    local function crossing(nav, start, goal, id, seconds, options)
        local result = route(nav, start, goal, "ready", options)
        assert(result.segments[2].id == profile .. ":" .. id, result.segments[2].id)
        assert(result.totalSeconds == seconds)
        return result
    end
    local function blocked(nav, start, goal, id, pending)
        local meta = route(nav, start, goal, "no_path")
        assert(#meta.blockers == 1 and meta.blockers[1].id == profile .. ":" .. id)
        assert(meta.waitingData == pending)
        return meta.blockers[1]
    end

    -- The simulated departure map is the entrance map, even on a later leg.
    local wrong = portal("wrong", 1, { mapID = 109 })
    local open = portal("open", 4, { maps = { 101 } })
    local nav = navigator({ wrong, open })
    crossing(nav, a, b, "open:forward", 4)
    local feeder = { id = "feeder", kind = "boat", from = c, to = a, seconds = 2 }
    nav = navigator({ feeder, wrong, open })
    local chain = crossing(nav, c, b, "feeder:forward", 6)
    assert(chain.segments[4].id == profile .. ":open:forward")

    local gate = portal("gate", 1, { quest = 501 })
    nav = navigator({ gate, portal("other", 4, { quest = 502 }) })
    assert(blocked(nav, a, b, "gate:forward", false).blockedRequirements.quest == 501)
    completed = nil
    blocked(nav, a, b, "gate:forward", true)
    completed = true
    crossing(nav, a, b, "gate:forward", 1)

    -- If the selected gate closes between ranking and materialization, the
    -- full planner must get a chance to evaluate the other crossing.
    nav = navigator({ gate, open })
    local createBuild = nav.CreateEdgeBuild
    function nav:CreateEdgeBuild(context)
        completed = false
        return createBuild(self, context)
    end
    route(nav, a, b, "fallback")
    crossing(nav, a, b, "open:forward", 4)

    -- The radius is measured from the observed player, never the simulated
    -- start. Reuse the same graph as the player moves between requests.
    local near = portal("near", 1)
    near.originRadius, near.bidirectional, near.copper = 5, true, 3
    nav = navigator({ near, open, feeder })
    crossing(nav, a, b, "open:forward", 4, { budget = 3 })
    for _, origin in ipairs({ point(101, 3, 5), b, {} }) do
        crossing(nav, a, b, "open:forward", 4, { budget = 3, playerPosition = origin })
    end
    local boundary = point(101, 3, 4)
    crossing(nav, a, b, "open:forward", 4, { budget = 2, playerPosition = boundary })
    local paid = crossing(nav, a, b, "near:forward", 1, { budget = 3, playerPosition = boundary })
    assert(paid.totalCopper == 3)
    crossing(nav, b, a, "near:reverse", 1, { budget = 3, playerPosition = b })
    crossing(nav, c, b, "feeder:forward", 6, { budget = 3, playerPosition = c })
    route(nav, b, a, "fallback", { budget = 3 })
    nav = navigator({ near, open }, { ZoneRoutes = { [102] = "near" } })
    crossing(nav, a, b, "open:forward", 4, { budget = 3 })

    -- A listed entrance wins even over a faster crossing. Access and pending
    -- diagnostics belong to the requested direction only.
    local preferred = portal("preferred", 7, { any = { { mapID = 101 }, { quest = 503 } } })
    preferred.bidirectional = true
    local alternate = portal("alternate", 1)
    alternate.bidirectional = true
    local config = { ZoneRoutes = { [101] = "preferred", [102] = "preferred" } }
    nav = navigator({ alternate, preferred }, config)
    crossing(nav, a, b, "preferred:forward", 7)
    blocked(nav, b, a, "preferred:reverse", false)
    completed = nil
    crossing(nav, a, b, "preferred:forward", 7)
    blocked(nav, b, a, "preferred:reverse", true)
    completed = true
    crossing(nav, b, a, "preferred:reverse", 7)
    completed = false
    preferred.requirements = { mapID = 102 }
    nav = navigator({ alternate, preferred }, config)
    crossing(nav, b, a, "preferred:reverse", 7)
    blocked(nav, a, b, "preferred:forward", false)
    preferred.requirements = { mapID = 101, quest = 504 }
    nav = navigator({ alternate, preferred }, config)
    blocked(nav, a, b, "preferred:forward", false)
    blocked(nav, b, a, "preferred:reverse", false)
    completed = nil
    blocked(nav, a, b, "preferred:forward", true)
    blocked(nav, b, a, "preferred:reverse", false)
    completed = false

    -- Both landings share a walking region. The gated map, not the order
    -- of the two refusals, distinguishes the requested direction.
    local inner, offset = point(102, 3), point(102, 8)
    inner.region, offset.region = a.region, a.region
    preferred.to, preferred.requirements = inner, nil
    nav = navigator({ preferred }, { ZoneRoutes = config.ZoneRoutes, MapRequirements = { [102] = { quest = 507 } } })
    blocked(nav, a, offset, "preferred:forward", false)
    blocked(nav, offset, a, "preferred:reverse", false)

    -- Coincidence is not a walking proof from a shared observer to a gated
    -- point, or from the gated point to the reverse portal's departure.
    local observer = point(102)
    observer.phaseAgnostic = true
    local shared = portal("shared", 1)
    shared.to, shared.bidirectional = observer, true
    local gated = { MapRequirements = { [102] = { quest = 505 } } }
    nav = navigator({ shared }, gated)
    crossing(nav, a, observer, "shared:forward", 1)
    crossing(nav, observer, a, "shared:reverse", 1)
    route(nav, a, b, "fallback")
    route(nav, b, a, "fallback")
    local ordinary = portal("ordinary", 5)
    ordinary.bidirectional = true
    nav = navigator({ shared, ordinary }, gated)
    blocked(nav, a, b, "ordinary:forward", false)
    blocked(nav, b, a, "ordinary:reverse", false)
    completed = true
    crossing(nav, a, b, "shared:forward", 1)
    crossing(nav, b, a, "shared:reverse", 1)

    -- Exact mandatory endpoints cannot autoconnect, even to themselves.
    local landing, departure = point(102), point(102)
    landing.noAutoconnect, departure.noAutoconnect, departure.phaseAgnostic = true, true, false
    local enter, leave = portal("enter", 2), portal("leave", 3)
    enter.to, leave.from, leave.to = landing, departure, c
    nav = navigator({ enter, leave })
    crossing(nav, a, c, "enter:forward", 5)
    departure.phaseAgnostic = true
    nav = navigator({ enter, leave })
    route(nav, a, c, "fallback")

    -- A preferred bidirectional crossing can connect two mandatory terminals
    -- within one region. Only their exact endpoints identify the direction.
    local left, right = point(101, 2), point(102, 4)
    left.noAutoconnect, right.noAutoconnect, right.region = true, true, left.region
    preferred.from, preferred.to, preferred.requirements = left, right, { quest = 506 }
    alternate.from, alternate.to = left, right
    nav = navigator({ alternate, preferred }, config)
    crossing(nav, right, left, "preferred:reverse", 7)
    completed = false
    blocked(nav, right, left, "preferred:reverse", false)
end

-- Loading the same map in stages must not require clearing any navigation cache.
local fixture = dofile("tests/lua/navigation_fixture.lua")

local function point(map, x, key)
    return {
        space = "world", instanceID = 7, uiMapID = map, x = x, y = 50,
        region = "area:" .. map, accessKey = key,
    }
end

local function portal(id, from, to)
    return { id = id, kind = "portal", from = from, to = to, seconds = 3 }
end

local function navigator(data, env)
    fixture:Load(data)
    return LibStub("LibAPRNavigation-1.0"):New({ profile = fixture.profile, environment = env })
end

local function finish(job)
    for _ = 1, 100 do
        local state, result, meta = job:Step(8)
        if state ~= "planning" then return state, result, meta end
    end
    error("Unfinished synthetic trip")
end

local function search(nav, start, goal, edges, seconds)
    local state, result = finish(nav:CreateSearch({ start = start, goal = goal, edges = edges, walkSpeed = 7 }))
    if seconds then
        assert(state == "ready" and result.totalSeconds == seconds, "Expected a trip of " .. seconds .. " s")
    else
        assert(state == "no_path", "Unexpected path through an access boundary")
    end
end

local function ancestry()
    local start, child, open, independent = point(1, 0), point(2, 10), point(3, 10), point(4, 20)
    local root = { mapType = 3, parentMapID = 0 }
    local maps = {
        [1] = root, [4] = root, [3] = { mapType = 5, parentMapID = 30 },
        [5] = { mapType = 4, parentMapID = 20 }, [6] = { mapType = 6, parentMapID = 20 },
    }
    local completed = false
    local gate = portal("gate", start, child)
    gate.bidirectional = true
    local nav = navigator({
        config = { MapRequirements = { [20] = { quest = 77 } } },
        connections = {
            gate, portal("free", start, open), portal("independent", start, independent),
        },
        entrances = { {
            id = "cave", kind = "dungeon", reviewStatus = "confirmed",
            interiorMapIDs = { 90 }, exterior = child,
        } },
    }, {
        getMapInfo = function(id) return maps[id] end,
        isQuestCompleted = function(id) return id == 77 and completed end,
    })
    local edges, meta = nav:BuildEdges({ start = start, goal = independent })
    assert(#edges == 1 and meta.waitingData and meta.scopedWaitingData and not meta.reason)
    assert(#meta.blockedEdges == 3)
    for _, edge in ipairs(meta.blockedEdges) do
        assert(edge.pendingData and nav:CheckRequirements(edge.blockedRequirements, {}) == nil)
        assert(not nav:GetRequirementFailures(edge.blockedRequirements, {}), "No invented player requirement")
    end
    local rule, pending = nav:GetMapAccessRequirements(2)
    assert(not rule and pending)
    local closed = nav:GetTravelRequirements({ quest = 77 }, child, open)
    assert(nav:CheckRequirements(closed, {}) == false, "A known refusal takes precedence over missing ancestry")
    local plans = nav:GetQuestUnlockPlans({ { blockedRequirements = closed } })
    assert(#plans == 1 and #plans[1].goals == 1 and plans[1].goals[1].questID == 77)
    local observer = point(2, 10)
    observer.phaseAgnostic = true
    assert(nav:GetTravelRequirements(nil, start, observer) == nil)
    search(nav, start, independent, edges, 3)
    search(nav, start, child, edges)
    local nearby = point(2, 11)
    -- Access can prevent even the diagnostic graph from walking between
    -- the portal and an offset objective. That wait belongs to this request.
    local _, arrival = nav:BuildEdges({ start = start, goal = nearby })
    local _, departure = nav:BuildEdges({ start = nearby, goal = start })
    assert(arrival.waitingData and arrival.reason == "pending_map_access")
    assert(departure.waitingData and departure.reason == "pending_map_access")
    local allowed, waiting = nav:CanWalkJourney(child, nearby)
    assert(not allowed and waiting and not nav:CanWalkJourney(nearby, child))
    local raw = point(2, 11)
    raw.region = nil
    allowed, waiting = nav:CanWalkJourney(raw, child)
    assert(not allowed and waiting, "Missing native geometry also defers a join")
    local entrance, reason = nav:GetEntranceForMap(90)
    assert(not entrance and reason == "pending_data")
    local function zone(goal) return finish(nav:CreateZoneRoute({ start = start, goal = goal })) end
    local state, _, coverage = zone(child)
    assert(state == "no_path" and coverage.waitingData)
    assert(zone(independent) == "ready")

    -- A partial record is still missing information about the outdoor parent.
    maps[2], maps[30] = { mapType = 5 }, root
    edges, meta = nav:BuildEdges({ start = start })
    assert(#edges == 2 and meta.waitingData and #meta.blockedEdges == 2)
    search(nav, start, open, edges, 3)
    rule, pending = nav:GetMapAccessRequirements(3)
    assert(not rule and not pending)
    assert(nav:CanWalk(open, point(3, 9)))

    maps[2] = { mapType = 5, parentMapID = 20 }
    edges, meta = nav:BuildEdges({ start = start, goal = nearby })
    assert(#edges == 2 and not meta.waitingData and not meta.reason and #meta.blockedEdges == 2)
    allowed, waiting = nav:CanWalkJourney(child, nearby)
    assert(not meta.blockedEdges[1].pendingData and not allowed and not waiting)
    entrance, reason = nav:GetEntranceForMap(90)
    assert(not entrance and reason == "requirements_unmet")
    state, _, coverage = zone(child)
    assert(state == "no_path" and not coverage.waitingData)
    assert(nav:CanWalk(point(5, 1), point(5, 2)) and nav:CanWalk(point(6, 1), point(6, 2)),
        "Independent interiors and orphan maps do not inherit their presentation parent's rule")
    completed = true
    edges, meta = nav:BuildEdges({ start = start })
    assert(#edges == 4 and not meta.waitingData and not meta.blockedEdges)
    assert(nav:GetEntranceForMap(90).position.uiMapID == 2)
    assert(zone(child) == "ready")
    search(nav, start, child, edges, 3)
    search(nav, child, start, edges, 3)
    search(nav, child, nearby, edges, 1 / 7)
end

local function projection(shape)
    local loaded, projections = false, 0
    local start, target, outside = point(1, 0), point(2, 50), point(2, 5)
    local explicit = point(2, 60, "declared")
    local nav = navigator({
        config = { LocalRegions = { [2] = { shape } } },
        connections = {
            portal("inside", start, target), portal("outside", outside, start),
            portal("explicit", start, explicit), portal("independent", start, point(3, 5)),
        },
    }, {
        mapToWorld = function(id, x, y)
            assert(id == 2)
            projections = projections + 1
            -- For the polygon only one vertex is missing.
            if loaded or x < 0.5 then return 7, x * 100, y * 100 end
        end,
    })
    local definition = nav.connectionLookup.inside.to
    local position, pending = nav:ResolvePosition(definition, {})
    assert(not position and pending, "A world region cannot certify a missing local projection")
    local key, unknown = nav:GetLocationAccessKey(target)
    assert(not key and unknown)
    local allowed, waiting = nav:CanWalkJourney(outside, target)
    assert(not nav:IsSameAccessRegion(outside, target) and not allowed and waiting)
    assert(not nav:CanWalkJourney(target, point(2, 49)), "Two unknown keys do not prove equal access")
    local edges, meta = nav:BuildEdges({ start = start, goal = target })
    assert(#edges == 2 and meta.waitingData and meta.skipped == 2 and meta.reason == "pending_map_access")
    search(nav, start, explicit, edges, 3)
    search(nav, start, point(3, 5), edges, 3)
    assert(finish(nav:CreateZoneRoute({ start = start, goal = explicit })) == "ready")
    loaded = true
    local here = nav:NormalizeLocation(point(2, 49))
    local inside = nav:ResolvePosition(definition, {})
    local free = nav:ResolvePosition(nav.connectionLookup.outside.from, {})
    assert(inside.accessKey == "private" and not free.accessKey)
    search(nav, here, inside, nil, 1 / 7)
    search(nav, free, inside)
    search(nav, inside, free)
    search(nav, free, nav:NormalizeLocation(point(2, 12)), nil, 1)
    edges, meta = nav:BuildEdges({ start = start, goal = here })
    assert(#edges == 4 and not meta.waitingData and not meta.reason and meta.skipped == 0)
    search(nav, start, here, edges, 3 + 1 / 7)
    local state, result = finish(nav:CreateZoneRoute({ start = start, goal = here }))
    assert(state == "ready" and result.totalSeconds == 3 + 1 / 7, "The zone index retries the missing portal")
    local before = projections
    assert(nav:ResolvePosition(definition, {}) == inside and projections == before)
end

local function optionalPosition()
    local start, camp = point(1, 0), point(2, 50)
    local loaded, observed, nav
    nav = navigator({
        config = { LocalRegions = { [2] = { { center = { 0.5, 0.5 }, radius = 4, key = "tent" } } } },
        connections = { portal("return", { dynamic = "player" }, { dynamic = "camp" }) },
    }, {
        mapToWorld = function() if loaded then return 7, 50, 50 end end,
        getDynamicPosition = function()
            if observed then return nav:NormalizeLocation(camp) end
        end,
    })
    local edges, meta = nav:BuildEdges({ start = start })
    assert(#edges == 0 and not meta.waitingData, "An absent optional camp needs no projection")
    observed = true
    edges, meta = nav:BuildEdges({ start = start })
    assert(#edges == 0 and meta.waitingData, "An observed camp can still be waiting on its map")
    loaded = true
    edges, meta = nav:BuildEdges({ start = start })
    assert(#edges == 1 and not meta.waitingData and edges[1].to.accessKey == "tent")
end

local function noAncestry()
    local a, b = point(1, 0), point(2, 5)
    local links = { portal("direct", a, b) }
    for _, config in ipairs({ {}, { MapRequirements = {} } }) do
        local nav = navigator({ config = config, connections = links }, { getMapInfo = function() return nil end })
        local edges, meta = nav:BuildEdges({ start = a })
        assert(#edges == 1 and not meta.waitingData and nav:CanWalk(a, point(1, 1)))
    end
    local nav = navigator({
        config = { MapRequirements = { [3] = { quest = 77 } } },
        connections = { links[1], portal("restricted", a, point(3, 10)) },
    }, { isQuestCompleted = function() return false end })
    local edges, meta = nav:BuildEdges({ start = a })
    assert(#edges == 1 and not meta.waitingData and #meta.blockedEdges == 1)
    search(nav, a, b, edges, 3)
end

for _, profile in ipairs({ "retail", "forever" }) do
    fixture.profile = profile
    ancestry()
    projection({ center = { 0.5, 0.5 }, radius = 4, key = "private" })
    projection({ polygon = { { 0.4, 0.4 }, { 0.7, 0.5 }, { 0.4, 0.6 } }, key = "private" })
    optionalPosition()
    noAncestry()
end

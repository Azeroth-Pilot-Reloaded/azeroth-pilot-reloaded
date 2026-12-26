local F = dofile("tests/lua/terrain_runtime_fixture.lua")
local root = "APR-Core/libs/LibAPRNavigation-1.0/"

local function point(column, z, offset)
    local p = F.point(column, 1, z)
    p.uiMapID, p.region = 71, "camp"
    p.x = p.x + (offset or 0)
    return p
end

-- Three isolated platforms over the same walkable floor, with no explicit floor IDs.
local map = F.map({ class = "E" })
map.format = 3
local gaps = { 4, 5, 20 }
local layers = { F.number(#gaps, 3) }
for column, gap in ipairs(gaps) do
    layers[#layers + 1] = F.number(column * map.cells + 1, 3) .. "BB" .. F.number(2048 + gap, 2) .. "AA"
end
map.floor[1] = table.concat(layers) .. "AAA"
map.class[1] = map.class[1] .. "AEE" -- Only the first platform is outdoors.

-- The next cell rises 30 yards from its centre to its east edge.
local slope = { F.number(4 * map.cells + 1, 3), "AAA" }
for _, z in ipairs({ 0, 0, 30, 30, 0 }) do
    slope[#slope + 1] = F.number(131072 + z * 32, 3)
end
map.support = { table.concat(slope) }

for _, profile in ipairs({ "retail", "forever" }) do
    LibStub = nil
    local lib = F.load()
    dofile(root .. "Geography.lua")
    dofile(root .. "Services.lua")
    if profile == "retail" then
        function GetBuildInfo() return "99.0.0", "1", nil, 990000 end
        assert(lib:MatchesGeneratedTerrain("retail", "99.0.0.1"))
    end
    local nav = lib:New({ profile = profile, environment = {} })
    local function check(from, to, allowed, reason)
        local queue = { { kind = "walk" }, { kind = "walk", to = to } }
        assert(nav:IsServiceArrival(from, to) == allowed, profile .. " arrival: " .. reason)
        assert(nav:GetServiceStepCursor(queue, 1, 1, from) == (allowed and 2 or nil), profile .. " cursor: " .. reason)
    end

    check(point(5), point(5), true, "no provider")
    lib:RegisterTerrainData(profile, 900, map, 1, true)
    local provider = assert(nav:GetWalkingProvider())
    assert(provider:RequiresWalkingProof(point(5, 0), point(5, 0)))
    check(point(5, 0), point(5, 0), false, "covered but terrain not loaded yet")

    for column, gap in ipairs(gaps) do
        local lower, upper = point(column, 0), point(column, gap)
        assert(nav:CanWalkJourney(lower, upper) and provider:RequiresWalkingProof(lower, upper))
        assert(F.finish(provider:CreatePathJob(lower, upper, {})) == "no_path")
        assert(provider:CanFollowWalkingSegment(lower, upper) == false)
        check(lower, upper, false, "isolated platform at " .. gap)
        check(upper, point(column, gap), true, "same platform at " .. gap)
    end

    local unknown, lower, upper = point(1), point(1, 0), point(1, 4)
    check(unknown, lower, false, "ambiguous origin")
    check(lower, unknown, false, "ambiguous destination")
    local walk = { kind = "walk", path = { point(0, 0), lower } }
    local resume = { walk, { kind = "walk", to = lower } }
    assert(nav:GetServiceStepCursor(resume, 1, 1, unknown) == 2 and unknown.z == nil,
        "The current corridor can identify the lower floor without changing the observation")
    assert(nav:GetServiceStepCursor(resume, 1, 1, upper) == nil)

    local here, shared = point(2), point(2)
    here.indoors, shared.indoors, shared.sharedFloorChord = true, true, true
    assert(provider:GetGuidanceHeight(here) == nil and nav:IsServiceArrival(here, shared),
        "A published chord can prove arrival on either floor")
    if profile == "retail" then
        local platform = point(1, 4)
        platform.indoors = true
        check(lower, platform, false, "an indoor hint cannot move an explicit altitude to another floor")
        assert(platform.indoors == true and platform.z == 4)
        platform.z = nil
        check(lower, platform, true, "an indoor hint identifies the only indoor floor when Z is missing")
    end

    local a, b = point(5), point(5, nil, 3)
    check(a, b, true, "unique floor after loading")
    assert(a.z == nil and b.z == nil)

    local foot, uphill = point(4, 0), point(4, 4.5, 5)
    check(foot, uphill, true, "walkable slope")
    assert(not nav:IsServiceArrival(foot, uphill, 5, 4))
    local npc = point(4, 5)
    npc.indoors = true
    assert(provider:CanFollowWalkingSegment(foot, npc) == false)
    assert(nav:IsServiceArrival(foot, npc) and npc.z == 5 and npc.indoors, "Use the floor under an elevated interaction")
    assert(not nav:IsServiceArrival(foot, point(4, 6)))

    local queue = {
        { kind = "walk", path = { lower, upper, lower }, to = lower },
        { kind = "boat", from = upper, to = lower },
    }
    assert(nav:GetServiceStepCursor(queue, 2, -1, lower) == nil, "Rollback targets the next bend")
    assert(nav:GetServiceStepCursor(queue, 1, 1, lower) == nil, "Boarding requires reaching the departure")
    assert(nav:GetServiceStepCursor(queue, 2, 1, lower) == 3, "The user can still dismiss the last step")

    local outside = point(10)
    assert(not provider:RequiresWalkingProof(outside, outside))
    check(outside, point(10), true, "outside terrain coverage")
    assert(not nav:IsServiceArrival(point(10, 0), point(10, 6)))
end

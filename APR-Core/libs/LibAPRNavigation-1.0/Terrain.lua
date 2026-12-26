-- SPDX-License-Identifier: GPL-3.0-or-later
local Lib = LibStub("LibAPRNavigation-1.0")
local Runtime = Lib._TerrainNamespace
Lib._TerrainNamespace = nil
if not Runtime or not Lib:BeginModule("Terrain", 49) then return end
if Runtime.VisitBuildings then Lib.buildingCollision = {worlds={}, meshes={}} end
Lib.guideTerrainVersion = 1
Lib.terrainPackVersion = 1
local Grid = Runtime.PathGrid
local Work = Runtime.Work
local Base = Runtime.Base
local maps, providers = {}, setmetatable({}, { __mode = "kv" })
local activeProfile = "forever"
local generation = 0
local observers = {}
local Provider, Job = {}, {}
Provider.__index, Job.__index = Provider, Job
Provider.proveCandidatePaths = true

local function Finite(value)
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function Copy(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, child in pairs(value) do
        Work()
        copy[key] = Copy(child)
    end
    return copy
end

function Runtime.Data(mapID)
    return maps[mapID] and maps[mapID].data
end

--@do-not-package@
local addonName = ...
--@end-do-not-package@

local function MatchesClientBuild(profile, build)
    if profile ~= "retail" and profile ~= "forever" then return false end
    local getBuildInfo = rawget(_G, "GetBuildInfo")
    if type(getBuildInfo) ~= "function" then return false end
    local version, number, _, interface = getBuildInfo()
    if type(version) ~= "string" or (type(number) ~= "string" and type(number) ~= "number") then return false end
    local matches = version .. "." .. tostring(number) == build
--@do-not-package@
    -- A local APR checkout can keep using its Retail packs after a client hotfix.
    if not matches and addonName == "APR" and profile == "retail" and type(build) == "string" then
        local patch, revision = build:match("^(%d+%.%d+%.%d+)%.([1-9]%d*)$")
        matches = patch == version and tonumber(revision) < (tonumber(number) or 0)
    end
--@end-do-not-package@
    if not matches then return false end
    interface = tonumber(interface) or 0
    if profile == "forever" then return interface >= 16000 and interface < 17000 end
    return interface >= 100000
end

-- Quest points describe client objectives and never select a walking provider.
function Lib:MatchesForeverQuestBuild(build)
    return MatchesClientBuild("forever", build)
end

function Lib:MatchesGeneratedTerrain(profile, build)
    if profile == "forever" and Base then return false end
    if not MatchesClientBuild(profile, build) then return false end
    if activeProfile ~= profile and next(maps) then return false end
    activeProfile = profile
    return true
end

function Lib:RegisterTerrainData(profile, mapID, data, revision, generated)
    if profile ~= activeProfile or not Finite(mapID) or mapID < 0 or mapID % 1 ~= 0 then return end
    if profile == "forever" and Base then return end
    revision = revision or 1
    if not Finite(revision) or type(data) ~= "table" then return end
    generated = generated == true
    local previous = maps[mapID]
    if previous then
        if previous.generated and not generated then return end
        if previous.generated == generated and (previous.revision > revision or
            (previous.revision == revision and not (previous.data.partialTerrain and not data.partialTerrain))) then return end
    end
    -- Catalogue declarations contain immutable packed strings. The mutable field
    -- tables belong only to this runtime, never to the registering addon/global.
    local ok, private = pcall(Lib.Copy, data)
    generation = generation + 1
    maps[mapID] = { data = ok and private or {}, revision = revision,
        generated = generated, generation = generation }
    local watching = observers[mapID]
    if watching then
        for snapshot in pairs(watching) do snapshot.stale = true end
        observers[mapID] = nil
    end
    Grid.Reset()
end

-- A full declaration can supersede a partial one at the same revision.
-- Observe missing maps too: their first declaration retires estimates.
local function MapGeneration(id, snapshot)
    if snapshot then
        local watching = observers[id]
        if not watching then
            watching = setmetatable({}, { __mode = "k" })
            observers[id] = watching
        end
        watching[snapshot] = true
    end
    return maps[id] and maps[id].generation or 0
end

local function WorldGeneration(owner, world, snapshot)
    if not Finite(world) or (Base and Base.Selected(owner)) then return 0 end
    local current = MapGeneration(world, snapshot)
    -- Phased tiles share the parent world's coordinates and walking edges.
    local phases = owner.config and owner.config.GarrisonPhases
    if phases and phases.world == world then
        for _, family in pairs(phases) do
            if type(family) == "table" and type(family.levels) == "table" then
                for _, id in pairs(family.levels) do
                    if Finite(id) then current = math.max(current, MapGeneration(id, snapshot)) end
                end
            end
        end
    end
    return current
end

-- Weak subscriptions let a multi-world search check one flag per slice,
-- without scanning the graph or keeping abandoned searches alive.
function Provider:WatchTerrainRevision(world, snapshot)
    return WorldGeneration(self.owner, world, snapshot)
end

function Lib.Instance:GetWalkingProvider()
    local base = Base ~= nil and Base.Selected(self)
    if not base and (self.profile ~= activeProfile or not next(maps)) then return nil end
    if not providers[self] then providers[self] = setmetatable({ owner = self, base = base }, Provider) end
    return providers[self]
end

function Provider:UsesBase(world)
    return self.base and (world == nil or Base.Covers(world))
end

function Provider:HasMap(instanceID)
    if self.base then return Base.Covers(instanceID) end
    return maps[instanceID] ~= nil
end

local function Metadata(data)
    if data.format ~= 2 and data.format ~= 3 then return false end
    if data.heightDigits ~= nil and data.heightDigits ~= 2 and data.heightDigits ~= 3 then return false end
    if data.part or not Finite(data.cells) or data.cells < 2 or data.cells > 256
        or data.cells % 1 ~= 0 then return false end
    for _, field in ipairs({ "nx", "ny", "cx0", "cy0", "zstep", "swim" }) do
        Work()
        if not Finite(data[field]) then return false end
    end
    return data.nx > 0 and data.ny > 0 and data.nx % 1 == 0 and data.ny % 1 == 0
        and data.zstep > 0 and data.swim > 0
end

local function Whole(data)
    if not Metadata(data) then return false end
    if data.partialTerrain and (type(data.packed) ~= "table" or type(data.packed.grid) ~= "table") then return false end
    if data.partitionSchema then return Runtime.ValidPartition and Runtime.ValidPartition(data) or false end
    if data.counts then
        if type(data.counts) ~= "table" or type(data.packed) ~= "table" then return false end
        for field, want in pairs(data.counts) do
            Work()
            local count = 0
            if type(data.packed[field]) ~= "table" then return false end
            for _ in pairs(data.packed[field]) do Work(); count = count + 1 end
            if count ~= want then return false end
        end
    end
    local grids = (data.packed and data.packed.grid) or data.grid
    if type(grids) ~= "table" or not next(grids) then return false end
    for key in pairs(grids) do
        Work()
        if not Finite(key) or key < 1 or key > data.nx * data.ny or key % 1 ~= 0 then return false end
        -- Normal-only clusters omit their class page. The declared packed page
        -- counts above still reject a missing non-normal class part.
        for _, field in ipairs({ "grid", "height", "graph" }) do
            Work()
            local loose = data[field] and data[field][key]
            local packed = data.packed and data.packed[field] and data.packed[field][key]
            if type(loose) ~= "string" and type(packed) ~= "table" then return false end
        end
    end
    return true
end

local function Position(point)
    return type(point) == "table" and Finite(point.instanceID)
        and Finite(point.x) and Finite(point.y) and (point.z == nil or Finite(point.z))
end

local function SelectPhase(owner, point, faction)
    local phases = owner.config and owner.config.GarrisonPhases
    if not phases or not point or point.instanceID ~= phases.world then return end
    local observed = point.terrainPhase
    if observed and owner:GetGarrisonPhase(observed) then return maps[observed] and observed or nil end
    local frame = GetTime and GetTime()
    local cached = owner.terrainPhaseObservation
    if frame and cached and cached.frame == frame and (not faction or faction == cached.faction) then
        return maps[cached.phase] and cached.phase or nil
    end
    local env = owner.env
    if not faction and env.getCharacter then
        local character = env.getCharacter()
        faction = character and character.faction
    end
    local family = faction and phases[faction]
    local level = family and env.getGarrisonLevel and env.getGarrisonLevel(phases.garrisonType)
    local phase = level and family.levels[level]
    owner.terrainPhaseObservation = frame and { frame = frame, faction = faction, phase = phase } or nil
    return maps[phase] and phase or nil
end

local function TerrainMap(point, phase)
    local st = phase and Grid.State(phase)
    if st and Grid.locate(st, point.x, point.y) then return phase end
    return point.instanceID
end

local function HasPage(map, point)
    local entry = maps[map]
    if not entry then return false end
    if not entry.validated and not Metadata(entry.data) then return true end
    local st = Grid.State(map)
    local key = Grid.locate(st, point.x, point.y)
    if key == nil then return false end
    if not entry.generated then return true end
    local pages = entry.data.packed and entry.data.packed.grid or entry.data.grid
    return pages ~= nil and pages[key + 1] ~= nil
end

function Provider:RequiresWalkingProof(from, to)
    if not Position(from) or not Position(to) or from.instanceID ~= to.instanceID then return false end
    if self.base then return Base.Covers(from.instanceID) end
    local phase = SelectPhase(self.owner, from.terrainPhase and from or to)
    return HasPage(TerrainMap(from, phase), from) and HasPage(TerrainMap(to, phase), to)
end

function Provider:HasWalkingCoverage(point)
    if not Position(point) then return false end
    if self.base then return Base.Covers(point.instanceID) end
    local entry = maps[point.instanceID]
    return entry ~= nil and (not entry.generated or self:RequiresWalkingProof(point, point))
end

function Provider:GetWalkingPage(point)
    -- Search rejection keys are scoped to the geographical world. Phased
    -- candidates discard page-local rejection hints when returning costs.
    if self.base then return (Base.Cell(point)) end
    local st = Grid.State(point.instanceID)
    if st then return Grid.locate(st, point.x, point.y) end
end

-- Caller-owned observations remain unchanged. These synchronous guidance reads
-- never decode terrain or start work outside the planner's existing budget.
function Provider:IsSameWalkingCell(a, b)
    if not Position(a) or not Position(b) then return nil end
    if a.instanceID ~= b.instanceID then return false end
    if self.base then
        local tileA, cellA = Base.Cell(a)
        local tileB, cellB = Base.Cell(b)
        if tileA == nil or tileB == nil then return end
        return tileA == tileB and cellA == cellB
    end
    local phase = SelectPhase(self.owner, a)
    local map = TerrainMap(a, phase)
    if map ~= TerrainMap(b, phase) then return false end
    local entry = maps[map]
    if not entry or not (entry.validated or Metadata(entry.data)) then return nil end
    local st = Grid.State(map)
    local tileA, cellA = Grid.locate(st, a.x, a.y)
    local tileB, cellB = Grid.locate(st, b.x, b.y)
    if tileA == nil or tileB == nil then return nil end
    return tileA == tileB and cellA == cellB
end

-- The terrain generator uses class 4 for interiors and 5 for city
-- surfaces. An outdoor terrace can be in a city, including on a tower.
local function ObservedFloors(st, point, load)
    local key, cell = Grid.locate(st, point.x, point.y)
    local tile = key and (load and Grid.grid(st, key) or st.grid[key])
    local heights = {}
    if tile then
        local layers = tile.layers[cell]
        for i = 0, layers and #layers or 0 do
            Work()
            local node = i == 0 and cell or layers[i]
            local class = (tile.class[node] or 0) % 8
            if tile.z[node] and (class ~= 5 or st.data.format == 3)
                and (point.indoors == nil or (class == 4) == point.indoors) then
                heights[#heights + 1] = Grid.surfaceHeight(st, tile, node, point.x, point.y)
            end
        end
    end
    return Runtime.MatchSurfaceHeights(st, point, heights, load)
end

-- When map and minimap identify a bounded floor, intersect its vertical
-- limits with the actual walkable surfaces. Keep ambiguity at a boundary.
local function MapSurface(owner, st, point, load)
    if not st or st.data.format ~= 3 or point.z ~= nil then return end
    local bounds = owner.config and owner.config.MapHeightBounds
    local limits = bounds and bounds[point.uiMapID]
    if not limits or limits[1] ~= point.instanceID then return end
    local height
    for _, z in ipairs(ObservedFloors(st, point, load)) do
        if z >= limits[2] - st.data.zstep and z <= limits[3] + st.data.zstep then
            if height then return end
            height = z
        end
    end
    return height
end

local function GuidanceHeight(map, point, owner)
    local bounds = owner and owner.config and owner.config.MapHeightBounds
    if bounds and bounds[point.uiMapID] and point.z == nil then
        local surface = MapSurface(owner, Grid.State(map), point, false)
        if surface then return surface end
    end
    local height = Runtime.GuidanceHeight(map, point.x, point.y)
    local st = height == nil and type(point.indoors) == "boolean" and Grid.State(map)
    if st then
        local floors = ObservedFloors(st, point, false)
        if #floors == 1 then return floors[1] end
    end
    return height
end

function Provider:GetGuidanceHeight(point)
    if not Position(point) then return nil end
    if self.base then return Base.engine.Height(point.instanceID, point) end
    return GuidanceHeight(TerrainMap(point, SelectPhase(self.owner, point)), point, self.owner)
end

function Provider:GetWalkingObservationHeight(point, previous, trail)
    if not Position(point) then return end
    if self.base then return Base.engine.Height(point.instanceID, point, previous, nil, trail) end
    local phase = SelectPhase(self.owner, point)
    local map = TerrainMap(point, phase)
    local height = GuidanceHeight(map, point, self.owner)
    if height ~= nil then return height end
    if Position(previous) and Finite(previous.z) and previous.instanceID == point.instanceID
        and TerrainMap(previous, phase) == map then
        height = Runtime.ContinueWalkingHeight(point, previous, map)
        if height ~= nil or point.indoors ~= true then return height end
        local st = Grid.State(map)
        if not st then return end
        local _, fromFine = Grid.surfacePage(st, previous.x, previous.y, false)
        local _, toFine = Grid.surfacePage(st, point.x, point.y, false)
        if fromFine or toFine then return end
        for _, z in ipairs(ObservedFloors(st, point, false)) do
            local clear = Runtime.Sight(map, previous.x, previous.y, previous.z, point.x, point.y, z, nil, nil, true)
            if clear == nil or clear and height ~= nil then return end
            if clear then height = z end
        end
        return height
    end
end

local function RequiresNativeChord(from, to)
    -- A coarse endpoint is attached to a certified centre by a separately
    -- checked chord. The rest of the detailed path requires native proof.
    return (from.geometryVerified or to.geometryVerified) and not (from.coarseEndpoint or to.coarseEndpoint)
end

local function WalkingCharacter(owner)
    local env = owner and owner.env
    if env and env.getCharacter then
        local ok, character = pcall(env.getCharacter)
        if ok and type(character) == "table" then return character end
    end
end

local function WalkingFaction(owner)
    local character = WalkingCharacter(owner)
    return character and character.faction
end

local function ChordMap(owner, from, to)
    local phase = SelectPhase(owner, from.terrainPhase and from or to)
    local first, last = TerrainMap(from, phase), TerrainMap(to, phase)
    if first == last then return first end
    if (from.phaseBoundary or to.phaseBoundary)
        and (from.x - to.x)^2 + (from.y - to.y)^2 <= math.max(20, Grid.State(phase).unit * 1.5)^2 then
        return from.instanceID, true
    end
end

-- Nearby destinations can share a walking direction across several storeys.
-- Prove the whole directed chord from every plausible departure.
local function SharedFloorChord(map, from, to, faction, load)
    local st = map and Grid.State(map)
    local distance = (from.x - to.x)^2 + (from.y - to.y)^2
    if not st or distance > 50 ^ 2 then return end
    if from.z == nil and from.indoors ~= true then return end
    local starts = from.z and {from.z} or ObservedFloors(st, from, load)
    if #starts == 0 or load and #starts == 1 then return end
    -- An overlapping XY still needs a unique floor to establish arrival.
    -- An XY-only goal at the departure cannot choose between floors. An
    -- already published shared chord may still confirm its reached endpoint.
    if load and distance == 0 and #starts > 1 then return end
    local costs = Runtime.FactionCostContext(st, faction, load)
    if Runtime.HostileFraction(costs, from, to) ~= 0 then return end
    local goals = to.z and {to.z} or ObservedFloors(st, to, load)
    local pages = load and {} or nil
    local rise = 0
    for _, startZ in ipairs(starts) do
        local reached
        for _, goalZ in ipairs(goals) do
            Work()
            if Runtime.Sight(map, from.x, from.y, startZ, to.x, to.y, goalZ, pages, nil, true) == true then
                if reached then return end
                reached = goalZ
            end
        end
        if not reached then return end
        rise = math.max(rise, math.abs(reached - startZ))
    end
    return math.sqrt(distance + rise ^ 2)
end

-- A surveyed stair can be narrower than a grid cell. Only its consecutive
-- chords are certified. Never extend the proof to a shortcut or another Z.
local function SurveyHeight(point, to, following)
    local a = to and to.surveyFrom
    if not a or point.instanceID ~= to.instanceID or point.floor ~= to.floor
        or point.accessKey ~= to.accessKey and point.accessKey ~= a.accessKey
            and not (following and not point.accessKey and point.z == nil) then return end
    local dx, dy = to.x - a.x, to.y - a.y
    local length = dx * dx + dy * dy
    if length == 0 then return end
    local t = math.max(0, math.min(1, ((point.x - a.x) * dx + (point.y - a.y) * dy) / length))
    local offset = (point.x - a.x - t * dx)^2 + (point.y - a.y - t * dy)^2
    if offset > 2.5^2 then return end
    local z = a.z + t * (to.z - a.z)
    if not point.z or math.abs(point.z - z) <= 3 then return z, offset end
end

-- During an explicit staircase crossing the player can lose the lower
-- room's access key as soon as the client stops reporting a height. Only
-- use the adjacent measured segments of that active stair to bridge the gap.
function Provider:GetStairHeight(point, step)
    if not Position(point) or not step or not step.path or not step.from or not step.to
        or step.from.accessKey == step.to.accessKey
        or step.from.uiMapID ~= point.uiMapID or step.to.uiMapID ~= point.uiMapID then return end
    local cursor = step.pathCursor or 2
    local height, best
    for i = math.max(2, cursor - 1), math.min(cursor + 1, #step.path) do
        local z, distance = SurveyHeight(point, step.path[i], true)
        if z and (not best or distance < best) then height, best = z, distance end
    end
    return height
end

function Provider:CanFollowWalkingSegment(from, to, joining, walkingCosts)
    if not Position(from) or not Position(to) or from.instanceID ~= to.instanceID then return nil end
    if self.base then
        return Base.engine.Sight(from.instanceID, from, to, walkingCosts or {
            profile = WalkingFaction(self.owner), joining = joining,
        })
    end
    if to.sharedFloorChord then
        return SharedFloorChord(ChordMap(self.owner, from, to), from, to, WalkingFaction(self.owner), false) ~= nil
    end
    if to.surveyFrom then
        local _, offset = SurveyHeight(from, to)
        if joining then return offset ~= nil end
        return offset == 0 and from.x == to.surveyFrom.x and from.y == to.surveyFrom.y
    end
    if not Finite(from.z) or not Finite(to.z) then return nil end
    -- Live steering may merge across open terrain. The line still goes through
    -- every intervening cell, and the native surface rules apply inside windows.
    local joinRange = joining == "outdoor" and 100 or joining == true and 20
    local shortJoin = joinRange and not from.geometryVerified
        and (from.x - to.x)^2 + (from.y - to.y)^2 <= joinRange^2
    local map, crosses = ChordMap(self.owner, from, to)
    if not map then return false end
    if joining and self.owner.profile == "forever" then
        local costs = Runtime.FactionCostContext(Grid.State(map), to.terrainFaction or WalkingFaction(self.owner), false)
        local exposure = Runtime.HostileDistance(costs, from, to)
        if exposure == nil then return nil end
        if exposure > (to.hostileDistance or 0) + .001 then return false end
    end
    return Runtime.Sight(map, from.x, from.y, from.z, to.x, to.y, to.z, nil, nil, nil,
        not crosses and RequiresNativeChord(from, to), shortJoin)
end

-- A line can be walkable and still cut across a camp or leave the road.
-- Compare only the portion ahead of the player. Whole edges were measured
-- by the planner. At most the two clipped ends need fresh surface samples.
-- Only the planning job supplies work, so live queries never page in terrain.
local function ShortcutAllowed(engine, map, position, path, first, fraction, last, target, work, via)
    local options = path.walkingCosts
    if not options then return true end
    if not map or not engine or not engine.SegmentCost or not Finite(position.z) then return nil end
    local a, b = path[first - 1], path[first]
    if not a or not b or not Finite(a.z) or not Finite(b.z) or last < first then return nil end
    local dx, dy = b.x - a.x, b.y - a.y
    local x, y = a.x + fraction * dx, a.y + fraction * dy
    local onEdge = (position.x - x)^2 + (position.y - y)^2 < .000001
    if first == last and onEdge and not via then return true end
    local measure = engine.SegmentCost
    local cost, hostile = 0, 0
    local start = position
    if not onEdge then
        start = { x = x, y = y, z = a.z + fraction * (b.z - a.z) }
        local joinCost, joinHostile, initial = measure(map, position, start, options, work)
        if not joinCost then return nil end
        -- The projection is not part of the planned detour. Allow leaving
        -- a camp the player is already in, never a new crossing on the join.
        cost, hostile = joinCost, initial or 0
        if not via and first == last and target.x == x and target.y == y and target.z == start.z then
            if (joinHostile or 0) > hostile + 1e-6 then return false, "hostile" end
            return true
        end
    end
    for i = first, last do
        local point = path[i]
        local edgeCost, exposure = point.walkingCost, point.hostileDistance
        if i == first and fraction > 0 or i == last and point ~= target then
            local from = i == first and start or path[i - 1]
            local to = i == last and target or point
            edgeCost, exposure = measure(map, from, to, options, work)
        end
        if not edgeCost then return nil end
        cost, hostile = cost + edgeCost, hostile + (exposure or 0)
    end
    local direct, danger = measure(map, position, via or target, options, work)
    if not direct then return nil end
    if via then
        local onward, exposure = measure(map, via, target, options, work)
        if not onward then return nil end
        direct, danger = direct + onward, danger + exposure
    end
    if danger > hostile + 1e-6 then return false, "hostile" end
    return direct <= cost + 1e-6
end

function Provider:CanShortcutWalkingPath(position, path, first, fraction, last, target, via)
    if not path.walkingCosts then return true end
    local map = self.base and position.instanceID or ChordMap(self.owner, position, target)
    return ShortcutAllowed(self.base and Base.engine or Runtime.RetailBase, map, position, path,
        first, fraction, last, target, nil, via)
end

-- Off the current leg, require two nearby, single-surface witnesses. On
-- the leg itself one unique witness can distinguish the reachable layer,
-- even when the other end of the leg is a stacked bend.
local function CorridorHeight(provider, point, step, loadPages)
    if not Position(point) or point.z ~= nil or not step or step.kind ~= "walk"
        or type(step.path) ~= "table" then return end
    local cursor = step.pathCursor or 2
    if step.path[cursor] and step.path[cursor].surveyFrom then
        local z, distance = SurveyHeight(point, step.path[cursor])
        local nextZ, nextDistance = SurveyHeight(point, step.path[cursor + 1])
        if nextZ and (not distance or nextDistance < distance) then return nextZ end
        return z
    end
    local phase = SelectPhase(provider.owner, point)
    local map = TerrainMap(point, phase)
    local st = Grid.State(map)
    if not st then return end
    local key, cell = Grid.locate(st, point.x, point.y)
    if not key then return end
    local tile = loadPages and Grid.grid(st, key) or st.grid[key]
    local pages = loadPages and {} or nil
    -- A planned surface can steer this corridor without becoming a new
    -- observation for other journeys. Never snap to an unrelated storey.
    if step.path.baseGrid and tile then
        local height
        for i = cursor - 1, cursor + 1 do
            local anchor = step.path[i]
            if anchor and anchor.instanceID == point.instanceID and anchor.region == point.region
                and anchor.accessKey == point.accessKey and anchor.floor == point.floor
                and (point.x - anchor.x)^2 + (point.y - anchor.y)^2 <= 20^2 then
                local z = Runtime.RetailBase.Height(map, point, anchor, loadPages and Work or nil)
                if height and z and math.abs(height - z) > .1 then return end
                height = z or height
            end
        end
        if height then return height end
    end
    local function sight(a, b, unbranched)
        return Runtime.Sight(map, a.x, a.y, a.z, b.x, b.y, b.z, pages, nil, unbranched)
    end
    local function compatible(anchor)
        if not Finite(anchor.z) or anchor.instanceID ~= point.instanceID
            or TerrainMap(anchor, phase) ~= map then return false end
        -- A continuous outdoor corridor can span several client map labels.
        if anchor.uiMapID ~= point.uiMapID and (not anchor.region or anchor.region ~= point.region) then return false end
        for _, field in ipairs({"region", "accessKey", "floor"}) do
            if anchor[field] ~= point[field] then return false end
        end
        if loadPages then
            local anchorKey = Grid.locate(st, anchor.x, anchor.y)
            if not anchorKey or not Grid.grid(st, anchorKey) then return false end
        end
        return true
    end
    local function witness(anchor)
        -- A verified change of access region can place the player on a
        -- landing whose other floors share the same XY. The live cursor
        -- advances this witness only through checked walking segments.
        if step.walkingLanding and anchor == step.path[cursor - 1] then return true end
        local observed = provider:GetGuidanceHeight(anchor)
        return observed ~= nil and math.abs(observed - anchor.z) <= st.data.zstep
    end
    -- Resolve a shared XY on an active native leg from a nearby unique
    -- floor reached along the same consecutive, certified edges.
    if step.path[cursor] and step.path[cursor].geometryVerified then
        local found
        for i=cursor-1,cursor do
            local a,b=step.path[i],step.path[i+1]
            if a and b and a.geometryVerified and b.geometryVerified and compatible(a) and compatible(b) then
                local dx,dy=b.x-a.x,b.y-a.y
                local length=dx*dx+dy*dy
                local u=length>0 and ((point.x-a.x)*dx+(point.y-a.y)*dy)/length
                local precision=math.max(.00001,math.max(math.abs(point.x),math.abs(point.y))*2^-23)
                local margin=length>0 and precision/math.sqrt(length) or 0
                if u and u>=-margin and u<=1+margin and (a.x+u*dx-point.x)^2+(a.y+u*dy-point.y)^2<=precision^2 then
                    local z=a.z+u*(b.z-a.z)
                    local anchored, along = false, 0
                    -- A detailed path can have a vertex every half yard. Find
                    -- the nearby floor by distance, with a bound on edge reads.
                    for j=i,math.max(1,i-23),-1 do
                        local anchor,nextPoint=step.path[j],step.path[j+1]
                        if not anchor.geometryVerified or not nextPoint.geometryVerified
                            or not compatible(anchor) or not compatible(nextPoint) then break end
                        local fraction = j == i and math.max(0, math.min(1, u)) or 1
                        along = along + fraction * math.sqrt((anchor.x-nextPoint.x)^2 + (anchor.y-nextPoint.y)^2)
                        if along > 45 or provider:CanFollowWalkingSegment(anchor,nextPoint) ~= true then break end
                        if witness(anchor) or witness(nextPoint) then anchored=true; break end
                    end
                    if anchored then
                        if found and math.abs(found-z)>.01 then return end
                        found=z
                    end
                end
            end
        end
        if found then return found end
    end
    if not tile then return end
    local function legSurface(a, b)
        local dx, dy = b.x - a.x, b.y - a.y
        local lengthSquared = dx * dx + dy * dy
        if lengthSquared == 0 then return end
        local ax, ay = point.x - a.x, point.y - a.y
        local fraction = math.max(0, math.min(1, (ax * dx + ay * dy) / lengthSquared))
        local onLeg = (ax - fraction * dx)^2 + (ay - fraction * dy)^2 <= 1
        local nearBoth = ax^2 + ay^2 <= 50^2 and (point.x - b.x)^2 + (point.y - b.y)^2 <= 50^2
        if not (onLeg or nearBoth) or not compatible(a) or not compatible(b) then return end
        local first, last = witness(a), witness(b)
        if not (nearBoth and first and last) and not (onLeg and (first or last)
            and sight(a, b)) then return end

        local found, layers = nil, tile.layers[cell]
        for layer = 0, layers and #layers or 0 do
            if loadPages then Work() end
            local node = layer == 0 and cell or layers[layer]
            local z = Grid.surfaceHeight(st, tile, node, point.x, point.y)
            if z then
                local incoming = not first or Runtime.Sight(map, a.x, a.y, a.z,
                    point.x, point.y, z, pages, nil, not last)
                local outgoing = not last or Runtime.Sight(map, point.x, point.y, z,
                    b.x, b.y, b.z, pages, nil, not first)
                if incoming ~= false and outgoing ~= false then
                    if found or not incoming or not outgoing then return nil, true end
                    found = node
                end
            end
        end
        -- A stacked endpoint may confirm continuity after the independent
        -- witness selected one layer. It cannot break a tie between layers.
        if found then
            local z = Grid.surfaceHeight(st, tile, found, point.x, point.y)
            if (first or Runtime.Sight(map, a.x, a.y, a.z, point.x, point.y, z, pages))
                and (last or Runtime.Sight(map, point.x, point.y, z, b.x, b.y, b.z, pages)) then
                return found
            end
        end
    end
    local surface
    for i = cursor - 1, cursor do
        local a, b = step.path[i], step.path[i + 1]
        if Position(a) and Position(b) then
            local node, ambiguous = legSurface(a, b)
            if ambiguous or (node and surface and node ~= surface) then return end
            surface = node or surface
        end
    end
    return surface and Grid.surfaceHeight(st, tile, surface, point.x, point.y)
end

function Provider:GetWalkingCorridorHeight(point, step)
    if self.base then
        if Position(point) then return Base.CorridorHeight(point, step) end
        return
    end
    return CorridorHeight(self, point, step, false)
end

Provider.GetServiceOriginHeight = Provider.GetWalkingCorridorHeight

local function ResolveHeight(st, cluster, cell, point, tolerance)
    if point.z == nil then
        local z = Grid.uniqueHeight(cluster, cell)
        if z == nil then return nil, true end
        local single = cluster.z[cell] and cell or cluster.layers[cell][1]
        return Grid.surfaceHeight(st, cluster, single, point.x, point.y)
    end
    local node, gap = Grid.endpoint(st, cluster, cell, point.z, point.x, point.y)
    if node and gap <= (tolerance or 10) then
        if node ~= cell and cluster.z[cell]
            and math.abs(Grid.surfaceHeight(st, cluster, cell, point.x, point.y) - point.z) == gap then return nil, true end
        if cluster.layers[cell] then
            for _, layer in ipairs(cluster.layers[cell]) do
                if layer ~= node and math.abs(Grid.surfaceHeight(st, cluster, layer, point.x, point.y) - point.z) == gap then
                    return nil, true
                end
            end
        end
        return Grid.surfaceHeight(st, cluster, node, point.x, point.y)
    end
    return nil, true
end

local function Endpoint(st, point, tolerance)
    local k, cell = Grid.locate(st, point.x, point.y)
    if not k then return nil end
    -- A transport search can revisit the same observed endpoint from many
    -- origins after evicting its grid page. Only cache a completed terrain
    -- observation for this generation. Missing pages remain retryable.
    local key = string.format("%.17g/%.17g/%s/%d", point.x, point.y,
        point.z and string.format("%.17g", point.z) or "", tolerance or 10)
    local cache = st.endpointCache
    if not cache then
        cache = {order = {}, cursor = 1}
        st.endpointCache = cache
    end
    local value = cache[key]
    if value ~= nil then
        if value == false then return nil, true end
        return value
    end
    local cluster = Grid.grid(st, k)
    if not cluster then return nil end
    local height, unresolved = ResolveHeight(st, cluster, cell, point, tolerance)
    if height or unresolved then
        local slot = cache.cursor
        local previous = cache.order[slot]
        if previous then cache[previous] = nil end
        cache[key], cache.order[slot] = height or false, key
        cache.cursor = slot % 256 + 1
    end
    return height, unresolved
end

local function Speed(context, from, to)
    local speed = context.walkSpeed
    if context.flight and context.flight.groundSpeedFor then
        speed = context.flight.groundSpeedFor(from, to)
    elseif context.walkSpeedAt then
        local a, b = context.walkSpeedAt(from), context.walkSpeedAt(to)
        if Finite(a) and Finite(b) then speed = math.min(a, b) end
    elseif context.walkSpeedFor then
        speed = context.walkSpeedFor(from, to)
    end
    if not Finite(speed) or speed <= 0 then speed = context.walkSpeed end
    return Finite(speed) and speed > 0 and speed or 7
end

local function SwimSpeed(context, a, b)
    if context.walkSpeedFor then
        if b.mode ~= "swim" then
            b = Copy(b)
            b.mode = "swim"
        end
        local speed, mode = context.walkSpeedFor(a, b)
        if mode == "swim" and Finite(speed) and speed > 0 then return speed end
    end
    return 4.722222
end

local function Measure(points, context, factionCosts)
    local yards, seconds, weightedSeconds = 0, 0, nil
    for i = 2, #points do
        Work()
        local a, b = points[i - 1], points[i]
        local dz = Finite(a.z) and Finite(b.z) and b.z - a.z or 0
        local distance = math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + dz ^ 2)
        local priced = points.foreverBase and points.walkingCosts and b.landRate
        local speed, groundPoint = nil, b
        if points.foreverBase then
            if Finite(b.arcYards) and b.arcYards > 0 then distance = math.max(distance, b.arcYards) end
            if b.mode == "swim" and (not priced or b.swimFraction == 1) then
                speed = SwimSpeed(context, a, b)
            elseif b.mode == "swim" then
                groundPoint = Copy(b)
                groundPoint.mode = "walk"
            end
        end
        local groundSpeed = speed or Speed(context, a, groundPoint)
        local duration = distance / groundSpeed
        local exposure, landRate, swimRate, wet
        if priced then
            landRate, swimRate, wet = b.landRate, b.swimRate, b.swimFraction or 0
        elseif factionCosts then
            exposure, landRate, swimRate, wet = Runtime.SegmentRates(factionCosts, a, b)
            local length = math.sqrt((a.x - b.x)^2 + (a.y - b.y)^2)
            b.hostileDistance = exposure * length > 1e-8 and length * exposure or nil
            if b.hostileDistance then points.lastHostileIndex = i end
            b.terrainFaction = context.faction
            if factionCosts.land then
                b.walkingCost = length * (landRate + swimRate * factionCosts.st.data.swim)
                b.swimFraction = wet > 0 and wet or nil
            end
        end
        if priced or factionCosts and factionCosts.land then
            local swimSpeed = speed or wet > 0 and SwimSpeed(context, a, b) or groundSpeed
            if wet > 0 then duration = distance * ((1 - wet) / groundSpeed + wet / swimSpeed) end
            weightedSeconds = (weightedSeconds or seconds) + distance * (landRate / groundSpeed + swimRate / swimSpeed)
        elseif factionCosts then
            weightedSeconds = (weightedSeconds or seconds) + Runtime.WithFactionCost(duration, exposure)
        elseif weightedSeconds then
            weightedSeconds = weightedSeconds + duration
        end
        yards, seconds = yards + distance, seconds + duration
    end
    return yards, seconds, weightedSeconds and math.max(seconds, weightedSeconds)
end

local function MeasureGround(job, points, st)
    local context = job.context
    local costs = Runtime.FactionCostContext(st, context.faction, true)
    if job.owner.profile == "retail" then
        local options = points.walkingCosts or { profile = context.faction,
            style = context.style, waterWalking = context.waterWalking }
        costs = costs or { st = st, load = true, tiles = {} }
        costs.land, costs.enemy = Lib.GetTerrainLandPrices(options.style, options.profile)
        costs.waterWalking = options.waterWalking
        points.walkingCosts = options
    end
    return Measure(points, context, costs)
end

local function Corridor(job, from, to)
    local shared = {}
    for _, field in ipairs({ "uiMapID", "accessKey", "floor", "region" }) do
        Work()
        if from[field] ~= nil and from[field] == to[field] then shared[field] = from[field] end
    end
    local owner = job.owner
    if owner and type(owner.config) == "table" then
        for field, method in pairs({ accessKey = "GetLocationAccessKey", region = "GetPositionRegion" }) do
            Work()
            if owner[method] then
                local a, b = owner[method](owner, from), owner[method](owner, to)
                if a ~= nil and a == b then shared[field] = a end
            end
        end
    end
    return shared
end

local function ClearsBuildings(map,points)
    if not points or not Lib.buildingCollision or not Lib.buildingCollision.worlds[map] then return true end
    for i=2,#points do
        Work()
        local a,b=points[i-1],points[i]
        if Runtime.BuildingClear(map,a.x,a.y,a.z,b.x,b.y,b.z,true)~=true then return false end
    end
    return true
end

local function SameTerminal(point, terminal)
    return point.instanceID == terminal.instanceID and point.uiMapID == terminal.uiMapID
        and point.x == terminal.x and point.y == terminal.y and point.z == terminal.z
end

-- The cheap transport estimate otherwise walks straight through an indoor
-- wall or up to the top of a lift. Prefer surveyed access in this first
-- candidate only. The full search may still prove any other approach.
function Provider:EstimateAccess(canWalk, flight, start, goal)
    local index = self.owner.surveyedPassages
    if not index or not index[start.uiMapID] or not canWalk then return end
    return function(from, to)
        if not canWalk(from, to) then return false end
        if from.instanceID ~= start.instanceID and from.instanceID ~= goal.instanceID then return false end
        if from.indoors and from.z and to.z and math.abs(from.z - to.z) > 8 then return false end
        if (from.x - to.x)^2 + (from.y - to.y)^2 <= 30^2
            and (not from.z or not to.z or math.abs(from.z - to.z) <= 8) then return true end
        if flight and flight.canFly(from, to) then return true end
        local paths = index[from.uiMapID]
        if paths and from.indoors and not to.indoors then
            for _, link in ipairs(paths) do
                local a = link.from
                if a.indoors and not link.to.indoors and (a.x - from.x)^2 + (a.y - from.y)^2 <= 100^2 then
                    return false
                end
            end
        end
        paths = index[to.uiMapID]
        if paths then
            for _, link in ipairs(paths) do
                if link.from.noAutoconnect and SameTerminal(to, link.to) then return false end
            end
        end
        return true
    end
end

local function SurveyedPath(job, from, to)
    local index = job.owner.surveyedPassages
    if not index or not index[from.uiMapID] then return end
    for _, link in ipairs(index[from.uiMapID]) do
        Work()
        local bends = link.groundPath
        if bends and link.kind == "walk" then
            local reverse = link.bidirectional and SameTerminal(from, link.to) and SameTerminal(to, link.from)
            if reverse or SameTerminal(from, link.from) and SameTerminal(to, link.to) then
                local path, shared = {Copy(from)}, Corridor(job, from, to)
                for i = 1, #bends do
                    Work()
                    local coords = bends[reverse and #bends + 1 - i or i]
                    local p = Copy(shared)
                    p.instanceID, p.x, p.y, p.z = from.instanceID, coords[1], coords[2], coords[3]
                    if from.accessKey ~= to.accessKey and job.owner.GetLocationAccessKey then
                        p.accessKey = job.owner:GetLocationAccessKey(p)
                    end
                    path[#path + 1] = p
                end
                path[#path + 1] = Copy(to)
                path[#path].mandatory = true
                for i = 2, #path do
                    Work()
                    local a = path[i - 1]
                    path[i].surveyFrom = {x = a.x, y = a.y, z = a.z, accessKey = a.accessKey}
                end
                return path
            end
        end
    end
end

local function SurveyedRoute(job, st, from, to)
    local path = SurveyedPath(job, from, to)
    if not path then return end
    local yards, seconds, weightedSeconds = MeasureGround(job, path, st)
    return {path = path, yards = yards, seconds = seconds, weightedSeconds = weightedSeconds}
end

-- The same directed floor and portal search as Forever, with Retail's
-- additional collision masks. Detailed windows and off-centre attachments
-- still have their native solver when a centre-line path cannot be proved.
local function GridRoute(job, st, request)
    if not Runtime.RetailBase or st.data.format ~= 3 or job.owner.profile ~= "retail"
        or request.serviceTarget or request.refusedApproachAnchors then return end
    local from, to = request.from, request.to
    if not HasPage(st.id, from) or not HasPage(st.id, to) then return end
    local options = { profile = request.profile, style = request.style, waterWalking = request.waterWalking,
        quick = true, allowLifts = false }
    if job.targets and #job.targets > 1 then
        job.baseBatch = job.baseBatch or {}
        options.batch = job.baseBatch
    end
    local function verified(result)
        local path = result.path
        if not path or #path < 2 then return end
        for i = 2, #path do
            Work()
            local a, b = path[i - 1], path[i]
            if not Runtime.Sight(st.id, a.x, a.y, a.z, b.x, b.y, b.z, {}) then return end
        end
        path.baseGrid = true
        return path
    end
    if request.preview then
        options.preview = function(result)
            local path = verified(result)
            if not path then return end
            for _, p in ipairs(path) do
                Work()
                p.instanceID, p.region, p.uiMapID = from.instanceID, from.region, from.uiMapID
                p.accessKey, p.floor = from.accessKey, from.floor
            end
            request.preview.walkingPreview = { { path = path } }
        end
    end
    local result = Runtime.RetailBase.Route(st.id, from, to, options, Work)
    if result.state == "ready" then return verified(result) end
end

local function ExactRoute(job, from, target, refusedApproachAnchors)
    local destinations = job.context.serviceTargets
    local serviceTarget = job.context.serviceWalking and (not destinations or destinations[target])
    local to = Copy(target)
    Work()
    if not Position(from) or not Position(to) or from.instanceID ~= to.instanceID then return "unavailable" end
    local map = job.walkMap or from.instanceID
    local entry = maps[map]
    if not entry then return "unavailable" end
    if not entry.validated then
        if not Whole(entry.data) then return "unavailable" end
        entry.validated = true
    end
    local st = Grid.State(map)
    if not st then return "unavailable" end
    if job.owner.profile == "retail" and st.data.format == 3 then
        local z = MapSurface(job.owner, st, from, true)
        if z then
            from = Copy(from)
            from.z = z
        end
        to.z = to.z or MapSurface(job.owner, st, to, true)
        if from.z and to.z then
            local surveyed = SurveyedRoute(job, st, from, to)
            if surveyed then return "ready", surveyed end
        end
    end
    if to.z == nil and type(to.indoors) == "boolean" then
        local floors = ObservedFloors(st, to, true)
        if #floors ~= 1 then return "unavailable", { unresolvedSurface = true, unresolvedTo = true } end
        to.z = floors[1]
    end
    local start, goal = Copy(from), Copy(to)
    local request = { map = map, from = start, to = goal,
        profile = job.context.faction, style = job.context.style, waterWalking = job.context.waterWalking,
        quick = not job.localApproach and job.context.quick or nil, originTree = job.originTree, rejected = job.rejected,
        refusedApproachAnchors = refusedApproachAnchors,
        observedFromZ = from.z, observedToZ = to.z,
        resolveGoalXY = not not (job.context.walkingGoalXY and job.context.walkingGoal == target),
        serviceTarget = not not serviceTarget, resolveEndpoint = Endpoint }
    if job.context.previewWalking and job.from == job.context.walkingOrigin
        and target == job.to and target == job.context.walkingGoal then request.preview = job end
    -- The local baseline, world cost query and winning segment often request
    -- the same corridor. Cache only geometry and price it for each caller.
    local cache = entry.recentRoutes or {}
    entry.recentRoutes = cache
    local points, reason, refusal
    local geometryVerified = false
    for i = #cache, 1, -1 do
        Work()
        local previous = cache[i]
        local a, b = previous.from, previous.to
        if a.x == start.x and a.y == start.y and previous.observedFromZ == start.z and a.indoors == start.indoors
            and b.x == goal.x and b.y == goal.y and previous.observedToZ == goal.z and b.indoors == goal.indoors
            and previous.serviceTarget == request.serviceTarget and previous.resolveGoalXY == request.resolveGoalXY
            and previous.profile == request.profile and previous.style == request.style
            and previous.waterWalking == request.waterWalking and previous.quick == request.quick then
            points, reason, refusal = previous.points, previous.reason, previous.approachPages
            geometryVerified = previous.geometryVerified == true
            start.z, goal.z = a.z, b.z
            if points and not job.targets then
                -- The guidance cursor immediately queries the departure
                -- corridor. A returning itinerary may outlive its grid pages.
                if not Runtime.Sight(request.map, a.x, a.y, a.z, points[2].x, points[2].y, points[2].z, {},nil,nil,
                    geometryVerified and not (points[1].coarseEndpoint or points[2].coarseEndpoint)) then
                    return "unavailable"
                end
            end
            break
        end
    end
    if not points and not reason then
        local fine, path, why, detail = Runtime.SurfaceRoute(request)
        if fine then
            if why == "surface" then
                detail.fineSurface = true
                return "unavailable", detail
            end
            points, reason, refusal = path, why, detail
            if path then
                start.z, goal.z = path[1].z, path[#path].z
                geometryVerified = true
            end
        else
            points = GridRoute(job, st, request)
            if points then start.z, goal.z = points[1].z, points[#points].z end
        end
        if not fine and not points then
            local fromZ, unresolvedFrom = Endpoint(st, from)
            if from.z == nil then
                -- A fine window can identify the actual departure surface
                -- even when the coarse cell also holds a roof or lower floor.
                local height = Runtime.UniqueSurfaceHeight(st, from)
                if height then
                    start.z = height
                    local supported = Endpoint(st, start)
                    if supported then fromZ, unresolvedFrom = supported, false else start.z = nil end
                end
            end
            local toZ, unresolvedTo = Endpoint(st, to, serviceTarget and 5 or nil)
            if fromZ == nil or toZ == nil then
                if unresolvedFrom or unresolvedTo then
                    local fields = st.data.packed or st.data
                    return "unavailable", {unresolvedSurface = true, unresolvedFrom = unresolvedFrom, unresolvedTo = unresolvedTo,
                        independentFrom = not fields.surface and unresolvedFrom,
                        independentTo = not fields.surface and unresolvedTo}
                end
                return "unavailable"
            end
            start.z, goal.z = start.z or fromZ, serviceTarget and toZ or to.z or toZ
            points, reason, refusal = Runtime.Route(request)
            local fields = st.data.packed or st.data
            if reason == "unreachable" and (fields.clearance or fields.support or fields.surface) then refusal = nil end
        end
        if not ClearsBuildings(map,points) then
            points,reason,refusal=nil,"unverified",nil
            if geometryVerified and Endpoint(st,start) and Endpoint(st,goal) then
                points,reason,refusal=Runtime.Route(request)
                if not ClearsBuildings(map,points) then points,reason,refusal=nil,"unverified",nil end
            end
            geometryVerified=false
        end
        request.originTree, request.rejected, request.preview, request.resolveEndpoint = nil, nil, nil, nil
        request.refusedApproachAnchors = nil
        if (points and #points <= 1024) or reason == "unreachable" then
            local size = points and #points or 1
            entry.routePoints = entry.routePoints or 0
            while #cache >= 128 or entry.routePoints + size > 4096 do
                local old = table.remove(cache, 1)
                entry.routePoints = entry.routePoints - (old.points and #old.points or 1)
            end
            request.points, request.reason = points, reason
            request.geometryVerified = geometryVerified
            if reason == "unreachable" then request.approachPages = refusal end
            cache[#cache + 1] = request
            entry.routePoints = entry.routePoints + size
        end
    end
    if not points then
        if reason == "unverified" then return "unavailable", {unverifiedGeometry = refusal or "unknown"} end
        if reason == "unreachable" and refusal then return "no_path", {approachPages = refusal} end
        return reason == "unreachable" and "no_path" or "unavailable"
    end
    local corridor = Corridor(job, from, to)
    local path = { baseGrid = points.baseGrid, walkingCosts = Copy(points.walkingCosts) }
    local phase = map == job.phase and job.phase or nil
    for index, point in ipairs(points) do
        Work()
        local location = {x = point.x, y = point.y, z = point.z, instanceID = from.instanceID, terrainPhase = phase}
        for key, value in pairs(corridor) do Work(); location[key] = value end
        path[index] = location
    end
    path[1], path[#path] = Copy(from), Copy(to)
    path[1].z, path[#path].z = start.z, goal.z
    if phase then path[1].terrainPhase, path[#path].terrainPhase = phase, phase end
    path[1].coarseEndpoint = points[1].coarseEndpoint
    path[#path].coarseEndpoint = points[#points].coarseEndpoint
    if geometryVerified and job.from.z == nil and from.z ~= nil then
        -- A height inferred from an earlier corridor can select a path, but
        -- it cannot disambiguate this attestation without a unique fine floor.
        local unique = Grid.surfacePage(st, from.x, from.y, true) and GuidanceHeight(map, from)
        geometryVerified = unique ~= nil and math.abs(unique - start.z) < .01
    end
    if geometryVerified then
        for _,point in ipairs(path) do Work(); point.geometryVerified=true end
    end
    local yards, seconds, weightedSeconds = MeasureGround(job, path, st)
    return "ready", { path = path, yards = yards, seconds = seconds, weightedSeconds = weightedSeconds,
        geometryVerified = geometryVerified }
end

local function SameApproachAccess(job, from, goal, point)
    local owner = job.owner
    if job.context.walkingGoalApproach and owner.GetRemappedMapID
        and owner:GetRemappedMapID(point.uiMapID, point.instanceID, point.x, point.y, point.z) ~= goal.uiMapID then
        return false
    end
    if owner.config and owner.GetLocationAccessKey then
        point.accessKey = nil
        point.accessKey = owner:GetLocationAccessKey(point)
        if point.accessKey ~= owner:GetLocationAccessKey(goal) then return false end
    elseif goal.accessKey then return false end
    return not owner.config or not owner.CanWalk or owner:CanWalk(from, point)
end

local function PreviewDeparture(job, from, entry)
    local to, owner = job.to, job.owner
    if not entry or not Position(to) or from.instanceID ~= to.instanceID
        or not (owner.config and owner.CanWalk and owner.GetRemappedMapID) or owner:CanWalk(from, to) ~= true then return end

    local dx, dy = to.x - from.x, to.y - from.y
    local distance = math.sqrt(dx * dx + dy * dy)
    -- Reading the local corridor only needs enough metadata to decode the
    -- touched pages. The full job still validates the rest of the pack.
    if distance < 20 or not (entry.validated or Metadata(entry.data)) then return end
    local map = job.walkMap or from.instanceID
    local st = Grid.State(map)
    local height, surface = Runtime.PreviewHeight(st, from, Endpoint)
    if not height then return end
    local start = Copy(from)
    start.z = surface and height or from.z or height
    local direction = math.atan2(dy, dx)
    local size = math.min(28, distance / 2)
    local terrain = {}
    local factionCosts = Runtime.FactionCostContext(st, job.context.faction, true)
    terrain.land, terrain.water = Runtime.Prices({profile = job.context.faction, style = job.context.style,
        waterWalking = job.context.waterWalking}, st.data.swim)
    local function test(length, angle)
        Work()
        local point = Copy(from)
        point.x, point.y, point.z = from.x + length * math.cos(angle), from.y + length * math.sin(angle), nil
        local z, destinationSurface = Runtime.PreviewHeight(st, point, Endpoint)
        if not z or destinationSurface ~= surface then return end
        point.z = z
        point.accessKey, point.region = nil, nil
        point.uiMapID = owner:GetRemappedMapID(from.uiMapID, from.instanceID, point.x, point.y, z)
        if point.uiMapID ~= from.uiMapID or not SameApproachAccess(job, from, from, point) then return end
        if factionCosts and Runtime.HostileFraction(factionCosts, start, point) > 0 then return end
        if Runtime.Sight(map, start.x, start.y, start.z, point.x, point.y, point.z,
            terrain, 1, true, surface ~= nil) ~= true then return end
        start.geometryVerified, point.geometryVerified = surface and true, surface and true
        point.region = from.region
        return point
    end
    for _, length in ipairs({size, math.min(size, 12)}) do
        for _, turn in ipairs({0, 1, -1, 2, -2}) do
            local point = test(length, direction + turn * math.pi / 6)
            if point then
                -- This corridor is only the first metres of movement. The
                -- normal path search still proves the entire route to the pin.
                job.walkingPreview = {{path = {start, point}, departure = true}}
                coroutine.yield()
                return
            end
        end
    end
end

local function RangeRoute(job, from, goal, radius,nativeOnly, nearbyOnly)
    local map = job.walkMap or goal.instanceID
    local st = Grid.State(map)
    if not st then return end
    local startWindow=Grid.surfacePage(st,from.x,from.y,true)
    if startWindow and goal.x+radius>=startWindow.xmin and goal.x-radius<=startWindow.xmax
        and goal.y+radius>=startWindow.ymin and goal.y-radius<=startWindow.ymax then
        local function at(node)
            local point=Copy(goal)
            point.x,point.y,point.z=node.x,node.y,node.z
            return point
        end
        local stop=Runtime.SurfaceApproach(map,from,goal,function(node)
            return SameApproachAccess(job,from,goal,at(node))
        end,radius)
        if stop then
            local status,route=ExactRoute(job,from,at(stop))
            if status=="ready" and route.geometryVerified then return route end
        end
    end
    if nativeOnly then return end
    local unit = st.unit
    local dx, dy = from.x - goal.x, from.y - goal.y
    local length = math.sqrt(dx * dx + dy * dy)
    local fraction = length > 0 and math.min(1, math.max(0, radius - unit / 2) / length) or 0
    local x = math.floor((goal.x + fraction * dx - st.x0) / unit)
    local y = math.floor((goal.y + fraction * dy - st.y0) / unit)
    local nx, ny = st.data.nx * st.c, st.data.ny * st.c
    local last = nearbyOnly and 1 or math.min(math.ceil(2 * radius / unit), math.max(nx, ny))
    local function candidate(ix, iy)
        Work()
        if ix < 0 or iy < 0 or ix >= nx or iy >= ny then return end
        local px = st.x0 + (ix + 0.5) * unit
        local py = st.y0 + (iy + 0.5) * unit
        if (px - goal.x)^2 + (py - goal.y)^2 >= radius^2 then
            -- A small circle can intersect an adjacent cell without enclosing
            -- its centre. Sample just inside the intersecting cell.
            local inset = unit * 0.499999
            px = math.max(px - inset, math.min(px + inset, goal.x))
            py = math.max(py - inset, math.min(py + inset, goal.y))
            if (px - goal.x)^2 + (py - goal.y)^2 >= radius^2 then return end
        end
        local point = Copy(goal)
        point.x, point.y = px, py
        if not SameApproachAccess(job, from, goal, point) then return end
        local state, result = ExactRoute(job, from, point)
        if state == "ready" then return result end
    end
    for ring = 0, last do
        for offsetX = -ring, ring do
            local result = candidate(x + offsetX, y - ring)
            if not result and ring > 0 then result = candidate(x + offsetX, y + ring) end
            if result then return result end
        end
        for offsetY = 1 - ring, ring - 1 do
            local result = candidate(x - ring, y + offsetY) or candidate(x + ring, y + offsetY)
            if result then return result end
        end
    end
end

-- A free map marker may be placed on a face where the character cannot
-- stand. Search outward in world space. The first feasible sample in a
-- ring bounds every later sample by its remaining horizontal distance.
local function PartialRoute(job, from, goal, requireUniqueSurface)
    local map = job.walkMap or goal.instanceID
    local st = Grid.State(map)
    if not st then return end
    local z = Endpoint(st, from)
    if not z then return end
    local start = Copy(from)
    start.z = from.z or z
    local height = Endpoint(st, goal)
    local unit = st.unit
    local function distance(x, y, h)
        return (x-goal.x)^2 + (y-goal.y)^2 + (height and (h-height)^2 or 0)
    end
    local radius = job.context.walkingGoalApproach
    local best = math.min(distance(start.x, start.y, start.z), radius and radius^2 or math.huge)
    job.originTree = job.originTree or {}
    local sourceKey, reachable, exits = Runtime.ApproachOrigin({map = map, from = start,
        profile = job.context.faction, style = job.context.style, waterWalking = job.context.waterWalking,
        originTree = job.originTree})
    local gx = math.floor((goal.x - st.x0) / unit)
    local gy = math.floor((goal.y - st.y0) / unit)
    local nx, ny = st.data.nx * st.c, st.data.ny * st.c
    local limit = math.ceil(math.sqrt(best) / unit) + 1
    if not radius then limit = math.min(limit, 6) end
    local selected, candidates
    local refusedApproachAnchors = {}
    local goalKey = Grid.locate(st, goal.x, goal.y)
    local localOnly = sourceKey == goalKey
    local function collect(ix, iy)
        Work()
        if ix < 0 or ix >= nx or iy < 0 or iy >= ny then return end
        local key = math.floor(ix / st.c) * st.data.ny + math.floor(iy / st.c)
        if (localOnly or not exits) and key ~= sourceKey then return end
        local tile = Grid.grid(st, key)
        if not tile then return end
        local cell = ix % st.c * st.c + iy % st.c
        local layers = tile.layers[cell]
        for i = 0, layers and #layers or 0 do
            Work()
            local node = i == 0 and cell or layers[i]
            local rejected = job.rejected[key]
            if tile.z[node] and ((not localOnly and exits) or reachable[node]) and not (rejected and rejected[node]) then
                local fan = Grid.fan(tile, node)
                -- Four interior triangle samples avoid treating a shared
                -- steep vertex as a place to stop. Ordinary walkable cells
                -- retain the centre certified by the navigation graph.
                for side = 1, fan and 4 or 1 do
                    local u, v = 0, 0
                    if fan then
                        if side == 1 then u = 1/3 elseif side == 2 then u = -1/3
                        elseif side == 3 then v = 1/3 else v = -1/3 end
                    end
                    local safe = true
                    if fan then
                        local a, b = Grid.gradient(fan, u, v)
                        local sub = math.floor((u+.5)*4)*4 + math.floor((v+.5)*4)
                        safe = math.sqrt(a*a+b*b) + .1 <= math.tan(math.rad(50))*unit
                            and math.floor(fan.occupied / 2^sub) % 2 == 0
                    elseif tile.clearance and tile.clearance[node] == 65535 then
                        local offset = tile.subclearance and tile.subclearance[node]
                        safe = offset and Grid.submask(tile, offset, 10) == 0
                    end
                    if safe then
                        local x, y = st.x0 + (ix+.5+u)*unit, st.y0 + (iy+.5+v)*unit
                        local h = fan and Grid.fanHeight(fan, u, v) or tile.z[node]
                        local score = distance(x, y, h)
                        if score < best then
                            candidates[#candidates+1] = {x=x, y=y, z=h, score=score, key=key, node=node}
                        end
                    end
                end
            end
        end
    end
    local function explore(ringLimit)
        candidates = {}
        local xmin, xmax, ymin, ymax = -gx, nx-1-gx, -gy, ny-1-gy
        if localOnly or not exits then
            xmin = math.floor(sourceKey / st.data.ny) * st.c - gx
            ymin = sourceKey % st.data.ny * st.c - gy
            xmax, ymax = xmin + st.c - 1, ymin + st.c - 1
            ringLimit = math.min(ringLimit, math.max(-xmin, xmax, -ymin, ymax))
        end
        for ring = math.max(0, xmin, -xmax, ymin, -ymax), ringLimit do
            if ring > 0 and ((ring-1)*unit)^2 >= best then break end
            for dx = math.max(-ring, xmin), math.min(ring, xmax) do
                if -ring >= ymin and -ring <= ymax then collect(gx+dx, gy-ring) end
                if ring > 0 and ring >= ymin and ring <= ymax then collect(gx+dx, gy+ring) end
            end
            for dy = math.max(1-ring, ymin), math.min(ring-1, ymax) do
                if -ring >= xmin and -ring <= xmax then collect(gx-ring, gy+dy) end
                if ring >= xmin and ring <= xmax then collect(gx+ring, gy+dy) end
            end
            table.sort(candidates, function(a, b)
                if a.score ~= b.score then return a.score < b.score end
                if a.x ~= b.x then return a.x < b.x end
                if a.y ~= b.y then return a.y < b.y end
                return a.z < b.z
            end)
            local pending = {}
            -- A later ring can contain a closer sample than the opposite
            -- corner of this ring. Defer the costly path until all closer
            -- horizontal candidates have been visited.
            local boundary = ring == ringLimit and math.huge or (ring * unit)^2
            for _, candidate in ipairs(candidates) do
                Work()
                local rejected = job.rejected[candidate.key]
                if candidate.score >= best then break end
                if candidate.score >= boundary then
                    pending[#pending + 1] = candidate
                elseif not (rejected and rejected[candidate.node]) then
                    local point = Copy(goal)
                    point.x, point.y = candidate.x, candidate.y
                    local surface = requireUniqueSurface and Endpoint(st, point)
                    point.z = candidate.z
                    if (not requireUniqueSurface or surface and math.abs(surface - point.z) <= 1.05)
                        and SameApproachAccess(job, start, goal, point) then
                        job.localApproach = localOnly
                        -- The coarse height helps enumerate candidates. Only
                        -- the original departure can establish its fine floor.
                        local status, result = ExactRoute(job, from, point, refusedApproachAnchors)
                        if status == "ready" then
                            selected, best = result, candidate.score
                            return
                        end
                    end
                end
            end
            candidates = pending
        end
    end
    -- A nearby stop in the observed departure tree already has a directed
    -- witness. Avoid tracing disconnected destination islands through the
    -- continental graph when this local approach is available.
    if localOnly and exits then
        explore(math.min(limit, 8))
        localOnly = false
    end
    if not selected then explore(limit) end
    if selected then
        local last = selected.path[#selected.path]
        selected.partial, selected.goal, selected.approach = true, Copy(goal), Copy(last)
        selected.remainingYards = math.sqrt((last.x-goal.x)^2 + (last.y-goal.y)^2)
        selected.remainingHeight = height and height-last.z
    end
    return selected
end

local function DifferentWalkingRegion(job, from, target)
    return job.context.enforceWalkingRegion and (from.region and target.region and from.region ~= target.region
        or from.accessKey and target.accessKey and from.accessKey ~= target.accessKey
        or from.floor and target.floor and from.floor ~= target.floor)
end

-- A route search reads the graph, while live steering reads detailed collision
-- pages. Load the short join here, where decompression can yield. A cold read
-- in the display callback must never invalidate a whole freshly computed walk.
local function PrepareBaseJoin(job, path)
    local observe = job.context.liveWalkingPosition
    if not observe then return end
    local player = observe()
    local origin = path[1]
    if not Position(player) or player.instanceID ~= origin.instanceID or player.isInstance
        or player.indoors or player.accessKey or player.floor then return end
    local x, y = player.x, player.y
    local displacement = math.sqrt((x - origin.x)^2 + (y - origin.y)^2)
    local best, bestFraction, nearestSquared, along = nil, 0, math.huge, 0
    for i = 2, #path do
        Work()
        local a, b = path[i - 1], path[i]
        if a.indoors or b.indoors or b.floor or b.accessKey then break end
        local dx, dy = b.x - a.x, b.y - a.y
        local lengthSquared = dx * dx + dy * dy
        local fraction = lengthSquared > 0 and ((x - a.x) * dx + (y - a.y) * dy) / lengthSquared or 0
        fraction = math.max(0, math.min(1, fraction))
        local distanceSquared = (x - a.x - fraction * dx)^2 + (y - a.y - fraction * dy)^2
        local height = a.z + fraction * (b.z - a.z)
        if distanceSquared < nearestSquared and (not player.z or math.abs(player.z - height) <= 5) then
            best, bestFraction, nearestSquared = i, fraction, distanceSquared
        end
        along = along + math.sqrt(lengthSquared)
        if along > displacement * 2 + 100 then break end
    end
    if not best or nearestSquared > 100^2 then return end
    local options = { profile = job.context.faction, waterWalking = job.context.waterWalking }
    for i = best, math.min(best + 4, #path) do
        local target = path[i]
        if target.indoors or target.floor or target.accessKey then break end
        if (x - target.x)^2 + (y - target.y)^2 > 100^2 then
            if i ~= best or target.discrete then break end
            -- Sparse edges may have no vertex within steering range. Load
            -- a short chord ahead of the player's projection on this edge.
            local a = path[i - 1]
            local dx, dy = target.x - a.x, target.y - a.y
            local length = math.sqrt(dx * dx + dy * dy)
            if length == 0 then break end
            local t = math.min(1, bestFraction + 35 / length)
            target = { x = a.x + t * dx, y = a.y + t * dy, z = a.z + t * (target.z - a.z),
                instanceID = origin.instanceID, uiMapID = target.uiMapID, region = target.region }
        end
        if Base.engine.Sight(player.instanceID, player, target, options, Work)
            and ShortcutAllowed(Base.engine, player.instanceID, player, path, best, bestFraction, i, target, Work) then
            if displacement > 25 then
                path.liveJoinIndex = i
                path.liveJoinPoint = target ~= path[i] and target or nil
            end
            break
        end
        if path[i].mandatory then break end
    end
end

local function BasePath(job, from, target, result)
    local path = result.path
    if type(path) ~= "table" or #path < 2 then return end
    local route, common = { foreverBase = true, walkingCosts = path.walkingCosts,
        lastHostileIndex = path.lastHostileIndex }, Corridor(job, from, target)
    for i, original in ipairs(path) do
        Work()
        local point = Copy(original)
        if type(point) ~= "table" or point.mode == "lift"
            or not Finite(point.x) or not Finite(point.y) or not Finite(point.z) then return end
        local location = i == 1 and from or i == #path and result.state == "ready" and target or common
        point.instanceID, point.geometryVerified = from.instanceID, true
        for _, name in ipairs({ "uiMapID", "region", "accessKey", "floor", "isInstance", "indoors" }) do
            if point[name] == nil then point[name] = location[name] end
        end
        if point.uiMapID == nil then point.uiMapID = from.uiMapID end
        if i > 1 and (point.discrete or i > 2 and point.mode ~= route[i - 1].mode) then
            route[i - 1].mandatory = true
        end
        if point.discrete then point.mandatory = true end
        route[i] = point
    end
    PrepareBaseJoin(job, route)
    return route
end

local function BaseRoute(job, from, target)
    if not Position(target) then return "unavailable" end
    if target.instanceID ~= from.instanceID or DifferentWalkingRegion(job, from, target) then return "no_path" end
    if from.z == nil and job.context.walkingOriginCorridor then
        from.z = Base.CorridorHeight(from, job.context.walkingOriginCorridor, Work)
    end
    local context, options = job.context, {}
    for key, value in pairs(context) do options[key] = value end
    options.profile = context.faction
    options.allowLifts = false
    options.passages = job.targets == nil
    if job.targets and #job.targets > 1 then
        job.baseBatch = job.baseBatch or {}
        options.batch = job.baseBatch
    end
    if not job.targets and (context.previewWalking or context.previewDeparture) then
        local passages
        options.previewPassages = function(points)
            passages = points
            job.walkingPreview = { passages = passages }
        end
        options.preview = function(preview)
            local path = BasePath(job, from, target, preview)
            if path then job.walkingPreview = { { path = path }, passages = passages } end
        end
    end
    local result = Base.engine.Route(from.instanceID, from, target, options, Work)
    if not result then return "unavailable", { reason = "terrain_data_unavailable" } end
    local status = result.state
    if status ~= "ready" and status ~= "partial" then
        if status == "unavailable" and not result.reason then
            local info = Lib:GetForeverNavigationStatus(from.instanceID)
            result.reason = info.loaded and "terrain_geometry_unavailable" or "terrain_pack_unavailable"
        end
        return status or "unavailable", result
    end
    local path = BasePath(job, from, target, result)
    if not path then return "unavailable", { reason = "unverified_geometry" } end
    result.path, result.geometryVerified = path, true
    local yards, seconds, weightedSeconds = Measure(path, context)
    if weightedSeconds then
        result.weightedSeconds = weightedSeconds
    elseif Finite(result.cost) and Finite(result.yards) then
        -- The graph already prices swimming at a nominal multiplier. Remove
        -- that allowance before applying the routing preference to physical time.
        local nominal = result.yards + (result.wet or 0) * ((result.swimFactor or 1) - 1)
        if nominal > 0 then result.weightedSeconds = seconds * math.max(1, result.cost / nominal) end
    end
    result.yards, result.seconds = yards, seconds
    if status == "partial" then
        local last = path[#path]
        result.partial, result.goal, result.approach = true, Copy(target), Copy(last)
        result.remainingYards = math.sqrt((last.x - target.x)^2 + (last.y - target.y)^2)
        result.remainingHeight = target.z and target.z - last.z
    end
    return status, result
end

local function GroundRouteOnMap(job, from, target)
    if Position(from) and Position(target) and DifferentWalkingRegion(job, from, target) then return "no_path" end
    local map = job.walkMap or (Position(target) and target.instanceID)
    local entry = maps[map]
    local radius=job.context.walkingGoalRange
    if target == job.context.walkingGoal and Position(from) and Position(target)
        and from.instanceID == target.instanceID and from.indoors == true and from.z == nil
        and (target.z ~= nil or job.context.walkingPartialGoal and job.context.walkingGoalXY)
        and (from.x - target.x)^2 + (from.y - target.y)^2 <= 50 ^ 2
        and entry and (entry.validated or Whole(entry.data)) then
        local yards = SharedFloorChord(map, from, target, job.context.faction, true)
        if yards then
            local finish = Copy(target)
            finish.sharedFloorChord = true
            return "ready", {path = {Copy(from), finish}, yards = yards, seconds = yards / Speed(job.context, from, target)}
        end
    end
    if job.context.walkingGoalPreferRange and target == job.context.walkingGoal and Position(from) and Position(target)
        and from.instanceID == target.instanceID and target.z == nil and target.floor == nil and Finite(radius) and radius > 0
        and (from.x - target.x)^2 + (from.y - target.y)^2 <= (radius + 60)^2
        and entry and (entry.validated or Whole(entry.data)) then
        local approach = RangeRoute(job, from, target, radius, false, true)
        if approach then return "ready", approach end
    end
    if target==job.context.walkingGoal and Position(from) and Position(target) and from.instanceID==target.instanceID
        and target.z==nil and target.floor==nil and Finite(radius) and radius>0
        and entry and (entry.validated or Whole(entry.data))
        and Runtime.StackedSurfaceGoal(map,from,target) then
        local approach=RangeRoute(job,from,target,radius,true)
        if approach then return "ready",approach end
    end
    local state, result = ExactRoute(job, from, target)
    if result and result.unresolvedFrom then
        local floors
        local st = Grid.State(map)
        if from.z == nil and type(from.indoors) == "boolean" then
            floors = ObservedFloors(st, from, true)
            if #floors == 1 then
                local observed = Copy(from)
                observed.z = floors[1]
                return GroundRouteOnMap(job, observed, target)
            end
            result.ambiguousFrom = #floors > 1
            -- A failed attempt from a stacked cell says nothing about a
            -- different terminal reachable on one of its other floors.
            if result.ambiguousFrom and Runtime.RetailBase and st.data.format == 3 then
                result.independentFrom = nil
            end
        end
        if from.z == nil and (not floors or #floors == 0)
            and not Endpoint(st, from) and not Runtime.UniqueSurfaceHeight(st, from) then
            result.independentFrom = true
        end
        return state, result
    end
    if state == "ready" or job.context.walkingGoal ~= target or not Position(target) or target.z ~= nil then
        return state, result
    end
    local unresolved = result and result.unresolvedTo and not result.unresolvedFrom
    if Finite(radius) and radius > 0 and target.floor == nil and (state == "no_path" or unresolved
        or result and result.unverifiedGeometry) then
        local access = RangeRoute(job, from, target, radius)
        if access then return "ready", access end
    end
    if job.context.walkingGoalXY and unresolved and not result.fineSurface and type(target.indoors) ~= "boolean" then
        local st = Grid.State(map)
        local key, cell = Grid.locate(st, target.x, target.y)
        local tile = Grid.grid(st, key)
        local layers, reachable = tile.layers[cell]
        for i = 0, layers and #layers or 0 do
            Work()
            local z = Grid.surfaceHeight(st, tile, i == 0 and cell or layers[i], target.x, target.y)
            if z then
                local point = Copy(target)
                point.z = z
                local status, route = ExactRoute(job, from, point)
                if status == "ready" then
                    if reachable then
                        -- An XY pin cannot select between two reachable floors.
                        -- A bounded approach can still offer a reachable stop.
                        if job.context.walkingGoalApproach then
                            local approach = PartialRoute(job, from, target, true)
                            if approach then return "ready", approach end
                        end
                        return state, result
                    end
                    reachable = route
                elseif status ~= "no_path" then
                    return state, result
                end
            end
        end
        if reachable then return "ready", reachable end
        -- Every represented surface was ruled out (or the loaded cell
        -- contains no surface). A manual marker may still have an approach.
        if job.rejected then state = "no_path" end
    end
    if job.rejected and (state == "no_path" or result and (result.dryApproach or result.wetFloor or result.unverifiedGeometry)) then
        local approachRadius = job.context.walkingGoalApproach
        local function candidate(node)
            local point=Copy(target)
            point.x,point.y,point.z=node.x,node.y,node.z
            return point
        end
        local stopping = Runtime.SurfaceApproach(map,from,target,function(node)
            return (not result or result.dryApproach or not result.wetFloor or math.abs(result.wetFloor-node.z)<=1.05)
                and SameApproachAccess(job,from,target,candidate(node))
        end, approachRadius)
        if stopping then
            local status,approach=ExactRoute(job,from,candidate(stopping))
            if status=="ready" and approach.geometryVerified
                and (not approachRadius or (stopping.x-target.x)^2+(stopping.y-target.y)^2 < approachRadius^2) then
                local last=approach.path[#approach.path]
                approach.partial,approach.goal,approach.approach=true,Copy(target),Copy(last)
                approach.remainingYards=math.sqrt((last.x-target.x)^2+(last.y-target.y)^2)
                return approachRadius and "ready" or "partial",approach
            end
        end
    end
    if state == "no_path" and job.rejected then
        local partial = PartialRoute(job, from, target)
        if partial then return job.context.walkingGoalApproach and "ready" or "partial", partial end
    end
    return state, result
end

-- The phase WDT replaces one tile in the parent world. Its outer cells
-- overlap the base grid, so a crossing can join two independently proven
-- corridors at a shared surface without changing the displayed world.
local function PhaseCrossings(world, phase)
    local entry = maps[phase]
    local stored = entry.phaseCrossings
    if stored and stored.world == world and stored.generation == generation then return stored.points end
    local st, base = Grid.State(phase), Grid.State(world)
    if not st or not base or st.data.nx ~= 1 or st.data.ny ~= 1 then return {} end
    local cells, points = st.c, {}
    for side = 1, 4 do
        local dx = side == 1 and -1 or side == 2 and 1 or 0
        local dy = side == 3 and -1 or side == 4 and 1 or 0
        for i = 0, cells - 1, math.max(1, math.floor(cells / 32)) do
            Work()
            local ix = dx < 0 and 0 or dx > 0 and cells - 1 or i
            local iy = dy < 0 and 0 or dy > 0 and cells - 1 or i
            local x, y = Grid.position(st, 0, ix * cells + iy)
            local point = { x = x, y = y, instanceID = world, phaseBoundary = true }
            local z, baseZ = Endpoint(st, point), Endpoint(base, point)
            if z and baseZ and math.abs(z - baseZ) <= 0.5 then
                local ox, oy = x + dx * st.unit, y + dy * st.unit
                local outerZ = Endpoint(base, { x = ox, y = oy })
                if outerZ then
                    local entryClear = Runtime.Sight(world, ox, oy, outerZ, x, y, z, {})
                    local exitClear = Runtime.Sight(world, x, y, z, ox, oy, outerZ, {})
                    if entryClear or exitClear then
                        point.z, point.terrainPhase = z, phase
                        local outside = { x = ox, y = oy, z = outerZ, instanceID = world }
                        points[#points + 1] = { inside = point, outside = outside,
                            enter = entryClear, leave = exitClear }
                    end
                end
            end
        end
    end
    entry.phaseCrossings = { world = world, points = points, generation = generation }
    return points
end

local PLANE_AXES = { "x", "y" }

local function IntersectsPhase(st, a, b)
    local size = st.c * st.unit
    local first, last = 0, 1
    for _, axis in ipairs(PLANE_AXES) do
        local origin = axis == "x" and st.x0 or st.y0
        local delta = b[axis] - a[axis]
        if delta == 0 then
            if a[axis] < origin or a[axis] >= origin + size then return false end
        else
            local u, v = (origin - a[axis]) / delta, (origin + size - a[axis]) / delta
            first, last = math.max(first, math.min(u, v)), math.min(last, math.max(u, v))
            if first >= last then return false end
        end
    end
    return true
end

local function StaysOutside(st, result)
    local path = result.path
    for i = 2, #path do
        Work()
        if IntersectsPhase(st, path[i - 1], path[i]) then return false end
    end
    return true
end

local function AppendWalkingPath(path, leg)
    path.walkingCosts = path.walkingCosts or leg.walkingCosts
    for _, point in ipairs(leg) do
        Work()
        local last = path[#path]
        if not last or last.x ~= point.x or last.y ~= point.y or last.z ~= point.z then
            path[#path + 1] = point
        elseif point.phaseBoundary or point.mandatory then
            path[#path] = point
        end
        if point.hostileDistance then path.lastHostileIndex = #path end
    end
end

local function CrossPhase(job, from, target, firstMap, lastMap)
    if DifferentWalkingRegion(job, from, target) then return "no_path" end
    local entering = lastMap == job.phase
    local st = Grid.State(job.phase)
    local ranked = {}
    for i, crossing in ipairs(PhaseCrossings(from.instanceID, job.phase)) do
        Work()
        if (entering and crossing.enter) or (not entering and crossing.leave) then
            local p = crossing.inside
            local x, y = p.x, p.y
            ranked[#ranked + 1] = { crossing = crossing, index = i,
                yards = math.sqrt((from.x - x)^2 + (from.y - y)^2)
                    + math.sqrt((target.x - x)^2 + (target.y - y)^2) }
        end
    end
    table.sort(ranked, function(a, b)
        if a.yards == b.yards then return a.index < b.index end
        return a.yards < b.yards
    end)
    local tree, rejected = job.originTree, job.rejected
    local firstTree = tree or {}
    local finalState, finalResult = "no_path", nil
    for _, candidate in ipairs(ranked) do
        Work()
        local crossing = candidate.crossing
        local inside, outside = Copy(crossing.inside), Copy(crossing.outside)
        local exit, entry = entering and outside or inside, entering and inside or outside
        exit.uiMapID, entry.uiMapID = from.uiMapID, target.uiMapID
        exit.region, entry.region = from.region, target.region
        exit.mandatory, entry.mandatory = true, true
        job.walkMap, job.originTree, job.rejected = firstMap, firstTree, nil
        local state, first = GroundRouteOnMap(job, from, exit)
        if first and first.independentFrom then
            finalState, finalResult = state, first
            break
        end
        if state == "ready" and not first.partial and (not entering or StaysOutside(st, first)) then
            job.walkMap, job.originTree, job.rejected = lastMap, nil, not job.targets and {} or nil
            local status, last = GroundRouteOnMap(job, entry, target)
            if last and last.independentTo then
                finalState, finalResult = status, last
                break
            end
            if (status == "ready" or status == "partial") and (entering or StaysOutside(st, last)) then
                local path = {}
                -- The seam must be reached before steering considers a
                -- chord into the other tile.
                AppendWalkingPath(path, first.path)
                AppendWalkingPath(path, last.path)
                local yards, seconds = Measure({exit, entry}, job.context)
                last.path, last.yards = path, first.yards + yards + last.yards
                if first.weightedSeconds or last.weightedSeconds then
                    last.weightedSeconds = (first.weightedSeconds or first.seconds) + seconds
                        + (last.weightedSeconds or last.seconds)
                end
                last.seconds = first.seconds + seconds + last.seconds
                last.geometryVerified = false
                if status == "ready" then
                    finalState, finalResult = status, last
                    break
                end
                if not finalResult or last.remainingYards < finalResult.remainingYards then
                    finalState, finalResult = status, last
                end
            end
        end
    end
    job.walkMap, job.originTree, job.rejected = nil, tree, rejected
    if finalResult then finalResult.approachPages = nil end
    return finalState, finalResult
end

local function GroundRoute(job, from, target)
    if not job.phase or not Position(from) or not Position(target) or from.instanceID ~= target.instanceID then
        return GroundRouteOnMap(job, from, target)
    end
    local first, last = TerrainMap(from, job.phase), TerrainMap(target, job.phase)
    if first ~= last then return CrossPhase(job, from, target, first, last) end
    if first == from.instanceID then return GroundRouteOnMap(job, from, target) end
    local tree = job.originTree
    job.walkMap, job.originTree = first, nil
    local status, result = GroundRouteOnMap(job, from, target)
    job.walkMap, job.originTree = nil, tree
    if result then result.approachPages = nil end
    return status, result
end

local FLIGHT_CLEARANCE = 12
local FLIGHT_TAKEOFF_SECONDS = 2
local AIRBORNE_CLEARANCE = 30
local FLIGHT_SURFACE_TOLERANCE = 8
local FLIGHT_GROUND_JOIN_TOLERANCE = 2
local FLIGHT_SAMPLE_SPACING = 20
local MAX_FLIGHT_SAMPLES = 768
local FLIGHT_DETOURS = { 0, 0.15, -0.15, 0.30, -0.30 }

-- Walking data can have several surfaces in one column. The highest one
-- represents the obstacle for an overflight, including roofs and bridges.
local function FlightHeight(st, x, y, outdoorOnly, phase)
    local phased = phase and Grid.State(phase)
    if phased and Grid.locate(phased, x, y) then st = phased end
    local key, cell = Grid.locate(st, x, y)
    local tile = key and Grid.grid(st, key)
    if not tile then return end
    local height, highest = Grid.surfaceHeight(st, tile, cell, x, y), cell
    local lowest = height
    for _, node in ipairs(tile.layers[cell] or {}) do
        Work()
        local z = Grid.surfaceHeight(st, tile, node, x, y)
        if z and (not lowest or z < lowest) then lowest = z end
        if z and (not height or z > height) then height, highest = z, node end
    end
    local class = (tile.class[highest] or 0) % 8
    local exposed = class ~= 4 and (class ~= 5 or st.data.format == 3)
    if outdoorOnly and not exposed then return end
    return height, lowest, exposed
end

local function FlightObstacleHeight(st, x, y, radius)
    local grid = st.data.flightClearance
    if not grid then return -math.huge end
    local firstX = math.floor((x - radius - grid.x) / grid.step)
    local lastX = math.floor((x + radius - grid.x) / grid.step)
    local firstY = math.floor((y - radius - grid.y) / grid.step)
    local lastY = math.floor((y + radius - grid.y) / grid.step)
    local peak = -math.huge
    for column = firstX, lastX do
        local strip = grid.columns[column]
        if strip then
            for row = firstY, lastY do
                local height = strip[row]
                if height and height > peak then peak = height end
            end
        end
    end
    return peak
end

local function FlightPeak(st, from, to, length, phase)
    local count = math.max(1, math.ceil(length / FLIGHT_SAMPLE_SPACING))
    if count > MAX_FLIGHT_SAMPLES then return end
    local peak = -math.huge
    local grid = st.data.flightClearance
    -- Cover the whole swept strip between samples, including collision faces
    -- that cannot appear in the walking graph. The endpoint radius is in yards.
    local radius = length / (2 * count) + 2
    if grid then peak = FlightObstacleHeight(st, from.x, from.y, radius) end
    for i = 1, count do
        Work()
        local t = i / count
        local x, y = from.x + (to.x - from.x) * t, from.y + (to.y - from.y) * t
        local height = FlightHeight(st, x, y, nil, phase)
        if not height then return end
        if grid then height = math.max(height, FlightObstacleHeight(st, x, y, radius)) end
        peak = math.max(peak, height)
    end
    return peak
end

local function BlockedFlightColumn(st, point, height)
    return FlightObstacleHeight(st, point.x, point.y, 0) ~= -math.huge
        and Runtime.FlightColumnClear(st, point, height) == false
end

local function FlightEndpoint(point)
    return not (point.indoors or point.isInstance or point.floor or point.accessKey or point.noAutoconnect)
end

local function IndoorFlightApproach(point)
    return point.indoors == true and not (point.isInstance or point.floor or point.accessKey or point.noAutoconnect)
end

function Provider:GetFlightWalkingLowerBound(from, to, flight, distance)
    if
        self.owner.profile ~= "retail"
        or not flight.groundSpeedFor
        or not Finite(flight.groundSpeedCeiling)
        or flight.groundSpeedCeiling <= 0
        or not Finite(flight.speed)
        or flight.speed <= 0
    then
        return
    end
    local ground = distance / flight.groundSpeedCeiling
    -- Flight and the mixed ground/air routes all require an eligible destination.
    if not FlightEndpoint(to) and not IndoorFlightApproach(to) then return ground end
    local takeoff = from == flight.origin and flight.airborne and 0 or FLIGHT_TAKEOFF_SECONDS
    return math.min(ground, distance / math.max(flight.speed, flight.groundSpeedCeiling) + takeoff)
end

local function EstimatedFlight(from, to, flight, distance, airborne, path)
    local takeoff = airborne and 0 or FLIGHT_TAKEOFF_SECONDS
    local descent = airborne and Finite(from.z) and Finite(to.z) and math.max(0, from.z - to.z) or 0
    local climb = Finite(from.z) and Finite(to.z) and math.max(0, to.z - from.z) or 0
    local seconds = takeoff + climb / flight.climbSpeed
        + math.max(distance / flight.speed, descent / (flight.descentSpeed or flight.speed))
    if not path then return seconds end
    local yards = climb + math.sqrt(distance ^ 2 + descent ^ 2)
    path.flight = { speed = flight.speed, estimated = true, yards = yards, horizontalYards = distance,
        landingHeight = to.z }
    return { path = path, yards = yards, seconds = seconds }
end

-- No terrain map is installed for this world. Use the same estimate for
-- ranking candidates and materializing the selected flight.
function Lib.GetEstimatedFlight(from, to, flight, materialize)
    if not FlightEndpoint(from) or not FlightEndpoint(to) or not flight.canFly(from, to)
        or from.instanceID ~= to.instanceID or (from.region and to.region and from.region ~= to.region) then return end
    local distance = math.sqrt((from.x - to.x) ^ 2 + (from.y - to.y) ^ 2)
    local airborne = from == flight.origin and flight.airborne
    if distance == 0 and not (airborne and Finite(from.z) and Finite(to.z) and from.z > to.z) then return end
    local path = materialize and { Copy(from), Copy(to) } or nil
    if path then path[1].z, path[2].z = nil, nil end
    return EstimatedFlight(from, to, flight, distance, airborne, path)
end

local function FlightRoute(job, from, to)
    local flight = job.context.flight
    if not flight or not Position(from) or not Position(to) or from.instanceID ~= to.instanceID
        or (from.region and to.region and from.region ~= to.region)
        or not FlightEndpoint(from) or not flight.canFly(from, from) then return end
    local approachesInterior = IndoorFlightApproach(to)
    if not approachesInterior and (not FlightEndpoint(to) or not flight.canFly(from, to)) then return end
    local dx, dy = to.x - from.x, to.y - from.y
    local distance = math.sqrt(dx * dx + dy * dy)
    local liveDeparture = job.from == flight.origin
    local airborne = liveDeparture and flight.airborne
    if distance == 0 and not (approachesInterior or airborne and Finite(from.z)) then return end
    local takeoff = airborne and 0 or FLIGHT_TAKEOFF_SECONDS
    local start, goal = Copy(from), Copy(to)
    start.z, goal.z = nil, nil
    local entry = maps[from.instanceID]
    local st
    if entry and (entry.validated or Whole(entry.data)) then
        entry.validated = true
        st = Grid.State(from.instanceID)
    end
    local ground, bottom, takeoffExposed, landing, lowest, landingExposed
    if st then
        ground, bottom, takeoffExposed = FlightHeight(st, from.x, from.y, nil, job.phase)
        landing, lowest, landingExposed = FlightHeight(st, to.x, to.y, nil, job.phase)
    end
    if not airborne and ground then
        if not takeoffExposed or (from.z and math.abs(from.z - ground) > FLIGHT_SURFACE_TOLERANCE)
            or (from.z == nil and ground ~= bottom and from.indoors ~= false) then return end
        if BlockedFlightColumn(st, from, from.z or ground) then return end
    end
    if approachesInterior then return nil, landing and st end
    if landing and not landingExposed then return nil, st end
    if landing and BlockedFlightColumn(st, to, to.z or landing) then return nil, st end
    if to.z == nil and landing and landing ~= lowest and to.indoors ~= false then return end
    if to.z and landing and math.abs(to.z - landing) > FLIGHT_SURFACE_TOLERANCE then
        -- A covered passage needs a landing at its mouth and a proved ground
        -- corridor to the actual world transition below the roof.
        local entrances = job.context.flightEntrances
        if entrances and entrances[to] and landing and to.z < landing then return nil, st end
        return
    end
    if distance == 0 and (not (landing or to.z) or from.z <= (landing or to.z)) then return end

    local best, reference
    if landing and (ground or airborne and Finite(from.z)) then
        reference = Finite(from.z) and from.z or ground
        if airborne and not Finite(from.z) then
            local total, count = ground, 1
            for i = 1, 4 do
                local angle = i * math.pi / 2
                local height = FlightHeight(st, from.x + 30 * math.cos(angle), from.y + 30 * math.sin(angle), nil, job.phase)
                if height then total, count = total + height, count + 1 end
            end
            reference = math.max(ground, total / count) + AIRBORNE_CLEARANCE
        end
        for _, fraction in ipairs(FLIGHT_DETOURS) do
            local path, yards = { start, goal }, distance
            local offset = math.min(math.abs(fraction) * distance, 500) * (fraction < 0 and -1 or 1)
            if offset ~= 0 then
                local bend = { x = from.x + dx / 2 - dy / distance * offset,
                    y = from.y + dy / 2 + dx / distance * offset, instanceID = from.instanceID }
                if from.uiMapID == to.uiMapID then bend.uiMapID = from.uiMapID end
                path = { start, bend, goal }
                yards = 2 * math.sqrt(distance ^ 2 / 4 + offset ^ 2)
            end
            local travel = takeoff + yards / flight.speed
            if not best or travel < best.seconds then
                local a = FlightPeak(st, path[1], path[2], yards / (#path - 1), job.phase)
                local b = a
                if a and #path == 3 then b = FlightPeak(st, path[2], path[3], yards / 2, job.phase) end
                if a and b then
                    local cruise = math.max(a, b) + FLIGHT_CLEARANCE
                    local climb = math.max(0, cruise - reference)
                    local descent = math.max(reference, cruise) - landing
                    local descentTime = descent / (flight.descentSpeed or flight.speed)
                    local seconds = takeoff + climb / flight.climbSpeed + math.max(yards / flight.speed, descentTime)
                    if not best or seconds < best.seconds then
                        local flown = climb + math.sqrt(yards ^ 2 + descent ^ 2)
                        path.flight = { speed = flight.speed, climb = climb, referenceHeight = reference,
                            clearanceHeight = cruise, landingHeight = landing, yards = flown, horizontalYards = yards }
                        best = { path = path, yards = flown, seconds = seconds }
                    end
                end
            end
        end
    end
    if best then return best end
    -- Incomplete coverage still permits the authorized direct flight estimate.
    local estimate = EstimatedFlight(from, to, flight, distance, airborne, { start, goal })
    -- Uncovered samples along an airborne leg need not invalidate a known
    -- outdoor landing. An estimate from the catalogue alone has no proof.
    if landing and landingExposed then
        estimate.path.flight.landingHeight = landing
        estimate.path.flight.landingVerified = true
    end
    return estimate
end

local function FlyToCoveredEntrance(job, from, target, st)
    local groundStart = from
    local airborne = job.from == job.context.flight.origin and job.context.flight.airborne
    if airborne then
        -- Find the ground approach from a surface even during an airborne replan.
        groundStart = Copy(from)
        groundStart.z = nil
    end
    local preview = job.context.previewWalking
    job.context.previewWalking = nil
    local status, ground = GroundRoute(job, groundStart, target)
    job.context.previewWalking = preview
    if status ~= "ready" or ground.partial or ground.path[2] and ground.path[2].surveyFrom then
        return status, ground
    end

    local path, landing, nextIndex = ground.path
    local spacing = math.min(st.unit / 2, FLIGHT_SAMPLE_SPACING)
    -- Walking geometry can simplify a straight tunnel approach into a single
    -- chord. Look for the open-air end along that chord as well as at bends.
    for index = #path, 2, -1 do
        Work()
        local a, b = path[index - 1], path[index]
        local dx, dy = a.x - b.x, a.y - b.y
        local count = math.ceil(math.sqrt(dx * dx + dy * dy) / spacing)
        if a.z and b.z then
            for sample = 1, count do
                Work()
                local t = sample / count
                local x, y, z = b.x + dx * t, b.y + dy * t, b.z + (a.z - b.z) * t
                local height = FlightHeight(st, x, y, true, job.phase)
                if height and math.abs(height - z) <= FLIGHT_GROUND_JOIN_TOLERANCE then
                    landing, nextIndex = Copy(a), index
                    landing.x, landing.y, landing.z, landing.indoors = x, y, z, false
                    break
                end
            end
        end
        if landing then break end
    end
    local air = landing and FlightRoute(job, from, landing)
    if not air then return status, ground end
    local suffix = { landing }
    for i = nextIndex, #path do
        Work()
        suffix[#suffix + 1] = path[i]
    end
    local yards, seconds, score = MeasureGround(job, suffix, st)
    if airborne or air.seconds + score < (ground.weightedSeconds or ground.seconds) then
        air.path.flight.groundPath = suffix
        air.path.flight.groundSeconds = seconds
        air.weightedSeconds, air.seconds, air.yards = air.seconds + score, air.seconds + seconds, air.yards + yards
        return "ready", air
    end
    return status, ground
end

-- After an indoor landing, follow the proven ground corridor to open air.
-- Match its height to the exposed surface so a roof above it cannot be a takeoff point.
local function FlyFromInterior(job, target, ground)
    local path = ground.path
    local st = Grid.State(target.instanceID)
    if not st or not path or path[2] and path[2].surveyFrom then return end
    local spacing = math.min(st.unit / 2, FLIGHT_SAMPLE_SPACING)
    local prefix = { path[1] }
    for index = 2, #path do
        Work()
        local from, to = path[index - 1], path[index]
        if Finite(from.z) and Finite(to.z) then
            local dx, dy = to.x - from.x, to.y - from.y
            local count = math.ceil(math.sqrt(dx * dx + dy * dy) / spacing)
            for sample = 1, count do
                Work()
                local t = sample / count
                local x, y, z = from.x + dx * t, from.y + dy * t, from.z + (to.z - from.z) * t
                local height = FlightHeight(st, x, y, true, job.phase)
                if height and math.abs(height - z) <= FLIGHT_GROUND_JOIN_TOLERANCE then
                    local takeoff = Copy(from)
                    takeoff.x, takeoff.y, takeoff.z, takeoff.indoors = x, y, z, false
                    local air = FlightRoute(job, takeoff, target)
                    if air then
                        prefix[#prefix + 1] = takeoff
                        local yards, seconds, score = MeasureGround(job, prefix, st)
                        if score + air.seconds < (ground.weightedSeconds or ground.seconds) then
                            air.path.flight.groundBefore = prefix
                            air.path.flight.groundBeforeSeconds = seconds
                            air.weightedSeconds, air.seconds, air.yards = air.seconds + score, air.seconds + seconds, air.yards + yards
                            return air
                        end
                        return
                    end
                end
            end
        end
        prefix[#prefix + 1] = to
    end
end

local function Route(job, from, target)
    if Base and Base.Selected(job.owner) then
        if not Position(from) or not Base.Covers(from.instanceID) then
            return "unavailable", { reason = "world_outside_coverage" }
        end
        return BaseRoute(job, from, target)
    end
    local flight, covered = FlightRoute(job, from, target)
    if covered then return FlyToCoveredEntrance(job, from, target, covered) end
    if not flight then
        local status, ground = GroundRoute(job, from, target)
        local travel = job.context.flight
        if status == "ready" and not ground.partial and from.indoors == true and FlightEndpoint(target)
            and travel and travel.canFly(target, target) then
            return status, FlyFromInterior(job, target, ground) or ground
        end
        return status, ground
    end
    if job.from == job.context.flight.origin and job.context.flight.airborne then return "ready", flight end
    local distance = math.sqrt((target.x - from.x) ^ 2 + (target.y - from.y) ^ 2)
    if flight.seconds <= distance / Speed(job.context, from, target) then return "ready", flight end
    local status, ground = GroundRoute(job, from, target)
    if status == "ready" and not ground.partial and (ground.weightedSeconds or ground.seconds) <= flight.seconds then return status, ground end
    return "ready", flight
end

local function Run(job)
    Work()
    local from = Copy(job.from)
    local validFrom = Position(from)
    local base = Base and Base.Selected(job.owner)
    local context = job.context
    if context.faction == nil or (base and context.level == nil) then
        local character = WalkingCharacter(job.owner)
        if character then
            context.faction = context.faction or character.faction
            if base then context.level = context.level or character.level end
        end
    end
    job.phase = validFrom and not base and SelectPhase(job.owner, from, job.context.faction) or nil
    local map = validFrom and not base and TerrainMap(from, job.phase)
    local entry = map and maps[map]
    if entry and map == from.instanceID and job.shareOrigin
        and (not entry.data.portalCostPerYard or job.targets and #job.targets > 1) then
        local stored = entry and entry.originTree
        if stored and stored.faction == job.context.faction and stored.style == job.context.style
            and stored.waterWalking == job.context.waterWalking then
            -- Lease exclusively. A suspended Dijkstra expansion must never be
            -- inspected or mutated by a concurrent request.
            job.originTree, entry.originTree = stored, nil
        else
            job.originTree = {faction = job.context.faction, style = job.context.style,
                waterWalking = job.context.waterWalking}
        end
    end
    if Position(from) and from.z == nil and job.context.walkingOriginCorridor then
        if entry and (entry.validated or Whole(entry.data)) then
            entry.validated = true
            from.z = CorridorHeight(providers[job.owner], from, job.context.walkingOriginCorridor, true)
        end
    end
    if not job.targets then
        local flight = job.context.flight
        local groundedDeparture = job.context.previewGroundedDeparture
            and not (flight and job.from == flight.origin and flight.airborne)
        if job.context.previewDeparture and (groundedDeparture or not (flight and flight.canFly(from, job.to)))
            and (not job.phase or Position(job.to) and TerrainMap(job.to, job.phase) == map) then
            job.walkMap = map
            PreviewDeparture(job, from, entry)
            job.walkMap = nil
        end
        return Route(job, from, job.to)
    end
    local costs = {}
    for i, target in ipairs(job.targets) do
        Work()
        -- Lua 5.1 cannot yield through pcall. A child coroutine isolates malformed
        -- data for this target while forwarding every suspension to caller Step.
        local worker = coroutine.create(function() return Route(job, from, target) end)
        local state, result
        while true do
            local ok
            ok, state, result = coroutine.resume(worker)
            if not ok then
                job.originTree, job.walkMap = nil, nil
                state, result = "unavailable", nil
                break
            end
            if coroutine.status(worker) == "dead" then break end
            coroutine.yield()
        end
        costs[i] = {state = state, unresolvedSurface = result and result.unresolvedSurface,
            independentFrom = result and result.independentFrom, independentTo = result and result.independentTo,
            approachPages = result and result.approachPages,
            unverifiedGeometry = result and result.unverifiedGeometry,
            unresolvedFrom = result and result.unresolvedFrom, unresolvedTo = result and result.unresolvedTo,
            yards = result and result.yards, seconds = result and result.seconds,
            weightedSeconds = result and result.weightedSeconds, cost = result and result.cost,
            reason = result and result.reason}
    end
    return "ready", { costs = costs }
end

local function Clock()
    if debugprofilestop then return debugprofilestop() end
    return GetTime and GetTime() * 1000 or 0
end

local function SnapshotCorridor(walk)
    local cursor = walk.pathCursor or 2
    local step = {kind = walk.kind, pathCursor = 2,
        path = { foreverBase = walk.path and walk.path.foreverBase, baseGrid = walk.path and walk.path.baseGrid }}
    for i = 1, 3 do
        local p = walk.path and walk.path[cursor + i - 2]
        if p then step.path[i] = Lib.Copy(p) end
    end
    return step
end

local function NewJob(owner, from, to, targets, context)
    context = context or {}
    local snapshot = { serviceWalking = context.serviceWalking, serviceTargets = context.serviceTargets,
        -- Geometry-only callers may inspect a chord between unlike endpoints.
        -- A navigation objective must use a declared transition instead.
        enforceWalkingRegion = context.walkingGoal ~= nil or context.walkingGoalXY or context.walkingGoalRange
            or context.walkingPartialGoal or context.serviceWalking,
        walkingGoalRange = context.walkingGoalRange, walkingGoalPreferRange = context.walkingGoalPreferRange,
        walkingGoalApproach = context.walkingGoalApproach,
        walkingGoal = context.walkingGoal or to,
        walkingGoalXY = context.walkingGoalXY,
        walkingPartialGoal = context.walkingPartialGoal,
        walkingOrigin = context.walkingOrigin, previewWalking = context.previewWalking,
        liveWalkingPosition = not targets and from == context.walkingOrigin and context.liveWalkingPosition or nil,
        previewDeparture = context.previewDeparture == true,
        previewGroundedDeparture = context.previewGroundedDeparture == true,
        faction = context.faction, level = context.level, style = context.style,
        waterWalking = context.waterWalking, danger = context.danger,
        walkSpeed = context.walkSpeed,
        walkSpeedFor = context.walkSpeedFor, walkSpeedAt = context.walkSpeedAt, quick = context.quick,
        flight = owner.profile == "retail" and context.flight or nil, flightEntrances = context.flightEntrances }
    local walk = context.walkingOriginCorridor
    if walk and (context.walkingOrigin == from or (not context.walkingOrigin and not targets)) then
        snapshot.walkingOriginCorridor = SnapshotCorridor(walk)
    end
    return setmetatable({ owner = owner, from = from, to = to, targets = targets, context = snapshot,
        originTree = targets and #targets > 1 and {} or nil, shareOrigin = context.shareWalkingOrigin and not context.quick,
        rejected = (context.walkingGoalApproach or context.walkingPartialGoal and not targets)
            and not context.serviceWalking and {} or nil,
        clock = context.clock or Clock, status = "planning", workLastStep = 0,
        generation = WorldGeneration(owner, type(from) == "table" and from.instanceID), checkedGeneration = generation,
        co = coroutine.create(Run) }, Job)
end

-- Capture just the adjacent vertices. The live cursor can advance while the
-- caller is paging in terrain; the detached job has its own immutable input.
function Provider:CreateServiceOriginJob(point, walk, clock)
    local job = NewJob(self.owner, point, nil, nil, {clock = clock})
    local step = SnapshotCorridor(walk)
    job.co = coroutine.create(function()
        if self.base then
            if not Position(point) or not Base.Covers(point.instanceID) then return "unavailable" end
            local height = Base.CorridorHeight(point, step, Work)
            return height and "ready" or "unavailable", height
        end
        local entry = maps[TerrainMap(point, SelectPhase(self.owner, point))]
        if not entry or not (entry.validated or Whole(entry.data)) then return "unavailable" end
        entry.validated = true
        return "ready", CorridorHeight(self, point, step, true)
    end)
    return job
end

function Provider:CreatePathJob(from, to, context)
    return NewJob(self.owner, from, to, nil, context)
end

-- A remote pin can need a turn within the first few yards. Prove a short
-- approach in the departure zone while the world itinerary is still unknown.
local departureLookahead = 28
function Provider:CreateDepartureJob(from, to, context)
    if self.base then return end
    local job = NewJob(self.owner, from, to, nil, context)
    job.co = coroutine.create(function()
        local owner = job.owner
        if not Position(from) or not Position(to) or from.indoors ~= false
            or from.instanceID ~= to.instanceID or not owner.GetRemappedMapID then return "unavailable" end
        local dx, dy = to.x - from.x, to.y - from.y
        local distance = math.sqrt(dx * dx + dy * dy)
        if distance <= departureLookahead then return "unavailable" end
        job.context.faction = job.context.faction or WalkingFaction(owner)
        job.phase = SelectPhase(owner, from, job.context.faction)
        job.walkMap = TerrainMap(from, job.phase)
        local target = Copy(from)
        local fraction = departureLookahead / distance
        target.x, target.y, target.z = from.x + dx * fraction, from.y + dy * fraction, nil
        if owner:GetRemappedMapID(from.uiMapID, from.instanceID, target.x, target.y) ~= from.uiMapID
            or not SameApproachAccess(job, from, from, target) then return "unavailable" end
        job.context.quick, job.context.walkingGoal = true, target
        local status, result = ExactRoute(job, from, target)
        if status ~= "ready" or result.yards > 2 * departureLookahead then return "unavailable" end
        local prefix = { result.path[1], baseGrid = result.path.baseGrid, walkingCosts = result.path.walkingCosts }
        local costs = not prefix.walkingCosts and Runtime.FactionCostContext(Grid.State(job.walkMap), job.context.faction, true)
        for i = 2, #result.path do
            Work()
            local point = result.path[i]
            if owner:GetRemappedMapID(from.uiMapID, from.instanceID, point.x, point.y, point.z) ~= from.uiMapID
                or not SameApproachAccess(job, from, from, point)
                or point.hostileDistance or costs and Runtime.HostileFraction(costs, prefix[#prefix], point) > 0 then break end
            prefix[#prefix + 1] = point
            if (point.x - from.x)^2 + (point.y - from.y)^2 >= 12^2 then break end
        end
        if #prefix >= 2 then return "ready", prefix end
        return "unavailable"
    end)
    return job
end

local function SharedExitApproach(job, st, map, from, route)
    local best, target, distance, sampled = 5, nil, 0, {}
    local path = route.path
    for i = 2, #path do
        local a, b = path[i - 1], path[i]
        local dx, dy = b.x - a.x, b.y - a.y
        local length = math.sqrt(dx * dx + dy * dy)
        local samples = math.max(1, math.ceil(length / math.min(st.unit, 2)))
        for sample = 1, samples do
            Work()
            local fraction = sample / samples
            local progress = distance + length * fraction
            if progress > 35 then break end
            local x, y = a.x + dx * fraction, a.y + dy * fraction
            for ix = -1, 1 do
                for iy = -1, 1 do
                    Work()
                    local key, cell = Grid.locate(st, x + ix * st.unit, y + iy * st.unit)
                    local id = key and key * st.c ^ 2 + cell
                    local score = progress - st.unit * math.sqrt(ix * ix + iy * iy)
                    if id and score > best and sampled[id] == nil then
                        local px, py = Grid.position(st, key, cell)
                        local point = Copy(from)
                        point.x, point.y = px, py
                        local yards = SharedFloorChord(map, from, point, job.context.faction, true)
                        sampled[id] = yards or false
                    end
                    if id and score > best and sampled[id] and sampled[id] > 5 then
                        best, target = score, { key = key, cell = cell, yards = sampled[id] }
                    end
                end
            end
        end
        distance = distance + length
        if distance >= 35 then break end
    end
    if not target then return end
    local finish = Copy(from)
    finish.x, finish.y = Grid.position(st, target.key, target.cell)
    finish.sharedFloorChord = true
    return { path = { from, finish }, yards = target.yards,
        seconds = target.yards / Speed(job.context, from, finish) }
end

-- On reload inside a passage, look for a single stretch of the survey.
-- Reject overlapping runs of a switchback unless the observed Z resolves it.
local function ResumeSurvey(job, st, from, path)
    local best, height, distance, previous
    for i = 2, #path do
        Work()
        local z, offset = SurveyHeight(from, path[i])
        if z then
            if previous and i > previous + 1 then return end
            previous = i
            if not best or offset <= distance then
                best, height, distance = i, z, offset
            end
        end
    end
    if not best or best == 2 and (from.x - path[1].x)^2 + (from.y - path[1].y)^2 <= 4^2 then return end
    local points = {Copy(from)}
    points[1].z = from.z or height
    for i = best, #path do
        Work()
        points[#points + 1] = path[i]
    end
    points[2].surveyFrom = {x = from.x, y = from.y, z = points[1].z, accessKey = from.accessKey}
    -- The ordered turns are already known. Reading the terrain pages for
    -- movement costs must not hold up the first turn on a cold start.
    job.walkingPreview = { { path = points, departure = true, indoorExit = true } }
    local yards, seconds, weightedSeconds = MeasureGround(job, points, st)
    return {path = points, yards = yards, seconds = seconds, weightedSeconds = weightedSeconds,
        exterior = true, resumeExit = true}
end

-- Prefer a measured exit to a nearby outdoor cell on the wrong side of
-- a wall. The approach must be reachable on the player's own access map.
local function SurveyedExit(job, st, from)
    local owner = job.owner
    local links = owner.surveyedPassages and owner.surveyedPassages[from.uiMapID]
    if not links or not owner.ResolvePosition then return end
    for _, link in ipairs(links) do
        Work()
        local a, b = link.from, link.to
        if not a.indoors and link.bidirectional then a, b = b, a end
        if a.indoors and b.indoors == false then
            local inside, outside = owner:ResolvePosition(a, {}), owner:ResolvePosition(b, {})
            if inside and outside and owner:CanWalk(from, inside) and not owner:RequiresJourneyCrossing(from, inside) then
                local exit = SurveyedPath(job, inside, outside)
                local continuation = exit and ResumeSurvey(job, st, from, exit)
                if continuation then return continuation end
                local approach
                if SameTerminal(from, inside) then
                    approach = {path = {from}, seconds = 0, yards = 0}
                elseif exit and (from.x - a.x)^2 + (from.y - a.y)^2 <= 100^2 then
                    local state, path = ExactRoute(job, from, inside)
                    if state == "ready" then approach = path end
                end
                if approach and exit then
                    local yards, seconds, weightedSeconds = MeasureGround(job, exit, st)
                    approach.path.surveyIndex = #approach.path
                    approach.path.walkingCosts = approach.path.walkingCosts or exit.walkingCosts
                    if exit.lastHostileIndex then approach.path.lastHostileIndex = #approach.path + exit.lastHostileIndex - 1 end
                    for i = 2, #exit do
                        Work()
                        approach.path[#approach.path + 1] = exit[i]
                    end
                    return {path = approach.path, seconds = approach.seconds + seconds,
                        weightedSeconds = (approach.weightedSeconds or approach.seconds) + (weightedSeconds or seconds),
                        yards = approach.yards + yards, exterior = true}
                end
            end
        end
    end
end

local function RunExit(job)
    local from, goal = job.from, job.to
    local owner = job.owner
    job.context.faction = job.context.faction or WalkingFaction(owner)
    job.phase = SelectPhase(owner, from, job.context.faction)
    local map = TerrainMap(from, job.phase)
    local entry = maps[map]
    if not entry or not (entry.validated or Whole(entry.data)) then return "unavailable" end
    entry.validated, job.walkMap = true, map
    local st = Grid.State(map)
    if not st then return "unavailable" end
    local outdoorMap = owner:GetExteriorWalkingMap(from)
    if goal.indoors ~= false and goal.instanceID == from.instanceID
        and (owner:IsSameAccessRegion(from, goal)
            or owner:GetExteriorWalkingMap(goal) == outdoorMap and (goal.x - from.x)^2 + (goal.y - from.y)^2 <= 400^2)
    then
        local indoorGoal = Copy(goal)
        indoorGoal.indoors = true
        if goal.indoors == true then return "no_path" end
        for _, z in ipairs(ObservedFloors(st, indoorGoal, true)) do
            if goal.z == nil or math.abs(goal.z - z) <= st.data.zstep then return "no_path" end
        end
    end

    local retail = Runtime.RetailBase and st.data.format == 3 and owner.profile == "retail"
    local surveyed = retail and SurveyedExit(job, st, from)
    if surveyed then return "ready", surveyed end
    -- Access-controlled rooms may only leave through their own crossing.
    if from.accessKey then return "no_path" end
    local floors = from.z and { from.z } or ObservedFloors(st, from, true)
    if #floors == 0 then return "unavailable" end
    local route
    for _, height in ipairs(floors) do
        local source = Copy(from)
        source.z = height
        local attempts = 0
        local candidate = Runtime.FindOutdoorSurface(map, source, function(point)
            if attempts >= 8 then return nil, true end
            attempts = attempts + 1
            local finish = owner:NormalizeLocation({
                instanceID = from.instanceID, uiMapID = outdoorMap, terrainPhase = from.terrainPhase,
                x = point.x, y = point.y, z = point.z, indoors = false,
            })
            if not finish or not finish.region or finish.accessKey or not owner:CanWalk(finish, finish) then return end
            if owner:RequiresJourneyCrossing(from, finish) then return end
            local status, result = ExactRoute(job, retail and from or source, finish)
            if status == "ready" then return result end
        end)
        if candidate and (not route or (candidate.weightedSeconds or candidate.seconds)
            < (route.weightedSeconds or route.seconds)) then route = candidate end
    end
    if not route then return "no_path" end
    -- Intermediate vertices belong to the observed side of the crossing.
    -- The landing retains the exterior map for arrival and onward planning.
    for i = 2, #route.path - 1 do
        Work()
        local point = route.path[i]
        point.uiMapID, point.region, point.indoors = from.uiMapID, from.region, true
    end
    if #floors > 1 and not route.path.baseGrid then
        local approach = SharedExitApproach(job, st, map, from, route)
        if approach then
            approach.exitPreview = route.path
            return "ready", approach
        end
        return "waiting_data", { exitPreview = route.path }
    end
    route.exterior = true
    return "ready", route
end

function Provider:CreateExitJob(from, goal, context)
    if self.base or not self.owner.GetExteriorWalkingMap or not Position(from) or not Position(goal) or from.indoors ~= true
        or from.isInstance or from.floor or from.noAutoconnect or not self:HasWalkingCoverage(from)
        or from.accessKey and not (self.owner.surveyedPassages and self.owner.surveyedPassages[from.uiMapID])
    then return end
    local job = NewJob(self.owner, from, goal, nil, context)
    job.co = coroutine.create(RunExit)
    return job
end

-- A declared same-world boundary is allowed at its own endpoints. Verify its
-- actual chord; a detour elsewhere would not establish this map transition.
function Provider:CreatePassageJob(from, to, context)
    local job = NewJob(self.owner, from, to, nil, context)
    job.co = coroutine.create(function()
        if not self:RequiresWalkingProof(from,to) then return "unavailable" end
        if self.base then
            local a, b = Copy(from), Copy(to)
            a.z = a.z or Base.engine.Height(a.instanceID, a, nil, Work)
            b.z = b.z or Base.engine.Height(b.instanceID, b, nil, Work)
            if not a.z or not b.z then return "unavailable" end
            local clear, mode = Base.engine.Sight(a.instanceID, a, b, {
                profile = job.context.faction or WalkingFaction(job.owner), waterWalking = job.context.waterWalking,
            }, Work)
            if clear == nil then return "unavailable" end
            if not clear then return "no_path" end
            b.mode = mode
            local path = BasePath(job, a, b, { path = { a, b }, state = "ready" })
            local yards, seconds = Measure(path, job.context)
            return "ready", { path = path, yards = yards, seconds = seconds, geometryVerified = true }
        end
        local map = ChordMap(self.owner, from, to)
        local entry = maps[map]
        if not entry then return "unavailable" end
        if not entry.validated and not Whole(entry.data) then return "unavailable" end
        entry.validated = true
        local st = Grid.State(map)
        if st and st.data.format == 3 and self.owner.profile == "retail" then
            local surveyed = SurveyedRoute(job, st, from, to)
            if surveyed then return "ready", surveyed end
        end
        local a,b = Copy(from),Copy(to)
        local function height(point)
            if Grid.surfacePage(st,point.x,point.y,true) then
                return point.z or Runtime.GuidanceHeight(map,point.x,point.y)
            end
            local z = Endpoint(st,point)
            return z and (point.z or z)
        end
        a.z,b.z = height(a),height(b)
        if not a.z or not b.z then return "unavailable" end
        local clear = Runtime.Sight(map,a.x,a.y,a.z,b.x,b.y,b.z,{})
        if clear == nil then return "unavailable" end
        if clear then return "ready", {path={a,b}} end
        return "no_path"
    end)
    return job
end

function Provider:CreateCostJob(from, targets, context)
    return NewJob(self.owner, from, nil, targets or {}, context)
end

function Provider:CreateWalkingSegmentJob(from, to, context)
    local job = NewJob(self.owner, from, to, nil, context)
    local costs = context and context.steeringCosts
    job.co = coroutine.create(function()
        if not Position(from) or not Position(to) or not from.z or not to.z or from.instanceID ~= to.instanceID then
            return "unavailable"
        end
        if self.base then
            local clear = Base.engine.Sight(from.instanceID, from, to, costs or {
                profile = job.context.faction or WalkingFaction(job.owner), waterWalking = job.context.waterWalking,
            }, Work)
            if clear == nil then return "unavailable" end
            if clear and costs and not Base.engine.SegmentCost(from.instanceID, from, to, costs, Work) then
                return "unavailable"
            end
            return clear and "ready" or "no_path"
        end
        local map, crosses = ChordMap(self.owner, from, to)
        local entry = maps[map]
        if not entry or not (entry.validated or Whole(entry.data)) then return "unavailable" end
        entry.validated = true
        local clear = Runtime.Sight(map, from.x, from.y, from.z, to.x, to.y, to.z, {},nil,nil,
            not crosses and RequiresNativeChord(from, to))
        if clear == nil then return "unavailable" end
        if clear and costs and Runtime.RetailBase and not Runtime.RetailBase.SegmentCost(map, from, to, costs, Work) then
            return "unavailable"
        end
        return clear and "ready" or "no_path"
    end)
    return job
end

function Job:Cancel()
    self.surfacePages=nil
    self.walkingPreview = nil
    self.waitingFor = nil
    self.baseBatch = nil
    self.originTree, self.rejected = nil, nil
    self.status, self.result, self.co = "cancelled", nil, nil
    self.from, self.to, self.targets, self.context, self.owner = nil, nil, nil, nil, nil
end

local function InvalidateReplacedJob(job)
    if job.checkedGeneration == generation then return false end
    job.checkedGeneration = generation
    if job.generation == WorldGeneration(job.owner, type(job.from) == "table" and job.from.instanceID) then return false end
    job:Cancel()
    job.status = "unavailable"
    return true
end

function Job:Step(maxOperations, milliseconds)
    self.workLastStep = 0
    if self.status ~= "planning" or InvalidateReplacedJob(self) then return self.status, self.result end
    maxOperations, milliseconds = maxOperations or 100, milliseconds or 1
    if not Finite(maxOperations) or not Finite(milliseconds) or maxOperations < 1 or milliseconds <= 0 then
        return self.status
    end
    self.limit, self.deadline, self.quantum = math.floor(maxOperations), self.clock() + milliseconds, 0
    self.partitionImportedThisStep = false
    local previous = Runtime.active
    Runtime.active = self
    local ok, state, result = coroutine.resume(self.co, self)
    Runtime.active = previous
    if InvalidateReplacedJob(self) then return self.status end
    if not ok then
        self.status, self.error = "unavailable", state
    elseif coroutine.status(self.co) == "dead" then
        self.status, self.result = state, result
    end
    if self.status ~= "planning" then
        self.surfacePages=nil
        self.waitingFor = nil
        self.baseBatch = nil
        -- The host forwards early proofs and resumed exits by path identity.
        if self.status == "ready" and type(result) == "table" and type(result.path) == "table" then
            result.path.terrainRevision = self.generation
        end
        if self.shareOrigin and self.status == "ready" and self.originTree and self.originTree.tile
            and TerrainMap(self.from, self.phase) == self.from.instanceID then
            maps[self.from.instanceID].originTree = self.originTree
        end
        self.originTree, self.rejected = nil, nil
        self.co = nil
        self.from, self.to, self.targets, self.context, self.owner = nil, nil, nil, nil, nil
    end
    return self.status, self.result
end

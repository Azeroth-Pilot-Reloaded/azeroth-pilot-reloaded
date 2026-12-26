-- Preferred authored zone entrances bypass whole-world transport searches.
-- The host opts in; the generic shortest-time engine keeps its existing API.
local Lib = LibStub("LibAPRNavigation-1.0")
if not Lib:BeginModule("zone_routing", 7) then return end
local Instance = Lib.Instance
local Job = {}
Job.__index = Job

local function Walk(context, from, to)
    local speed = context.walkSpeedFor and context.walkSpeedFor(from, to) or context.walkSpeed or 7
    if type(speed) ~= "number" or speed ~= speed or speed <= 0 or speed == math.huge then speed = 7 end
    local dx, dy = to.x - from.x, to.y - from.y
    local dz = type(from.z) == "number" and type(to.z) == "number" and to.z - from.z or 0
    return {
        kind = "walk",
        from = from,
        to = to,
        copper = 0,
        seconds = math.sqrt(dx * dx + dy * dy + dz * dz) / speed,
    }
end

function Instance:CreateZoneRoute(context)
    return setmetatable({
        owner = self,
        context = context,
        -- Region-level shortcuts cannot prove a shortest terrain journey.
        status = context.walkingProvider and "fallback" or "planning",
        phase = "lookup",
        mapID = context.goal and context.goal.uiMapID,
        depth = 0,
    }, Job)
end

function Job:AdvanceLookup()
    local data, context = self.owner, self.context
    local start, goal = context.start, context.goal
    if self.phase == "lookup" then
        if not start or not goal then
            self.status = "fallback"
            return self.status
        end
        local routes = data.config.ZoneRoutes
        local id = routes and routes[self.mapID]
        if data:CanWalkJourney(start, goal) then
            -- Sharing a continent permits direct travel; it does not prove
            -- that travel beats a teleport or a chain of physical portals.
            -- Only nearby objectives can bypass the complete time comparison.
            local dx, dy = goal.x - start.x, goal.y - start.y
            local dz = type(start.z) == "number" and type(goal.z) == "number" and goal.z - start.z or 0
            local threshold = data.config.threshold or 2000
            if dx * dx + dy * dy + dz * dz > threshold * threshold then
                self.status = "fallback"
                return self.status
            end
            local walk = Walk(context, start, goal)
            self.result = { segments = { walk }, totalSeconds = walk.seconds, totalCopper = 0, resourcesUsed = {} }
            self.status = "ready"
            return self.status, self.result
        end
        if not id then
            -- Child maps inherit the listed outdoor entrance. Resolve one
            -- ancestor per operation; unknown/cyclic map records stay retryable.
            if not self.mapID or (self.seen and self.seen[self.mapID]) or self.depth >= 50 then
                self.active, self.phase = data:CreateZoneGraphRoute(context, Walk), "graph"
                return "planning"
            end
            -- Local objectives and listed entrances need no ancestry history.
            self.seen = self.seen or {}
            self.seen[self.mapID] = true
            self.depth = self.depth + 1
            local info = data:GetMapAncestryInfo(self.mapID)
            self.mapID = info and info.parentMapID
            if not self.mapID or self.mapID == 0 then
                self.active, self.phase = data:CreateZoneGraphRoute(context, Walk), "graph"
            end
            return self.status
        end
        local definition = data.connectionLookup[id]
        if
            not definition
            or definition.actions
            or definition.disabled
            or (definition.reviewStatus and definition.reviewStatus ~= "confirmed")
        then
            self.active, self.phase = data:CreateZoneGraphRoute(context, Walk), "graph"
            return self.status
        end
        local selected = {}
        for key, value in pairs(context) do
            selected[key] = value
        end
        selected.connectionID = id
        self.bidirectional = definition.bidirectional
        self.active, self.phase = data:CreateEdgeBuild(selected), "entrance"
        return "planning"
    end
end

local function SameEndpoint(data, from, to)
    -- Exact mandatory endpoints need no automatic walk. Shared observers
    -- and ordinary points are distinct even at identical coordinates.
    return from.instanceID == to.instanceID and from.uiMapID == to.uiMapID
        and from.x == to.x and from.y == to.y and from.z == to.z
        and (not not from.phaseAgnostic) == (not not to.phaseAgnostic)
        and (not not from.noAutoconnect) == (not not to.noAutoconnect)
        and from.floor == to.floor and from.accessKey == to.accessKey
        and data:GetPositionRegion(from) == data:GetPositionRegion(to)
        and not data:RequiresJourneyCrossing(from, to)
end

function Instance:CanJoinZoneRoute(from, to)
    local walkable, pending = self:CanWalkJourney(from, to)
    if walkable or pending then return walkable end
    return SameEndpoint(self, from, to)
end

local function FindEntrance(data, edges, start, goal)
    for _, edge in ipairs(edges or {}) do
        if data:CanJoinZoneRoute(start, edge.from) and data:CanJoinZoneRoute(edge.to, goal) then return edge end
    end
end

local function TowardGoal(data, edge, goal, listedMap)
    -- Walking may itself require the missing unlock. Match exact terminals
    -- and the requested (or inherited) map before the broader walking region.
    local from, to = edge.from, edge.to
    if SameEndpoint(data, to, goal) then return true end
    if SameEndpoint(data, from, goal) then return false end
    if from.uiMapID ~= to.uiMapID then
        if from.uiMapID == goal.uiMapID or to.uiMapID == goal.uiMapID then return to.uiMapID == goal.uiMapID end
        if from.uiMapID == listedMap or to.uiMapID == listedMap then return to.uiMapID == listedMap end
    end
    return not to.noAutoconnect and not goal.noAutoconnect
        and data:IsSameAccessRegion(to, goal) and not data:RequiresJourneyCrossing(to, goal)
end

function Job:FindBlocker(blockers, build)
    for _, edge in ipairs(blockers or {}) do
        if not self.bidirectional or TowardGoal(self.owner, edge, self.context.goal, self.mapID) then
            -- Preparation can be pending before the catalogue reaches its
            -- per-direction check. A known map mismatch still rules out this
            -- departure, even if a different map is waiting for quest data.
            if edge.pendingData and edge.blockedRequirements then
                local departure = Lib.Copy(build.character)
                departure.mapID = edge.from.uiMapID
                if build.snapshot:CheckRequirements(edge.blockedRequirements, departure) == false then
                    edge.pendingData = nil
                end
            end
            return edge
        end
    end
end

function Job:Step(maxOperations, milliseconds)
    if self.status ~= "planning" then return self.status, self.result, self.metadata end
    maxOperations, milliseconds = math.max(0, maxOperations or 64), math.max(0, milliseconds or 1)
    self.workLastStep = 0
    if maxOperations == 0 or milliseconds == 0 then return self.status end
    local data, context = self.owner, self.context
    local start, goal = context.start, context.goal
    local clock = context.clock or data.env.clock
    local deadline = clock and clock() + milliseconds
    while self.phase == "lookup" and self.workLastStep < maxOperations do
        if self.workLastStep > 0 and deadline and clock() >= deadline then return "planning" end
        self.workLastStep = self.workLastStep + 1
        self:AdvanceLookup()
        if self.status ~= "planning" then return self.status, self.result, self.metadata end
    end
    local remaining = deadline and math.max(0, deadline - clock()) or milliseconds
    if self.phase == "lookup" or self.workLastStep >= maxOperations or remaining <= 0 then return "planning" end
    local status, edges, metadata = self.active:Step(maxOperations - self.workLastStep, remaining)
    self.workLastStep = self.workLastStep + (self.active.workLastStep or 1)
    if self.phase == "graph" then
        self.status, self.result, self.metadata = status, edges, metadata
        return status, edges, metadata
    end

    if status == "planning" then return status end
    if status == "cancelled" then
        self.status = status
        return status
    end
    local build = self.active
    self.active = nil
    -- Both directions share a build. A refusal or pending flag for the
    -- opposite direction has no bearing on the requested crossing.
    local edge = FindEntrance(data, edges, start, goal)
    if not edge then
        local blockers = metadata and metadata.blockedEdges
        local blocked = self:FindBlocker(blockers, build)
        if blocked then
            self.status, self.metadata = "no_path", { blockers = { blocked }, waitingData = blocked.pendingData == true }
        elseif metadata and metadata.waitingData and not blockers and not (edges and edges[1]) then
            self.status, self.metadata = "no_path", { waitingData = true }
        else
            self.active, self.phase = data:CreateZoneGraphRoute(context, Walk), "graph"
        end
    elseif (edge.copper or 0) > (context.budget or 0) then
        self.status = "fallback"
    else
        local approach, arrival = Walk(context, start, edge.from), Walk(context, edge.to, goal)
        self.result = {
            segments = { approach, edge, arrival },
            totalSeconds = approach.seconds + edge.seconds + arrival.seconds,
            totalCopper = edge.copper or 0,
            resourcesUsed = {},
        }
        self.status = "ready"
    end
    return self.status, self.result, self.metadata
end

function Job:Cancel()
    if self.active then self.active:Cancel() end
    self.active, self.context, self.result, self.status = nil, nil, nil, "cancelled"
end

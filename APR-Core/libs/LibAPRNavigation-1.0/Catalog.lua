-- Turn declarative connections into usable edges for one character snapshot.
-- Each build owns its API cache and yields between connection directions.
local Lib = LibStub("LibAPRNavigation-1.0")
if not Lib:BeginModule("catalog", 31) then return end
local Instance = Lib.Instance
local EdgeBuild = {}
EdgeBuild.__index = EdgeBuild

-- A flyable tunnel still requires its physical endpoints in both directions.
function Instance:GetPassageDuration(definition, from, to, context)
    if from.instanceID ~= to.instanceID then
        return definition.seconds or self.config.passageSeconds or 30, "estimated-world-transition"
    end
    local dx, dy = to.x - from.x, to.y - from.y
    local dz = type(from.z) == "number" and type(to.z) == "number" and to.z - from.z or 0
    local flight = context.flight
    if definition.costMode == "flyable" and flight and flight.canFly and flight.canFly(from, to)
        and type(flight.speed) == "number" and flight.speed > 0
        and type(flight.climbSpeed) == "number" and flight.climbSpeed > 0 then
        local climb = math.max(0, dz) / flight.climbSpeed
        local descent = math.max(0, -dz) / (flight.descentSpeed or flight.speed)
        return math.max(1, climb + math.max(math.sqrt(dx * dx + dy * dy) / flight.speed, descent)), "catalog-estimate"
    end
    local speedFor = flight and flight.groundSpeedFor or context.walkSpeedFor
    local speed = speedFor and speedFor(from, to) or context.walkSpeed or 7
    if type(speed) ~= "number" or not (speed > 0 and speed < math.huge) then speed = 7 end
    return math.max(1, math.sqrt(dx * dx + dy * dy + dz * dz) / speed), "catalog-estimate"
end

local instructionKeys = {
    portal = "USE_PORTAL_TO",
    boat = "USE_BOAT",
    zeppelin = "USE_ZEPPELIN_TO",
    tram = "ENTER_TRAM",
    flight = "USE_FLIGHTPATH",
    elevator = "USE_ELEVATOR_TO",
}

local function Format(template, name)
    if template:find("%%") then
        local ok, value = pcall(string.format, template, name)
        if ok then return value end
    end
    return template .. " " .. name
end

function Instance:GetInstruction(kind, action, destination)
    local destinationName = self:GetDisplayMapName(destination)
    if not action then
        local stopName, interior = self:GetTransportDestinationName(kind, destination)
        if interior then
            -- Missing/ambiguous city names must not turn the shared interior
            -- name into a false destination. Native names remain retryable.
            if not stopName then return self:GetText("RUN_WAYPOINT") end
            destinationName = stopName
        end
    end
    if action and (action.type == "spell" or action.type == "item") then
        local getter = action.type == "spell" and self.env.getSpellName or self.env.getItemName
        local actionName = getter and getter(action.data) or self:GetText("UNKNOWN")
        local key = action.type == "spell" and "USE_SPELL" or "USE_ITEM"
        -- Parentheses also render in client fonts without an arrow glyph.
        return Format(self:GetText(key), actionName) .. " (" .. destinationName .. ")"
    end
    local template = self:GetText(instructionKeys[kind] or "RUN_WAYPOINT")
    return Format(template, destinationName)
end

function Instance:GetEdgeInstruction(edge)
    if edge.instruction ~= nil then return edge.instruction end
    if edge.instructionKey then
        return Format(self:GetText(edge.instructionKey), self:GetDisplayMapName(edge.to))
    end
    return self:GetInstruction(edge.kind, edge.action, edge.to)
end

local function MarkPending(metadata, reason)
    if reason == "pending_data" or reason == "restricted" then
        metadata.waitingData = true
        return true
    end
end

function Instance:SelectAction(definition, character, metadata, checkpoint)
    if not definition.actions then return nil, true end
    local alternatives = definition.selection == "random" and {} or nil
    local pending
    for _, option in ipairs(definition.actions) do
        if checkpoint then checkpoint() end
        local allowed = self:CheckRequirements(option.requirements, character)
        if allowed == nil then
            metadata.waitingData, pending = true, true
        end
        if allowed == true then
            local actionID, reagentID = option.id, option.reagentID
            local usable, reason
            if option.groupSpellID and character.inGroup then
                usable, reason =
                    self:GetActionUsability("spell", option.groupSpellID, character, metadata.ignoreCooldown)
                pending = MarkPending(metadata, reason) or pending
                if usable then
                    actionID, reagentID = option.groupSpellID, option.groupReagentID
                end
            end
            if not usable then
                usable, reason = self:GetActionUsability(option.type, actionID, character, metadata.ignoreCooldown)
                pending = MarkPending(metadata, reason) or pending
            end
            if usable then
                local selected = {
                    type = option.type,
                    data = actionID,
                    reagentID = reagentID,
                    reagentCount = option.reagentCount,
                    consumable = option.consumable,
                }
                if not alternatives then return selected, true end
                alternatives[#alternatives + 1] = selected
            end
        end
    end
    if alternatives and #alternatives > 0 then
        local random = self.env.random or math.random
        return alternatives[random(#alternatives)], true
    end
    return nil, false, pending
end

function Instance:GetHearthstoneAction(ignoreCooldown)
    for _, definition in ipairs(self.connections) do
        if definition.id == "item-hearthstone-alternatives" then
            local character = self.env.getCharacter and self.env.getCharacter() or {}
            if self:CheckRequirements(definition.requirements, character) ~= true then return nil end
            return self:SelectAction(definition, character, { ignoreCooldown = ignoreCooldown })
        end
    end
end

local nilKey = {}
local unknownResult = {}
-- Only planning queries belong here. Clocks, random draws and execution-only
-- checks such as getActionUsabilityIgnoringCooldown stay on the host.
local snapshotQueries = {
    "isQuestCompleted",
    "isQuestCompletedOnAccount",
    "isQuestActive",
    "isAchievementCompleted",
    "getCurrencyQuantity",
    "getSkillLevel",
    "getReputationStanding",
    "getReputationAmount",
    "getReputationProgressAmount",
    "isSpellKnown",
    "isChromieTimeActive",
    "getChromieTimeID",
    "hasAura",
    "hasToy",
    "getGarrisonLevel",
    "getDynamicPosition",
    "getItemCount",
    "getActionUsability",
    "getActionCastSeconds",
    "getSpellInfo",
    "getSpellName",
    "getItemName",
    "getAreaName",
    "getMapInfo",
    "getMapArtID",
    "getLocale",
    "getGlobalText",
    "isHolidayActive",
    "getHousingInitiative",
}

local resultCount = {}
local noResults = { [resultCount] = 0 }
local function StoreResult(row, key, ...)
    local count = select("#", ...)
    if count == 1 then
        -- Avoid a tuple per quest, map or item in the common single-result case.
        local value = ...
        row[key] = value == nil and nilKey or value
    elseif count == 0 then
        row[key] = noResults
    else
        -- Preserve holes and trailing nils. The private key distinguishes a
        -- tuple from a single table returned by the host.
        row[key] = { [resultCount] = count, ... }
    end
    return ...
end

local function MemoizeQuery(callback)
    local cache = {}
    return function(...)
        -- Separate arities so an omitted argument differs from an explicit nil.
        -- A unary query needs just one shared row, even for thousands of IDs.
        local count, key = select("#", ...), ...
        local row = cache[count]
        if not row then
            row = {}
            cache[count] = row
        end
        for index = 2, count do
            if key == nil then key = nilKey end
            local child = row[key]
            if not child then
                child = {}
                row[key] = child
            end
            row, key = child, select(index, ...)
        end
        if key == nil then key = nilKey end
        local result = row[key]
        if result == nil then return StoreResult(row, key, callback(...)) end
        if result == nilKey then return nil end
        if type(result) == "table" then
            local size = rawget(result, resultCount)
            if size then return unpack(result, 1, size) end
        end
        return result
    end
end

local function SnapshotEnvironment(environment)
    local snapshot = setmetatable({}, { __index = environment })
    for _, name in ipairs(snapshotQueries) do
        if environment[name] then
            snapshot[name] = MemoizeQuery(environment[name])
        end
    end
    return snapshot
end

local function GetActionDuration(instance, definition, action)
    local waitSeconds = definition.waitSeconds or 0
    -- Portals without a verified duration share the loading estimate used by
    -- personal teleports. Legacy routing weights are not elapsed seconds.
    if not action and definition.kind == "portal" and definition.seconds == nil then
        return (instance.config.actionLoadingSeconds or 5) + waitSeconds, "profile-estimated-loading"
    end
    local seconds = (definition.seconds or 0) + waitSeconds
    if not action then return seconds, definition.durationSource or "catalog-estimate" end

    local castSeconds
    if instance.env.getActionCastSeconds then
        castSeconds = instance.env.getActionCastSeconds(action.type, action.data)
    elseif action.type == "spell" and instance.env.getSpellInfo then
        local info = instance.env.getSpellInfo(action.data)
        if info and type(info.castTime) == "number" then
            castSeconds = info.castTime / 1000
        end
    end
    local loadingSeconds = instance.config.actionLoadingSeconds or 0
    if type(castSeconds) == "number" and castSeconds >= 0 and castSeconds < math.huge then
        return castSeconds + loadingSeconds + waitSeconds, "client-cast-estimated-loading"
    end
    if definition.seconds == nil and (action.type == "spell" or action.type == "item") then
        local fallback = action.type == "spell" and instance.config.defaultSpellCastSeconds
            or instance.config.defaultItemCastSeconds
        return (fallback or 10) + loadingSeconds + waitSeconds, "profile-estimate"
    end
    return seconds, "catalog-estimate"
end

local function CreateDepartureCheck(owner, snapshot, requirements, character)
    local resultsByMap = {}
    local departure = setmetatable({}, {
        __index = function(_, key)
            if key ~= "mapID" then return character[key] end
        end,
    })
    return function(position, live)
        if not position then return nil end
        if live then
            -- Retained routes must see current quests, inventory and location.
            -- Snapshot caches are only for planning this particular route.
            local current = character
            if owner.env.getCharacter then current = owner.env.getCharacter() or {} end
            local currentDeparture = setmetatable({ mapID = position.uiMapID }, {
                __index = function(_, key)
                    if key ~= "mapID" then return current[key] end
                end,
            })
            return owner:CheckRequirements(requirements, currentDeparture)
        end

        local mapKey = position.uiMapID or nilKey
        local cached = resultsByMap[mapKey]
        if cached ~= nil then
            if cached == unknownResult then return nil end
            return cached
        end
        -- Reuse stable decisions on the same map. A nested minTime clause
        -- must still see the current server time on each departure check.
        departure.mapID = position.uiMapID
        local allowed = snapshot:CheckRequirements(requirements, departure, resultsByMap)
        if resultsByMap.timeDependent then
            resultsByMap.timeDependent = nil
        else
            resultsByMap[mapKey] = allowed == nil and unknownResult or allowed
        end
        return allowed
    end
end

function EdgeBuild:PrepareDefinition(definition, checkpoint)
    if definition.disabled or (definition.reviewStatus and definition.reviewStatus ~= "confirmed") then return nil end
    local allowed = self.snapshot:CheckPlanningRequirements(definition.requirements, self.character)
    if allowed == nil then self.metadata.waitingData = true end
    if not allowed then
        return { blockedRequirements = definition.requirements, pendingRequirements = allowed == nil }
    end

    local action, usable, pending = self.snapshot:SelectAction(definition, self.character, self.metadata, checkpoint)
    local prepared = { action = action, blockedActions = not usable and definition.actions or nil,
        pendingAction = pending }
    if definition.requirements then
        prepared.canStart = CreateDepartureCheck(self.owner, self.snapshot, definition.requirements, self.character)
    end
    return prepared
end

local function IsUnknownOptionalPosition(definition)
    return definition.dynamic == "bind"
        or definition.dynamic == "camp"
        or definition.dynamic == "housing"
        or definition.dynamic == "housing_exit"
end

function EdgeBuild:AddResources(edge, definition, action)
    local group = definition.cooldownGroup or (action.type .. ":" .. tostring(action.data or "housing"))
    local cooldown = "cooldown:" .. group
    edge.resources = { [cooldown] = 1 }
    self.metadata.resources[cooldown] = 1

    local itemID = action.reagentID or (action.consumable and action.data)
    if itemID then
        local count = self.snapshot:GetItemCount(itemID)
        if count == nil then
            self.metadata.waitingData = true
            return false
        end
        local resource = "item:" .. itemID
        self.metadata.resources[resource] = count
        edge.resources[resource] = action.reagentCount or 1
    end
    return true
end

function EdgeBuild:AddDirection(definition, prepared, source, destination, suffix)
    local blockedRequirements = prepared.blockedRequirements
    local pendingRequirements = prepared.pendingRequirements
    local from, fromPending = self.snapshot:ResolvePosition(source, self.context)
    local to, toPending = self.snapshot:ResolvePosition(destination, self.context)
    if not from or not to then
        self.metadata.skipped = self.metadata.skipped + 1
        -- An unobserved bind or house is an unavailable optional shortcut.
        -- An observed shortcut can still be waiting for its local projection.
        if fromPending or toPending or (not from and not IsUnknownOptionalPosition(source))
            or (not to and not destination.dynamic) then
            self.metadata.waitingData = true
        end
        return
    end
    if from.instanceID == to.instanceID and definition.kind == "walk" and definition.id:match("^forever%-border%-%d+$") then
        local provider = self.owner.GetWalkingProvider and self.owner:GetWalkingProvider()
        if provider and provider.UsesBase and provider:UsesBase(from.instanceID) then return end
    end
    if definition.originRadius then
        local origin = self.context.playerPosition
        if not origin or type(origin.x) ~= "number" or type(origin.y) ~= "number" then return end
        local inRange = (origin.x - from.x)^2 + (origin.y - from.y)^2 <= definition.originRadius^2
        if not inRange then return end
        local same, pending = self.owner:IsSameAccessRegion(origin, from)
        if pending then self.metadata.waitingData = true end
        if not same then return end
    end

    local innRecall = destination.dynamic == "bind" or definition.routeAction == "UseHS"
    local owner, snapshot, goal = self.owner, self.snapshot, self.context.hearthstoneGoal
    if innRecall and source.dynamic == "player"
        and (snapshot:IsHearthstoneTooClose(from, to) or snapshot:IsHearthstoneTooClose(from, goal)) then
        return
    end

    local requirements = self.snapshot:GetTravelRequirements(definition.requirements, from, to)
    local canStart = prepared.canStart
    if requirements ~= definition.requirements then
        canStart = CreateDepartureCheck(self.owner, self.snapshot, requirements, self.character)
        local allowed = self.snapshot:CheckPlanningRequirements(requirements, self.character)
        if allowed == nil then self.metadata.waitingData = true end
        if allowed ~= true then
            blockedRequirements, pendingRequirements = requirements, allowed == nil
        end
    end

    -- Fixed transports depart from their recorded entrance, not from the
    -- player's initial map. Personal actions are checked at each search node.
    if source.dynamic ~= "player" and canStart then
        local allowed = canStart(from)
        if allowed == nil then self.metadata.waitingData = true end
        if allowed ~= true then
            blockedRequirements, pendingRequirements = requirements, allowed == nil
        end
    end
    if innRecall and source.dynamic == "player" then
        local checkRequirements = canStart
        canStart = function(position, live)
            local data = live and owner or snapshot
            if data:IsHearthstoneTooClose(position, to) or data:IsHearthstoneTooClose(position, goal) then return false end
            if checkRequirements then return checkRequirements(position, live) end
            return true
        end
    end

    local seconds, durationSource
    if definition.costMode == "ground" or definition.costMode == "flyable" then
        seconds, durationSource = self.snapshot:GetPassageDuration(definition, from, to, self.context)
    else
        -- Resolve endpoints before requesting cast information. An unavailable
        -- bind or house does not need a duration, and both directions share it.
        if prepared.seconds == nil then
            prepared.seconds, prepared.durationSource = GetActionDuration(self.snapshot, definition, prepared.action)
        end
        seconds, durationSource = prepared.seconds, prepared.durationSource
    end
    local edge = {
        id = self.owner.profile .. ":" .. definition.id .. suffix,
        from = from,
        to = to,
        kind = definition.kind,
        measureWalkingCost = definition.kind == "walk" and definition.costMode == "ground" or nil,
        seconds = seconds,
        copper = definition.copper or 0,
        mandatory = true,
        durationSource = durationSource,
        action = prepared.action,
        sourceFree = source.dynamic == "player",
        rawDynamicDestination = destination.dynamic ~= nil,
        hearthstone = innRecall or definition.routeAction == "UseDalaHS" or definition.routeAction == "UseGarrisonHS",
        arrivalZTolerance = definition.arrivalZTolerance,
        arrivalRadius = definition.arrivalRadius,
        transitGroup = definition.transitGroup,
        verifiedBuild = definition.verifiedBuild,
        canStart = canStart,
    }
    local bends = definition.elevatorPath
    if bends then
        local path = {from}
        for i = 1, #bends do
            local p = bends[source == definition.from and i or #bends + 1 - i]
            path[#path + 1] = {instanceID = from.instanceID, uiMapID = from.uiMapID,
                x = p[1], y = p[2], z = p[3]}
        end
        path[#path + 1] = to
        edge.elevatorPath = path
    end
    edge.instructionKey = definition.instructionKey
    if self.context.deferInstructions then
        -- Search uses costs and access, not names. APR resolves only selected
        -- segments/blockers within the existing incremental publication phase.
        edge.instructionDeferred = true
    else
        edge.instruction = self.snapshot:GetEdgeInstruction(edge)
        edge.instructionKey = nil
    end
    local blockedActions, pendingAction = prepared.blockedActions, prepared.pendingAction
    if not blockedRequirements and edge.action and not self:AddResources(edge, definition, edge.action) then
        blockedActions, pendingAction = definition.actions, true
        edge.resources = nil
    end
    if blockedRequirements or blockedActions then
        edge.blockedRequirements, edge.blockedActions = blockedRequirements, blockedActions
        edge.pendingData = pendingRequirements or (not blockedRequirements and pendingAction) or nil
        if blockedRequirements then edge.canStart = nil end
        local personal = blockedActions or definition.actions or source.dynamic == "player"
        local key = personal and "blockedActionEdges" or "blockedEdges"
        self.metadata[key] = self.metadata[key] or {}
        self.metadata[key][#self.metadata[key] + 1] = edge
    else
        self.edges[#self.edges + 1] = edge
    end
end

function EdgeBuild:Advance()
    local definition = self.definitions[self.index]
    if self.reverse then
        self:AddDirection(definition, self.prepared, definition.to, definition.from, ":reverse")
        self.reverse, self.prepared = false, nil
        self.index = self.index + 1
        return
    end

    local prepared
    if self.preparation or (definition.actions and #definition.actions > 1) then
        -- One connection can contain many hearthstone/toy alternatives. Yield
        -- between those native probes too, rather than treating the entire
        -- selection as one operation outside the scheduler's time budget.
        self.preparation = self.preparation
            or coroutine.create(
                function()
                    return self:PrepareDefinition(definition, coroutine.yield)
                end
            )
        local ok
        ok, prepared = coroutine.resume(self.preparation)
        if not ok then
            self.preparation = nil
            error(prepared, 0)
        end
        if coroutine.status(self.preparation) ~= "dead" then return end
        self.preparation = nil
    else
        prepared = self:PrepareDefinition(definition)
    end
    if prepared then
        self:AddDirection(definition, prepared, definition.from, definition.to, ":forward")
        if definition.bidirectional then
            self.reverse, self.prepared = true, prepared
            return
        end
    end
    self.index = self.index + 1
end

function EdgeBuild:GetResult()
    if self.status == "ready" then return self.edges, self.metadata end
    return nil, self.metadata
end

function EdgeBuild:Cancel()
    if self.status ~= "planning" then return end
    self.status = "cancelled"
    -- Releasing references is constant time; the collector can reclaim the
    -- abandoned build without a synchronous walk through every partial edge.
    self.edges, self.snapshot, self.prepared, self.preparation = nil, nil, nil, nil
end

local function PendingEndpointAccess(data, point)
    if type(point) ~= "table" or not point.uiMapID then return end
    if data.config.MapRequirements then
        local _, pending = data:GetEndpointAccessRequirements(point)
        if pending then return true end
    end
    if data.config.LocalRegions and point.instanceID ~= nil and type(point.x) == "number" and type(point.y) == "number" then
        local _, projectionPending = data:GetLocationAccessKey(point)
        return projectionPending
    end
end

function EdgeBuild:Step(maxOperations, maxMilliseconds)
    if self.status == "planning" then
        maxOperations = maxOperations or 32
        maxMilliseconds = maxMilliseconds or 1
        local deadline = self.clock and (self.clock() + math.max(0, maxMilliseconds))
        local operations = 0
        -- One operation advances a direction, rejected definition or action
        -- alternative. A frame can stop within a selection or between directions.
        while self.index <= #self.definitions and operations < maxOperations do
            if deadline and self.clock() >= deadline then break end
            self:Advance()
            operations = operations + 1
        end
        if self.index > #self.definitions then
            -- A missing first or last walk can disconnect even the diagnostic
            -- graph. Only the requested endpoints justify a journey-wide wait.
            local context = self.context
            if not context.connectionID and context.start and context.goal and
                (PendingEndpointAccess(self.snapshot, context.start) or PendingEndpointAccess(self.snapshot, context.goal)) then
                self.metadata.waitingData, self.metadata.reason = true, "pending_map_access"
            end
            self.status = "ready"
        end
    end
    local edges, metadata = self:GetResult()
    return self.status, edges, metadata
end

function Instance:CreatePlanningSnapshot(context)
    local environment = SnapshotEnvironment(self.env)
    local snapshot = setmetatable({ env = environment, dynamicPositions = {} }, { __index = self })
    local character = Lib.Copy(self.env.getCharacter and self.env.getCharacter() or {})
    -- Physical graph routing mutates its departure character's map per link.
    -- That simulation must never become evidence of a native phase change.
    snapshot.phaseCharacter = Lib.Copy(character)
    if self.config.PhaseGroups and self.env.getCurrentMapID then
        snapshot.phaseCharacter.mapID = self.env.getCurrentMapID()
    end
    if context and context.inGroup ~= nil then character.inGroup = context.inGroup end
    return snapshot, character
end

function Instance:CreateEdgeBuild(context)
    context = context or {}
    local metadata = {
        waitingData = false,
        scopedWaitingData = true,
        resources = Lib.Copy(context.resources or {}),
        skipped = 0,
        profile = self.profile,
    }
    local build = setmetatable({
        owner = self,
        definitions = context.connectionID and { self.connectionLookup[context.connectionID] } or self.connections,
        context = context,
        metadata = metadata,
        edges = {},
        index = 1,
        status = "planning",
        clock = context.clock or self.env.clock,
    }, EdgeBuild)
    if not self.supported or (context.profile and context.profile ~= self.profile) then
        metadata.waitingData = true
        metadata.reason = self.supported and "profile_mismatch" or "unsupported_client"
        build.status = "ready"
        return build
    end

    -- Each builder owns its API answers and character snapshot. Shared map
    -- projections remain safe because only successful static geometry is cached.
    build.snapshot, build.character = self:CreatePlanningSnapshot(context)
    return build
end

function Instance:BuildEdges(context)
    -- Compatibility helper for callers that intentionally want a synchronous
    -- result. Frame schedulers should retain a CreateEdgeBuild job instead.
    local build = self:CreateEdgeBuild(context)
    while build.status == "planning" do
        build:Step(1024, math.huge)
    end
    return build:GetResult()
end

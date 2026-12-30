-- Project endpoints into world coordinates and identify their access regions.
-- A shared position alone does not permit walking through a required entrance.
local Lib = LibStub("LibAPRNavigation-1.0")
if not Lib:BeginModule("geography", 32) then return end
local Instance = Lib.Instance
-- These defaults are read-only, including CheckRequirements' character input.
-- Reuse them across walking checks and retries of unavailable map ancestry.
local EMPTY = {}
local HEARTHSTONE_MINIMUM_YARDS = 500
local GARRISON_FACTIONS = { "Alliance", "Horde" }

local function Finite(value)
    return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

function Instance:GetAccessMapID(mapID)
    local aliases = self.config.AccessMapAliases
    return aliases and aliases[mapID] or mapID
end

function Instance:GetMapAncestryInfo(mapID)
    if not mapID then return nil end
    self.mapInfos = self.mapInfos or {}
    local cached = self.mapInfos[mapID]
    if cached then return cached end
    local info = self.env.getMapInfo and self.env.getMapInfo(mapID)
    local fallback = self.config.UnmappedAreas and self.config.UnmappedAreas[mapID]
    if not info and fallback then
        -- Legacy guide map identities can outlive their native UI maps. They
        -- describe one verified world interior, never a map projection.
        info = { mapID = mapID, parentMapID = 0, mapType = 5 }
    end
    -- Map ancestry is static within a client session. Missing records during
    -- loading must remain retryable; InvalidatePositionCache clears successes.
    if type(info) ~= "table" or not Finite(info.mapType) or not Finite(info.parentMapID) then return nil end
    self.mapInfos[mapID] = info
    return info
end

function Instance:GetWorldInstanceID(instanceID)
    local overrides = self.config.WorldInstanceOverrides
    return (overrides and overrides[instanceID]) or instanceID
end

function Instance:GetGarrisonPhase(instanceID)
    local phases = self.config.GarrisonPhases
    if not phases or instanceID == phases.world or self:GetWorldInstanceID(instanceID) ~= phases.world then return end
    for _, faction in ipairs(GARRISON_FACTIONS) do
        local family = phases[faction]
        for _, phase in ipairs(family and family.levels or EMPTY) do
            if instanceID == phase then return family end
        end
    end
end

function Instance:GetFallbackMapForInstance(instanceID, x, y, z)
    for mapID, area in pairs(self.config.UnmappedAreas or EMPTY) do
        if self:GetWorldInstanceID(area.instanceID) == self:GetWorldInstanceID(instanceID) then return mapID end
    end
    -- On entry the world and position can arrive before the native map.
    -- Different floors can share a world, so require a matching footprint.
    if self.profile == "retail" and Finite(x) and Finite(y) then
        for parent in pairs(self.config.MapRemaps or EMPTY) do
            local child = self:GetRemappedMapID(parent, instanceID, x, y, z)
            if child ~= parent then return child end
        end
    end
end

function Instance:GetMapWorldInstanceID(mapID)
    local fallback = self.config.UnmappedAreas and self.config.UnmappedAreas[mapID]
    if fallback then return self:GetWorldInstanceID(fallback.instanceID) end
    if self.env.mapToWorld then
        local instanceID = self.env.mapToWorld(mapID, 0.5, 0.5)
        return self:GetWorldInstanceID(instanceID)
    end
end

function Instance:GetUnmappedInstanceRegion(instanceID)
    instanceID = self:GetWorldInstanceID(instanceID)
    if
        Finite(instanceID)
        and (
            (self.config.UnmappedInstances and self.config.UnmappedInstances[instanceID])
            or (self.entranceInstances and self.entranceInstances[instanceID])
        )
    then
        return tostring(instanceID) .. ":instance:" .. tostring(instanceID) .. ":interior"
    end
end

local function WorldRegion(region, source, target)
    if type(region) == "string" and source ~= nil and source ~= target then
        local prefix = tostring(source) .. ":"
        if region:sub(1, #prefix) == prefix then return tostring(target) .. ":" .. region:sub(#prefix + 1) end
    end
    -- Explicit regions supplied by the host are access boundaries, not caches.
    return region
end

-- Only explicitly declared projection points may lie beyond a map's artwork.
-- Three valid samples retain the client's affine transform without passing
-- out-of-range coordinates to its map API.
function Instance:ProjectExtendedMap(mapID, x, y)
    if not self.env.mapToWorld then return end
    local world, ox, oy = self.env.mapToWorld(mapID, 0, 0)
    local worldX, xx, xy = self.env.mapToWorld(mapID, 1, 0)
    local worldY, yx, yy = self.env.mapToWorld(mapID, 0, 1)
    if
        world == nil
        or world ~= worldX
        or world ~= worldY
        or not Finite(ox)
        or not Finite(oy)
        or not Finite(xx)
        or not Finite(xy)
        or not Finite(yx)
        or not Finite(yy)
    then
        return
    end
    return world, ox + x * (xx - ox) + y * (yx - ox), oy + x * (xy - oy) + y * (yy - oy)
end

local function InHeightRange(z, bounds)
    return (not bounds.minZ and not bounds.maxZ)
        or (Finite(z) and (not bounds.minZ or z >= bounds.minZ) and (not bounds.maxZ or z <= bounds.maxZ))
end

function Instance:GetRemappedMapID(mapID, instanceID, x, y, z, observedMapID)
    -- For a guide point, an observed sibling floor confirms the instance.
    -- Prefer the native floor where footprints overlap. Never project a
    -- point through an unrelated interior with coincident coordinates.
    local parent = self:GetAccessMapID(mapID)
    observedMapID = self:GetAccessMapID(observedMapID)
    local known = not observedMapID or observedMapID == parent
    local candidate
    for _, rect in ipairs((self.config.MapRemaps or EMPTY)[parent] or EMPTY) do
        if instanceID == rect.instanceID and observedMapID == rect.mapID then known = true end
        if
            instanceID == rect.instanceID
            and (not rect.observedOnly or rect.mapID == observedMapID)
            and x >= rect.minX
            and x <= rect.maxX
            and y >= rect.minY
            and y <= rect.maxY
            and InHeightRange(z, rect)
        then
            if not observedMapID or observedMapID == rect.mapID then return rect.mapID, rect end
            candidate = candidate or rect
        end
    end
    if known and candidate then return candidate.mapID, candidate end
    return mapID
end

local function InPolygon(x, y, vertices)
    local inside, previous = false, vertices[#vertices]
    for _, current in ipairs(vertices) do
        local ax, ay, bx, by = previous.x, previous.y, current.x, current.y
        local cross = (x - ax) * (by - ay) - (y - ay) * (bx - ax)
        if
            math.abs(cross) < 0.000001
            and x >= math.min(ax, bx)
            and x <= math.max(ax, bx)
            and y >= math.min(ay, by)
            and y <= math.max(ay, by)
        then
            return true
        end
        if (ay > y) ~= (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax then inside = not inside end
        previous = current
    end
    return inside
end

-- nil alone means outside all local regions. nil, true means that the
-- first matching region cannot yet be determined, even for a world point.
function Instance:GetLocationAccessKey(position)
    if position.accessKey then return position.accessKey end
    local regions = (self.config.LocalRegions or EMPTY)[position.uiMapID]
    if not regions then return end
    self.localRegionGeometry = self.localRegionGeometry or {}
    for _, region in ipairs(regions) do
        if region.bounds then
            local bounds = region.bounds
            if
                self:GetWorldInstanceID(bounds.instanceID) == self:GetWorldInstanceID(position.instanceID)
                and position.x >= bounds.minX
                and position.x <= bounds.maxX
                and position.y >= bounds.minY
                and position.y <= bounds.maxY
                and InHeightRange(position.z, bounds)
            then
                return region.key
            end
        end
        local geometry = self.localRegionGeometry[region]
        if not geometry and (region.center or region.polygon) then
            if not self.env.mapToWorld then return nil, true end
            geometry = { vertices = {} }
            for _, point in ipairs(region.polygon or { region.center }) do
                local world, x, y = self.env.mapToWorld(position.uiMapID, point[1], point[2])
                if
                    not Finite(world)
                    or not Finite(x)
                    or not Finite(y)
                    or (geometry.instanceID ~= nil and geometry.instanceID ~= world)
                then
                    return nil, true
                end
                geometry.instanceID = world
                geometry.vertices[#geometry.vertices + 1] = { x = x, y = y }
            end
            self.localRegionGeometry[region] = geometry
        end
        if
            geometry
            and self:GetWorldInstanceID(geometry.instanceID) == self:GetWorldInstanceID(position.instanceID)
        then
            if region.radius then
                local center = geometry.vertices[1]
                if (position.x - center.x) ^ 2 + (position.y - center.y) ^ 2 <= region.radius ^ 2 then
                    return region.key
                end
            elseif #geometry.vertices >= 3 and InPolygon(position.x, position.y, geometry.vertices) then
                return region.key
            end
        end
    end
end

function Instance:NormalizeLocation(location, hint)
    if type(location) ~= "table" then return nil end
    local x, y = location.x, location.y
    local instanceID, mapID = location.instanceID, location.uiMapID
    if not Finite(x) or not Finite(y) then return nil end
    if location.space == "map" then
        if not self.env.mapToWorld or not mapID or x < 0 or x > 1 or y < 0 or y > 1 then return nil end
        instanceID, x, y = self.env.mapToWorld(mapID, x, y)
    elseif location.space == "mapProjection" then
        instanceID, x, y = self:ProjectExtendedMap(mapID, x, y)
    elseif instanceID == nil and mapID then
        -- A recorded world point may omit its instance ID. Resolve its client
        -- or declared interior space without replacing the observed X/Y.
        instanceID = self:GetMapWorldInstanceID(mapID)
    elseif not mapID and instanceID ~= nil then
        local phase = self:GetGarrisonPhase(instanceID)
        instanceID = self:GetWorldInstanceID(instanceID)
        mapID = phase and phase.mapID or self:GetFallbackMapForInstance(instanceID, x, y, location.z)
        if
            not mapID
            and not (self.config.UnmappedInstances and self.config.UnmappedInstances[instanceID])
            and self.env.worldToMap
        then
            mapID = self.env.worldToMap(instanceID, x, y, hint)
        end
    end
    local terrainPhase = location.terrainPhase or location.instanceID or instanceID
    instanceID = self:GetWorldInstanceID(instanceID)
    if not Finite(instanceID) or not Finite(x) or not Finite(y) then return nil end
    local remap
    mapID, remap = self:GetRemappedMapID(mapID, instanceID, x, y, location.z)
    local position = {
        instanceID = instanceID,
        uiMapID = mapID,
        x = x,
        y = y,
        z = location.z,
        floor = location.floor,
        areaID = location.areaID
            or (
                self.config.UnmappedAreas
                and self.config.UnmappedAreas[mapID]
                and self.config.UnmappedAreas[mapID].areaID
            ),
        nameGlobal = location.nameGlobal,
        accessKey = location.accessKey,
        noAutoconnect = location.noAutoconnect,
        phaseAgnostic = location.phaseAgnostic,
        isInstance = location.isInstance,
        terrainPhase = self:GetWorldInstanceID(terrainPhase) == instanceID
            and self:GetGarrisonPhase(terrainPhase) and terrainPhase or nil,
        region = WorldRegion(location.region, location.instanceID, instanceID),
    }
    if type(location.indoors) == "boolean" then position.indoors = location.indoors end
    if remap and remap.indoors ~= nil then position.indoors = remap.indoors end
    local key, pending = self:GetLocationAccessKey(position)
    -- Search and zone indexes group endpoints by the stored access key.
    -- An unresolved point must never enter the public bucket or its cache.
    if pending then return nil, true end
    position.accessKey = key
    position.region = self:GetPositionRegion(position)
    return position
end

function Instance:GetPositionRegion(position)
    if not position then return nil end
    local instanceID = self:GetWorldInstanceID(position.instanceID)
    if position.region then return WorldRegion(position.region, position.instanceID, instanceID) end
    -- An instance without a dedicated map can display its outdoor parent
    -- or no map at all. Both observations belong to the same instance.
    local mapID = position.uiMapID
    if (not mapID or self.profile == "retail") and self.config.UnmappedInstances and self.config.UnmappedInstances[instanceID] then
        -- A separately mapped room within the scenario retains its boundary.
        mapID = self:GetFallbackMapForInstance(instanceID, position.x, position.y, position.z)
        if not mapID then return self:GetUnmappedInstanceRegion(instanceID) end
    elseif not mapID and position.instanceID ~= nil then
        mapID = self:GetFallbackMapForInstance(instanceID, position.x, position.y, position.z)
        if not mapID and self.env.worldToMap then mapID = self.env.worldToMap(instanceID, position.x, position.y) end
    end
    if not mapID then return self:GetUnmappedInstanceRegion(instanceID) end
    self.regions = self.regions or {}
    local cacheKey = tostring(instanceID) .. ":" .. mapID .. ":" .. tostring(position.isInstance == true)
    local cached = self.regions[cacheKey]
    if cached then return cached end

    local config = self.config
    local isolatedAreas = config.IsolatedAreas or EMPTY
    local mapTypeOverrides = config.MapTypeOverrides or EMPTY
    local continentOverrides = config.ContinentMapOverrides or EMPTY
    local isolatedContinents = config.IsolatedContinents or EMPTY
    local current, outer, outerType = mapID, mapID, nil
    local seen, isolation = {}, nil
    -- The nearest isolated ancestor wins. Two points can share world
    -- coordinates while still requiring a portal or an instance entrance.
    for _ = 1, 50 do
        current = self:GetAccessMapID(current)
        if not current or current == 0 or seen[current] then return nil end
        seen[current] = true
        local info = self:GetMapAncestryInfo(current)
        if not info then return nil, self.env.getMapInfo ~= nil end
        if isolation == nil then isolation = isolatedAreas[current] end
        local override = mapTypeOverrides[current]
        local mapType = override and override.mapType or info.mapType
        local continent = continentOverrides[current]
        local region
        if mapType == 2 or continent then
            if isolatedContinents[current] and isolation == nil then
                isolation = "area:" .. outer
            end
            region = tostring(instanceID)
                .. ":"
                .. tostring(continent or current)
                .. ":"
                .. tostring(isolation or "outdoor")
        elseif mapType == 4 or (self.entranceMaps and self.entranceMaps[current]) then
            -- Native interior maps remain isolated even when the host has no
            -- IsInInstance observation (for example an authored destination).
            -- All verified floors of one instance share its explicit identity.
            local entrances = self.entranceMaps and self.entranceMaps[current]
            local identity = entrances and entrances[1].interiorMapIDs[1] or current
            region = tostring(instanceID) .. ":instance:" .. identity .. ":" .. tostring(isolation or "interior")
        elseif mapType == 6 or (info.parentMapID == 0 and (mapType == 3 or mapType == 5)) then
            -- Native Orphan maps are their own walking roots, even with a UI
            -- parent. Standalone zones/micro maps likewise bound local access,
            -- including descendants, without connecting separate roots.
            region = tostring(instanceID) .. ":map:" .. current .. ":" .. tostring(isolation or "outdoor")
        elseif mapType == 0 or mapType == 1 then
            -- A zone may sit directly under a Cosmic/World presentation map,
            -- without a continent. Keep its outermost Zone/Micro as the local
            -- walking root; the presentation parent cannot connect siblings.
            if outerType ~= 3 and outerType ~= 5 then return nil end
            region = tostring(instanceID) .. ":map:" .. outer .. ":" .. tostring(isolation or "outdoor")
        end
        if region then
            self.regions[cacheKey] = region
            return region
        end
        outer, outerType, current = current, mapType, info.parentMapID
    end
end

function Instance:IsSameAccessRegion(from, to)
    if not from or not to or self:GetWorldInstanceID(from.instanceID) ~= self:GetWorldInstanceID(to.instanceID) then
        return false
    end
    if from.floor ~= to.floor then return false end
    local fromKey, fromPending = self:GetLocationAccessKey(from)
    if fromPending then return false, true end
    local toKey, toPending = self:GetLocationAccessKey(to)
    if toPending then return false, true end
    if fromKey ~= toKey then return false end
    local source, sourcePending = self:GetPositionRegion(from)
    if not source then return false, sourcePending end
    local target, targetPending = self:GetPositionRegion(to)
    return source == target, targetPending
end

function Instance:GetExteriorWalkingMap(position)
    local mapID = position.uiMapID
    for _ = 1, 50 do
        local info = self:GetMapAncestryInfo(mapID)
        if not info or (info.mapType ~= 4 and info.mapType ~= 5) then break end
        local parent = info.parentMapID
        if not parent or parent == 0 then break end
        local world = self:GetMapWorldInstanceID(parent)
        if world and world ~= position.instanceID then break end
        mapID = parent
    end
    return mapID
end

function Instance:CanWalk(from, to)
    if not from or not to or from.noAutoconnect or to.noAutoconnect then return false end
    local same, pending = self:IsSameAccessRegion(from, to)
    if not same then return false, pending end
    if self.config.MapRequirements then
        local fromRule, fromPending = self:GetEndpointAccessRequirements(from)
        local toRule, toPending = self:GetEndpointAccessRequirements(to)
        if fromRule or toRule then
            local character = self.phaseCharacter or (self.env.getCharacter and self.env.getCharacter()) or EMPTY
            if fromRule and self:CheckRequirements(fromRule, character) ~= true then
                -- A shared observer must remain reachable from the player's
                -- current map even when that map's regular access is closed.
                if not to.phaseAgnostic or fromRule ~= self:GetMapAccessRequirements(to.uiMapID) then return false end
                local currentMap = character.mapID
                if not self.phaseCharacter and self.env.getCurrentMapID then currentMap = self.env.getCurrentMapID() end
                if self:GetAccessMapID(currentMap) ~= self:GetAccessMapID(from.uiMapID) then return false end
            end
            if toRule and toRule ~= fromRule and self:CheckRequirements(toRule, character) ~= true then return false end
        end
        if fromPending or toPending then return false, true end
    end
    return true
end

function Instance:GetJourneyWalkingZone(position)
    local zones, open = self.config.JourneyWalkingZones, self.config.JourneyOpenBorders or EMPTY
    if not zones or not position then return end
    local provider = self.GetWalkingProvider and self:GetWalkingProvider()
    if position.instanceID ~= nil and provider and provider.UsesBase and provider:UsesBase(position.instanceID) then return end
    local map = position.uiMapID
    for _ = 1, 10 do
        if not map or map == 0 then return end
        if zones[map] or open[map] then return map end
        local info = self:GetMapAncestryInfo(map)
        if not info or info.mapType ~= 5 then return end
        map = info.parentMapID
    end
end

local function RequiresZoneCrossing(self, from, to)
    local zones = self.config.JourneyWalkingZones
    if not zones then return false end
    local a, b = self:GetJourneyWalkingZone(from), self:GetJourneyWalkingZone(to)
    if a == b or (not zones[a] and not zones[b]) then return false end
    local open = self.config.JourneyOpenBorders
    return not (open and open[a] and open[a][b])
end

-- Without collision geometry, an observed interior near a recorded doorway
-- can reach its inside terminal directly. The declared edge leads outside.
function Instance:UsesIndoorPassageFallback(mapID, world, point)
    if not self.indoorPassages or not self.indoorPassages[mapID] then return false end
    local provider = self.GetWalkingProvider and self:GetWalkingProvider()
    if self.profile == "retail" and provider then
        if point and provider.HasWalkingCoverage then return not provider:HasWalkingCoverage(point) end
        if world ~= nil and provider.HasMap then return not provider:HasMap(world) end
    end
    return not provider or not not (world ~= nil and provider.UsesBase and provider:UsesBase()
        and not provider:UsesBase(world))
end

function Instance:GetFallbackIndoorPassageID(point)
    if not point or point.indoors ~= true or not self:UsesIndoorPassageFallback(point.uiMapID, point.instanceID, point)
        or not Finite(point.x) or not Finite(point.y) then return end
    local passages = self.indoorPassages[point.uiMapID]
    local closest, best
    for _, passage in ipairs(passages) do
        local terminal = self:ResolvePosition(passage.from.indoors and passage.from or passage.to, EMPTY)
        if terminal and self:IsSameAccessRegion(point, terminal) then
            local outside = self:ResolvePosition(passage.from.indoors and passage.to or passage.from, EMPTY)
            local dz = Finite(point.z) and Finite(terminal.z) and point.z - terminal.z or 0
            local distance = (point.x - terminal.x)^2 + (point.y - terminal.y)^2 + dz^2
            -- A separately identified region already routes through its exits
            -- from anywhere inside. Only shared geography needs a local door.
            if distance <= 100^2 and (not best or distance < best) and outside
                and self:IsSameAccessRegion(terminal, outside) and not RequiresZoneCrossing(self, terminal, outside) then
                closest, best = passage.id, distance
            end
        end
    end
    return closest
end

function Instance:RequiresJourneyCrossing(from, to)
    if self.indoorPassages and (from and from.indoors or to and to.indoors)
        and self:GetFallbackIndoorPassageID(from) ~= self:GetFallbackIndoorPassageID(to) then
        return true
    end
    return RequiresZoneCrossing(self, from, to)
end

function Instance:GetJourneyWalkingBucket(position)
    local zone = self:GetJourneyWalkingZone(position)
    if not zone or not self.config.JourneyWalkingZones[zone] then return end
    -- Open neighbors share the physical region's candidate bucket.
    -- RequiresJourneyCrossing still filters each individual walking link.
    local open = self.config.JourneyOpenBorders
    if not open or not open[zone] then return zone end
end

-- The second return is true while map data is missing. Zone routing must
-- defer that join even when two endpoints have identical coordinates.
function Instance:CanWalkJourney(from, to)
    if self:RequiresJourneyCrossing(from, to) then return false end
    return self:CanWalk(from, to)
end

function Instance:IsHearthstoneTooClose(from, to)
    if not from or not to or not Finite(from.x) or not Finite(from.y)
        or not Finite(to.x) or not Finite(to.y) or not Finite(from.instanceID) or not Finite(to.instanceID) then
        return false
    end
    local dx, dy = from.x - to.x, from.y - to.y
    local dz = Finite(from.z) and Finite(to.z) and from.z - to.z or 0
    if dx * dx + dy * dy + dz * dz > HEARTHSTONE_MINIMUM_YARDS ^ 2 or not self:CanWalk(from, to) then return false end
    if self.profile == "retail" then
        -- Coordinates alone cannot prove a short approach on a stacked or
        -- obstructed map. Let the measured itinerary compete with the recall.
        if from.indoors or to.indoors or from.floor or to.floor then return false end
        local provider = self.GetWalkingProvider and self:GetWalkingProvider()
        if provider and provider:RequiresWalkingProof(from, to) then return false end
    end
    return true
end

function Instance:GetWalkingSpeed(position, travelSpeed, groundSpeed)
    local mapID = position and position.uiMapID
    if not mapID then return travelSpeed end
    self.groundMaps = self.groundMaps or {}
    local groundOnly = self.groundMaps[mapID]
    if groundOnly == nil then
        local current, restrictions = mapID, self.config.GroundOnlyAreas or EMPTY
        local floorMap = false
        for _ = 1, 50 do
            current = self:GetAccessMapID(current)
            if restrictions[current] then
                groundOnly = true
                break
            end
            -- A mapped cave or building floor can share its outdoor parent's
            -- flight rules. Require an exposed endpoint on that floor.
            if self.profile == "retail" and self.config.IsolatedAreas
                and self.config.IsolatedAreas[current] == "floor:" .. current then floorMap = true end
            local info = self:GetMapAncestryInfo(current)
            if not info then return groundSpeed end -- Retry incomplete map data later.
            current = info.parentMapID
            if not current or current == 0 then
                groundOnly = floorMap and "floor" or false
                break
            end
        end
        if groundOnly == nil then return groundSpeed end
        self.groundMaps[mapID] = groundOnly
    end
    if groundOnly == "floor" then groundOnly = position.indoors ~= false end
    return groundOnly and math.min(travelSpeed, groundSpeed) or travelSpeed
end

-- Two stops can share one native interior map. Their public destination names
-- belong to the served cities; this lookup never changes world/access data.
function Instance:GetTransportDestinationName(kind, position)
    local stops = self.config.TransportDestinations and self.config.TransportDestinations[kind]
    if
        not stops
        or not position
        or not Finite(position.instanceID)
        or not Finite(position.x)
        or not Finite(position.y)
    then
        return nil, false
    end
    local world, matched, interior = self:GetWorldInstanceID(position.instanceID), nil, false
    for _, stop in ipairs(stops) do
        if world == self:GetWorldInstanceID(stop.instanceID) then
            interior = true
            local dx, dy = position.x - stop.x, position.y - stop.y
            if dx * dx + dy * dy <= stop.radius * stop.radius then
                if matched and matched ~= stop.mapID then return nil, true end
                matched = stop.mapID
            end
        end
    end
    local info = matched and self.env.getMapInfo and self.env.getMapInfo(matched)
    local name = info and info.name
    return type(name) == "string" and name ~= "" and name or nil, interior
end

function Instance:GetDisplayMapName(position)
    -- Some interiors have a client GlobalString but no separate UI map.
    -- Keep only its key in the catalogue and fall back to area/map names.
    local name = position
        and position.nameGlobal
        and self.env.getGlobalText
        and self.env.getGlobalText(position.nameGlobal)
    if type(name) == "string" and name ~= "" then return name end
    name = position and position.areaID and self.env.getAreaName and self.env.getAreaName(position.areaID)
    if type(name) == "string" and name ~= "" then return name end
    -- Names may become available after the map record itself. Read through the
    -- environment; an edge build may memoize this answer for its own lifetime.
    local info = position and position.uiMapID and self.env.getMapInfo and self.env.getMapInfo(position.uiMapID)
    if info and type(info.name) == "string" and info.name ~= "" then return info.name end
    return self:GetText("UNKNOWN", "UNKNOWN")
end

function Instance:ResolvePosition(definition, context)
    if not definition then return nil end
    if definition.dynamic then
        local snapshot = self.dynamicPositions
        if snapshot and snapshot[definition.dynamic] ~= nil then
            return snapshot[definition.dynamic] or nil
        end
        local position, pending
        if definition.dynamic == "player" then
            position = context.playerPosition or context.start
        elseif self.env.getDynamicPosition then
            position, pending = self.env.getDynamicPosition(definition.dynamic)
        end
        if position then position, pending = self:NormalizeLocation(position) end
        if pending == true then return nil, true end
        -- Only an edge builder supplies this cache. Ordinary API calls still
        -- read the current bind, house or player position.
        if snapshot then snapshot[definition.dynamic] = position or false end
        return position
    end
    local cached = self.positions[definition]
    if cached then return cached end
    local position, pending = self:NormalizeLocation(definition)
    -- Failed lookups during loading are deliberately not cached.
    if position and position.region then self.positions[definition] = position end
    return position, pending
end

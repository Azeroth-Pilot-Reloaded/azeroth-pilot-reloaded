-- Localized observations are resolved against synthetic map relationships.
-- A map title, XY overlap or a relative floor index alone is not a height.
for _, profile in ipairs({"forever", "retail"}) do
    local fixture = dofile("tests/lua/navigation_fixture.lua")
    fixture.profile = profile
    local parent, hall, cellar, attic, vault, city = 7100, 7101, 7102, 7103, 7104, 7105
    local data = fixture:Load({})
    local config = data:GetConfig()
    APR.GAME_VERSIONS = {Forever = "forever", Retail = "retail"}
    function APR:GetGameVersion() return profile end
    fixture.currentMap = parent
    fixture.player = {x = 100, y = 200, instanceID = 0}
    local function add(id, name, kind, owner)
        fixture.maps[id] = {mapID = id, name = name, mapType = kind, parentMapID = owner}
        return fixture.maps[id]
    end
    add(parent, "City", 3, 13)
    add(city, "District", 3, 13)
    local children = {
        add(hall, "Great Hall", 5, parent),
        add(cellar, "Tower", 5, parent),
        add(attic, "Tower", 5, parent),
        add(vault, "Storehouse", 5, parent),
        add(7106, "Other room", 5, city),
        add(7107, "Wrong type", 3, parent),
    }
    config.SubmapGroups = {[parent] = {[cellar] = 4, [attic] = 4}}
    config.SubmapAreaIDs = {[parent] = {[81] = attic, [82] = 7106}}
    config.SharedSubmapNames = {[vault] = true}
    local group, calls, indoor, subzone, title, mini = 4, 0, true, "Great Hall"
    local projection = {x = .01, y = .02}
    function C_Map.GetPlayerMapPosition(_, unit)
        assert(unit == "player")
        return projection
    end
    function C_Map.GetMapChildrenInfo(id, kind, recursive)
        assert(id == parent and kind == 5 and recursive == false)
        calls = calls + 1
        return children
    end
    function C_Map.GetMapGroupID() return group end
    function C_Map.GetMapGroupMembersInfo(id)
        assert(id == 4)
        return {{mapID = cellar, name = "Cellar", relativeHeightIndex = -1},
                {mapID = attic, name = "Attic", relativeHeightIndex = 3}}
    end
    C_Minimap = {GetUiMapID = function() return mini end}
    function GetMinimapZoneText() return title end
    function GetSubZoneText() return subzone end
    function IsIndoors() return indoor end
    local create, frame = CreateFrame
    function CreateFrame(...)
        frame = create(...)
        return frame
    end
    dofile("APR-Core/utils/NavigationZones.lua")
    CreateFrame = create

    local function expect(map, method, z, heightSource)
        local report = {}
        local p = assert(APR:GetNavigationPlayerPosition(report))
        assert(p.uiMapID == map, profile .. " expected " .. map .. " got " .. tostring(p.uiMapID))
        assert(report.navigationMapSource == (method or "native"))
        assert(p.z == z and report.navigationHeightSource == heightSource)
        return p
    end
    expect(hall, "subzone")
    subzone, title, mini = nil, "Great Hall", parent
    expect(hall, "subzone")
    subzone = "City"
    expect(hall, "subzone")
    subzone = "Cellar"
    expect(parent)
    subzone, title = "Tower", nil
    expect(parent)
    mini = attic
    expect(attic, "minimap")
    mini = city
    expect(parent)
    mini = nil
    for _, value in ipairs({"City", "Storehouse", "Other room", "Wrong type", "Area 82", ""}) do
        subzone = value
        expect(parent)
    end
    subzone = "Cellar"
    expect(cellar, "subzone")
    subzone = "Attic"
    expect(attic, "subzone")
    subzone = "Area 81"
    expect(attic, "subzone")
    indoor = false
    expect(parent)
    indoor = true
    fixture.player.z = 17
    expect(parent, nil, 17, "native")
    fixture.player.z = nil
    fixture.player.x = 105
    expect(attic, "subzone")
    fixture.player.x = 105.1
    expect(parent)
    fixture.player.x, fixture.player.instanceID = 100, 1
    expect(parent)
    fixture.player.instanceID = 0
    projection = nil
    expect(parent)
    projection = {x = .01, y = .02}
    APR:InvalidatePlayerZoneCache(false)
    expect(attic, "subzone")
    assert(calls == 1, "Only the name index is cached, never the player's projection")
    group, subzone = 9, "Cellar"
    APR:InvalidatePlayerZoneCache()
    expect(parent)
    assert(calls == 2, "A geometry change revalidates the room group")
    group, subzone = 4, "Great Hall"
    APR:InvalidatePlayerZoneCache()
    local unavailable = true
    function issecretvalue(value) return unavailable and value == "Tower" end
    expect(parent)
    unavailable = false
    expect(hall, "subzone")
    function issecretvalue(value) return value == "Great Hall" or value == .01 end
    expect(parent)
    mini = hall
    expect(parent)
    mini, issecretvalue = nil, nil

    -- City and zone may be siblings. The observed district still has to
    -- project to the same position in the same world.
    config.ProjectedAreaMaps = {[parent] = {[83] = city, [84] = vault}}
    config.ObservedAreaFloors = {[city] = {{
        instanceID = 0, areaID = 83, indoors = true, checkIndoors = true, useMinimap = true,
        minX = 99, maxX = 101, minY = 199, maxY = 201, z = -8,
    }}}
    if profile == "forever" then fixture.player.z = 0 end
    subzone, title = nil, "Area 83"
    assert(expect(city, "area", -8, "area").indoors)
    indoor = false
    expect(city, "area")
    indoor, subzone = true, "Area 84"
    expect(parent)
    subzone, fixture.player.x = nil, 104
    expect(city, "area")
    fixture.player.x = 106
    expect(parent)
    fixture.player.x, fixture.player.z = 100, 22
    expect(parent, nil, 22, "native")

    -- The passage lies under another floor with the same area name. An
    -- isolated sample can only identify it inside the surveyed landing.
    config.ObservedAreaFloors[parent] = {{
        instanceID = 0, areaID = 85, useMinimap = true, checkIndoors = true, indoors = true,
        minX = 99, maxX = 101, minY = 199, maxY = 201, z = -3,
        continuation = {x1 = 100, y1 = 200, x2 = 112, y2 = 200, radius = 1},
    }}
    title, fixture.player.x, fixture.player.z = "Area 85", 106, nil
    expect(parent)
    local function landing()
        fixture.player.x, fixture.player.y = 100, 200
        expect(parent, nil, -3, "area")
        fixture.player.x = 106
        fixture.time = fixture.time + .5
    end
    landing()
    expect(parent, nil, -3, "continuity")
    fixture.player.x, fixture.player.y = 112, 201
    expect(parent, nil, -3, "continuity")
    fixture.player.y = 201.01
    expect(parent)
    fixture.player.y = 200
    expect(parent)
    landing()
    fixture.time = fixture.time + 3
    expect(parent)
    landing()
    fixture.player.x = 112
    expect(parent)
    landing()
    indoor = false
    expect(parent)
    indoor = true
    expect(parent)
    landing()
    title = "Other room"
    expect(parent)
    title = "Area 85"
    expect(parent)
    landing()
    fixture.player.z = 25
    expect(parent, nil, 25, "native")
    fixture.player.z = nil
    expect(parent)
    for _, event in ipairs({"LOADING_SCREEN_ENABLED", "PLAYER_LEAVING_WORLD", "ZONE_CHANGED_INDOORS"}) do
        landing()
        assert(frame.events[event])
        frame:OnEvent(event)
        expect(parent)
    end

    -- Tracking can start before a waypoint is selected. Old callbacks
    -- cannot observe a player after a loading screen or in another room.
    local timer, timers = C_Timer, {}
    C_Timer = {NewTicker = function(seconds, tick)
        assert(seconds > 0)
        local t = {tick = tick, Cancel = function(self) self.cancelled = true end}
        timers[#timers + 1] = t
        return t
    end}
    title = "Other room"
    frame:OnEvent("PLAYER_ENTERING_WORLD")
    assert(#timers == 0)
    title, fixture.player.x = "Area 85", 100
    frame:OnEvent("ZONE_CHANGED_INDOORS")
    assert(#timers == 1)
    fixture.player.x = 106
    timers[1].tick()
    fixture.player.x = 112
    expect(parent, nil, -3, "continuity")
    frame:OnEvent("LOADING_SCREEN_ENABLED")
    assert(timers[1].cancelled)
    fixture.player.x = 100
    timers[1].tick()
    fixture.player.x = 106
    expect(parent)
    frame:OnEvent("LOADING_SCREEN_DISABLED")
    assert(#timers == 2)
    expect(parent)
    indoor = false
    timers[2].tick()
    assert(timers[2].cancelled)
    C_Timer = timer
end
print("Navigation submaps: live projection, unique localized evidence, map groups and shared floors passed")

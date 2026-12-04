-- Read-only configuration for navigation features. Runtime state stays with the owning module.
local pinRoot = "Interface\\AddOns\\APR\\APR-Core\\assets\\ui\\navigation-"
local signpost = pinRoot .. "signpost.tga"

APR.NavigationConstants = {
    -- Arrow assets, atlas dimensions and visibility thresholds.
    Arrow = {
        ARROW_TEXTURES = {
            classic = "Interface\\Addons\\APR\\APR-Core\\assets\\Arrow.blp",
            apr = "Interface\\Addons\\APR\\APR-Core\\assets\\Arrow-APR.tga",
        },
        TEXTURE_COLUMNS = 9,
        TEXTURE_ROWS = 12,
        CELL_WIDTH = 56,
        CELL_HEIGHT = 42,
        APR_STYLE_SCALE = 1.8,
        IDLE_CHECK_INTERVAL = 1,
        OUTDOOR_BEARING_DEADBAND = math.pi / 30,
        OUTDOOR_BEARING_TURN = math.pi / 6,
        OUTDOOR_BEARING_LATERAL_YARDS = 0.35,
        ACTION_TEXT_WIDTH = 260,
        FOREVER_WRONG_ZONE_YARDS = 2000,
        RETAIL_WRONG_ZONE_YARDS = 10000,
    },

    -- Let the taxi ride settle before deciding whether the authored step advanced.
    FlightPath = {
        DEPARTURE_CHECK_SECONDS = 2,
    },

    -- Shared map IDs, minimap geometry and guidance icons.
    Map = {
        COSMIC_MAP_ID = 946,
        WORLD_MAP_ID = 947,
        minimap_size = {
            indoor = { [0] = 300, 240, 180, 120, 80, 50 },
            outdoor = { [0] = 466 + 2 / 3, 400, 333 + 1 / 3, 266 + 2 / 6, 200, 133 + 1 / 3 },
        },
        minimap_shapes = {
            SQUARE = { false, false, false, false },
            ["CORNER-TOPLEFT"] = { true, false, false, false },
            ["CORNER-TOPRIGHT"] = { false, false, true, false },
            ["CORNER-BOTTOMLEFT"] = { false, true, false, false },
            ["CORNER-BOTTOMRIGHT"] = { false, false, false, true },
            ["SIDE-LEFT"] = { true, true, false, false },
            ["SIDE-RIGHT"] = { false, false, true, true },
            ["SIDE-TOP"] = { true, false, true, false },
            ["SIDE-BOTTOM"] = { false, true, false, true },
            ["TRICORNER-TOPLEFT"] = { true, true, true, false },
            ["TRICORNER-TOPRIGHT"] = { true, false, true, true },
            ["TRICORNER-BOTTOMLEFT"] = { true, true, false, true },
            ["TRICORNER-BOTTOMRIGHT"] = { false, true, true, true },
        },
        serviceIcons = {
            flight = 136456, -- Minimap/Tracking/FlightMaster
            class = 136455, -- Minimap/Tracking/Class
            trainer = 136463, -- Minimap/Tracking/Profession
            weapon = 135274, -- Icons/INV_Sword_04
            vendor = 132060, -- GossipFrame/VendorGossipIcon
            repair = 136465, -- Minimap/Tracking/Repair
            inn = 136458, -- Minimap/Tracking/Innkeeper
            bank = 136453, -- Minimap/Tracking/Banker
            mailbox = 136459, -- Minimap/Tracking/Mailbox
            auction = 136452, -- Minimap/Tracking/Auctioneer
            stable = 136466, -- Minimap/Tracking/StableMaster
        },
        GUIDANCE_ICON_SCALE = 0.70,
        guidanceIcons = {
            crossing = signpost,
            passage = signpost,
            pass = signpost,
            bridge = pinRoot .. "bridge.tga",
            cave = pinRoot .. "tunnel.tga",
            tunnel = pinRoot .. "tunnel.tga",
            gate = 1378629, -- Minimap/Suramar_Door_Icon
            building = 1378629,
            entry = 1378629,
            instance_entry = 1502543, -- Minimap/Dungeon
            instance_exit = 1378629,
            taxi = 136456, -- Minimap/Tracking/FlightMaster
            flight = 136456,
            verify_taxi = 136456,
            portal = 1502543,
            teleport = 1502543,
            boat = pinRoot .. "boat.tga",
            zeppelin = pinRoot .. "zeppelin.tga",
            tram = pinRoot .. "tram.tga",
            lift = pinRoot .. "lift.tga",
            elevator = pinRoot .. "lift.tga",
            hearthstone = 134414, -- INV_Misc_Rune_01
            hearth = 134414,
            spell = 135736, -- Spell_Arcane_Blink
            item = 133639, -- INV_Misc_Bag_10
        },
    },

    -- Controller limits, location fields and event subscriptions.
    Navigation = {
        WAYPOINT_ITINERARY_VERSION = 2,
        EMPTY_GUIDANCE = {},

        -- Search budgets are in milliseconds. Timer delays are in seconds.
        PLANNING_SLICE_MS = 1,
        FIRST_WALK_MAX_MS = 6,
        MAP_WAYPOINT_SEARCH_MAX_MS = 4,
        -- Leave time for other frame work when a search needs several slices.
        PLANNING_SLICE_DELAY = 0.01,
        TIMED_OPERATION_LIMIT = 4096,
        UNTIMED_OPERATION_LIMIT = 64,
        FIRST_SLICE_BUDGET_MS = 4,

        -- Walking geometry uses world yards. Observation intervals use seconds.
        MOVEMENT_REPLAN_YARDS = 100,
        MOVEMENT_REPLAN_SECONDS = 5,
        LOCAL_WALK_YARDS = 600,
        LOCAL_WAYPOINT_PROOF_YARDS = 2500,
        WALK_POINT_RADIUS = 10,
        WALK_RECOVERY_DISTANCE = 60,
        WALK_OUTDOOR_RECOVERY_DISTANCE = 100,
        WALK_LOOK_AHEAD = 70,
        WALK_GUIDANCE_POLL_SECONDS = 0.25,
        WALK_STRAY_DISTANCE = 25,
        WALK_OUTDOOR_JOIN_DISTANCE = 100,
        WALK_ARRIVAL_RADIUS = 5,
        DELVE_EXIT_GUIDANCE_YARDS = 100,
        WAYPOINT_DIAGNOSTIC_SLICES = 24,
        WALK_OBSERVATION_DISTANCE = 8,
        WALK_OBSERVATION_GAP = 1.5,
        WALK_OBSERVATION_IDLE = 10,
        MAP_WAYPOINT_APPROACH_RADIUS = 20,
        MAP_WAYPOINT_ARRIVAL_RADIUS = 20,
        TRANSITION_REUSE_SECONDS = 10,
        TRANSITION_SETTLE_SECONDS = 5,
        LOCATION_FIELDS = {
            "x",
            "y",
            "z",
            "instanceID",
            "uiMapID",
            "mapID",
            "floor",
            "accessKey",
            "noAutoconnect",
            "phaseAgnostic",
            "isInstance",
            "region",
        },
        ACCESS_FIELDS = {
            "instanceID",
            "uiMapID",
            "floor",
            "accessKey",
            "noAutoconnect",
            "phaseAgnostic",
            "isInstance",
            "region",
        },
        serviceAccessChanges = {
            QUEST_ACCEPTED = true,
            QUEST_TURNED_IN = true,
            QUEST_REMOVED = true,
            BAG_UPDATE_DELAYED = true,
            SPELLS_CHANGED = true,
            SKILL_LINES_CHANGED = true,
            UPDATE_FACTION = true,
            MAJOR_FACTION_RENOWN_LEVEL_CHANGED = true,
            ACHIEVEMENT_EARNED = true,
            PLAYER_LEVEL_UP = true,
            CURRENCY_DISPLAY_UPDATE = true,
            PLAYER_MONEY = true,
            HEARTHSTONE_BOUND = true,
            NEW_TOY_ADDED = true,
            GROUP_ROSTER_UPDATE = true,
            PLAYER_MOUNT_DISPLAY_CHANGED = true,
            world_transition = true,
        },
        CONTROLLER_REVISION = 31,
        ARRIVAL_POLL_SECONDS = 0.5,
        SERVICE_ORIGIN_POLL_SECONDS = 0.05,
        RETRY_DATA_SECONDS = 2,
        CAST_COMMIT_SECONDS = 30,
        LANDING_HEIGHT_REUSE_YARDS = 4,
        WAYPOINT_LANDING_REUSE_YARDS = 20,
        STEP_CHECK_DELAY_SECONDS = 0.05,
        COOLDOWN_REFRESH_DELAY_SECONDS = 1,
        COOLDOWN_SLICE_MS = 0.5,
        COOLDOWN_SLICE_OPERATIONS = 8,
        WAYPOINT_RESUME_DELAY_SECONDS = 0.05,
        EVENTS = {
            "PLAYER_LEAVING_WORLD",
            "PLAYER_ENTERING_WORLD",
            "LOADING_SCREEN_ENABLED",
            "LOADING_SCREEN_DISABLED",
            "PLAYER_MONEY",
            "BAG_UPDATE_DELAYED",
            "SPELLS_CHANGED",
            "GROUP_ROSTER_UPDATE",
            "NEW_TOY_ADDED",
            "TOYS_UPDATED",
            "QUEST_ACCEPTED",
            "QUEST_REMOVED",
            "QUEST_TURNED_IN",
            "ACHIEVEMENT_EARNED",
            "PLAYER_LEVEL_UP",
            "QUEST_LOG_UPDATE",
            "CURRENCY_DISPLAY_UPDATE",
            "UPDATE_FACTION",
            "SKILL_LINES_CHANGED",
            "SCENARIO_CRITERIA_UPDATE",
            "SCENARIO_UPDATE",
            "CHROMIE_TIME_OPEN",
            "CHROMIE_TIME_CLOSE",
            "MAJOR_FACTION_RENOWN_LEVEL_CHANGED",
            "GOSSIP_SHOW",
            "GOSSIP_CLOSED",
            "QUEST_GREETING",
            "QUEST_DETAIL",
            "QUEST_FINISHED",
            "HEARTHSTONE_BOUND",
            "PLAYER_ALIVE",
            "PLAYER_UNGHOST",
            "PLAYER_MOUNT_DISPLAY_CHANGED",
            "SPELL_UPDATE_COOLDOWN",
            "BAG_UPDATE_COOLDOWN",
            "UNIT_SPELLCAST_START",
            "UNIT_SPELLCAST_SUCCEEDED",
            "UNIT_SPELLCAST_FAILED",
            "UNIT_SPELLCAST_INTERRUPTED",
        },
        UNLOCK_RETRY_EVENTS = {
            QUEST_ACCEPTED = true,
            QUEST_REMOVED = true,
            QUEST_LOG_UPDATE = true,
            QUEST_TURNED_IN = true,
            ACHIEVEMENT_EARNED = true,
            PLAYER_LEVEL_UP = true,
            CURRENCY_DISPLAY_UPDATE = true,
            UPDATE_FACTION = true,
            SKILL_LINES_CHANGED = true,
            CHROMIE_TIME_OPEN = true,
            CHROMIE_TIME_CLOSE = true,
            MAJOR_FACTION_RENOWN_LEVEL_CHANGED = true,
            BAG_UPDATE_DELAYED = true,
            SPELLS_CHANGED = true,
            SCENARIO_CRITERIA_UPDATE = true,
            SCENARIO_UPDATE = true,
            GOSSIP_SHOW = true,
            QUEST_GREETING = true,
            QUEST_DETAIL = true,
        },
    },

    -- Movement estimates use world yards and yards per second.
    NavigationMovement = {
        GROUND_THRESHOLD_YARDS = 2000,
        SKYRIDING_THRESHOLD_YARDS = 10000,
        BASE_RUN_SPEED = 7,
        BASE_SWIM_SPEED = 4.722222,
        SKYRIDING_SPEED = 60,
        STEADY_FLIGHT_SPEED = 28.7,
        JOURNEYMAN_RIDING_SPELL_ID = 33391,
        JOURNEYMAN_RIDE_SPEED = 14,
        APPRENTICE_RIDING_SPELL_ID = 33388,
        APPRENTICE_RIDE_SPEED = 11.2,
        MOUNT_CACHE_SECONDS = 2,
    },

    -- Client observations, bind persistence and native waypoints.
    NavigationAdapter = {
        BIND_ACCESS_FIELDS = {
            "instanceID",
            "uiMapID",
            "floor",
            "accessKey",
            "noAutoconnect",
            "phaseAgnostic",
            "isInstance",
            "region",
        },
        BIND_LOCATION_FIELDS = {
            "space",
            "x",
            "y",
            "z",
            "instanceID",
            "uiMapID",
            "floor",
            "accessKey",
            "noAutoconnect",
            "phaseAgnostic",
            "isInstance",
            "region",
        },
        MAX_AVAILABILITY_RECORDS = 128,
        availabilityChanges = {
            QUEST_ACCEPTED = true,
            QUEST_REMOVED = true,
            QUEST_TURNED_IN = true,
            QUEST_LOG_UPDATE = true,
            PLAYER_LEVEL_UP = true,
            ACHIEVEMENT_EARNED = true,
            CURRENCY_DISPLAY_UPDATE = true,
            UPDATE_FACTION = true,
            BAG_UPDATE_DELAYED = true,
            SPELLS_CHANGED = true,
            GARRISON_UPDATE = true,
            CHROMIE_TIME_OPEN = true,
            CHROMIE_TIME_CLOSE = true,
            MAJOR_FACTION_RENOWN_LEVEL_CHANGED = true,
            GOSSIP_SHOW = true,
            GOSSIP_CLOSED = true,
            GOSSIP_OPTIONS_REFRESHED = true,
            QUEST_GREETING = true,
            QUEST_DETAIL = true,
            QUEST_FINISHED = true,
            PLAYER_ENTERING_WORLD = true,
            ZONE_CHANGED_NEW_AREA = true,
            ZONE_CHANGED = true,
            CALENDAR_UPDATE_EVENT_LIST = true,
            NEIGHBORHOOD_INITIATIVE_UPDATED = true,
            INITIATIVE_COMPLETED = true,
        },
        meaningfulOfferChanges = {
            QUEST_ACCEPTED = true,
            QUEST_REMOVED = true,
            QUEST_TURNED_IN = true,
            PLAYER_ENTERING_WORLD = true,
        },
        WAYPOINT_POLL_SECONDS = 0.2,
        MAKE_CAMP_SPELL_ID = 312370,
        BIND_LANDING_TIMEOUT_SECONDS = 60,
        BIND_LANDING_POLL_SECONDS = 0.25,
    },

    -- Flight estimates and measurement cadence.
    NavigationTaxi = {
        EMPTY_PATHS = {},
        BOARDING_SECONDS = 15,
        MEASUREMENT_POLL_SECONDS = 0.2,
    },

    -- Saved unlock session revision.
    NavigationUnlocks = {
        UNLOCK_REVISION = 4,
    },

    -- Projection cache limits.
    Preview = {
        MAX_POINT_MAPS = 8,
        MISSING_PROJECTION_RETRY = 0.2,
        emptyPublishedPoints = {},
    },

    -- Service search budgets and movement invalidation.
    Services = {
        SEARCH_REPLAN_DISTANCE_YARDS = 100,
        SEARCH_SLICE_MS = 1,
        SEARCH_SLICE_DELAY_SECONDS = 0.01,
    },

    -- Route export order and coordinate metadata.
    WorldCoordinateConverter = {
        MAX_SUGGESTIONS = 10,
        ROUTE_KEY_ORDER = {
            label = 1,
            expansion = 2,
            category = 3,
            prefab = 4,
            mapID = 5,
            conditions = 6,
            requiredRoute = 7,
            nextRoute = 8,
            steps = 1000,
        },
        KEY_TYPE_ORDER = {
            number = 1,
            string = 2,
            boolean = 3,
            table = 4,
        },
        ZONE_FIELDS = { "Zone", "zone", "mapID", "MapID", "uiMapID", "UiMapID" },
    },
}

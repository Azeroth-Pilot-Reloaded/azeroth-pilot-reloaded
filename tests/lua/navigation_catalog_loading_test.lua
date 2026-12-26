local fixture = dofile("tests/lua/navigation_fixture.lua")

local function catalogue(itemID)
    return {
        connections = {
            {
                id = "inn",
                routeAction = "UseHS",
                kind = "item",
                from = { dynamic = "player" },
                to = { dynamic = "bind" },
                actions = { { type = "item", id = itemID } },
            },
        },
    }
end

for _, profile in ipairs({ "retail", "forever" }) do
    local other = profile == "retail" and "forever" or "retail"
    fixture.profile = profile
    local source = catalogue(101)
    local first = fixture:Load(source)
    local library = LibStub("LibAPRNavigation-1.0")
    assert(first:GetProfile().name == profile and #first:GetConnections() == 1)
    assert(next(library.serviceLocations) == nil and not library.foreverTraining,
        "Synthetic fixtures must exclude shipped data from both manifests")
    local missing = library:New({ profile = other, environment = {} })
    local edges, metadata = missing:BuildEdges({})
    assert(not missing:GetProfile() and not missing:GetTravelAction("UseHS"))
    assert(#edges == 0 and metadata.waitingData and metadata.reason == "unsupported_client")

    -- Standalone consumers can still register both profiles explicitly.
    library:RegisterData(other, "fixture", catalogue(202))
    local second = library:New({ profile = profile, environment = {} })
    local alternate = library:New({ profile = other, environment = {} })
    source.connections[1].actions[1].id = 303
    first:GetConnections()[1].actions[1].id = 404
    assert(first:GetTravelAction("UseHS").data == 404)
    assert(second:GetTravelAction("UseHS").data == 101)
    assert(alternate:GetTravelAction("UseHS").data == 202)
    assert(not missing:GetProfile(), "Registration must not change existing instances")

    -- Early route lookups can run before the adapter and the shared enums.
    APR.NavigationData, APR.GAME_VERSIONS = nil, nil
    assert(APR:GetRouteTravelAction("UseHS").data == 101)
    assert(APR:GetHearthstoneItemID() == 101)
    APR.interfaceVersion = 11508
    assert(not APR:GetRouteTravelAction("UseHS") and not APR:GetHearthstoneItemID())
    APR.nativeGameType = profile == "retail" and "standard" or "camelot"
    assert(APR:GetHearthstoneItemID() == 101, "A known game type takes precedence over the interface")
end
print("Navigation catalogues: absent profiles, explicit registration, independent instances and early route actions passed")

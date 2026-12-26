-- A specialization offer can outlive its eligibility and its owning selection.
local env = dofile("tests/lua/route_prefab_test_env.lua")
env.gameVersion = APR.GAME_VERSIONS.Retail
local function noop() end
function CreateFrame() return { RegisterEvent = noop, SetScript = noop } end
local old, new = "Synthetic - A", "Synthetic - B"
local labels = LibStub():GetLocale()
labels.SPEC_ROUTE_CHANGE_PROMPT = "%s -> %s"
labels[old], labels[new] = "First", "Second"
APR.ConditionalRouteRegistry.spec = { synthetic = { prefix = "Synthetic" } }
for _, key in ipairs({ old, new }) do
    local route = env.route(key, labels[key])
    route.expansion = APR.EXPANSIONS.Custom
    route.steps = {}
    for i = 1, 10 do route.steps[i] = { Note = { "Instruction" } } end
end
dofile("APR-Core/features/questing/StepTransitions.lua")
dofile("APR-Core/core/Event.lua")
APR.Debug, APR.PrintInfo, APR.GetTotalSteps = noop, noop, noop
APR.navigation = { InvalidatePathCache = noop, RequestRouteCheck = noop }
local spec, available, accept, cancel, updates = "B", true, nil, nil, 0
APR.Specs = { A = 71001, B = 71002 }
local specialization = {
    GetSpecialization = function() return 1 end,
    GetSpecializationInfo = function(index) assert(index == 1); return APR.Specs[spec] end,
}
local queued, replacement = "Queued - A", "Queued - B"
function APR:CanStartRoute(key) return key == old or ((key == new or key == replacement) and available) end
function APR.routeconfig:SendMessage() updates = updates + 1 end
APR.questionDialog = { CreateQuestionPopup = function(_, _, _, confirm, decline) accept, cancel = confirm, decline end }
local state = APRData.player
local parallel = {}
state[old], state[new], state[old .. "-ParallelStepsState"] = 8, 4, parallel
APR.ActiveRoute, APRCustomPath.player = old, { "First" }
local function offer()
    accept = nil
    APR.event.functions.spec("PLAYER_SPECIALIZATION_CHANGED", "player")
    return accept
end
local function unchanged()
    assert(APR.ActiveRoute == old and APRCustomPath.player[1] == "First")
    assert(state[old] == 8 and state[new] == 4 and state[old .. "-ParallelStepsState"] == parallel)
end

env.gameVersion = APR.GAME_VERSIONS.Forever
assert(not offer(), "No specialization API")
env.gameVersion, C_SpecializationInfo = APR.GAME_VERSIONS.Retail, specialization
local stale = assert(offer())
available = false
stale()
unchanged()
available = true
stale = assert(offer())
spec = "A"
stale()
unchanged()
assert(not offer(), "Do not offer to replace a route with itself")
unchanged()

spec = "B"
stale = assert(offer())
APR.ActiveRoute = "detour"
stale()
assert(APR.ActiveRoute == "detour")
APR.ActiveRoute = old
unchanged()
stale = assert(offer())
APR:InvalidateRouteStep()
stale()
unchanged()
stale = assert(offer())
cancel()
stale()
unchanged()
local activate = APR.ActivateRoute
function APR:ActivateRoute() return false end
assert(offer())()
APR.ActivateRoute = activate
unchanged()
assert(updates == 0 and not state.RouteChoices)

-- A shared label must resolve to the accepted key, even with an existing choice.
local target = APR.RouteQuestStepList[new]
target.label = "First"
state.RouteChoices = { First = old, Other = "unrelated" }
stale = assert(offer())
state.RouteChoices.First = new
stale()
unchanged()
state.RouteChoices.First = old

-- Group selection is staged on the host's temporary copies. No local activation
-- or reset is allowed while the group negotiates the replacement.
local build
APR.RouteSync = { session = { active = 1, me = "host", host = "host" },
    Select = function(_, callback) build = callback end }
dofile("APR-Core/features/group/RouteSyncProgress.lua")
assert(offer())()
unchanged()
assert(build and state.RouteChoices.First == old and updates == 0)
local path, choices = APRCustomPath.player, state.RouteChoices
APRCustomPath.player, state.RouteChoices = { "First" }, { First = old }
APR.RouteSync.session.building = true
assert(build())
assert(state.RouteChoices.First == new and choices.First == old)
unchanged()
APRCustomPath.player, state.RouteChoices, APR.RouteSync = path, choices, nil
assert(offer())()
assert(APR.ActiveRoute == new and APR:GetRouteKeyFromDisplayName("First") == new and updates == 1)
assert(state.RouteChoices.Other == "unrelated" and state[new] == 1 and state[old] == 8)

-- Queued edits preserve both cursors. A refused head does not suppress the next offer.
target.label, state.RouteChoices.First, APR.ActiveRoute, state[new] = "Second", old, old, 4
APR.ConditionalRouteRegistry.spec.queued = { prefix = "Queued" }
env.route(queued, "Later").expansion = APR.EXPANSIONS.Custom
env.route(replacement, "Updated").expansion = APR.EXPANSIONS.Custom
path[2], state[queued], state[replacement] = "Later", 7, 3
assert(offer())
cancel()
available = false
accept()
assert(path[2] == "Later" and updates == 1)
available = true
assert(offer())
cancel()
accept()
unchanged()
assert(path[2] == "Updated" and updates == 2 and state[queued] == 7 and state[replacement] == 3)

path[2] = "Later"
local before = updates
assert(offer())()
accept()
assert(APR.ActiveRoute == new and APRCustomPath.player[1] == "Second" and updates == before + 1)
assert(state[new] == 1 and state[old] == 8 and state[old .. "-ParallelStepsState"] == parallel)
assert(path[2] == "Updated" and state[queued] == 7 and state[replacement] == 3)

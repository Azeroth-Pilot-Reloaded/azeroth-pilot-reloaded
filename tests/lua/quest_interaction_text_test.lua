-- Synthetic pickup and turn-in targets must remain distinct in guide previews.
APR = {}
UNKNOWN = "Unknown"
L = { PICK_UP_FROM_NPC = "pick up from %s", TURN_IN_TO_NPC = "turn in to %s", WAYPOINT = "Waypoint" }
function APR:GetQuestTitle(id) return ({ [71001] = "Synthetic delivery", [71002] = "Synthetic return" })[id] end
function APR:GetRaidIconNpcName(id) return ({ [81001] = "Pickup NPC", [81002] = "Recipient NPC" })[id] end

function LibStub()
    return { GetLocale = function() return L end }
end
dofile("APR-Core/utils/StepUtils.lua")

local pickup = { PickUp = { 71002 }, RaidIcon = { { npcID = 81001, questID = 71002 } } }
local turnin = { Done = { 71002 }, RaidIcon = { { npcID = 81002, questID = 71002 } } }
assert(APR:GetPickUpQuestText(pickup, 71002) == "Synthetic return — pick up from Pickup NPC")
assert(APR:GetTurnInQuestText(turnin, 71002) == "Synthetic return — turn in to Recipient NPC")
assert(APR:GetPickUpQuestText(pickup, 71001) == "Synthetic delivery")
assert(APR:GetPickUpQuestText({}, 71002) == "Synthetic return")
assert(APR:GetPickUpQuestText({ RaidIcon = 999 }, 71002) == "Synthetic return")
assert(APR:GetPickUpQuestText({ RaidIcon = { 81001, 81002 } }, 71002) == "Synthetic return")
assert(APR:GetPickUpQuestText({ RaidIcon = 81001 }, 71002) == "Synthetic return — pick up from Pickup NPC")
assert(
    APR:GetPickUpQuestText({ RaidIcon = { npcID = 81001 } }, 71002) == "Synthetic return — pick up from Pickup NPC"
)
assert(APR:GetPickUpQuestText({}, 999) == "999 - Unknown")
local details = APR:GetPickUpQuestDetails(pickup, { 71002 })
assert(details[1].questID == 71002 and details[1].questName == APR:GetPickUpQuestText(pickup, 71002))
assert(APR:GetTurnInQuestDetails(turnin, { 71002 })[1].questName == APR:GetTurnInQuestText(turnin, 71002))
assert(pickup.RaidIcon[1].npcID == 81001 and #pickup.PickUp == 1)
APRTrace = function(_, fn) return fn end
APRData = { player = { route = 68 } }
APR.PlayerID = "player"
APR.ActiveRoute = "route"
APR.mainStepOptions = { "Done", "PickUp" }
APR.secondaryStepOptions = {}
destination = pickup
action = "PickUp"
function APR:GetRouteSteps() return {} end
function APR:GetNextApplicableStep(_, i)
    if i < 69 then return destination, 69 end
end
function APR:GetStepString() return action, action end
function APR:GetStepQuestIDs(step) return step[action] end

assert(APR:CheckWaypointText() == "[Waypoint] - PickUp\n- Synthetic return — pick up from Pickup NPC")
action = "Done"
destination = { Done = { 71002 }, RaidIcon = { { npcID = 81002, questID = 71002 } } }
assert(APR:CheckWaypointText() == "[Waypoint] - Done\n- Synthetic return — turn in to Recipient NPC")

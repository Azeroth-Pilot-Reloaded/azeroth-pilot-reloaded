-- Trainer previews and active instructions share available route context.

APR = {}
APRData = { NPCList = { [123] = "Known Trainer" } }
L = { LEARNSKILL = "Learn skills from the trainer", LEARNSKILL_ALL_AVAILABLE = "Learn all available skills" }
LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Warrior" }
TRAINER = "Trainer"
function APR:GetMapInfoCached(id)
    if id == 90001 then return { name = "Synthetic City" } end
end
function APR:ResolveStepText(text) return text end
function APR:GetSpellName(id) return "Spell " .. id end
APRTrace = function(_, fn) return fn end

function LibStub()
    return { GetLocale = function() return L end }
end
dofile("APR-Core/features/questing/RouteActions.lua")

local expected = "Learn all available skills\nWarrior - Trainer\nSynthetic City"
assert(
    APR:GetRouteActionText("LearnSkill", { allAvailable = true }, false, nil, { Class = "WARRIOR", Zone = 90001 })
        == expected
)
assert(
    APR:GetRouteActionText("LearnSkill", { allAvailable = true }, true, nil, { Class = "WARRIOR", Zone = 90001 })
        == expected
)
assert(APR:GetRouteActionText("LearnSkill", { allAvailable = true }) == "Learn all available skills")
assert(
    APR:GetRouteActionText("LearnSkill", { allAvailable = true, npcID = 123 })
        == "Learn all available skills\nKnown Trainer"
)
assert(APR:GetRouteActionText("LearnSkill", { spellID = 91001 }) == "Learn skills from the trainer:\nSpell 91001")

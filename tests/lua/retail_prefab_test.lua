-- Real browser buttons, expansion dialog and level-up replacement on invented Retail routes.
dofile("tests/lua/route_browser_test_env.lua")
dofile("APR-Core/data/models/Classes.lua")
dofile("APR-Core/utils/RouteConditions.lua")
dofile("APR-Core/features/questing/RouteManager.lua")
dofile("APR-Core/config/Config_Route.lua")
dofile("APR-Core/config/Config_Route_Prefabs.lua")

local config, browser, kind, expansion = APR.routeconfig, APR.RouteBrowser, APR.PREFAB_TYPES, APR.EXPANSIONS
APR.settings.profile.enableAddon = true
APR.Faction, APR.ClassName, APR.ClassId = "Horde", "WARRIOR", 1
APR.Level, APR.MaxLevel, APR.MinBoostLvl, APR.MaxLevelChromie, APR.PreviousMaxLvl = 80, 90, 60, 70, 80
APR.RouteQuestStepList = {}
C_QuestLog = { IsQuestFlaggedCompleted = function() return false end }
function APR:GetPlayerEffectiveLevel() return self.Level end
function APR:GetPlayerParentMapID() return 7 end
local updates, messages, checked = 0, 0, {}
function config:SendMessage(message)
    assert(message == "APR_Custom_Path_Update")
    updates = updates + 1
end
function APR:CheckRouteChanges(key) checked[#checked + 1] = key end
local choose, options, accept
APR.questionDialog = {
    CreateQuestionPopup = function(_, _, _, callback) accept = callback end,
    CreateSelectionPopup = function(_, _, _, list, callback) options, choose = list, callback end,
    CreateMessagePopup = function() messages = messages + 1 end,
}
local function route(key, group, prefab, entry)
    local data = {
        label = "Invented " .. key,
        expansion = group,
        category = APR.CATEGORIES.Leveling,
        prefab = prefab and { [prefab] = entry },
        steps = { { Note = { "Synthetic instruction" } }, { RouteCompleted = true } },
    }
    APR.RouteQuestStepList[key] = data
    return data
end
local selected = route("selected", expansion.Custom)
local old = route("old", expansion.WarlordsOfDraenor, kind.Leveling, 1)
local path = { selected.label, old.label }
local choices = { [selected.label] = "selected" }
APR.ActiveRoute, APRCustomPath.test = "selected", path
APRData.test = { selected = 8, old = 2, RouteChoices = choices }
local function preserved()
    assert(APRCustomPath.test == path and #path == 2 and path[1] == selected.label and path[2] == old.label)
    assert(APRData.test.RouteChoices == choices and choices[selected.label] == "selected")
    assert(APR.ActiveRoute == "selected" and APRData.test.selected == 8 and APRData.test.old == 2)
    assert(updates == 0, "A failed replacement cannot publish a transient path")
end

browser:Show()
local buttons = {}
for _, button in ipairs(browser.prefabButtons) do buttons[button.prefabKind] = button end
local speedrun, all = buttons.speedrun.scripts.OnClick, buttons.all_quests.scripts.OnClick
assert(buttons.speedrun:IsShown() and not buttons.speedrun:IsEnabled(), "Older chapters no longer apply")
speedrun()
preserved()
APR.Level = 69
browser:RefreshPrefabs()
assert(buttons.speedrun:IsEnabled() and #checked == 0, "Availability must never update saved route data")
APR.Level = 70
speedrun()
preserved()

local first = route("first", expansion.TheWarWithin, kind.AllQuests, { index = 1, conditions = { MaxLevel = 80 } })
local second = route("second", expansion.Midnight, kind.AllQuests, 2)
APR.Level = 69
browser:RefreshPrefabs()
assert(buttons.all_quests:IsShown() and not buttons.all_quests:IsEnabled(), "Locked offers stay visible")
APR.Level = 80
browser:RefreshPrefabs()
assert(buttons.all_quests:IsEnabled())
all()
assert(#options == 2 and options[1].enabled and options[2].enabled)
local function option(group)
    for _, offer in ipairs(options) do
        if offer.expansion == group then return offer end
    end
    error("Expected an expansion offer")
end
APR.Level = 81
choose(option(first.expansion))
assert(messages == 1, "The selected expansion no longer has a candidate")
preserved()
APR.Level = 80
all()
APR.Level = 79
choose(option(second.expansion))
preserved()

-- An older dialog cannot replace a different selection, even after an in-place path edit.
APR.Level = 80
all()
path[2] = "New selection"
choose(option(first.expansion))
assert(path[2] == "New selection")
path[2] = old.label
preserved()

-- A different queued variant can have the same visible label.
local variant = route("variant", expansion.Custom)
variant.label = old.label
all()
choices[old.label] = "variant"
choose(option(first.expansion))
preserved()
assert(APR:GetSavedRouteChoice(old.label) == "variant")

-- A starter alone cannot make an unavailable expansion valid.
local starter = route("starter", expansion.Vanilla, kind.StartingZone, 1)
starter.mapID, starter.autoStartOnMap = 7, true
first.conditions = { MaxLevel = 5 }
config:BuildAllQuestsPrefab(first.expansion)
preserved()
first.conditions = nil
local append = APR.AddRouteToCustomPathByKey
function APR:AddRouteToCustomPathByKey(key, ...)
    if key == "first" then
        assert(APRCustomPath.test == path, "The partial candidate is private")
        error("Simulated unavailable route")
    end
    return append(self, key, ...)
end
local success, message = pcall(config.BuildAllQuestsPrefab, config, first.expansion)
assert(not success and message:find("Simulated unavailable route", 1, true))
preserved()
APR.AddRouteToCustomPathByKey = append
local required = route("required", expansion.Custom)
first.requiredRoute = "required"
local other = route("other", expansion.Custom)
other.label = required.label
choices[required.label] = "other"
APRData.test.first = 3
all()
choose(option(first.expansion))
assert(table.concat(APRCustomPath.test, ",") == table.concat({ starter.label, required.label, first.label }, ","))
assert(updates == 1 and #checked == 1 and checked[1] == "first" and APRData.test.first == 3)
assert(APRData.test.RouteChoices[selected.label] == "selected" and APRData.test.RouteChoices[first.label] == "first")
assert(APRData.test.RouteChoices[required.label] == "required", "The required variant must supersede stale choices")

-- The level-up handler and browser both publish a complete Speedrun once.
second.prefab[kind.Speedrun] = 2
second.requiredRoute = "required"
starter.autoStartOnMap = nil
APRCustomPath.test = { selected.label }
config:CheckRouteResetOnLvlUp()
assert(accept)()
assert(updates == 2 and table.concat(APRCustomPath.test, ",") == required.label .. "," .. second.label)
assert(APRData.test.RouteChoices[second.label] == "second")
APR.Level = 69
speedrun()
assert(updates == 3 and table.concat(APRCustomPath.test, ",") == old.label .. "," .. required.label .. "," .. second.label)
assert(APRData.test.old == 2 and APRData.test.selected == 8)

local env = dofile("tests/lua/route_ui_test_env.lua")
dofile("APR-Core/utils/TargetUtils.lua")
APR.stepHandlers = {}
dofile("APR-Core/features/questing/StepQuestHandlers.lua")
local ui = APR.currentStep
ui.UpdateStepButtonCooldowns, ui.UpdateStepButtonUsability = function() end, function() end
ui:PreviousNextStepButton()
APR.PlayerID, APR.QUEST_STATUS = "player", { COMPLETE = "complete" }
function APR:TrackQuest() end
function APR:UpdateQpartPartWithQuestText() return false end
function UnitLevel() return 20 end
function GetLocale() return "frFR" end
UNKNOWNOBJECT = "Entité inconnue"
function C_QuestLog.IsQuestFlaggedCompleted() return false end
function C_QuestLog.GetQuestObjectives(id) return APR.ActiveQuests[id].objectives end
local plates, units
C_NamePlate = { GetNamePlates = function() return plates end }
function UnitExists(unit) return units[unit] ~= nil end
function UnitIsPlayer() return false end
function UnitIsDeadOrGhost(unit) return units[unit].dead == true end
function UnitCreatureID(unit) return units[unit].id end
function UnitName(unit) return units[unit].name end
function GetRaidTargetIndex() end

local function render(step)
    ui:BeginContentUpdate()
    ui:Reset()
    ui:PrepareRaidIcon(step)
    local handler = step.Qpart and APR.stepHandlers.Qpart or APR.stepHandlers.QpartPart
    assert(not handler(step, true, 1))
    ui:EndContentUpdate(true)
    return ui.raidIconButton
end

-- Inspect the secure action at the point where the client consumes this click.
local function click(button, mouse, down)
    if button.scripts.PreClick then button.scripts.PreClick(button, mouse, down) end
    if button:GetAttribute("type1") == "macro" then
        return button:GetAttribute("macrotext"):match("/targetexact ([^\n]+)")
    end
end

for _, version in ipairs({ "forever", "retail" }) do
    function APR:GetGameVersion() return version end
    APRData = { player = { BonusSkips = {} }, NPCList = { [101] = "Premier", [202] = UNKNOWNOBJECT } }
    APR.ActiveQuests = {
        [10] = { objectives = { { type = "item", text = "Objets 0/3" } } },
        [20] = { objectives = { { type = "monster", text = "Deuxième 0/1" } } },
    }
    plates, units = {}, {}
    local button = render({ Qpart = { [10] = { 1 } }, RaidIcon = 101 })
    assert(click(button, "LeftButton", true) == "Premier")

    -- The pointer stays over the same pooled skull. No mouseover/nameplate event fires.
    local nextStep = { Qpart = { [10] = { 1 }, [20] = { 1 } }, RaidIcon = 202 }
    assert(render(nextStep) == button and button:IsShown() and not button:GetAttribute("type1"))
    assert(button.alpha < 1 and not APR:RememberNPCName(202, UNKNOWNOBJECT), "A loading label is not a target name")
    units.nameplate1 = { id = 999, name = "Autre" }
    units.nameplate2 = { id = 202, name = "Deuxième" }
    plates = { { unitToken = "nameplate1" }, { GetUnit = function() return "nameplate2" end } }
    assert(not click(button, "RightButton", true))
    env.setCombat(true)
    assert(not click(button, "LeftButton", true))
    env.setCombat(false)
    local refreshes = 0
    APR.event = { QueueStepRefresh = function() refreshes = refreshes + 1 end }
    assert(click(button, "LeftButton", true) == "Deuxième", "The first click must pick up the matching visible creature")
    assert(button.alpha == 1 and APRData.NPCList[202] == "Deuxième")
    assert(button:GetAttribute("apr-target-all-macro"):find("/targetexact Deuxième", 1, true))
    assert(refreshes == 1, "A newly identified mob needs a fresh objective match")
    assert(render(nextStep).questID == 20)
    APR.ActiveQuests[20].objectives[1].status = "complete"
    assert(not render(nextStep), "The resolved target must retire with its own objective")

    local partial = { QpartPart = { [10] = { 1 } }, RaidIcon = { npcID = 303, questID = 10, objectiveIndex = 1 } }
    units.nameplate1 = { id = 303, name = "Troisième" }
    assert(render(partial):GetAttribute("type1") == "macro", "Existing unitToken plates work before any click")
    assert(click(button, "LeftButton", false) == "Troisième")
    assert(refreshes == 1, "Explicit objectives need no additional render")
    units.nameplate1.name = "Nom corrigé"
    env.setCombat(true)
    assert(click(button, "LeftButton", true) == "Troisième", "Combat retains the preloaded action")
    env.setCombat(false)
    ui:ProcessPendingStepButtons()
    assert(click(button, "LeftButton", false) == "Nom corrigé", "A deferred click refresh runs after combat")
    units.nameplate1.name = "Nom actuel"
    assert(click(button, "LeftButton", true) == "Nom actuel", "The press can correct a stale name for the same ID")

    -- Never use a stale legacy field when the current unit is restricted, cleared or dead.
    local secret = {}
    function canaccessvalue(value) return not rawequal(value, secret) end
    plates = {
        { GetUnit = function() return secret end, namePlateUnitToken = "nameplate1" },
        { GetUnit = function() return nil end, unitToken = "nameplate1" },
        { IsForbidden = function() return true end, GetUnit = function() error("Forbidden plate") end },
        { unitToken = "nameplate3" },
    }
    units.nameplate3 = { id = 404, name = "Déjà mort", dead = true }
    units.nameplate1 = { id = 404, name = "Ancien" }
    render({ Qpart = { [10] = { 1 } }, RaidIcon = 404 })
    assert(not click(button, "LeftButton", false) and not APRData.NPCList[404])
    canaccessvalue = nil
end

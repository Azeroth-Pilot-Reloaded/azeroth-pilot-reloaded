local skinning = APR.RouteQuestStepList["Forever-Profession-skinning"]
local cooking = APR.RouteQuestStepList["Forever-Profession-cooking"]

-- Keep both professions in order. Train before leaving the city and let the
-- player skin the animals hunted for food before asking for any extra kills.
local ordered = {}
local cursor, rank = 1, 0
for _, step in ipairs(cooking.steps) do
    if step.LearnProfession == 3102 then
        rank = 50
    elseif step.Grind == 20 then
        rank = 125
    elseif step.Skill and step.Skill.rank == 225 then
        rank = 175
    elseif step.SkillGoal and step.SkillGoal.rank == 225 then
        rank = 200
    elseif step.BuyMerchant and step.BuyMerchant[1].itemID == 8932 then
        rank = 225
    elseif step.LootItems and step.LootItems[1].itemID == 7974 then
        rank = 250
    elseif step.Skill and step.Skill.rank == 300 then
        rank = 275
    elseif step.RouteCompleted then
        rank = 300
    end
    while skinning.steps[cursor] do
        local gather = skinning.steps[cursor]
        if gather.RouteCompleted or (gather.SkillGoal and gather.SkillGoal.rank > rank) then
            break
        end
        table.insert(ordered, gather)
        cursor = cursor + 1
    end
    table.insert(ordered, step)
end

-- A route owns its step indices and mutable objective and shopping tables.
local steps = {}
local copies = { { ordered, steps } }
for _, copy in ipairs(copies) do
    for key, value in pairs(copy[1]) do
        if type(value) == "table" then
            copy[2][key] = {}
            table.insert(copies, { value, copy[2][key] })
        else
            copy[2][key] = value
        end
    end
end
for index, step in ipairs(steps) do
    step._index = index
end

APR.RouteQuestStepList["Forever-Profession-skinning-cooking"] = {
    label = (CHARACTER_PROFESSION_SKINNING or skinning.label) .. " + " .. (PROFESSIONS_COOKING or cooking.label),
    expansion = APR.EXPANSIONS.Forever,
    gameVersion = APR.GAME_VERSIONS.Forever,
    category = APR.CATEGORIES.Professions,
    levelRange = { min = 1, max = 60 },
    mapID = 947,
    autoStartOnMap = false,
    steps = steps,
}

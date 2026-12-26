local Lib = LibStub("LibAPRNavigation-1.0")

-- Only attach a known floor when both the objective identity and its local
-- position agree. The walking provider still proves the approach to it.
function Lib.Instance:GetForeverObjectiveHeight(step, goal, npcIDs)
    local anchors = Lib.foreverQuestPoints
    if self.profile ~= "forever" or self.useTerrainNavigation == false or goal.z ~= nil
        or type(goal.x) ~= "number" or type(goal.y) ~= "number" then return end
    local low, high
    local function consider(x, y, z)
        if type(z) == "number" and (goal.x-x)^2 + (goal.y-y)^2 <= 4^2 then
            low, high = math.min(low or z, z), math.max(high or z, z)
        end
    end
    local function quest(id, kind, objectives)
        for _, row in ipairs(anchors[id] or {}) do
            if row[1] == goal.instanceID and row[2] == goal.uiMapID then
                if objectives then
                    for _, index in ipairs(objectives) do
                        if index == row[3]+1 then consider(row[4], row[5], row[6]) end
                    end
                elseif row[3] == kind then
                    consider(row[4], row[5], row[6])
                end
            end
        end
    end
    if anchors then
        for _, id in ipairs(step.PickUp or {}) do quest(id, 32) end
        for _, id in ipairs(step.Done or {}) do quest(id, 4294967295) end
        for id, indices in pairs(step.Qpart or {}) do
            if type(indices) == "table" then quest(id, nil, indices) end
        end
    end
    if npcIDs and #npcIDs > 0 and self.GetServiceLocations and self.env.mapToWorld then
        local records = self:GetServiceLocations()
        if self.objectiveNPCSource ~= records then
            local byID = {}
            for _, row in ipairs(records) do
                if row.npcID and row.z and not row.requirements then
                    local list = byID[row.npcID] or {}
                    list[#list+1], byID[row.npcID] = row, list
                end
            end
            self.objectiveNPCSource, self.objectiveNPCs = records, byID
        end
        for _, id in ipairs(npcIDs) do
            for _, row in ipairs(self.objectiveNPCs[id] or {}) do
                if row.mapID == goal.uiMapID and (not row.floor or row.floor == goal.floor) then
                    local world, x, y = self.env.mapToWorld(row.mapID, row.x/100, row.y/100)
                    if world == goal.instanceID and x and y then consider(x, y, row.z) end
                end
            end
        end
    end
    if low and high-low <= 1 then return (low+high)/2 end
end

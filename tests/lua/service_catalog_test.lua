local fixture = dofile("tests/lua/navigation_fixture.lua")
local allowed = {repair = true, auction = true, bank = true, stable = true, vendor = true,
    pet = true, trainer = true, class = true, weapon = true, inn = true, mailbox = true}
local function checkLocations(profile, records)
    local seen = {}
    for _, record in ipairs(records) do
        assert(allowed[record.service], "Unsupported service")
        assert(type(record.mapID) == "number" and record.mapID > 0)
        assert(type(record.mapName) == "string" and record.mapName ~= "" and record.mapName ~= "Unknown map")
        assert(type(record.name) == "string" and record.name ~= "")
        assert(type(record.x) == "number" and record.x >= 0 and record.x <= 100)
        assert(type(record.y) == "number" and record.y >= 0 and record.y <= 100)
        assert(record.faction == "A" or record.faction == "H" or record.faction == "B" or record.faction == "AH")
        assert(not record.sources and not record.source and not record.provenance)
        if record.npcID then assert(type(record.npcID) == "number" and record.npcID > 0) end
        if record.objectID then assert(type(record.objectID) == "number" and record.objectID > 0) end
        if record.z then assert(type(record.z) == "number") end
        if record.spellIDs then
            assert(type(record.spellIDs) == "table")
            local spells = {}
            for index, spellID in pairs(record.spellIDs) do
                assert(type(index) == "number" and index >= 1 and index <= #record.spellIDs and index % 1 == 0)
                assert(type(spellID) == "number" and spellID > 0 and spellID % 1 == 0)
                assert(not spells[spellID], "Duplicate trainer capability")
                spells[spellID] = true
            end
        end
        if record.skill then assert(type(record.skillName) == "string" and record.skillName ~= "") end
        if (record.service == "class" or record.service == "pet") then assert(type(record.class) == "string") end
        if record.service == "trainer" and profile == "retail" then
            assert(type(record.expansion) == "number" and record.expansion >= 0 and record.expansion <= 11)
            assert(type(record.expansionName) == "string" and record.expansionName ~= "")
        end
        local key = table.concat({record.service, record.npcID or record.objectID or 0, record.mapID,
            record.x, record.y, record.floor or "", record.z or "", record.faction, record.skill or 0,
            record.class or "", record.expansion or -1}, ":")
        assert(not seen[key], "Duplicate service location")
        seen[key] = true
    end
end

local function checkCurricula(records, training)
    local instructors = {}
    for _, record in ipairs(records) do
        if record.npcID then instructors[record.npcID] = true end
    end
    for npcID, curriculum in pairs(training) do
        assert(instructors[npcID], "A curriculum needs a registered location")
        for spell, minimum in pairs(curriculum) do
            assert(spell == "maxLevel" or (type(spell) == "number" and spell > 0 and spell % 1 == 0))
            assert(minimum == true or (type(minimum) == "number" and minimum > 0))
        end
    end
end

for _, profile in ipairs({"forever", "retail"}) do
    fixture.profile = profile
    fixture:Load()
    local lib = LibStub("LibAPRNavigation-1.0")
    local data = lib:New({profile = profile, environment = {}})
    local records = assert(lib.serviceLocations[profile])
    assert(data:GetProfile().name == profile and #data:GetServiceLocations() == #records)
    checkLocations(profile, records)
    local character = {class = "MAGE", level = 90, faction = "Alliance"}
    if profile == "retail" then
        local rank = 0
        data.env.getSkillLevel = function(id) assert(id == 171); return rank end
        local query = data:GetTrainingServiceQuery(471003, true)
        local instructor = {service = "trainer", npcID = 9400001, spellIDs = {471003}}
        instructor.skill, instructor.expansion = 171, 11
        assert(data:ServiceMatches(instructor, query, character) == false)
        rank = 1
        assert(data:ServiceMatches(instructor, query, character) == true)
        instructor.expansion = 10
        assert(data:ServiceMatches(instructor, query, character) == false)
        instructor.expansion, instructor.skill = 11, 164
        assert(data:ServiceMatches(instructor, query, character) == false)
        data.env.getSkillLevel = nil
    else
        checkCurricula(records, lib.foreverTraining)
        local query = data:GetTrainingServiceQuery(197)
        local instructor = {service = "weapon", npcID = 9400001, spellIDs = {197}}
        instructor.skill = 172
        assert(data:ServiceMatches(instructor, query, character) == false)
        character.class = "WARRIOR"
        assert(data:ServiceMatches(instructor, query, character) == true)
        character.class = "MAGE"
    end
end

print("Service catalogs: common coordinate, identity, readable-name, specialization, faction and duplicate contracts passed")

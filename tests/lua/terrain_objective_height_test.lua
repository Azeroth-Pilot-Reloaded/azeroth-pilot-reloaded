local lib = dofile("tests/lua/terrain_runtime_fixture.lua").load()
dofile("APR-Core/libs/LibAPRNavigation-1.0/Terrain/ForeverObjectives.lua")
local data = setmetatable({profile="forever",env={}}, lib.Instance)
lib.foreverQuestPoints = {
    [10]={{7,11,32,12,20,30},{7,11,4294967295,12,20,40},{7,11,0,12,20,60},
          {7,12,0,12,20,90},{8,11,0,12,20,90},{7,11,1,12,20,80}},
}
local goal = {instanceID=7,uiMapID=11,x=10,y=20}
local function height(step, targets) return data:GetForeverObjectiveHeight(step,goal,targets) end
assert(height({PickUp={10}})==30)
assert(height({Done={10}})==40)
assert(height({Qpart={[10]={1}}})==60)
assert(height({Qpart={[10]={2}}})==80)
assert(height({Qpart={[10]={1,2}}})==nil)
goal.x=0
assert(height({PickUp={10}})==nil)
goal.x=10
local records = {{npcID=80,mapID=11,x=50,y=50,z=40},{npcID=81,mapID=11,x=50,y=50,z=60}}
function data:GetServiceLocations() return records end
function data.env.mapToWorld(map,x,y)
    assert(map==11 and x==.5 and y==.5)
    return 7,10,20
end
assert(height({}, {80})==40)
assert(height({PickUp={10}}, {80})==nil)
assert(height({}, {90})==nil)
goal.z=5
assert(height({Done={10}})==nil)

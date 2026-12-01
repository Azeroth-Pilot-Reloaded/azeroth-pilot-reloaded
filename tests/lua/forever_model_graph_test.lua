strmatch = string.match
local base = "APR-Core/libs/LibAPRNavigation-1.0/"
dofile("APR-Core/libs/HereBeDragons/LibStub/LibStub.lua")
dofile(base .. "Core.lua")
dofile("tests/lua/manifest_fixture.lua")(base .. "Terrain/Runtime.xml", {terrainData = true})
local lib = LibStub("LibAPRNavigation-1.0")
local runtime = lib._TerrainNamespace
local mesh = {}
local pose = {}
lib.buildingCollision = {meshes={[4]=mesh}, worlds={[9]={p={pose}}}}
local vertices = {{0,0,0},{6,0,0},{0,6,0},{6,6,0}}
local indices = {{1,2,3},{3,2,4}}
local wall = {{3,-2,-1},{3,8,-1},{3,8,6}}
local wall2 = {{3,-2,-1},{3,8,6},{3,-2,6}}
local blocked, exterior = false, false
runtime.SurfaceRoute = function() return false end
runtime.Sight = function(_,x,y,z,tx,ty,tz)
    return exterior and (x<0 or tx<0) and z==0 and tz==0
end
runtime.CollisionIndices = function(_,id) return unpack(indices[id+1]) end
runtime.CollisionFace = function(_,_,id)
    local a,b,c = unpack(indices[id+1])
    return {vertices[a],vertices[b],vertices[c]}
end
runtime.VisitBuildings = function(_,x,y,z,tx,ty,tz,load,visit)
    if not load then return nil end
    for i=0,1 do
        if visit(runtime.CollisionFace(mesh,pose,i),4,1,i)==false then return false end
    end
    if blocked and (visit(wall,5,1,0)==false or visit(wall2,5,1,1)==false) then return false end
    return true
end
dofile(base .. "Terrain/ForeverCaves.lua")
local a,b={x=1,y=1,z=0},{x=5,y=5,z=0}
local function route(p,q)
    local _,path = runtime.SurfaceRoute({map=9,from=p,to=q})
    return path
end
assert(not route(a,b), "geometry alone must not register the model graph")
lib.ForeverFloorGraphs[4]={2,0}
for _,pair in ipairs({{a,b},{b,a}}) do
    local path=assert(route(pair[1],pair[2]))
    assert(#path==3 and path[2].x==3 and path[2].y==3)
    for i=2,#path do
        local p,q=path[i-1],path[i]
        assert(runtime.Sight(9,p.x,p.y,p.z,q.x,q.y,q.z,{}))
    end
end
assert(not route(a,{x=5,y=5,z=3}), "an overlying floor cannot be inferred")
blocked=true
assert(not route(a,b), "shared edges cannot walk a character through a wall")
blocked=false
local outer={x=-1,y=1,z=0}
assert(not route(outer,b), "exterior access needs terrain proof")
exterior=true
assert(route(outer,b)[1].coarseEndpoint)
local exit=assert(route(b,outer))
assert(exit[#exit].coarseEndpoint)

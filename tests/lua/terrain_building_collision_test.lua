local F=dofile("tests/lua/terrain_runtime_fixture.lua")
local root="APR-Core/libs/LibAPRNavigation-1.0/"
strmatch=string.match
dofile("APR-Core/libs/HereBeDragons/LibStub/LibStub.lua")
dofile(root.."Core.lua")
local lib=LibStub("LibAPRNavigation-1.0")
for _,name in ipairs({"Namespace","Costs","PathGrid","Buildings","Path"}) do dofile(root.."Terrain/"..name..".lua") end
local rt=lib._TerrainNamespace
dofile(root.."Terrain.lua")
local provider=F.provider(lib)
local function number(n,width)
    local s=""
    for i=1,width do s=s..string.char(n%256);n=math.floor(n/256) end
    return s
end
local function ints(width,...)
    local t={...}
    for i=1,#t do t[i]=number(t[i],width) end
    return table.concat(t)
end
C_EncodingUtil={DecodeBase64=function(s) return s end, DecompressString=function(s) return s end}
Enum={CompressionMethod={Zlib=1}}
-- A wall with an opening from y=140 to 190, at x=200. A second placement
-- turns it 90 degrees and raises it to a different storey.
local v={}
for _,y in ipairs({0,140,190,350}) do
    v[#v+1]=ints(2,0,y*32,0)..ints(2,0,y*32,320)
end
lib.buildingCollision.meshes[7]={0,0,0,2,2,
    {ints(4,0,0,0,0,350*32,320,0,4)}, {table.concat(v)},
    {ints(2,0,2,3,0,3,1,4,6,7,4,7,5)}}
local w={p={{200,0,0,1,0,0,0,1,0,0,0,1,1},{350,300,30,0,-1,0,1,0,0,0,0,1,1}},b={}}
lib.buildingCollision.worlds[900]=w
for x=0,3 do for y=0,3 do w.b[(x+256)*512+y+256]={ints(4,7,1,7,2)} end end
local function clear(x,y,z,tx,ty,tz,load) return rt.BuildingClear(900,x,y,z,tx,ty,tz,load) end
assert(clear(100,100,0,300,100,0,false)==nil,"A cold passive query defers")
assert(clear(100,100,0,300,100,0,true)==false,"A centre line crosses the solid wall")
assert(clear(100,140.2,0,300,140.2,0,true)==false,"A shoulder catches the door jamb")
assert(clear(100,140.46,0,300,140.46,0,true)==false,"Reserve the model's vertex rounding error at a jamb")
assert(clear(100,140.49,0,300,140.49,0,true)==true,"The clear opening beyond rounding remains usable")
assert(clear(100,165,0,300,165,0,true)==true,"The clear doorway stays traversable")
assert(clear(100,100,20,300,100,20,true)==true,"A different storey clears the obstruction")
assert(clear(250,260,30,250,330,30,true)==false,"Rotated elevated placement blocks")
assert(clear(185,260,30,185,330,30,true)==true,"Rotated doorway passes")
local state,result=F.finish(provider:CreatePathJob(F.point(1,1,0),F.point(4,1,0),{walkSpeed=7}),256)
assert(state=="ready" and #result.path>2,"Walk around the wall using the doorway")
local crossed=false
for i=2,#result.path do
    local a,b=result.path[i-1],result.path[i]
    if a.x<=200 and b.x>200 then
        local y=a.y+(b.y-a.y)*(200-a.x)/(b.x-a.x)
        assert(y>140 and y<190,"Returned path goes through the opening")
        crossed=true
    end
end
assert(crossed)

-- A downward-facing low ceiling and an elevated walkable platform share
-- their XY footprint. Neither placement changes the ground on another tile.
local quad=ints(2,0,0,0, 320,0,0, 320,320,0, 0,320,0)
local bounds=ints(4,0,0,0,320,320,0,0,2)
lib.buildingCollision.meshes[8]={0,0,0,2,2,{bounds},{quad},{ints(2,0,2,1,0,3,2)}}
lib.buildingCollision.meshes[9]={0,0,0,2,2,{bounds},{quad},{ints(2,0,1,2,0,2,3)}}
w.p[3]={400,400,1.4,1,0,0,0,1,0,0,0,1,1}
w.p[4]={400,400,12.25,1,0,0,0,1,0,0,0,1,1}
w.b[(3+256)*512+3+256]={ints(4,8,3,9,4)}
assert(clear(401,404,0,409,404,0,true)==false,"Headroom is insufficient under a low ceiling")
assert(clear(401,404,-3,409,404,-3,true)==true,"The same ceiling clears a lower walkway")
assert(clear(404,404,9,404,404,15,true)==false,"A vertical shortcut crosses the platform")
local refined=rt.PreviewHeight(rt.PathGrid.State(900),{x=404,y=404,z=12},function() return 12 end)
assert(refined==12.25,"An observed storey refines to the platform's physical elevation")

-- A small bevel can round just below the walkable slope limit. Its original
-- collision flag survives both the model encoder and placement rotation.
local bevel=ints(2,0,0,0, 32,0,38, 0,32,0)
local m={0,0,0,2,2,{ints(4,0,0,0,32,32,38,0,1)},{bevel},{ints(2,0,1,2)},{string.char(1)}}
lib.buildingCollision.meshes[10]=m
w.p[5]={450,450,.5,1,0,0,0,1,0,0,0,1,1}
w.b[(3+256)*512+3+256]={ints(4,10,5)}
assert(clear(449,450.25,0,452,450.25,0,true)==false,"An originally steep bevel blocks the shortcut")
assert(clear(449,452,0,452,452,0,true)==true,"The path beside the bevel stays usable")

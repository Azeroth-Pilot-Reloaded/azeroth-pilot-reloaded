-- SPDX-License-Identifier: GPL-3.0-or-later
-- The graph is shared by all placements of a client mesh. Apply the actual
-- placement before checking slope, floor height and character clearance.
local Lib = LibStub("LibAPRNavigation-1.0")
local runtime = Lib._TerrainNamespace
local work, prepare = runtime.Work, runtime.PathGrid.prepareFace
local floor, abs, min, max = math.floor, math.abs, math.min, math.max
local graphs = Lib.ForeverFloorGraphs or {}
Lib.ForeverFloorGraphs = graphs
local cache, queue, cursor = {}, {}, 1

local function lookupBlock(group, first)
    local key = group .. "/" .. first
    if cache[key] then return cache[key] end
    local mesh, graph = Lib.buildingCollision.meshes[group], graphs[group]
    local count = min(512, graph[1]-first)
    local encoded = graph[2+first/512]
    local corrections
    if encoded ~= 0 then
        corrections = C_EncodingUtil.DecompressString(C_EncodingUtil.DecodeBase64(encoded), Enum.CompressionMethod.Zlib)
        assert(corrections and #corrections == 12*count, "invalid model graph block")
    end
    local links, edges = {}, {}
    local function remember(id, side, a, b)
        if a == b then return end
        local k = min(a,b) .. "/" .. max(a,b)
        local e = edges[k]
        local slot = (id-first)*3+side
        if not e then
            edges[k] = {slot=slot, start=a, face=id}
        elseif not e.second then
            e.second = slot
            if e.start ~= a and id ~= e.face then links[slot],links[e.slot] = e.face,id end
        else
            links[e.slot],links[e.second] = nil,nil
        end
    end
    for id=first,first+count-1 do
        work()
        local a,b,c = runtime.CollisionIndices(mesh,id,true)
        remember(id,1,a,b)
        remember(id,2,b,c)
        remember(id,3,c,a)
    end
    if corrections then
        for i=0,count-1 do
            work()
            for side=0,2 do
                local at = i+1+side*4*count
                local n = corrections:byte(at)+256*(corrections:byte(at+count)+256*(
                    corrections:byte(at+2*count)+256*corrections:byte(at+3*count)))
                if n ~= 0 then
                    local zig = n-1
                    local delta = zig%2==0 and zig/2 or -(zig+1)/2
                    local peer = first+i+delta
                    assert(delta==0 or (peer>=0 and peer<graph[1]), "invalid model graph link")
                    links[i*3+side+1] = delta~=0 and peer or nil
                end
            end
        end
    end
    if queue[cursor] then cache[queue[cursor]]=nil end
    queue[cursor],cache[key] = key,links
    cursor = cursor%48+1
    return links
end

local function walkable(face)
    prepare(nil,face)
    return face.nz>0 and not face.steep
end

local function supports(f,p)
    if not walkable(f) then return false end
    local v = f[1]
    local height = v[3]-(f.nx*(p.x-v[1])+f.ny*(p.y-v[2]))/f.nz
    if abs(height-p.z) > .12 then return false end
    for i=1,3 do
        local a,b=f[i],f[i%3+1]
        if (b[1]-a[1])*(p.y-a[2])-(b[2]-a[2])*(p.x-a[1]) < -1e-6 then return false end
    end
    return true
end

local function clear(world,a,b,load)
    if a.x==b.x and a.y==b.y then return abs(a.z-b.z)<.001 end
    return runtime.VisitBuildings(world,a.x,a.y,a.z,b.x,b.y,b.z,load,function(face)
        prepare(nil,face)
        return runtime.ModelBodyClear({face},a,b)
    end)
end

local function pointKey(group,pos,id)
    return group .. "/" .. pos .. "/" .. id
end

local function anchors(world,p,load)
    local result = {}
    runtime.VisitBuildings(world,p.x,p.y,p.z,p.x,p.y,p.z,load,function(f,g,pos,id)
        if graphs[g] and supports(f,p) then
            result[#result+1]={face=f,group=g,pos=pos,id=id,key=pointKey(g,pos,id)}
        end
    end)
    return result
end

-- Intersect collinear 3-D boundary edges, including a short edge meeting
-- part of a longer one at a WMO group or placement seam.
local function sharedPoint(a,b,c,d)
    local x,y,z=b[1]-a[1],b[2]-a[2],b[3]-a[3]
    local squared=x*x+y*y+z*z
    if squared<1e-8 then return end
    local function parameter(v)
        local dx,dy,dz=v[1]-a[1],v[2]-a[2],v[3]-a[3]
        local t=(dx*x+dy*y+dz*z)/squared
        if (dx-t*x)^2+(dy-t*y)^2+(dz-t*z)^2 <= 1e-8 then return t end
    end
    local u,v=parameter(c),parameter(d)
    if not u or not v or u<=v then return end
    local lo,hi=max(0,v),min(1,u)
    if (hi-lo)*math.sqrt(squared)<.02 then return end
    local t=(lo+hi)*.5
    return {x=a[1]+t*x,y=a[2]+t*y,z=a[3]+t*z}
end

-- A WMO doorway can end inside the neighbouring group's floor triangle.
-- Clip the edge against that triangle and its floor plane; a vertical
-- separation or a gap leaves no interval to walk through.
local function overlappingFloor(a,b,f)
    local lo,hi=0,1
    local function clip(u,v)
        if u<0 and v<0 then return false end
        if u<0 then lo=max(lo,u/(u-v)) elseif v<0 then hi=min(hi,u/(u-v)) end
        return lo<hi
    end
    for j=1,3 do
        local p,q=f[j],f[j%3+1]
        local x,y=q[1]-p[1],q[2]-p[2]
        if not clip(x*(a[2]-p[2])-y*(a[1]-p[1]),x*(b[2]-p[2])-y*(b[1]-p[1])) then return end
    end
    local function gap(v)
        return v[3]-f[1][3]+(f.nx*(v[1]-f[1][1])+f.ny*(v[2]-f[1][2]))/f.nz
    end
    local u,v=gap(a),gap(b)
    if not clip(.04-u,.04-v) or not clip(.04+u,.04+v) then return end
    if (hi-lo)*math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2)<.02 then return end
    local t=(lo+hi)*.5
    return {x=a[1]+t*(b[1]-a[1]),y=a[2]+t*(b[2]-a[2]),z=a[3]+t*(b[3]-a[3])}
end

local function distance(a,b)
    return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)
end

local function find(world,from,to,starts,goals,seams)
    local scene=Lib.buildingCollision
    local map=scene.worlds[world]
    local heap, cost, targets = {}, {}, {}
    for _,goal in ipairs(goals) do targets[goal.key]=true end
    for _,s in ipairs(starts) do
        s.point=from
        cost[s.key]=0
        runtime.PushTerrainNode(heap,s,0,distance(from,to))
    end
    while #heap>0 do
        work()
        local node,score=runtime.PopTerrainNode(heap)
        if score==cost[node.state or node.key] then
            if targets[node.key] and clear(world,node.point,to,true) then
                local reverse={to}
                while node do
                    if distance(node.point,reverse[#reverse])>1e-7 then reverse[#reverse+1]=node.point end
                    node=node.parent
                end
                local path={}
                for i=#reverse,1,-1 do path[#path+1]=reverse[i] end
                if #path==1 then path[2]=to end
                return path
            end
            local function offer(face,g,pos,id,point)
                local k=pointKey(g,pos,id)
                -- A prop may divide one floor triangle. In the full search
                -- keep distinct arrivals so a blocked chord cannot discard
                -- a valid approach from another edge.
                local state=seams and k..("/%.9f/%.9f/%.9f"):format(point.x,point.y,point.z) or k
                local price=score+distance(node.point,point)
                if cost[state] and cost[state]<=price then return end
                if not clear(world,node.point,point,true) then return end
                cost[state]=price
                local nextNode={face=face,group=g,pos=pos,id=id,key=k,state=state,point=point,parent=node}
                runtime.PushTerrainNode(heap,nextNode,price,price+distance(point,to))
            end
            local links=lookupBlock(node.group,floor(node.id/512)*512)
            for side=1,3 do
                local peer=links[(node.id%512)*3+side]
                local a,b=node.face[side],node.face[side%3+1]
                local connected
                if peer then
                    local f=runtime.CollisionFace(scene.meshes[node.group],map.p[node.pos],peer,true)
                    if walkable(f) then
                        connected=true
                        offer(f,node.group,node.pos,peer,{x=(a[1]+b[1])*.5,y=(a[2]+b[2])*.5,z=(a[3]+b[3])*.5})
                    end
                end
                if seams and not connected then
                    runtime.VisitBuildings(world,a[1],a[2],a[3],b[1],b[2],b[3],true,function(f,g,pos,id)
                        if graphs[g] and (pos~=node.pos or g~=node.group or id~=node.id) and walkable(f) then
                            local crossing=overlappingFloor(a,b,f)
                            if crossing then offer(f,g,pos,id,crossing); return end
                            for j=1,3 do
                                local p=sharedPoint(a,b,f[j],f[j%3+1])
                                if p then offer(f,g,pos,id,p) end
                            end
                        end
                    end)
                end
            end
        end
    end
end

local function active(world)
    return next(graphs) and Lib.buildingCollision and Lib.buildingCollision.worlds[world]
end

local previousRoute, previousSight=runtime.SurfaceRoute,runtime.Sight
local function connectors(world,outside,inside,departing)
    local placements,found={},{}
    for _,s in ipairs(inside) do placements[s.pos]=true end
    local x,y,z=outside.x,outside.y,outside.z
    -- The existing terrain reader certifies the outdoor approach. Only join
    -- a floor of the same installed placement near the exterior endpoint.
    runtime.VisitBuildings(world,x-12,y-12,z-6,x+12,y+12,z+6,true,function(f,g,pos,id)
        if not placements[pos] or not graphs[g] or not walkable(f) then return end
        local best,span
        for i=1,3 do
            local a,b=f[i],f[i%3+1]
            local dx,dy=b[1]-a[1],b[2]-a[2]
            local len=dx*dx+dy*dy
            if len>0 then
                local t=max(0,min(1,((x-a[1])*dx+(y-a[2])*dy)/len))
                local p={x=a[1]+t*dx,y=a[2]+t*dy,z=a[3]+t*(b[3]-a[3])}
                local d=distance(outside,p)
                if d<=12 and (not span or d<span) then best,span=p,d end
            end
        end
        if best and span>.001 then
            local a,b=outside,best
            if not departing then a,b=b,a end
            if previousSight(world,a.x,a.y,a.z,b.x,b.y,b.z,{})==true and clear(world,a,b,true) then
                found[#found+1]={face=f,group=g,pos=pos,id=id,key=pointKey(g,pos,id),landing=best,span=span}
            end
        end
    end)
    table.sort(found,function(a,b) return a.span<b.span end)
    return found
end

local function modelRoute(world,from,to,starts,goals)
    return find(world,from,to,starts,goals,false) or find(world,from,to,starts,goals,true)
end

function runtime.SurfaceRoute(request,...)
    local handled,path,reason,detail=previousRoute(request,...)
    local world,from,to=request.map,request.from,request.to
    if path or not active(world) or not from.z or not to.z then return handled,path,reason,detail end
    local starts=anchors(world,from,true)
    local goals=anchors(world,to,true)
    if #starts>0 and #goals>0 then
        local route=modelRoute(world,from,to,starts,goals)
        if route then return true,route end
    elseif #starts>0 or #goals>0 then
        local departing=#starts==0
        local outside=departing and from or to
        local candidates=connectors(world,outside,departing and goals or starts,departing)
        for _,c in ipairs(candidates) do
            local endpoint={x=outside.x,y=outside.y,z=outside.z,coarseEndpoint=true}
            if departing then
                local route=modelRoute(world,c.landing,to,{c},goals)
                if route then table.insert(route,1,endpoint); return true,route end
            else
                local route=modelRoute(world,from,c.landing,starts,{c})
                if route then route[#route+1]=endpoint; return true,route end
            end
        end
    end
    return handled,path,reason,detail
end

function runtime.Sight(world,x,y,z,tx,ty,tz,ctx,ceiling,unbranched,...)
    if active(world) and z and tz and not ceiling and not unbranched and not (ctx and ctx.outdoorOnly) then
        local a,b={x=x,y=y,z=z},{x=tx,y=ty,z=tz}
        for _,s in ipairs(anchors(world,a,ctx~=nil)) do
            if supports(s.face,b) and clear(world,a,b,ctx~=nil)==true then return true end
        end
    end
    return previousSight(world,x,y,z,tx,ty,tz,ctx,ceiling,unbranched,...)
end

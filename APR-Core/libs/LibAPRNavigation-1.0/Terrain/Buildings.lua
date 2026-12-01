-- SPDX-License-Identifier: GPL-3.0-or-later
-- Optional Retail WMO collision. Meshes use model coordinates in 1/32 yard units.
local Lib = LibStub("LibAPRNavigation-1.0")
local runtime = Lib._TerrainNamespace
local work, floor, abs = runtime.Work, math.floor, math.abs
local min, max = math.min, math.max
local modelRounding = math.sqrt(3)/64
local cache, queue, cursor = {}, {}, 1

local function block(parts, index, load)
    local encoded = parts[floor(index / 512) + 1]
    local bytes = cache[encoded]
    if not bytes and load then
        work()
        bytes = C_EncodingUtil.DecompressString(C_EncodingUtil.DecodeBase64(encoded), Enum.CompressionMethod.Zlib)
        assert(bytes and #bytes <= 16384, "invalid building collision block")
        local previous = queue[cursor]
        if previous then cache[previous] = nil end
        queue[cursor],cache[encoded] = encoded,bytes
        cursor = cursor % 192 + 1
    end
    return bytes
end

local function uint(s, at, width)
    local a,b,c,d=s:byte(at,at+width-1)
    if width==2 then return a+b*256 end
    return a+256*(b+256*(c+256*d))
end

local function vertex(mesh,p,index,load)
    local bytes=block(mesh[7],index,load)
    if not bytes then return end
    local w=mesh[4]
    local at=(index%512)*3*w+1
    local x=(mesh[1]+uint(bytes,at,w))/32
    local y=(mesh[2]+uint(bytes,at+w,w))/32
    local z=(mesh[3]+uint(bytes,at+2*w,w))/32
    return {p[1]+p[4]*x+p[5]*y+p[6]*z,p[2]+p[7]*x+p[8]*y+p[9]*z,p[3]+p[10]*x+p[11]*y+p[12]*z}
end

function runtime.CollisionIndices(mesh, id, load)
    local tris = block(mesh[8], id, load)
    if not tris then return end
    local width = mesh[5]
    local at = (id % 512) * 3 * width + 1
    return uint(tris, at, width), uint(tris, at + width, width), uint(tris, at + 2 * width, width)
end

function runtime.CollisionFace(mesh, p, id, load)
    local a,b,c = runtime.CollisionIndices(mesh, id, load)
    if not a then return end
    local f = {rounding=p[13]*modelRounding}
    f[1],f[2],f[3] = vertex(mesh,p,a,load), vertex(mesh,p,b,load), vertex(mesh,p,c,load)
    if not f[1] or not f[2] or not f[3] then return end
    if mesh[9] and abs(p[10])+abs(p[11]) < 1e-10*p[13] then
        -- Yaw and uniform scale preserve slope. Keep the
        -- client's slope decision even on small bevel faces.
        local flags=mesh[9][floor(id/512)+1]
        if type(flags)=="number" then f.sourceSteep=flags==1
        else
            local mask=block(mesh[9],id,load)
            if not mask then return nil end
            f.sourceSteep=floor(mask:byte(floor(id%512/8)+1)/2^(id%8))%2==1
        end
    elseif mesh[9] then f.tilted=true end
    return f
end

local function visitGroup(mesh,p,a,b,load,visit,group,pos)
    -- Inverse of the uniformly scaled rotation. A two-yard halo covers the
    -- player's head and shoulders even on rotated and scaled placements.
    local s2=p[13]*p[13]
    local lo,hi={},{}
    for i=1,3 do
        local function inverse(q)
            return ((q[1]-p[1])*p[i+3]+(q[2]-p[2])*p[i+6]+(q[3]-p[3])*p[i+9])/s2
        end
        local u,v=inverse(a),inverse(b)
        local padding=2/p[13]
        lo[i],hi[i]=(min(u,v)-padding)*32-mesh[i],(max(u,v)+padding)*32-mesh[i]
    end
    local stack={0}
    while #stack>0 do
        work()
        local node=stack[#stack]
        stack[#stack]=nil
        local bytes=block(mesh[6],node,load)
        if not bytes then return nil end
        local at=node%512*32+1
        if uint(bytes,at,4)<=hi[1] and uint(bytes,at+12,4)>=lo[1]
            and uint(bytes,at+4,4)<=hi[2] and uint(bytes,at+16,4)>=lo[2]
            and uint(bytes,at+8,4)<=hi[3] and uint(bytes,at+20,4)>=lo[3] then
            local first,count=uint(bytes,at+24,4),uint(bytes,at+28,4)
            if count==0 then
                stack[#stack+1]=first
                stack[#stack+1]=node+1
            else
                for id=first,first+count-1 do
                    work()
                    local f=runtime.CollisionFace(mesh,p,id,load)
                    if not f then return nil end
                    if visit(f,group,pos,id)==false then return false end
                end
            end
        end
    end
    return true
end

-- A bucket includes the clearance halo, so the centre line suffices to find
-- all candidates. Walk crossed buckets instead of scanning a diagonal's box.
function runtime.VisitBuildings(world,x,y,z,tx,ty,tz,load,visit,override)
    local scene=Lib.buildingCollision
    local map=override or scene and scene.worlds[world]
    if not map then return true end
    local a,b={x,y,z},{tx,ty,tz}
    local ix,iy,ex,ey=floor(x/128),floor(y/128),floor(tx/128),floor(ty/128)
    -- WDT's 64 x 64 tile grid fits inside these 128-yard buckets, including
    -- the collision halo. Out-of-map endpoints cannot supply a walking proof.
    if min(ix,iy,ex,ey)<-135 or max(ix,iy,ex,ey)>134 then return nil end
    local dx,dy=tx-x,ty-y
    local sx,sy=dx>=0 and 1 or -1,dy>=0 and 1 or -1
    local ux,uy=dx~=0 and 128/abs(dx) or math.huge,dy~=0 and 128/abs(dy) or math.huge
    local nx=dx~=0 and ((ix+(sx>0 and 1 or 0))*128-x)/dx or math.huge
    local ny=dy~=0 and ((iy+(sy>0 and 1 or 0))*128-y)/dy or math.huge
    local seen={}
    while true do
        work()
        local parts=map.b[(ix+256)*512+iy+256]
        for i=1,parts and #parts or 0 do
            local bytes=block(parts,(i-1)*512,load)
            if not bytes then return nil end
            for at=1,#bytes,8 do
                work()
                local group,pos=uint(bytes,at,4),uint(bytes,at+4,4)
                local key=pos*4294967296+group
                if not seen[key] then
                    if not scene.meshes[group] then return nil end
                    seen[key]=true
                    local ok=visitGroup(scene.meshes[group],map.p[pos],a,b,load,visit,group,pos)
                    if ok~=true then return ok end
                end
            end
        end
        if ix==ex and iy==ey then return true end
        if ix~=ex and (iy==ey or nx<ny) then ix,nx=ix+sx,nx+ux
        else iy,ny=iy+sy,ny+uy end
    end
end

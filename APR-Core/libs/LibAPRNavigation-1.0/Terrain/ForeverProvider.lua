-- SPDX-License-Identifier: GPL-3.0-or-later
local Lib = LibStub("LibAPRNavigation-1.0")
local Runtime = Lib._TerrainNamespace
local Engine = Lib.ForeverNavigation
if not Runtime or not Engine then return end

local Base = { engine = Engine }
Runtime.Base = Base

local worlds = { [0] = true, [1] = true, [2991] = true }

local function CurrentBuild()
    if not GetBuildInfo then return end
    local version, number, _, interface = GetBuildInfo()
    interface = tonumber(interface)
    if not interface or interface < 16000 or interface >= 17000 or type(version) ~= "string"
        or (type(number) ~= "string" and type(number) ~= "number") then return end
    return version .. "." .. tostring(number)
end

function Base.Covers(world)
    return worlds[world] == true
end

function Base.Selected(owner)
    return owner.profile == "forever"
end

function Lib:GetForeverNavigationStatus(world)
    local covered = Base.Covers(world)
    return {
        build = CurrentBuild(),
        provider = covered and "forever_base" or "uncovered",
        covered = covered,
        loaded = covered and Engine.HasMap(world),
    }
end

function Base.Cell(point)
    local data = Engine.Data
    local st = data and data.State(point.instanceID)
    if not st then return end
    return data.Locate(st, math.floor((point.x - st.x0) / st.unit), math.floor((point.y - st.y0) / st.unit))
end

function Base.CorridorHeight(point, step, checkpoint)
    if not (step and step.kind == "walk" and step.path and step.path.foreverBase) then return end
    local cursor = step.pathCursor or 2
    local height
    for i = cursor - 1, cursor + 1 do
        local anchor = step.path[i]
        if anchor and (point.x - anchor.x)^2 + (point.y - anchor.y)^2 <= 20^2 then
            local z = Engine.Height(point.instanceID, point, anchor, checkpoint)
            if z and height and math.abs(z - height) > 0.1 then return end
            height = z or height
        end
    end
    return height
end

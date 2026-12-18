local plastic = include("fast_build/plastic.lua")
local construction = {}
construction.Modes = { "wall", "floor", "stairs" }
construction.Names = { wall = "Murs", floor = "Sols", stairs = "Escaliers" }

function construction.StairParts(size)
    local count = math.ceil(size.z / 16)
    local run, rise = size.x / count, size.z / count
    local parts = {}
    for step = 1, count do
        parts[#parts + 1] = {
            kind = "tread", pos = Vector((step - 0.5) * run, 0, step * rise - plastic.Thickness / 2),
            ang = Angle(0, 0, 90), size = Vector(run, plastic.Thickness, size.y)
        }
        parts[#parts + 1] = {
            kind = "riser", pos = Vector((step - 1) * run + plastic.Thickness / 2, 0, (step - 0.5) * rise),
            ang = Angle(0, 90, 0), size = Vector(size.y, plastic.Thickness, rise)
        }
    end
    return parts, count
end

function construction.ValidStairs(size)
    if not isvector(size) then return false end
    if size.x ~= size.x or size.y ~= size.y or size.z ~= size.z then return false end
    if size.x < 4 or size.x > 4096 or size.y < 4 or size.y > 4096 or size.z < 8 or size.z > 1024 then return false end
    return size.x / math.ceil(size.z / 16) >= 4
end

function construction.Build(mode, a, b)
    if mode == "floor" then
        local width, depth = math.abs(b.x - a.x), math.abs(b.y - a.y)
        if width < 4 or depth < 4 or width > 4096 or depth > 4096 then return end
        return {
            mode = mode, class = "fast_build_wall",
            pos = Vector((a.x + b.x) / 2, (a.y + b.y) / 2, a.z - plastic.Thickness / 2),
            ang = Angle(0, 0, 90), size = Vector(width, plastic.Thickness, depth),
            pointB = Vector(b.x, b.y, a.z)
        }
    end
    local delta = Vector(b.x - a.x, b.y - a.y, 0)
    local width, height = delta:Length(), math.abs(b.z - a.z)
    if mode == "stairs" then
        local low, high = a, b
        if a.z > b.z then low, high = b, a end
        local dx, dy = high.x - low.x, high.y - low.y
        local run, stairWidth, pos, yaw
        -- A/B are opposite footprint corners, not the centres of two ends.
        -- The longer footprint side is the direction of ascent.
        if math.abs(dx) >= math.abs(dy) then
            run, stairWidth = math.abs(dx), math.abs(dy)
            pos = Vector(low.x, (low.y + high.y) / 2, low.z)
            yaw = dx >= 0 and 0 or 180
        else
            run, stairWidth = math.abs(dy), math.abs(dx)
            pos = Vector((low.x + high.x) / 2, low.y, low.z)
            yaw = dy >= 0 and 90 or -90
        end
        local size = Vector(run, stairWidth, height)
        if not construction.ValidStairs(size) then return end
        local parts, count = construction.StairParts(size)
        return {
            mode = mode, class = "fast_build_stairs", pos = pos,
            ang = Angle(0, yaw, 0), size = size,
            parts = parts, count = count, pointB = b
        }
    end
    if width < 4 or width > 4096 or height < 8 or height > 8192 then return end
    return {
        mode = "wall", class = "fast_build_wall",
        pos = Vector((a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2),
        ang = Angle(0, delta:Angle().y, 0), size = Vector(width, plastic.Thickness, height), pointB = b
    }
end

return construction

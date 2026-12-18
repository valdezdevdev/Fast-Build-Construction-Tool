local alignment = {}

-- Keep the current directed axis until the aim clearly crosses into the next
-- sector. The extra six degrees prevent chatter around a 22.5-degree boundary.
function alignment.Select45(a, b, previous)
    local delta = Vector(b.x - a.x, b.y - a.y, 0)
    local yaw = delta:Angle().y
    if previous and previous >= 0 then
        if delta:Length() < 4 or math.abs(math.AngleDifference(yaw, previous)) <= 28.5 then return previous end
    end
    return (math.Round(yaw / 45) * 45) % 360
end

-- Choose a 45-degree wall plane, then intersect the crosshair ray with it.
-- Changing depth instead of moving sideways keeps the visible B on the crosshair.
function alignment.Aim45(a, b, origin, direction, maxReach, target)
    local delta = Vector(b.x - a.x, b.y - a.y, 0)
    local length = delta:Length()
    if length < 0.001 then return end
    target = target or alignment.Select45(a, b)
    local axis = Angle(0, target, 0):Forward()
    local normal = Vector(-axis.y, axis.x, 0)
    local denominator = direction:Dot(normal)
    local numerator = (a - origin):Dot(normal)
    local point
    if math.abs(denominator) < 0.0001 then
        -- A ray already inside the plane can use the requested distance.
        local distance = (b - origin):Length()
        if math.abs(numerator) < 0.0001 and distance >= 4 and distance <= maxReach then point = b end
    else
        local distance = numerator / denominator
        -- Avoid endpoints inside the camera and intersections on the opposite
        -- side of A. Fit the selected axis instead of trying an unrelated one.
        if distance >= 4 and distance <= maxReach then point = origin + direction * distance end
    end
    if point and (point - a):Dot(axis) >= 4 then
        local width = Vector(point.x - a.x, point.y - a.y, 0):Length()
        local height = math.abs(point.z - a.z)
        if width <= 4096 and height >= 8 and height <= 8192 then return point end
    end
end

-- When no ray/45-degree intersection fits before the obstacle, keep the angle
-- and fit a nearby endpoint on the visible side of the contacted surfaces.
function alignment.Contact45(a, b, contact, tracePoint, origin, target)
    local delta = Vector(b.x - a.x, b.y - a.y, 0)
    if delta:Length() < 4 then return end
    target = target or alignment.Select45(a, b)

    local function clip(point, hit)
        if not hit or not hit.Hit then return point end
        if not hit.HitNormal then return end
        local from = (a - hit.HitPos):Dot(hit.HitNormal)
        local to = (point - hit.HitPos):Dot(hit.HitNormal)
        if to >= -0.001 then return point end
        if from < -0.001 then return end
        -- Interpolate along A->B, retaining the selected 45-degree direction.
        return a + (point - a) * (math.max(from, 0) / (from - to))
    end

    local function largeEnough(point)
        if not point then return false end
        if origin and origin:DistToSqr(point) < 16 then return false end
        local horizontal = Vector(point.x - a.x, point.y - a.y, 0):Length()
        return horizontal >= 4 and horizontal <= 4096 and math.abs(point.z - a.z) >= 8 and math.abs(point.z - a.z) <= 8192
    end

    local axis = Angle(0, target, 0):Forward()
    local along = delta:Dot(axis)
    if along >= 4 then
        local point = a + axis * along
        point.z = b.z
        point = clip(point, contact)
        -- Check visibility against actual geometry, not only the first plane.
        for attempt = 1, 3 do
            if not largeEnough(point) then break end
            local hit = tracePoint(point)
            if hit.StartSolid or hit.AllSolid then break end
            if not hit.Hit or hit.HitPos:DistToSqr(point) <= 0.01 then return point end
            local clipped = clip(point, hit)
            if not clipped or clipped:DistToSqr(point) < 0.000001 then break end
            point = clipped
        end
    end
end

return alignment

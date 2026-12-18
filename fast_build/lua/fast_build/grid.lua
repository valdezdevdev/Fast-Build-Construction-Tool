-- Same local-space grid on the preview and both sides of the finished wall.
-- Keeping one physics body lets large walls remain practical to move and undo.
return function(pos, ang, size, color)
    local half = size * 0.5
    local function line(x1, y, z1, x2, z2)
        local a = LocalToWorld(Vector(x1, y, z1), angle_zero, pos, ang)
        local b = LocalToWorld(Vector(x2, y, z2), angle_zero, pos, ang)
        render.DrawLine(a, b, color, false)
    end
    for side = -1, 1, 2 do
        local y = side * (half.y + 0.08)
        for x = -half.x + 16, half.x - 0.01, 16 do
            line(x, y, -half.z, x, half.z)
        end
        for z = -half.z + 16, half.z - 0.01, 16 do
            line(-half.x, y, z, half.x, z)
        end
    end
end

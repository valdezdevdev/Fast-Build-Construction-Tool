if not CLIENT then return end

local construction = include("fast_build/construction.lua")
local plastic = include("fast_build/plastic.lua")
local renderer = include("fast_build/render.lua")
local preview = {}
local models = {}
local frame, cached
local activeKey = "FastBuildHasPointA"
local maxReach = 16384

local palette = {
    accent = Color(105, 224, 199),
    invalid = Color(248, 126, 118),
    text = Color(237, 244, 249),
    muted = Color(156, 173, 189),
    panel = Color(13, 20, 29, 238)
}

surface.CreateFont("FastBuild.Title", { font = "Segoe UI", size = 20, weight = 800, antialias = true })
surface.CreateFont("FastBuild.Text", { font = "Segoe UI", size = 14, weight = 600, antialias = true })
surface.CreateFont("FastBuild.Small", { font = "Segoe UI", size = 12, weight = 500, antialias = true })
surface.CreateFont("FastBuild.Screen", { font = "Segoe UI", size = 34, weight = 800, antialias = true })

local function tint(color, alpha)
    return Color(color.r, color.g, color.b, alpha)
end

local function physgunColor(ply)
    if not IsValid(ply) then return palette.accent end
    local color = ply:GetWeaponColor()
    return Color(math.Clamp(color.x, 0, 1) * 255, math.Clamp(color.y, 0, 1) * 255, math.Clamp(color.z, 0, 1) * 255)
end

local function cleanup()
    for _, model in pairs(models) do
        if IsValid(model) then model:Remove() end
    end
    models = {}
    cached, frame = nil, nil
end

-- Release ghosts from an earlier include before replacing their hooks.
hook.Run("FastBuildReleasePreview")
hook.Add("FastBuildReleasePreview", "FastBuildGhosts", cleanup)
hook.Add("PreCleanupMap", "FastBuildGhosts", cleanup)
hook.Add("ShutDown", "FastBuildGhosts", cleanup)

local function state()
    local current = FrameNumber()
    if frame == current then return cached end
    frame = current
    local ply = LocalPlayer()
    local weapon = IsValid(ply) and ply:GetActiveWeapon()
    if not IsValid(weapon) or weapon:GetClass() ~= "gmod_tool" or weapon:GetMode() ~= "fast_build" then
        if next(models) then cleanup() end
        cached = nil
        return
    end
    local tool = weapon:GetToolObject("fast_build")
    if not tool then cached = nil return end
    local result = { ply = ply, tool = tool, mode = tool:GetBuildMode(), active = weapon:GetNWBool(activeKey), rulers = {} }
    if result.active then
        result.a = tool:GetPointA()
        result.b, result.canPlace, result.reason = tool:GetPointB()
        if result.b then result.build = tool:GetConstruction(result.a, result.b) end
        result.valid = result.canPlace and result.build and ply:GetShootPos():DistToSqr(result.a) <= maxReach * maxReach
    end
    result.accent = physgunColor(ply)
    result.color = result.active and not result.valid and palette.invalid or result.accent
    cached = result
    return result
end

local function ghost(kind, size)
    local model = models[kind]
    if not IsValid(model) then
        model = ClientsideModel(plastic.Model, RENDERGROUP_TRANSLUCENT)
        if not IsValid(model) then return end
        model:SetNoDraw(true)
        model:DrawShadow(false)
        model:SetRenderMode(RENDERMODE_TRANSALPHA)
        models[kind] = model
    end
    if model.FastBuildSize ~= size then
        renderer.Resize(model, size, "preview_" .. kind)
        model.FastBuildSize = Vector(size.x, size.y, size.z)
    end
    return model
end

local function world(localPos, pos, ang)
    return LocalToWorld(localPos, angle_zero, pos, ang)
end

local function drawCorners(pos, ang, size, color)
    local half = size * 0.5
    local lengths = Vector(math.min(12, half.x * 0.45), math.min(12, half.y * 0.45), math.min(12, half.z * 0.45))
    for x = -1, 1, 2 do
        for y = -1, 1, 2 do
            for z = -1, 1, 2 do
                local corner = Vector(x * half.x, y * half.y, z * half.z)
                local point = world(corner, pos, ang)
                render.DrawLine(point, world(corner - Vector(x * lengths.x, 0, 0), pos, ang), color, false)
                render.DrawLine(point, world(corner - Vector(0, y * lengths.y, 0), pos, ang), color, false)
                render.DrawLine(point, world(corner - Vector(0, 0, z * lengths.z), pos, ang), color, false)
            end
        end
    end
end

local function ruler(result, from, to, tick, amount)
    local color = tint(result.color, 145)
    render.DrawLine(from, to, color, false)
    render.DrawLine(from - tick, from + tick, color, false)
    render.DrawLine(to - tick, to + tick, color, false)
    if amount >= 24 then
        result.rulers[#result.rulers + 1] = { pos = (from + to) * 0.5, text = string.format("%.1f u", amount) }
    end
end

local function drawRulers(result)
    result.rulers = {}
    local build = result.build
    if not build then return end
    local size, pos, ang = build.size, build.pos, build.ang
    local function point(x, y, z) return world(Vector(x, y, z), pos, ang) end
    if build.mode == "stairs" then
        local side = -size.y / 2 - 9
        ruler(result, point(0, side, 0), point(size.x, side, 0), ang:Up() * 3, size.x)
        ruler(result, point(size.x + 9, -size.y / 2, size.z), point(size.x + 9, size.y / 2, size.z), ang:Forward() * 3, size.y)
        ruler(result, point(size.x + 9, side, 0), point(size.x + 9, side, size.z), ang:Forward() * 3, size.z)
    else
        local x, z = size.x / 2, size.z / 2
        ruler(result, point(-x, 0, -z - 9), point(x, 0, -z - 9), ang:Up() * 3, size.x)
        ruler(result, point(x + 9, 0, -z), point(x + 9, 0, z), ang:Forward() * 3, size.z)
    end
end

function preview.DrawWorld(depth, skybox)
    if depth or skybox then return end
    local result = state()
    if not result or not result.active then return end
    result.rulers = {}
    local color, build = result.color, result.build
    render.SetColorMaterial()
    render.DrawSphere(result.a, 1.5, 10, 10, tint(result.accent, 230))
    if not result.b then return end
    local endpoint = build and build.pointB or result.b
    local function drawPart(kind, pos, ang, size)
        if result.valid then
            local model = ghost(kind, size)
            if model then
                model:SetPos(pos)
                model:SetAngles(ang)
                model:SetupBones()
                render.SetColorModulation(color.r / 255, color.g / 255, color.b / 255)
                render.SetBlend(0.28)
                model:DrawModel()
                render.SetBlend(1)
                render.SetColorModulation(1, 1, 1)
            end
        else
            render.SetColorMaterial()
            render.DrawBox(pos, ang, -size * 0.5, size * 0.5, tint(color, 24))
        end
        render.SetColorMaterial()
        render.DrawWireframeBox(pos, ang, -size * 0.5, size * 0.5, tint(color, kind == "riser" and 55 or 110), not result.valid)
    end
    -- Ghost opacity does not affect the contours or the surrounding game world.
    if build and build.parts then
        for _, part in ipairs(build.parts) do
            local pos, ang = LocalToWorld(part.pos, part.ang, build.pos, build.ang)
            drawPart(part.kind, pos, ang, part.size)
        end
    elseif build then
        drawPart("panel", build.pos, build.ang, build.size)
    else
        local delta = Vector(result.b.x - result.a.x, result.b.y - result.a.y, 0)
        drawPart("panel", (result.a + result.b) * 0.5, Angle(0, delta:Angle().y, 0), Vector(delta:Length(), plastic.Thickness, math.abs(result.b.z - result.a.z)))
    end
    render.SetBlend(1)
    render.SetColorModulation(1, 1, 1)
    render.SetColorMaterial()
    if build then
        local boundsPos, boundsSize = build.pos, build.size
        if build.mode == "stairs" then boundsPos = world(Vector(build.size.x / 2, 0, build.size.z / 2), build.pos, build.ang) end
        drawCorners(boundsPos, build.ang, boundsSize, tint(color, 225))
        drawRulers(result)
    else
        local delta = Vector(result.b.x - result.a.x, result.b.y - result.a.y, 0)
        drawCorners((result.a + result.b) * 0.5, Angle(0, delta:Angle().y, 0), Vector(delta:Length(), plastic.Thickness, math.abs(result.b.z - result.a.z)), tint(color, 225))
    end
    render.DrawSphere(endpoint, 1.5, 10, 10, tint(color, 230))
end

local function text(value, font, x, y, color, align)
    draw.SimpleText(value, font, x, y, color or palette.text, align or TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
end

local function pill(value, x, y, color)
    surface.SetFont("FastBuild.Small")
    local width = surface.GetTextSize(value) + 16
    draw.RoundedBox(4, x - width / 2, y - 10, width, 20, Color(13, 20, 29, 220))
    text(value, "FastBuild.Small", x, y - 7, color, TEXT_ALIGN_CENTER)
end

local function marker(point, letter, color)
    local screen = point:ToScreen()
    if not screen.visible then return end
    if screen.x < 6 or screen.x > ScrW() - 6 or screen.y < 6 or screen.y > ScrH() - 6 then return end
    surface.DrawCircle(screen.x, screen.y, 3, color)
    local x = math.Clamp(screen.x + 11, 6, ScrW() - 30)
    local y = math.Clamp(screen.y - 23, 6, ScrH() - 28)
    draw.RoundedBox(4, x, y, 22, 21, Color(13, 20, 29, 232))
    text(letter, "FastBuild.Text", x + 11, y + 2, color, TEXT_ALIGN_CENTER)
end

function preview.DrawHUD()
    local result = state()
    if not result or not result.active then return end
    local color = result.color
    local build = result.build
    marker(result.a, "A", result.accent)
    if result.b then marker(build and build.pointB or result.b, "B", color) end
    for _, measure in ipairs(result.rulers) do
        local screen = measure.pos:ToScreen()
        if screen.visible and screen.x > 40 and screen.x < ScrW() - 40 and screen.y > 30 and screen.y < ScrH() - 30 then
            pill(measure.text, screen.x, screen.y, color)
        end
    end
end

function preview.DrawToolScreen(tool, width, height)
    draw.RoundedBox(0, 0, 0, width, height, palette.panel)
    text("FAST BUILD", "FastBuild.Title", width / 2, 28, palette.accent, TEXT_ALIGN_CENTER)
    text(construction.Names[tool:GetBuildMode()], "FastBuild.Screen", width / 2, height / 2 - 22, palette.text, TEXT_ALIGN_CENTER)
    text("R  /  CHANGER DE TYPE", "FastBuild.Small", width / 2, height - 40, palette.muted, TEXT_ALIGN_CENTER)
end

hook.Add("PostDrawTranslucentRenderables", "FastBuildPreview", preview.DrawWorld)
hook.Add("HUDPaint", "FastBuildDimensions", preview.DrawHUD)
return preview

TOOL.Category = "Construction"
TOOL.Name = "Fast Build"
TOOL.Command = nil
TOOL.ConfigName = ""
TOOL.ClientConVar = { freepoint = "1", depth = "0", autoalign = "0" }

local pointKey = "FastBuildPointA"
local activeKey = "FastBuildHasPointA"
local angleKey = "FastBuildAlignYaw"
local maxReach = 16384

if SERVER then AddCSLuaFile("fast_build/alignment.lua") end
local alignment = include("fast_build/alignment.lua")
if SERVER then AddCSLuaFile("fast_build/plastic.lua") end
local plastic = include("fast_build/plastic.lua")
if SERVER then AddCSLuaFile("fast_build/construction.lua") end
local construction = include("fast_build/construction.lua")
if SERVER then
    AddCSLuaFile("fast_build/preview.lua")
    AddCSLuaFile("fast_build/render.lua")
end

if SERVER then
    CreateConVar("sbox_maxfast_build_walls", "100", FCVAR_ARCHIVE + FCVAR_NOTIFY, "Maximum Fast Build walls per player", 0)
    cleanup.Register("fast_build_walls")
end

function TOOL:GetBuildMode()
    local index = math.Clamp(self:GetWeapon():GetNWInt("FastBuildMode", 1), 1, #construction.Modes)
    return construction.Modes[index]
end

function TOOL:GetConstruction(a, b)
    return construction.Build(self:GetBuildMode(), a, b)
end

function TOOL:GetPointA()
    local weapon = self:GetWeapon()
    return Vector(weapon:GetNWFloat(pointKey .. "X"), weapon:GetNWFloat(pointKey .. "Y"), weapon:GetNWFloat(pointKey .. "Z"))
end

function TOOL:GetPointB()
    local ply, weapon = self:GetOwner(), self:GetWeapon()
    local origin, direction = ply:GetShootPos(), ply:GetAimVector()
    -- Check the first solid surface even when B is being placed in empty space.
    local function traceTo(point)
        return util.TraceLine({ start = origin, endpos = point, filter = { ply, weapon }, mask = MASK_SOLID })
    end
    local obstacle = traceTo(origin + direction * maxReach)
    if obstacle.StartSolid or obstacle.AllSolid then
        return origin + direction, false, "solid"
    end
    local availableDistance = maxReach
    if obstacle.Hit then availableDistance = math.min((obstacle.HitPos - origin):Length(), maxReach) end
    local depth = math.Clamp(self:GetClientNumber("depth"), 0, 100)
    local point
    if self:GetClientNumber("freepoint") == 0 then
        if not obstacle.Hit or obstacle.HitSky or IsValid(obstacle.Entity) and obstacle.Entity:IsPlayer() then return end
        point = obstacle.HitPos
    else
        if depth <= 0 then
            depth = weapon:GetNWFloat("FastBuildDepth", (self:GetPointA() - ply:GetShootPos()):Length())
        else
            depth = depth * 4
        end
        local requestedDistance = math.Clamp(depth, 1, maxReach)
        if obstacle.Hit and requestedDistance >= availableDistance then
            point = obstacle.HitPos
        else
            point = origin + direction * requestedDistance
        end
    end
    if self:GetBuildMode() == "floor" then
        return Vector(point.x, point.y, self:GetPointA().z), true
    end
    -- Rectangular stair footprints already follow perpendicular map axes.
    -- Snapping their A/B diagonal would otherwise force every footprint square.
    if self:GetBuildMode() == "stairs" then return point, true end
    if self:GetClientNumber("autoalign") ~= 0 then
        local a = self:GetPointA()
        local target = alignment.Select45(a, point, weapon:GetNWInt(angleKey, -1))
        -- Server Think keeps the same direction history for preview and clicks.
        if SERVER then weapon:SetNWInt(angleKey, target) end
        -- No aligned candidate may move B behind the first surface.
        local aligned = alignment.Aim45(a, point, origin, direction, availableDistance, target)
        if aligned then return aligned, true end
        local fitted = alignment.Contact45(a, point, obstacle, traceTo, origin, target)
        if fitted and origin:DistToSqr(fitted) <= maxReach * maxReach then return fitted, true, "fitted" end
        -- Only show red when no nearby 45-degree wall actually fits.
        return point, false, "alignment"
    end
    return point, true
end

function TOOL:Think()
    if not SERVER then return end
    if self:GetWeapon():GetNWBool(activeKey) and self:GetBuildMode() == "wall" and self:GetClientNumber("autoalign") ~= 0 then
        self:GetPointB()
    else
        self:GetWeapon():SetNWInt(angleKey, -1)
    end
end

function TOOL:LeftClick(trace)
    local ply, weapon = self:GetOwner(), self:GetWeapon()
    if not weapon:GetNWBool(activeKey) then
        if not trace.Hit or trace.HitSky or IsValid(trace.Entity) and trace.Entity:IsPlayer() then return false end
        if ply:GetShootPos():DistToSqr(trace.HitPos) > maxReach * maxReach then return false end
        if CLIENT then return true end
        local point = trace.HitPos
        weapon:SetNWFloat(pointKey .. "X", point.x)
        weapon:SetNWFloat(pointKey .. "Y", point.y)
        weapon:SetNWFloat(pointKey .. "Z", point.z)
        weapon:SetNWFloat("FastBuildDepth", (point - ply:GetShootPos()):Length())
        weapon:SetNWInt(angleKey, -1)
        weapon:SetNWBool(activeKey, true)
        return true
    end
    local a = self:GetPointA()
    local b, canPlace = self:GetPointB()
    if not b or not canPlace then return false end
    if ply:GetShootPos():DistToSqr(a) > maxReach * maxReach then return false end
    local build = self:GetConstruction(a, b)
    if not build then return false end
    if CLIENT then return true end
    if not ply:CheckLimit("fast_build_walls") then return false end
    local wall = ents.Create(build.class)
    if not IsValid(wall) then return false end
    wall:SetPos(build.pos)
    wall:SetAngles(build.ang)
    if build.mode == "stairs" then
        wall:SetStairSize(build.size)
        wall.StairSize = build.size
    else
        wall:SetWallSize(build.size)
        wall.WallSize = build.size
    end
    wall:SetCreator(ply)
    wall:Spawn()
    if not IsValid(wall) then return false end
    ply:AddCount("fast_build_walls", wall)
    ply:AddCleanup("fast_build_walls", wall)
    undo.Create("Fast Build")
        undo.AddEntity(wall)
        undo.SetPlayer(ply)
    undo.Finish()
    weapon:SetNWBool(activeKey, false)
    return true
end

function TOOL:RightClick()
    if SERVER then self:GetWeapon():SetNWBool(activeKey, false) end
    return true
end

function TOOL:Reload()
    if CLIENT then return true end
    if not self:GetOwner():KeyPressed(IN_RELOAD) then return false end
    local weapon = self:GetWeapon()
    weapon:SetNWInt("FastBuildMode", weapon:GetNWInt("FastBuildMode", 1) % #construction.Modes + 1)
    weapon:SetNWBool(activeKey, false)
    return true
end

function TOOL:Holster()
    if SERVER then self:GetWeapon():SetNWBool(activeKey, false) end
end

if CLIENT then
    language.Add("tool.fast_build.name", "Fast Build")
    language.Add("tool.fast_build.desc", "Construis des murs, des sols et des escaliers en Plastic.")
    language.Add("tool.fast_build.0", "Clic gauche : A puis B • R : changer de type • Clic droit : annuler")
    language.Add("Cleanup_fast_build_walls", "Constructions Fast Build")
    language.Add("Cleaned_fast_build_walls", "Constructions Fast Build supprimées")
    language.Add("SBoxLimit_fast_build_walls", "Limite de constructions Fast Build atteinte !")

    function TOOL:GetHelpText()
        return "Type : " .. construction.Names[self:GetBuildMode()] .. " • " .. language.GetPhrase("tool.fast_build.0")
    end

    function TOOL.BuildCPanel(panel)
        panel:Help("Deux coins opposés pour construire en Plastic.")
        panel:Help("R : changer de type • Clic droit : annuler • Z : supprimer.")
        panel:CheckBox("Auto align 45°", "fast_build_autoalign")
        panel:Help("Aligne les murs par pas de 45° pendant la pose.")
        panel:CheckBox("Placer le point B dans le vide", "fast_build_freepoint")
        panel:Help("B suit le viseur et s'arrête aux obstacles.")
        panel:NumSlider("Distance du point B", "fast_build_depth", 0, 100, 0)
        panel:Help("0 : automatique • 100 : 400 unités.")
    end

    local preview = include("fast_build/preview.lua")
    function TOOL:DrawToolScreen(width, height)
        preview.DrawToolScreen(self, width, height)
    end
end

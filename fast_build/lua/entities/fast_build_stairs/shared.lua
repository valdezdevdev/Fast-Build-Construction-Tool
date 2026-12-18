ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Fast Build Stairs"
ENT.Author = "Valdez.dev"
ENT.Spawnable = false
ENT.RenderGroup = RENDERGROUP_OPAQUE
local construction = include("fast_build/construction.lua")

function ENT:SetupDataTables()
    self:NetworkVar("Vector", 0, "StairSize")
end

function ENT:GetStairBounds()
    local size = self:GetStairSize()
    return Vector(0, -size.y / 2, 0), Vector(size.x, size.y / 2, size.z)
end

function ENT:BuildStairPhysics()
    if not construction.ValidStairs(self:GetStairSize()) then return false end
    local convexes = {}
    for _, part in ipairs(construction.StairParts(self:GetStairSize())) do
        local half, points = part.size * 0.5, {}
        for x = -1, 1, 2 do
            for y = -1, 1, 2 do
                for z = -1, 1, 2 do
                    points[#points + 1] = LocalToWorld(Vector(half.x * x, half.y * y, half.z * z), angle_zero, part.pos, part.ang)
                end
            end
        end
        convexes[#convexes + 1] = points
    end
    self:SetSolid(SOLID_VPHYSICS)
    if not self:PhysicsInitMultiConvex(convexes, "plastic") then return false end
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:EnableCustomCollisions()
    self:SetCollisionBounds(self:GetStairBounds())
    local phys = self:GetPhysicsObject()
    if not IsValid(phys) then return false end
    if CLIENT then phys:EnableMotion(false) end
    return true
end

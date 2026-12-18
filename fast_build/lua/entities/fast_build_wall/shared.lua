ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Fast Build Wall"
ENT.Author = "Valdez.dev"
ENT.Spawnable = false
ENT.RenderGroup = RENDERGROUP_OPAQUE

function ENT:SetupDataTables()
    self:NetworkVar("Vector", 0, "WallSize")
end

function ENT:BuildWallPhysics()
    local size = self:GetWallSize()
    if size.x < 1 or size.y < 1 or size.z < 1 then return false end
    local half = size * 0.5
    local vertices = {}
    for x = -1, 1, 2 do
        for y = -1, 1, 2 do
            for z = -1, 1, 2 do
                vertices[#vertices + 1] = Vector(half.x * x, half.y * y, half.z * z)
            end
        end
    end
    self:PhysicsInitConvex(vertices)
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)
    self:EnableCustomCollisions()
    self:SetCollisionBounds(-half, half)
    local phys = self:GetPhysicsObject()
    if not IsValid(phys) then return false end
    if CLIENT then phys:EnableMotion(false) end
    return true
end

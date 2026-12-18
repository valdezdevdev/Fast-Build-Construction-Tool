include("shared.lua")
local renderer = include("fast_build/render.lua")

function ENT:ResizePlasticModel(size)
    renderer.Resize(self, size)
end

function ENT:Think()
    local size = self:GetWallSize()
    if size.x < 1 or size.y < 1 or size.z < 1 then return end
    if self.LastSize ~= size then
        self.LastSize = Vector(size.x, size.y, size.z)
        self:ResizePlasticModel(size)
        self:SetRenderBounds(-size * 0.5, size * 0.5)
        self:BuildWallPhysics()
    end
end

function ENT:Draw()
    if not self.LastSize then self:Think() end
    if self.LastSize then self:DrawModel() end
end

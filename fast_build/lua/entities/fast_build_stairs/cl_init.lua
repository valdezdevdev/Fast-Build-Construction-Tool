include("shared.lua")
local plastic = include("fast_build/plastic.lua")
local construction = include("fast_build/construction.lua")
local renderer = include("fast_build/render.lua")

function ENT:Think()
    local size = self:GetStairSize()
    if not construction.ValidStairs(size) then return end
    if self.LastSize ~= size then
        self.LastSize = Vector(size.x, size.y, size.z)
        self.Parts = construction.StairParts(size)
        self:SetRenderBounds(self:GetStairBounds())
        self:BuildStairPhysics()
        self:RemoveModels()
    end
    self.Models = self.Models or {}
    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:SetPos(self:GetPos())
        phys:SetAngles(self:GetAngles())
    end
    for _, part in ipairs(self.Parts) do
        if not IsValid(self.Models[part.kind]) then
            local model = ClientsideModel(plastic.Model, RENDERGROUP_OPAQUE)
            if IsValid(model) then
                model:SetNoDraw(true)
                renderer.Resize(model, part.size, "stairs_" .. self:EntIndex() .. "_" .. part.kind)
                self.Models[part.kind] = model
            end
        end
    end
end

function ENT:Draw()
    self:Think()
    if not self.Parts then return end
    for _, part in ipairs(self.Parts) do
        local model = self.Models[part.kind]
        if IsValid(model) then
            local pos, ang = LocalToWorld(part.pos, part.ang, self:GetPos(), self:GetAngles())
            model:SetPos(pos)
            model:SetAngles(ang)
            -- The Material tool changes the server entity. Forward that override
            -- to both clientside templates; clearing it restores the native tiles.
            model:SetMaterial(self:GetMaterial())
            model:SetColor(self:GetColor())
            model:SetupBones()
            model:DrawModel()
        end
    end
end

function ENT:RemoveModels()
    for _, model in pairs(self.Models or {}) do
        if IsValid(model) then model:Remove() end
    end
    self.Models = {}
end

function ENT:OnRemove()
    self:RemoveModels()
end

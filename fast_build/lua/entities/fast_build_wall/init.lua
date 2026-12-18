AddCSLuaFile("shared.lua")
AddCSLuaFile("cl_init.lua")
AddCSLuaFile("fast_build/grid.lua")
AddCSLuaFile("fast_build/plastic.lua")
AddCSLuaFile("fast_build/render.lua")
include("shared.lua")
local plastic = include("fast_build/plastic.lua")

function ENT:Initialize()
    self:SetModel(plastic.Model)
    self:SetMaterial("")
    if not self:BuildWallPhysics() then self:Remove() return end
    local phys = self:GetPhysicsObject()
    phys:SetMaterial("plastic")
    phys:SetMass(math.Clamp(self:GetWallSize().x * self:GetWallSize().y * self:GetWallSize().z / 1000, 10, 5000))
    phys:EnableMotion(false)
end

duplicator.RegisterEntityClass("fast_build_wall", function(ply, data)
    if not IsValid(ply) or not ply:CheckLimit("fast_build_walls") then return end
    local size = data.WallSize
    if not isvector(size) then return end
    if size.x < 4 or size.x > 4096 or size.y < 1 or size.y > 32 or size.z < 4 or size.z > 8192 then return end
    local wall = ents.Create("fast_build_wall")
    if not IsValid(wall) then return end
    wall:SetWallSize(size)
    wall.WallSize = size
    duplicator.DoGeneric(wall, data)
    wall:SetCreator(ply)
    wall:Spawn()
    if not IsValid(wall) then return end
    duplicator.DoGenericPhysics(wall, ply, data)
    ply:AddCount("fast_build_walls", wall)
    ply:AddCleanup("fast_build_walls", wall)
    return wall
end, "Data")

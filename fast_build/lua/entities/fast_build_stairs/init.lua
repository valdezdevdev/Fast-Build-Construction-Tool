AddCSLuaFile("shared.lua")
AddCSLuaFile("cl_init.lua")
AddCSLuaFile("fast_build/construction.lua")
AddCSLuaFile("fast_build/plastic.lua")
AddCSLuaFile("fast_build/render.lua")
include("shared.lua")
local plastic = include("fast_build/plastic.lua")
local construction = include("fast_build/construction.lua")

function ENT:Initialize()
    self:SetModel(plastic.Model)
    if not self:BuildStairPhysics() then self:Remove() return end
    local phys = self:GetPhysicsObject()
    phys:SetMass(math.Clamp(self:GetStairSize().x * self:GetStairSize().y / 100, 25, 5000))
    phys:EnableMotion(false)
end

duplicator.RegisterEntityClass("fast_build_stairs", function(ply, data)
    if not IsValid(ply) or not ply:CheckLimit("fast_build_walls") or not construction.ValidStairs(data.StairSize) then return end
    local stairs = ents.Create("fast_build_stairs")
    if not IsValid(stairs) then return end
    stairs:SetStairSize(data.StairSize)
    stairs.StairSize = data.StairSize
    duplicator.DoGeneric(stairs, data)
    stairs:SetCreator(ply)
    stairs:Spawn()
    if not IsValid(stairs) then return end
    duplicator.DoGenericPhysics(stairs, ply, data)
    ply:AddCount("fast_build_walls", stairs)
    ply:AddCleanup("fast_build_walls", stairs)
    return stairs
end, "Data")

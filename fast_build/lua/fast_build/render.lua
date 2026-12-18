local renderer = {}
local plastic = include("fast_build/plastic.lua")

function renderer.UpdateTiles(entity, scaleX, scaleZ, materialKey)
    if not entity.PlasticTileMaterial then
        -- Actual square tiles from the stock Hunter panel (not the marbled PHX plastic).
        -- A separate instance prevents resizing one wall from changing every wall.
        entity.PlasticTileMaterial = CreateMaterial("fast_build_hunter_tiles_" .. (materialKey or entity:EntIndex()), "VertexLitGeneric", {
            ["$basetexture"] = "hunter/myplastic",
            ["$bumpmap"] = "hunter/myplastic_normal",
            ["$surfaceprop"] = "tile",
            ["$phong"] = "1",
            ["$halflambert"] = "1",
            ["$phongexponent"] = "60",
            ["$phongboost"] = "2",
            ["$phongfresnelranges"] = "[.5 .8 1]",
            ["$basetexturetransform"] = "center 0 0 scale 1 1 rotate 0 translate 0 0",
            ["$bumptransform"] = "center 0 0 scale 1 1 rotate 0 translate 0 0"
        })
    end
    -- Model scaling stretches UVs. Repeat the native face texture and its bump
    -- by that same factor so each small tile keeps its original world dimensions.
    local uv = Matrix()
    -- On the Hunter model, face U runs along native Y and V along native X.
    uv:Scale(Vector(scaleZ, scaleX, 1))
    entity.PlasticTileMaterial:SetMatrix("$basetexturetransform", uv)
    entity.PlasticTileMaterial:SetMatrix("$bumptransform", uv)
    for index, name in ipairs(entity:GetMaterials()) do
        if string.lower(string.Replace(name, "\\", "/")) == "hunter/myplastic" then
            entity:SetSubMaterial(index - 1, "!" .. entity.PlasticTileMaterial:GetName())
        end
    end
end

function renderer.Resize(entity, size, materialKey)
    local original = plastic.NativeMaxs - plastic.NativeMins
    local center = (plastic.NativeMins + plastic.NativeMaxs) * 0.5
    local sx = size.x / original.x
    local sy = size.y / original.z
    local sz = size.z / original.y
    -- Native panel axes: X/Y = face, Z = thickness.
    -- Wall axes: X = length, Y = thickness, Z = height.
    -- Rotate the real panel upright, scale it and centre its offset model origin.
    local matrix = Matrix()
    matrix:SetField(1, 1, sx)
    matrix:SetField(1, 2, 0)
    matrix:SetField(1, 3, 0)
    matrix:SetField(1, 4, -center.x * sx)
    matrix:SetField(2, 1, 0)
    matrix:SetField(2, 2, 0)
    matrix:SetField(2, 3, -sy)
    matrix:SetField(2, 4, center.z * sy)
    matrix:SetField(3, 1, 0)
    matrix:SetField(3, 2, sz)
    matrix:SetField(3, 3, 0)
    matrix:SetField(3, 4, -center.y * sz)
    entity:EnableMatrix("RenderMultiply", matrix)
    renderer.UpdateTiles(entity, sx, sz, materialKey)
end


return renderer

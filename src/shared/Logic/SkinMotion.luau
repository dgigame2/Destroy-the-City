--!strict
local SkinMotion = {}

-- Orienta o detalhe no mesmo eixo do corpo sem aplicar escala na rotação.
function SkinMotion.pose(anchor: CFrame, relative: CFrame, unit: number): CFrame
	return (anchor * relative.Rotation) + anchor:VectorToWorldSpace(relative.Position * unit)
end

return SkinMotion

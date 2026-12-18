--!strict
-- Chão único (malhas do Blender): contrato entre o mapa assado e o gerador por código. Puro, testável no Lune.
-- Lugar: Workspace.BakedMap.Terrain (Folder). Atributos: TerrainLayoutVersion (= CityConfig.LayoutVersion),
-- BakedMap (id do mapa) e BakedScale (escala). MeshParts ChaoUnico_<col><lin>, só visuais (sem colisão).
-- As peças de chão cobertas pela malha continuam existindo (colisão) mas ficam invisíveis.

export type Meta = { LayoutVersion: any, Map: any, Scale: any }

local TerrainMesh = {}

TerrainMesh.FolderName = "Terrain"
TerrainMesh.HalfX = 3290 -- meia-largura da malha: grade (1290) + 2000 de campo de fora
TerrainMesh.HalfZ = 3119 -- meia-profundidade: grade (1119) + 2000
TerrainMesh.Tolerance = 0.5

-- Nome de placa do gerador (CityTerrain) cujo visual a malha substitui (ruas, água, espuma, cais, praça ficam).
local COVERED = table.freeze({
	Lot = true,
	Wild = true,
	Sand = true,
	Base = true,
	Slope = true,
	Headland = true,
	Meadow = true,
})

-- Placa de nome `name` com caixa [x0,x1]x[z0,z1] fica invisível? Só se estiver inteira dentro da malha.
function TerrainMesh.isCovered(name: string, x0: number, x1: number, z0: number, z1: number): boolean
	local tol = TerrainMesh.Tolerance
	return COVERED[name] == true
		and x0 >= -TerrainMesh.HalfX - tol
		and x1 <= TerrainMesh.HalfX + tol
		and z0 >= -TerrainMesh.HalfZ - tol
		and z1 <= TerrainMesh.HalfZ + tol
end

-- A pasta Terrain vale para este jogo? (mesma versão, mapa e escala; atributo faltando = não vale)
function TerrainMesh.matches(have: Meta, want: Meta): boolean
	return have.LayoutVersion ~= nil
		and have.LayoutVersion == want.LayoutVersion
		and have.Map == want.Map
		and have.Scale == want.Scale
end

return TerrainMesh

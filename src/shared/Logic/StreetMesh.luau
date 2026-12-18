--!strict
-- Ruas únicas (malhas do Blender): contrato entre o mapa assado e o gerador por código. Puro, testável no Lune.
-- Lugar: Workspace.BakedMap.Streets (Folder). Atributos da pasta: StreetsLayoutVersion (= CityConfig.LayoutVersion),
-- BakedMap (id do mapa) e BakedScale (escala), iguais aos do BakedMap.
-- MeshParts Anchored: StreetAsphalt_<n> (rua+asfalto+faixas na textura), StreetWalk_<n> (calçada/meio-fio),
-- StreetRunway_<n> (Runway e asfalto do porto). Valores esperados das peças: ver docs/EDITAR-MAPA.md ("Ruas únicas").

export type Meta = { LayoutVersion: any, Map: any, Scale: any }

local StreetMesh = {}

StreetMesh.FolderName = "Streets"
StreetMesh.Prefixes = table.freeze({ "StreetAsphalt_", "StreetWalk_", "StreetRunway_" })

-- Nome de placa do gerador (CityTerrain) que a malha única substitui. "Line" = faixas; o resto são tipos de célula.
local STREET_SLABS = table.freeze({ Road = true, Walk = true, Line = true, Asphalt = true, Runway = true })

function StreetMesh.isStreetSlab(name: string): boolean
	return STREET_SLABS[name] == true
end

function StreetMesh.isStreetMesh(name: string): boolean
	for _, prefix in StreetMesh.Prefixes do
		if string.sub(name, 1, #prefix) == prefix then
			return true
		end
	end
	return false
end

-- A pasta Streets vale para este jogo? (mesma versão, mapa e escala; atributo faltando = não vale)
function StreetMesh.matches(have: Meta, want: Meta): boolean
	return have.LayoutVersion ~= nil
		and have.LayoutVersion == want.LayoutVersion
		and have.Map == want.Map
		and have.Scale == want.Scale
end

return StreetMesh

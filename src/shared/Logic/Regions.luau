--!strict
-- Regiões do mapa (puro, testável no Lune): dado um ponto (x, z) em studs, qual região. Nenhuma trava nada.
-- Regiões são retângulos em unidades de planta (RegionConfig); aqui viram retângulos em studs (grade centrada
-- na origem, como CityGen.cellToWorld). A 1ª região da lista que contém o ponto vence; fora de todas = Default.
-- Histerese: ao SAIR da região atual só conta depois de passar da borda por `margin` studs (sem piscar na linha).

export type Rect = { number }
export type Compiled = { Id: string, Rects: { Rect } }
export type Set = { Default: string, Regions: { Compiled } }

local Regions = {}

-- Ponto em unidades de planta -> studs (mesma conta dos retângulos de compile).
function Regions.toStuds(
	point: { number },
	planW: number,
	planD: number,
	sizeX: number,
	sizeZ: number
): (number, number)
	return (point[1] / planW - 0.5) * sizeX, (point[2] / planD - 0.5) * sizeZ
end

-- planW/planD = tamanho da planta (unidades); sizeX/sizeZ = tamanho da grade em studs (Layout.Size).
-- A escala da dificuldade multiplica planta e grade igual, então as frações não mudam.
function Regions.compile(
	defaultId: string,
	defs: { { Id: string, Rects: { Rect }? } },
	planW: number,
	planD: number,
	sizeX: number,
	sizeZ: number
): Set
	local out: { Compiled } = {}
	for _, def in defs do
		local rects: { Rect } = {}
		for _, r in def.Rects or {} do
			table.insert(rects, {
				(r[1] / planW - 0.5) * sizeX,
				(r[2] / planD - 0.5) * sizeZ,
				(r[3] / planW - 0.5) * sizeX,
				(r[4] / planD - 0.5) * sizeZ,
			})
		end
		table.insert(out, { Id = def.Id, Rects = rects })
	end
	return { Default = defaultId, Regions = out }
end

local function inside(rects: { Rect }, x: number, z: number, margin: number): boolean
	for _, r in rects do
		if x >= r[1] - margin and x <= r[3] + margin and z >= r[2] - margin and z <= r[4] + margin then
			return true
		end
	end
	return false
end

-- Região exata do ponto (sem histerese).
function Regions.find(set: Set, x: number, z: number): string
	for _, region in set.Regions do
		if inside(region.Rects, x, z, 0) then
			return region.Id
		end
	end
	return set.Default
end

-- Retângulo da região que contém o ponto; nil = Default.
function Regions.rect(set: Set, x: number, z: number): Rect?
	for _, region in set.Regions do
		for _, r in region.Rects do
			if inside({ r }, x, z, 0) then
				return r
			end
		end
	end
	return nil
end

-- Próxima região do jogador: `current` vale enquanto ele não passar da borda dela por `margin` studs.
function Regions.step(set: Set, current: string?, x: number, z: number, margin: number): string
	if current and current ~= set.Default then
		for _, region in set.Regions do
			if region.Id == current and inside(region.Rects, x, z, margin) then
				return current
			end
		end
	end
	return Regions.find(set, x, z)
end

return Regions

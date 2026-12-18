-- Exporta a grade do chão único (mesmo formato de assets/blender/ChaoUnico/grid_export.txt, lido por
-- build_chao_unico.py) sem Studio: CityGen.generate + CityTerrain.generate.
-- Uso: lune run dumpgrid [GardenVillage] [1.414] [saida.txt]
-- Seções (uma por linha, "letra|dados"; retângulos em células, x1/z1 exclusivos, separados por ";"):
--   J json (medidas) | H placas Lot com altura <> Lot (x0,z0,x1,z1,k em HeightValues) | Q água (idem)
--   I inlet do porto | S areia | D mato (Wild) | R rampas (cx,cz,sx,sz,baixo,alto,dx,dz em studs)
--   G bairro a cada DistrictStep células (letra = 65 + índice em Districts; linhas separadas por "/")
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Templates = require("../src/shared/Buildings/Templates")
local MapConfig = require("../src/shared/Config/MapConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local CityConfig = require("../src/shared/Config/CityConfig")
local DistrictConfig = require("../src/shared/Config/DistrictConfig")
local CityGen = require("../src/shared/Logic/CityGen")
local CityTerrain = require("../src/shared/Logic/CityTerrain")
local Rng = require("../src/shared/Logic/Rng")

local mapId = process.args[1] or "GardenVillage"
local scale = tonumber(process.args[2]) or 1.414
local outPath = process.args[3] or "assets/blender/ChaoUnico/grid_export_v17.txt"
local map
for _, m in MapConfig do
	if m.Id == mapId then
		map = m
	end
end
assert(map, `mapa desconhecido: {mapId}`)

local layout =
	CityGen.generate(CityPlans[map.Id], DistrictConfig[map.Style], Templates, Rng.new(map.Seed), CityConfig, scale)
local grid = layout.Grid
local pockets = CityPlans[map.Id].PocketTerrain
local terrain = CityTerrain.generate(
	grid,
	map.Biome,
	Rng.new(map.Seed + 77),
	CityConfig,
	Templates,
	nil,
	if pockets then pockets[grid.Width] else nil,
	nil
)

local C = CityConfig.CellSize
local HX, HZ = grid.Width * C / 2, grid.Depth * C / 2
local LOT = CityConfig.Heights.Lot

local heightValues, heightIndex = {}, {}
local function k(h: number): number
	h = math.round(h * 1000) / 1000 -- 0.8500000000000001 -> 0.85 (como o export do Studio)
	local i = heightIndex[h]
	if i == nil then
		table.insert(heightValues, h)
		i = #heightValues - 1
		heightIndex[h] = i
	end
	return i
end

local sec = { H = {}, Q = {}, I = {}, S = {}, D = {}, R = {} }
for _, s in terrain.Slabs do
	local top = s.Pos[2] + s.Size[2] / 2
	local x0 = math.round((s.Pos[1] - s.Size[1] / 2 + HX) / C)
	local z0 = math.round((s.Pos[3] - s.Size[3] / 2 + HZ) / C)
	local x1 = math.round((s.Pos[1] + s.Size[1] / 2 + HX) / C)
	local z1 = math.round((s.Pos[3] + s.Size[3] / 2 + HZ) / C)
	local cells = `{x0},{z0},{x1},{z1}`
	if s.Name == "Lot" and math.abs(top - LOT) > 1e-6 then
		table.insert(sec.H, `{cells},{k(top)}`)
	elseif s.Name == "Water" then
		table.insert(sec.Q, `{cells},{k(top)}`)
	elseif s.Name == "Inlet" then
		table.insert(sec.I, cells)
	elseif s.Name == "Sand" then
		table.insert(sec.S, cells)
	elseif s.Name == "Wild" then
		table.insert(sec.D, cells)
	elseif s.Name == "Slope" then
		local yaw = math.rad(s.WedgeYaw or 0)
		table.insert(
			sec.R,
			string.format(
				"%.2f,%.2f,%.2f,%.2f,%.3f,%.3f,%d,%d",
				s.Pos[1],
				s.Pos[3],
				s.Size[1],
				s.Size[3],
				s.Pos[2] - s.Size[2] / 2,
				top,
				math.round(math.sin(yaw)),
				math.round(math.cos(yaw))
			)
		)
	end
end

-- bairros amostrados no centro de cada bloco de STEP x STEP células
local STEP = 8
local districts, districtIndex = {}, {}
local rows = {}
for gz = 0, grid.Depth // STEP - 1 do
	local row = {}
	for gx = 0, grid.Width // STEP - 1 do
		local i = (gz * STEP + STEP // 2) * grid.Width + gx * STEP + STEP // 2 + 1
		local name = if grid.Kind[i] == "Sea" then "" else grid.District[i] or ""
		local n = districtIndex[name]
		if n == nil then
			table.insert(districts, name)
			n = #districts - 1
			districtIndex[name] = n
		end
		table.insert(row, string.char(65 + n))
	end
	table.insert(rows, table.concat(row))
end

local biome = map.Biome
local J = {
	Map = mapId,
	Scale = scale,
	LayoutVersion = CityConfig.LayoutVersion,
	Width = grid.Width,
	Depth = grid.Depth,
	Cell = C,
	Heights = CityConfig.Heights,
	BaseDepth = CityConfig.BaseDepth,
	SeaLevel = biome.SeaLevel,
	Harbor = grid.Harbor,
	GardenBay = CityConfig.GardenBay,
	Biome = {
		Walk = biome.Walk,
		Base = biome.Base,
		Meadow = biome.Meadow,
		Sand = biome.Sand,
		Wild = biome.Wild,
		Ground = biome.Ground,
		Sea = biome.Sea,
	},
	HeightValues = heightValues,
	DistrictStep = STEP,
	Districts = districts,
}
local lines = { "J|" .. serde.encode("json", J, false) }
for _, key in { "H", "Q", "I", "S", "D", "R" } do
	table.insert(lines, key .. "|" .. table.concat(sec[key], ";"))
end
table.insert(lines, "G|" .. table.concat(rows, "/"))
fs.writeFile(outPath, table.concat(lines, "\n") .. "\n")
print(
	`{mapId} scale {scale} v{CityConfig.LayoutVersion}: grade {grid.Width}x{grid.Depth}, H {#sec.H} Q {#sec.Q} I {#sec.I} S {#sec.S} D {#sec.D} R {#sec.R}, problemas {#layout.Problems} -> {outPath}`
)

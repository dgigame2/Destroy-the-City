-- Rede de ruas (eixos) antes/depois da arrumação sem beco (CityGen.roadNetwork) e as pontas soltas de cada uma,
-- classificadas (cidade / mar / praça / pátio). Grava assets/blender/Ruas/dados/rede.json (lido por
-- assets/blender/Ruas/rede_png.py). Uso: lune run dumpnet [GardenVillage] [1.414]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Templates = require("../src/shared/Buildings/Templates")
local MapConfig = require("../src/shared/Config/MapConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local CityConfig = require("../src/shared/Config/CityConfig")
local DistrictConfig = require("../src/shared/Config/DistrictConfig")
local CityGen = require("../src/shared/Logic/CityGen")
local Rng = require("../src/shared/Logic/Rng")

local mapId = process.args[1] or "GardenVillage"
local scale = tonumber(process.args[2]) or 1.414
local map
for _, m in MapConfig do
	if m.Id == mapId then
		map = m
	end
end
assert(map, `mapa desconhecido: {mapId}`)

local source = CityPlans[map.Id]
local plan = CityGen.scalePlan(source, scale)
local layout = CityGen.generate(source, DistrictConfig[map.Style], Templates, Rng.new(map.Seed), CityConfig, scale)
local grid = layout.Grid
local f = CityConfig.PlanUnit / CityConfig.CellSize -- unidade de planta -> células
local safe = plan.SafeZone
local ellipse = if safe
	then { (safe[1] + safe[3]) / 2, (safe[2] + safe[4]) / 2, (safe[3] - safe[1]) / 2, (safe[4] - safe[2]) / 2 }
	else nil

local function kindNear(x: number, z: number, r: number, kinds: { [string]: boolean }): boolean
	local cx, cz = math.floor(x * f), math.floor(z * f)
	for dz = -r, r do
		for dx = -r, r do
			local gx, gz = cx + dx, cz + dz
			if gx < 0 or gz < 0 or gx >= grid.Width or gz >= grid.Depth then
				return true
			end
			if kinds[grid.Kind[gz * grid.Width + gx + 1]] then
				return true
			end
		end
	end
	return false
end

local function classify(p: { number }): string
	if ellipse and ((p[1] - ellipse[1]) / ellipse[3]) ^ 2 + ((p[2] - ellipse[2]) / ellipse[4]) ^ 2 <= 1.15 then
		return "praca"
	end
	if kindNear(p[1], p[2], 12, { Sea = true, Sand = true, Wild = true }) then
		return "mar"
	end
	for _, area in plan.Areas do
		local r = area.Yard or area.Rect
		if p[1] >= r[1] - 1 and p[1] <= r[3] + 1 and p[2] >= r[2] - 1 and p[2] <= r[4] + 1 then
			return "patio"
		end
	end
	return "cidade"
end

local function pack(lines, plaza)
	local ends = CityGen.deadEnds(lines, plaza)
	local count = { cidade = 0, mar = 0, praca = 0, patio = 0 }
	local outEnds = {}
	for _, p in ends do
		local c = classify(p)
		count[c] += 1
		table.insert(outEnds, { p[1], p[2], c })
	end
	local outLines = {}
	for _, l in lines do
		table.insert(outLines, { w = l.Width, s = l.Smooth == true, p = l.Points })
	end
	return { lines = outLines, ends = outEnds, count = count, total = #ends }
end

local tidy = plan.Tidy
-- "antes": a planta da LayoutVersion 17 (git show 5fe2f44:src/shared/Config/CityPlans.luau > .lune/_plans_v17.luau),
-- se existir; senão a planta atual sem arrumação
local ok, old = pcall(require, "./_plans_v17")
local rawPlan = if ok and old[map.Id] then CityGen.scalePlan(old[map.Id], scale) else plan
local raw = CityGen.roadNetwork(rawPlan, Rng.new(map.Seed), true)
local new = CityGen.roadNetwork(plan, Rng.new(map.Seed))
local before = pack(raw, nil)
local after = pack(new, if tidy then CityGen.plazaEllipse(plan.SafeZone, tidy.Ring) else nil)

-- chão (um caractere por célula) para o fundo do PNG
local KIND = {
	Sea = "~",
	Sand = "s",
	Wild = "w",
	Water = "a",
	Plaza = "p",
	Asphalt = "A",
	Runway = "R",
	Road = "r",
	Walk = "k",
	Bank = "b",
}
local rows = table.create(grid.Depth)
for z = 0, grid.Depth - 1 do
	local row = table.create(grid.Width)
	for x = 0, grid.Width - 1 do
		row[x + 1] = KIND[grid.Kind[z * grid.Width + x + 1]] or "."
	end
	rows[z + 1] = table.concat(row)
end

local areas = {}
for _, a in plan.Areas do
	table.insert(areas, { k = a.Kind, r = a.Rect })
end
fs.writeFile(
	"assets/blender/Ruas/dados/rede.json",
	serde.encode("json", {
		nota = "Coordenadas em unidades de planta escaladas (x f = células de 3 studs). antes = LayoutVersion 17, depois = 18.",
		cellsPerUnit = f,
		width = grid.Width,
		depth = grid.Depth,
		safe = safe,
		areas = areas,
		ground = rows,
		antes = before,
		depois = after,
	}, false)
)
local function line(name, t)
	return `{name}: {t.total} pontas soltas (cidade {t.count.cidade}, mar {t.count.mar}, praca {t.count.praca}, patio {t.count.patio}); {#t.lines} ruas`
end
print(line("antes", before))
print(line("depois", after))
print(
	`Problems {#layout.Problems}; Placements {#layout.Placements}; Links {layout.ConnectedRoadLinks}; Aprons {layout.ServiceApronCells}; Pockets {layout.RaisedGroundCells}`
)
for _, p in layout.Problems do
	print("  problema: " .. p)
end
for _, e in after.ends do
	if e[3] == "cidade" then
		print(
			`  beco cidade: x {math.round(e[1] * 10) / 10} z {math.round(e[2] * 10) / 10} (planta sem escala {math.round(
				e[1] / scale
			)}, {math.round(e[2] / scale)})`
		)
	end
end

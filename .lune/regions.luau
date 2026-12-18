-- Medição das regiões do mapa ativo (etapa 02): alvos por região/classe, cobertura a partir dos 8 spawns,
-- trechos de rua sem alvo, determinismo e custo (peças do chão, construções).
-- Uso: lune run regions [svg [arquivo]]   (com "svg" grava previews/regions.svg, mapa superior anotado)
local fs = require("@lune/fs")
local process = require("@lune/process")

local Templates = require("../src/shared/Buildings/Templates")
local MapConfig = require("../src/shared/Config/MapConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local CityConfig = require("../src/shared/Config/CityConfig")
local DistrictConfig = require("../src/shared/Config/DistrictConfig")
local DifficultyConfig = require("../src/shared/Config/DifficultyConfig")
local ModelCatalog = require("../src/shared/Config/ModelCatalog")
local MatchConfig = require("../src/shared/Config/MatchConfig")
local RegionConfig = require("../src/shared/Config/RegionConfig")
local RunConfig = require("../src/shared/Config/RunConfig")
local CityGen = require("../src/shared/Logic/CityGen")
local CityTerrain = require("../src/shared/Logic/CityTerrain")
local MatchCity = require("../src/shared/Logic/MatchCity")
local RoadGeometry = require("../src/shared/Logic/RoadGeometry")
local Regions = require("../src/shared/Logic/Regions")
local Rng = require("../src/shared/Logic/Rng")

local map, difficulty
for _, m in MapConfig do
	if m.Id == RunConfig.City.Map then
		map = m
	end
end
for _, d in DifficultyConfig do
	if d.Id == RunConfig.City.Difficulty then
		difficulty = d
	end
end
local plan = CityPlans[map.Id]
local function build()
	return CityGen.generate(
		plan,
		DistrictConfig[map.Style],
		Templates,
		Rng.new(map.Seed),
		CityConfig,
		difficulty.MapScale
	)
end
local layout = build()
local again = build()
local function signature(l)
	local parts = {}
	for i, p in l.Placements do
		parts[i] = string.format("%s@%.2f,%.2f,%d", p.Template, p.X, p.Z, p.Rotation)
	end
	return table.concat(parts, "|")
end
local deterministic = signature(layout) == signature(again) and #layout.Placements == #again.Placements

local infos = MatchCity.infos(layout.Placements, Templates, ModelCatalog, MatchConfig)
local def = RegionConfig.Maps[map.Id]
local list = { def.Default }
for _, r in def.Regions do
	table.insert(list, r)
end
local set = Regions.compile(def.Default.Id, def.Regions, plan.Width, plan.Depth, layout.Size[1], layout.Size[2])

-- por região: alvos (classe >= 1 = tudo que dá XP) e grandes (classe >= 6)
local stat = {}
for _, r in list do
	stat[r.Id] = { n = 0, big = 0, classes = {}, xp = 0 }
end
for i, p in layout.Placements do
	local info = infos[i]
	local id = Regions.find(set, p.X, p.Z)
	local s = stat[id]
	s.n += 1
	s.xp += info.Xp
	if info.Class >= 6 then
		s.big += 1
		s.classes[info.Class] = (s.classes[info.Class] or 0) + 1
	end
end
print(
	`mapa {map.Id} {difficulty.Id}  grade {layout.Grid.Width}x{layout.Grid.Depth}  tamanho {math.floor(layout.Size[1])}x{math.floor(
		layout.Size[2]
	)} studs`
)
print(`determinismo (2 geracoes iguais): {deterministic}  problemas da planta: {#layout.Problems}`)
for _, pr in layout.Problems do
	print("  PROBLEMA:", pr)
end
print(`construcoes: {#layout.Placements}`)
for _, r in list do
	local s = stat[r.Id]
	local cl = {}
	for c = 6, 14 do
		if s.classes[c] then
			table.insert(cl, `C{c}x{s.classes[c]}`)
		end
	end
	print(
		string.format(
			"  %-11s %-8s alvos=%-5d grandes=%-4d xp=%-9d %s",
			r.Id,
			r.Recommended,
			s.n,
			s.big,
			s.xp,
			table.concat(cl, " ")
		)
	)
end

-- índice espacial simples para "alvo mais perto"
local BUCKET = 60
local buckets = {}
local function key(x, z)
	return math.floor(x / BUCKET) * 100000 + math.floor(z / BUCKET)
end
for i, p in layout.Placements do
	local c = infos[i].Class
	if c >= 1 then
		local k = key(p.X, p.Z)
		buckets[k] = buckets[k] or {}
		table.insert(buckets[k], { p.X, p.Z, c })
	end
end
local function nearest(x, z, minClass, maxR)
	local best = math.huge
	local rings = math.ceil(maxR / BUCKET)
	local bx, bz = math.floor(x / BUCKET), math.floor(z / BUCKET)
	for gx = bx - rings, bx + rings do
		for gz = bz - rings, bz + rings do
			local b = buckets[gx * 100000 + gz]
			if b then
				for _, t in b do
					if t[3] >= minClass then
						local d = math.sqrt((t[1] - x) ^ 2 + (t[2] - z) ^ 2)
						if d < best then
							best = d
						end
					end
				end
			end
		end
	end
	return best
end

-- cobertura a partir dos 8 spawns: distância ao alvo mais perto de cada classe (-1 = nenhum em 700 studs)
print("distancia (studs) do spawn ao alvo mais perto, por classe minima:")
local spawns = layout.Spawns[1]
for _, minClass in { 1, 5, 6, 8, 10, 12 } do
	local sum, worst = 0, 0
	for _, sp in spawns do
		local d = nearest(sp[1], sp[3], minClass, 700)
		if d == math.huge then
			d = 700
		end
		sum += d
		worst = math.max(worst, d)
	end
	print(string.format("  C>=%-2d  media %5.0f  pior %5.0f   (%d spawns)", minClass, sum / #spawns, worst, #spawns))
end

-- ruas sem alvo: amostra a cada 8 células de rua/calçada; vazio = nenhum alvo (classe >=1) a 70 studs
local grid = layout.Grid
local CELL = CityConfig.CellSize
local empty, total = {}, {}
for z = 0, grid.Depth - 1, 8 do
	for x = 0, grid.Width - 1, 8 do
		local k = grid.Kind[z * grid.Width + x + 1]
		if k == "Road" then
			local wx, wz = (x - grid.Width / 2) * CELL, (z - grid.Depth / 2) * CELL
			local id = Regions.find(set, wx, wz)
			total[id] = (total[id] or 0) + 1
			if nearest(wx, wz, 1, 70) > 70 then
				empty[id] = (empty[id] or 0) + 1
			end
		end
	end
end
print("amostras de rua sem alvo a 70 studs (vazias/total):")
for _, r in list do
	print(string.format("  %-11s %d/%d", r.Id, empty[r.Id] or 0, total[r.Id] or 0))
end

-- custo: peças do chão
local terrain = CityTerrain.generate(layout.Grid, map.Biome, Rng.new(map.Seed + 77), CityConfig, Templates)
print(`pecas do chao (slabs): {#terrain.Slabs}  celulas de terra: {(function()
	local n = 0
	for _, k in grid.Kind do
		if k ~= "Sea" then
			n += 1
		end
	end
	return n
end)()}`)

if process.args[1] == "svg" then
	local S = 2 / CELL
	local w, h = layout.Size[1] * S, layout.Size[2] * S
	local out = {
		`<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h + 92}" viewBox="0 -92 {w} {h + 92}" font-family="Segoe UI,sans-serif">`,
		`<rect x="0" y="-92" width="{w}" height="{h + 92}" fill="#1a3543"/>`,
		`<text x="24" y="-51" font-weight="bold" font-size="27" fill="#ffffff">Garden Village  /  Planta da geração · {difficulty.Id}</text>`,
		`<text x="24" y="-21" font-size="17" fill="#c0e6ec">Vista técnica · {#layout.Placements} modelos · {#spawns} spawns · Sem captura do Studio</text>`,
	}
	local function rect(x, z, dx, dz, color)
		table.insert(
			out,
			string.format(
				'<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" fill="%s"/>',
				x * S + w / 2,
				z * S + h / 2,
				dx * S,
				dz * S,
				color
			)
		)
	end
	local colors = {
		Lot = "#a9d591",
		Wild = "#8abb80",
		Sand = "#94c888",
		Meadow = "#659c80",
		Road = "#636f7a",
		Walk = "#f8f3de",
		Asphalt = "#c3b5a3",
		Bank = "#ede0be",
		Plaza = "#efd7b2",
		Runway = "#475361",
		Line = "#fffcea",
		Foam = "#efffff",
		Quay = "#344651",
	}
	for index, pair in
		{
			{ "Via", "#636f7a" },
			{ "Pátio", "#c3b5a3" },
			{ "Topo", "#ecce61" },
			{ "Raso", "#57cde1" },
			{ "Fundo", "#2372ae" },
			{ "Exterior", "#659c80" },
		}
	do
		local x = w - 698 + 110 * (index - 1)
		table.insert(out, `<rect x="{x}" y="-56" width="19" height="19" fill="{pair[2]}"/>`)
		table.insert(out, `<text x="{x + 28}" y="-40" font-size="17" fill="#ffffff">{pair[1]}</text>`)
	end
	-- Mesmas placas e faixas do cliente, sem reamostrar a malha em blocos.
	for _, s in terrain.Slabs do
		local c = colors[s.Name]
		local x, z = s.Pos[1], s.Pos[3]
		if s.Name == "Inlet" or s.Name == "Water" then
			c = if s.Color == map.Biome.Sea[1] then "#57cde1" else "#2372ae"
		elseif s.Name == "Lot" and s.Size[2] > CityConfig.Heights.Walk then
			c = string.format(
				"#%02x%02x%02x",
				math.min(246, 163 + s.Size[2] * 16),
				206,
				math.max(82, 144 - s.Size[2] * 12)
			)
		end
		if c and math.abs(x) < terrain.Half[1] and math.abs(z) < terrain.Half[2] then
			rect(x - s.Size[1] / 2, z - s.Size[3] / 2, s.Size[1], s.Size[3], c)
		end
	end
	local strips = RoadGeometry.finish(layout, CityConfig)
	for _, kind in { "Curb", "Avenue", "AvenueJoin", "TwoWayDivider" } do
		for _, s in strips do
			if s.Name ~= kind then
				continue
			end
			local x, z = s.A[1] * S + w / 2, s.A[2] * S + h / 2
			local u, v = s.B[1] * S + w / 2, s.B[2] * S + h / 2
			local c = if kind == "Curb" then colors.Walk elseif kind == "TwoWayDivider" then colors.Line else colors.Road
			if kind == "AvenueJoin" then
				table.insert(out, `<circle cx="{x}" cy="{z}" r="{s.Width * S / 2}" fill="{c}"/>`)
			else
				table.insert(
					out,
					`<line x1="{x}" y1="{z}" x2="{u}" y2="{v}" stroke="{c}" stroke-width="{s.Width * S}"/>`
				)
			end
		end
	end
	for _, info in infos do
		local b = info.Box
		local color = if info.Class >= 6 then "#334357" elseif info.Class >= 2 then "#687787" else "#739681"
		rect(b[1], b[2], b[3] - b[1], b[4] - b[2], color)
	end
	for _, region in set.Regions do
		local rc = region.Rects[1]
		local x = (rc[1] + layout.Size[1] / 2) * S + 6
		local y = (rc[2] + layout.Size[2] / 2) * S + 8
		local label = region.Id
		for _, entry in list do
			if entry.Id == region.Id then
				label = entry.Name
			end
		end
		table.insert(out, `<rect x="{x}" y="{y}" width="{#label * 9 + 16}" height="23" rx="4" fill="#163546"/>`)
		table.insert(
			out,
			`<text x="{x + 8}" y="{y + 17}" font-size="14" font-weight="bold" fill="#ffffff">{label}</text>`
		)
	end
	for _, sp in spawns do
		table.insert(
			out,
			`<circle cx="{(sp[1] + layout.Size[1] / 2) * S}" cy="{(sp[3] + layout.Size[2] / 2) * S}" r="4" fill="#fff" stroke="#000"/>`
		)
	end
	table.insert(out, "</svg>")
	if not fs.isDir("previews") then
		fs.writeDir("previews")
	end
	local path = process.args[2] or "previews/regions.svg"
	fs.writeFile(path, table.concat(out, "\n"))
	print(`gravado {path}`)
end

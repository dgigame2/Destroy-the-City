-- Etapa 03: confere os modelos das megaconstruções (blocos soltos/sobrepostos/fora do footprint) e mostra dimensões,
-- valor, classe, HP e XP de cada um. Uso: lune run mega
local Templates = require("../src/shared/Buildings/Templates")
local MatchCity = require("../src/shared/Logic/MatchCity")
local Resistance = require("../src/shared/Logic/Resistance")
local MatchConfig = require("../src/shared/Config/MatchConfig")

local EPS = 0.01
local names = {
	"ShoppingMall",
	"ConventionCenter",
	"NuclearPlant",
	"CargoShip",
	"CruiseShip",
	"SuspensionBridge",
	"SuperSkyscraper",
	"MegaStadium",
	"SpaceCenter",
	"MegaTower",
	"GrandSpire",
	"Stadium",
	"Skyscraper",
	"SpireTower",
}
for _, name in names do
	local t = Templates[name]
	local problems = {}
	local n = #t.Boxes
	for i = 1, n do
		local a = t.Boxes[i]
		if a.Min[2] < -EPS then
			table.insert(problems, `{i} abaixo do chão`)
		end
		for j = i + 1, n do
			local b = t.Boxes[j]
			local depth = math.huge
			for axis = 1, 3 do
				depth = math.min(depth, math.min(a.Max[axis], b.Max[axis]) - math.max(a.Min[axis], b.Min[axis]))
			end
			if depth > EPS then
				table.insert(problems, `{i}({a.Role}) x {j}({b.Role}) {string.format("%.2f", depth)}`)
			end
		end
	end
	local supported, queue = {}, {}
	for i, b in t.Boxes do
		if math.abs(b.Min[2]) <= EPS then
			supported[i] = true
			table.insert(queue, i)
		end
	end
	while #queue > 0 do
		local c = table.remove(queue) :: number
		for i, b in t.Boxes do
			if not supported[i] then
				local ok = true
				for axis = 1, 3 do
					if t.Boxes[c].Min[axis] > b.Max[axis] + EPS or b.Min[axis] > t.Boxes[c].Max[axis] + EPS then
						ok = false
					end
				end
				if ok then
					supported[i] = true
					table.insert(queue, i)
				end
			end
		end
	end
	for i in t.Boxes do
		if not supported[i] then
			table.insert(problems, `{i} solto`)
		end
	end
	local mn, mx = MatchCity.bounds(t)
	local value = MatchCity.value(mx[1] - mn[1], mx[3] - mn[3], mx[2] - mn[2], 1, MatchConfig)
	local class, hp, xp = Resistance.stats(MatchConfig.Resistance, name, "Building", value)
	print(
		string.format(
			"%-17s blocos %3d  %3dx%3dx%3d  valor %6.0f  C%d HP %6d XP %5d  %s",
			name,
			n,
			mx[1] - mn[1],
			mx[3] - mn[3],
			mx[2] - mn[2],
			value,
			class,
			hp,
			xp,
			if #problems == 0 then "ok" else table.concat(problems, "; ", 1, math.min(#problems, 6))
		)
	)
end

-- cidade real (dificuldade de RunConfig): problemas de planta e onde cada mega ficou
local MapConfig = require("../src/shared/Config/MapConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local CityConfig = require("../src/shared/Config/CityConfig")
local DistrictConfig = require("../src/shared/Config/DistrictConfig")
local DifficultyConfig = require("../src/shared/Config/DifficultyConfig")
local RunConfig = require("../src/shared/Config/RunConfig")
local CityGen = require("../src/shared/Logic/CityGen")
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
local layout = CityGen.generate(
	CityPlans[map.Id],
	DistrictConfig[map.Style],
	Templates,
	Rng.new(map.Seed),
	CityConfig,
	difficulty.MapScale
)
local scales = { { Id = "x1", MapScale = 1 } }
for _, d in DifficultyConfig do
	table.insert(scales, d)
end
for _, d in scales do
	local l = CityGen.generate(
		CityPlans[map.Id],
		DistrictConfig[map.Style],
		Templates,
		Rng.new(map.Seed),
		CityConfig,
		d.MapScale
	)
	print("problemas", d.Id, #l.Problems)
	for _, p in l.Problems do
		print("  ", p)
	end
end
local megaSet = {}
for _, n in
	{
		"ShoppingMall",
		"ConventionCenter",
		"NuclearPlant",
		"CargoShip",
		"CruiseShip",
		"SuspensionBridge",
		"SuperSkyscraper",
		"MegaStadium",
		"SpaceCenter",
		"MegaTower",
		"GrandSpire",
	}
do
	megaSet[n] = 0
end
for _, p in layout.Placements do
	if megaSet[p.Template] then
		megaSet[p.Template] += 1
	end
end
for n, c in megaSet do
	print(string.format("%-17s x%d", n, c))
end

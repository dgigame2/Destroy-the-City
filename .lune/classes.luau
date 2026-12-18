-- Linha de base: classe, valor, HP, XP e quantidade por modelo na cidade real (uso: lune run classes)
local Templates = require("../src/shared/Buildings/Templates")
local MapConfig = require("../src/shared/Config/MapConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local CityConfig = require("../src/shared/Config/CityConfig")
local DistrictConfig = require("../src/shared/Config/DistrictConfig")
local DifficultyConfig = require("../src/shared/Config/DifficultyConfig")
local ModelCatalog = require("../src/shared/Config/ModelCatalog")
local MatchConfig = require("../src/shared/Config/MatchConfig")
local RunConfig = require("../src/shared/Config/RunConfig")
local CityGen = require("../src/shared/Logic/CityGen")
local MatchCity = require("../src/shared/Logic/MatchCity")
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
local infos = MatchCity.infos(layout.Placements, Templates, ModelCatalog, MatchConfig)
local rows = {}
for i, p in layout.Placements do
	local info = infos[i]
	if info.Class >= 5 then
		local r = rows[p.Template]
		if not r then
			r = { n = 0, class = info.Class, value = info.Value, hp = info.MaxHp, xp = info.Xp }
			rows[p.Template] = r
		end
		r.n += 1
	end
end
local list = {}
for name, r in rows do
	table.insert(list, { name, r })
end
table.sort(list, function(a, b)
	return a[2].class < b[2].class or (a[2].class == b[2].class and a[2].value < b[2].value)
end)
print(map.Id, difficulty.Id)
for _, e in list do
	local r = e[2]
	print(string.format("C%-2d %-16s n=%-4d value=%8.1f hp=%9.0f xp=%7.0f", r.class, e[1], r.n, r.value, r.hp, r.xp))
end

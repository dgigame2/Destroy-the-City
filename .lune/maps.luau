local Templates = require("../src/shared/Buildings/Templates")
local MapConfig = require("../src/shared/Config/MapConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local CityConfig = require("../src/shared/Config/CityConfig")
local DistrictConfig = require("../src/shared/Config/DistrictConfig")
local ModelCatalog = require("../src/shared/Config/ModelCatalog")
local MatchConfig = require("../src/shared/Config/MatchConfig")
local CityGen = require("../src/shared/Logic/CityGen")
local MatchCity = require("../src/shared/Logic/MatchCity")
local Rng = require("../src/shared/Logic/Rng")
for _, map in MapConfig do
	local layout =
		CityGen.generate(CityPlans[map.Id], DistrictConfig[map.Style], Templates, Rng.new(map.Seed), CityConfig, 1)
	local infos = MatchCity.infos(layout.Placements, Templates, ModelCatalog, MatchConfig)
	local c = {}
	for i, p in layout.Placements do
		if infos[i].Class >= 6 then
			c[p.Template] = (c[p.Template] or 0) + 1
		end
	end
	local parts = {}
	for k, v in c do
		table.insert(parts, k .. "=" .. v)
	end
	table.sort(parts)
	print(map.Id, table.concat(parts, " "))
end

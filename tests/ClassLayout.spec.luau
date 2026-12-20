-- Etapa 01 (17/12): classes 6 a 13 do Garden Village: quantidade, classe, HP e XP de cada modelo na cidade real.
local Templates = require("../src/shared/Buildings/Templates")
local MapConfig = require("../src/shared/Config/MapConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local CityConfig = require("../src/shared/Config/CityConfig")
local DistrictConfig = require("../src/shared/Config/DistrictConfig")
local ModelCatalog = require("../src/shared/Config/ModelCatalog")
local MatchConfig = require("../src/shared/Config/MatchConfig")
local DifficultyConfig = require("../src/shared/Config/DifficultyConfig")
local RunConfig = require("../src/shared/Config/RunConfig")
local CityGen = require("../src/shared/Logic/CityGen")
local MatchCity = require("../src/shared/Logic/MatchCity")
local Resistance = require("../src/shared/Logic/Resistance")
local Rng = require("../src/shared/Logic/Rng")

local map = MapConfig[1]
local scale = 1
for _, d in DifficultyConfig do
	if d.Id == RunConfig.City.Difficulty then
		scale = d.MapScale
	end
end
local layout =
	CityGen.generate(CityPlans[map.Id], DistrictConfig[map.Style], Templates, Rng.new(map.Seed), CityConfig, scale)
local infos = MatchCity.infos(layout.Placements, Templates, ModelCatalog, MatchConfig)
local cfg = MatchConfig.Resistance

-- modelo, classe, quantidade MÍNIMA na cidade (dificuldade de RunConfig.City). Era exata (57/33/25/4/4/6/9/1) até a
-- etapa 02 (17/12): as quatro regiões novas somam torres, então o piso é a contagem de antes da expansão.
local EXPECTED = {
	{ "GlassTower", 6, 57 },
	{ "OfficeTower", 7, 33 },
	{ "Tower", 8, 25 },
	{ "Museum", 9, 4 },
	{ "TwinTowers", 10, 4 },
	{ "SpireTower", 11, 6 },
	{ "Skyscraper", 12, 9 },
	{ "Stadium", 13, 1 },
	-- etapa 03 (17/12): megaconstruções
	{ "ShoppingMall", 8, 2 }, -- 19/12: 3 viraram prédio grande (pedido do Carlos)
	{ "ConventionCenter", 9, 1 }, -- 19/12: 3 do canto NE viraram Skyscraper (pedido do Carlos),
	{ "NuclearPlant", 10, 3 },
	{ "CargoShip", 10, 5 },
	{ "CruiseShip", 11, 3 },
	{ "SuspensionBridge", 11, 0 }, -- removida do mapa (CityPlans Removed, 18/12)
	{ "GlassTowerSlim", 6, 1 }, -- 18/12: torres finas no lugar das fontes
	{ "OfficeTowerSlim", 7, 1 },
	{ "TowerSlim", 8, 1 },
	{ "ConventionCenterSlim", 9, 1 }, -- 19/12: shopping (262,136) -> centro de convenções encolhido
	{ "SuperSkyscraper", 12, 4 },
	{ "MegaStadium", 13, 0 }, -- 19/12: trocados por MegaTower (pedido do Carlos)
	{ "SpaceCenter", 13, 2 },
	{ "MegaTower", 13, 5 },
	{ "GrandSpire", 13, 1 },
}

return function(t)
	t.test("classes 6 a 13: quantidade e classe de cada modelo", function()
		local counts, classes = {}, {}
		for i, p in layout.Placements do
			counts[p.Template] = (counts[p.Template] or 0) + 1
			classes[p.Template] = infos[i].Class
		end
		for _, e in EXPECTED do
			if e[3] > 0 then
				t.equal(classes[e[1]], e[2])
			end
			t.truthy((counts[e[1]] or 0) >= e[3], `{e[1]}: {counts[e[1]]} < {e[3]}`)
		end
		for i, info in infos do
			if info.Class >= 6 then
				local ok = false
				for _, e in EXPECTED do
					ok = ok or e[1] == layout.Placements[i].Template
				end
				t.truthy(ok, layout.Placements[i].Template)
			end
			t.truthy(info.Class <= #cfg.Classes)
		end
	end)

	t.test("HP e XP ficam na faixa da classe (1 a MaxScale vezes a base)", function()
		for i, info in infos do
			if info.Class >= 6 then
				local c = cfg.Classes[info.Class]
				-- modelo com Scale fixo (megas) pode passar de MaxScale
				local top = math.max(cfg.MaxScale, (cfg.Scale or {})[layout.Placements[i].Template] or 0)
				t.truthy(info.MaxHp >= c.Hp - 1e-6 and info.MaxHp <= c.Hp * top + 1e-6)
				t.truthy(info.Xp >= c.Xp - 1 and info.Xp <= c.Xp * top + 1)
			end
		end
	end)

	t.test("dano: 20% por classe acima da forma, classe 14 aceita", function()
		t.near(Resistance.factor(cfg, 14, 14), 1)
		t.near(Resistance.factor(cfg, 14, 13), cfg.PerClass)
		t.near(Resistance.factor(cfg, 13, 6), cfg.PerClass ^ 7)
		t.equal(#cfg.Classes, 14)
	end)

	t.test("modelos de classe 0 a 5 mantêm o cálculo antigo", function()
		for _, e in { { "TVTower", 5 }, { "RedTower", 5 }, { "Warehouse", 5 } } do
			local class = Resistance.classOf(cfg, e[1], 26)
			t.equal(class, e[2])
		end
	end)
end

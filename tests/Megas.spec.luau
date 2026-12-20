-- Etapa 03 (17/12): megaconstruções (classes 8 a 14) e a classe 14.
local Templates = require("../src/shared/Buildings/Templates")
local MapConfig = require("../src/shared/Config/MapConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local CityConfig = require("../src/shared/Config/CityConfig")
local DistrictConfig = require("../src/shared/Config/DistrictConfig")
local DifficultyConfig = require("../src/shared/Config/DifficultyConfig")
local ModelCatalog = require("../src/shared/Config/ModelCatalog")
local MatchConfig = require("../src/shared/Config/MatchConfig")
local MovementConfig = require("../src/shared/Config/MovementConfig")
local RegionConfig = require("../src/shared/Config/RegionConfig")
local WreckConfig = require("../src/shared/Config/WreckConfig")
local CityGen = require("../src/shared/Logic/CityGen")
local MatchCity = require("../src/shared/Logic/MatchCity")
local Regions = require("../src/shared/Logic/Regions")
local Resistance = require("../src/shared/Logic/Resistance")
local Rng = require("../src/shared/Logic/Rng")
local Wreck = require("../src/shared/Logic/Wreck")

-- modelo, classe, HP, XP, quantidade na cidade (Normal)
local MEGAS = {
	{ "ShoppingMall", 8, 12600, 2200, 2 }, -- 19/12: 3 viraram prédio grande (pedido do Carlos)
	{ "ConventionCenter", 9, 17000, 3400, 1 }, -- 19/12: 3 do canto NE viraram Skyscraper,
	{ "NuclearPlant", 10, 22500, 4900, 3 },
	{ "CargoShip", 10, 22500, 4900, 5 },
	{ "CruiseShip", 11, 30000, 5900, 3 },
	{ "SuspensionBridge", 11, 30000, 5900, 0 }, -- removida do mapa (CityPlans Removed, 18/12)
	{ "SuperSkyscraper", 12, 40500, 8600, 4 },
	{ "MegaStadium", 13, 65000, 14000, 0 }, -- 19/12: trocados por MegaTower (pedido do Carlos)
	{ "SpaceCenter", 13, 65000, 14000, 2 },
	{ "MegaTower", 13, 100000, 21538, 5 },
	{ "GrandSpire", 13, 140000, 30154, 1 },
}

local map = MapConfig[1]
local scale = 1
for _, d in DifficultyConfig do
	if d.Id == "Normal" then
		scale = d.MapScale
	end
end
local plan = CityPlans[map.Id]
local layout = CityGen.generate(plan, DistrictConfig[map.Style], Templates, Rng.new(map.Seed), CityConfig, scale)
local infos = MatchCity.infos(layout.Placements, Templates, ModelCatalog, MatchConfig)
local cfg = MatchConfig.Resistance

return function(t)
	t.test("megas: classe, vida e XP de cada modelo batem com a tabela", function()
		for _, m in MEGAS do
			local template = Templates[m[1]]
			t.truthy(template ~= nil, m[1])
			local min, max = MatchCity.bounds(template)
			local value = MatchCity.value(max[1] - min[1], max[3] - min[3], max[2] - min[2], 1, MatchConfig)
			local class, hp, xp = Resistance.stats(cfg, m[1], "Building", value)
			t.equal(class, m[2])
			t.near(hp, m[3])
			t.near(xp, m[4])
		end
	end)

	t.test("megas: GrandSpire é 1,4x a MegaTower sem reaplicar o volume (mesmo com valor enorme)", function()
		local _, hpTower, xpTower = Resistance.stats(cfg, "MegaTower", "Building", 5000)
		local _, hpSpire, xpSpire = Resistance.stats(cfg, "GrandSpire", "Building", 5000)
		t.near(hpTower, 100000)
		t.near(xpTower, 21538)
		t.near(hpSpire, 140000)
		t.near(xpSpire, 30154)
		t.near(cfg.Scale.GrandSpire / cfg.Scale.MegaTower, 1.4)
	end)

	t.test("megas: sem Scale cadastrado a escala por volume continua valendo (Stadium)", function()
		local _, hpSmall = Resistance.stats(cfg, "Stadium", "Building", 560)
		local _, hpBig = Resistance.stats(cfg, "Stadium", "Building", 560 * 4)
		t.near(hpSmall, 65000)
		t.truthy(hpBig > hpSmall)
	end)

	t.test("megas: cada lote é UM alvo (um Info por colocação, uma classe, um XP)", function()
		local counts = {}
		for i, p in layout.Placements do
			counts[p.Template] = (counts[p.Template] or 0) + 1
			t.truthy(infos[i].Xp > 0 or infos[i].Class == 0)
		end
		for _, m in MEGAS do
			t.equal(counts[m[1]] or 0, m[5])
		end
	end)

	t.test("megas: planta sem problemas e nenhum mega fora da etapa (Tier 7 cabe)", function()
		t.equal(#layout.Problems, 0)
		for _, m in MEGAS do
			t.equal(Templates[m[1]].Tier, 7)
		end
	end)

	t.test("megas: Industrial Complex e Mega Port ganham desafio de classe alta; Grand Spire na Upper City", function()
		local def = RegionConfig.Maps.GardenVillage
		local set = Regions.compile(def.Default.Id, def.Regions, plan.Width, plan.Depth, layout.Size[1], layout.Size[2])
		local byRegion = {}
		for i, p in layout.Placements do
			local id = Regions.find(set, p.X, p.Z)
			byRegion[id] = byRegion[id] or {}
			byRegion[id][p.Template] = (byRegion[id][p.Template] or 0) + 1
			t.truthy(infos[i].Class >= 0)
		end
		t.equal(byRegion.IndustrialComplex.NuclearPlant, 3)
		t.truthy((byRegion.IndustrialComplex.SpaceCenter or 0) >= 1)
		t.equal(byRegion.MegaPort.CruiseShip, 3)
		t.equal(byRegion.MegaPort.SuspensionBridge, nil) -- removida do mapa
		t.equal(byRegion.MegaPort.CargoShip, 5)
		t.equal(byRegion.UpperCity.GrandSpire, 1)
		t.equal(byRegion.UpperCity.MegaTower, 5)
		t.equal(byRegion.UpperCity.MegaStadium, nil) -- trocados por MegaTower
	end)

	t.test("megas: XP de nenhum modelo passa de 30% da cidade sozinho (nenhum lote domina)", function()
		local total, byTemplate = 0, {}
		for i, p in layout.Placements do
			total += infos[i].Xp
			byTemplate[p.Template] = (byTemplate[p.Template] or 0) + infos[i].Xp
		end
		for _, m in MEGAS do
			t.truthy((byTemplate[m[1]] or 0) / total < 0.3, m[1])
		end
	end)

	t.test("ponte: a faixa central do piso fica livre de ponta a ponta (travessia sem a superestrutura)", function()
		local bridge = Templates.SuspensionBridge
		for i, b in bridge.Boxes do
			if b.Min[1] < 7.5 and b.Max[1] > -7.5 then
				-- só o piso (fino, abaixo do degrau do personagem) ou travessas altas passam pela faixa
				local floor = (b.Max[2] - b.Min[2]) <= MovementConfig.MaxStepHeight
				t.truthy(floor or b.Min[2] >= 12, `bloco {i} ({b.Role}) tranca a faixa central`)
			end
		end
	end)

	t.test("destroços: megas fortes tombam (Landmarks), os comuns não", function()
		for _, name in { "SuperSkyscraper", "MegaStadium", "SpaceCenter", "MegaTower", "GrandSpire" } do
			t.truthy(WreckConfig.Landmarks.Templates[name] == true, name)
		end
		t.truthy(WreckConfig.Landmarks.Templates.Skyscraper == nil)
		t.truthy(WreckConfig.Landmarks.Seconds > WreckConfig.Collapse.Seconds)
		t.truthy(WreckConfig.Landmarks.MaxTilt > WreckConfig.Collapse.MaxTilt)
	end)

	t.test("destroços: fallAxis faz o topo andar para o lado pedido", function()
		for _, d in { { 1, 0 }, { 0, -1 }, { 3, 4 }, { -2, 5 } } do
			local ax, az = Wreck.fallAxis(d[1], d[2])
			t.truthy(ax ~= nil and az ~= nil)
			-- topo gira de (0,1,0) em volta do eixo u: anda para u x y = (-uz, 0, ux)
			local len = math.sqrt(d[1] ^ 2 + d[2] ^ 2)
			t.near(-(az :: number), d[1] / len)
			t.near(ax :: number, d[2] / len)
		end
		local nx, nz = Wreck.fallAxis(0, 0)
		t.truthy(nx == nil and nz == nil)
	end)
end

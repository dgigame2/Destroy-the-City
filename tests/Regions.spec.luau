local Regions = require("../src/shared/Logic/Regions")
local RegionConfig = require("../src/shared/Config/RegionConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local AmbientConfig = require("../src/shared/Config/AmbientConfig")

-- planta 100x100 unidades numa grade de 600x600 studs (centrada na origem)
local function set()
	return Regions.compile("Rest", {
		{ Id = "A", Rects = { { 0, 0, 50, 100 } } },
		{ Id = "B", Rects = { { 50, 0, 100, 100 } } },
		{ Id = "Rest", Rects = nil },
	}, 100, 100, 600, 600)
end

return function(t)
	t.test("regiões: rect devolve o retângulo do ponto; região padrão não tem", function()
		local s = set()
		t.equal(Regions.rect(s, -150, 0)[1], -300)
		t.equal(Regions.rect(s, -150, 0)[3], 0)
		t.equal(Regions.rect(s, 1000, 0), nil)
	end)

	t.test("regiões: ponto cai na região certa (planta -> studs centrados)", function()
		local s = set()
		t.equal(Regions.find(s, -150, 0), "A")
		t.equal(Regions.find(s, 150, 0), "B")
		t.equal(Regions.find(s, 1000, 0), "Rest") -- fora de todas = padrão
	end)

	t.test("regiões: escala da dificuldade não muda a região (frações)", function()
		local s = Regions.compile("Rest", { { Id = "A", Rects = { { 0, 0, 50, 100 } } } }, 200, 200, 1200, 1200)
		t.equal(Regions.find(s, -300, 0), "A")
		t.equal(Regions.find(s, 300, 0), "Rest")
	end)

	t.test("regiões: histerese - na borda não pisca", function()
		local s = set()
		-- em A, cruza a linha x=0 por pouco: continua A
		t.equal(Regions.step(s, "A", 5, 0, 18), "A")
		t.equal(Regions.step(s, "A", 17, 0, 18), "A")
		-- passou da margem: troca para B
		t.equal(Regions.step(s, "A", 19, 0, 18), "B")
		-- e na volta também só troca depois da margem
		t.equal(Regions.step(s, "B", -10, 0, 18), "B")
		t.equal(Regions.step(s, "B", -19, 0, 18), "A")
	end)

	t.test("regiões: sem região atual ou no padrão entra direto", function()
		local s = set()
		t.equal(Regions.step(s, nil, -150, 0, 18), "A")
		t.equal(Regions.step(s, "Rest", -150, 0, 18), "A")
		t.equal(Regions.step(s, "A", 900, 0, 18), "Rest")
	end)

	t.test("regiões: config de todos os mapas é válida e sem ids repetidos", function()
		for mapId, def in RegionConfig.Maps do
			local plan = CityPlans[mapId]
			t.truthy(plan ~= nil)
			local seen = { [def.Default.Id] = true }
			for _, r in def.Regions do
				t.truthy(not seen[r.Id])
				seen[r.Id] = true
				t.truthy(r.Name ~= "" and r.Info ~= "" and r.Recommended ~= "")
				for _, rc in r.Rects or {} do
					t.truthy(rc[1] < rc[3] and rc[2] < rc[4])
					t.truthy(rc[1] >= 0 and rc[2] >= 0 and rc[3] <= plan.Width and rc[4] <= plan.Depth)
				end
			end
		end
	end)

	t.test("regiões: Garden Village - centro é a praça e o canto é o padrão", function()
		local def = RegionConfig.Maps.GardenVillage
		local plan = CityPlans.GardenVillage
		local defs = {}
		for _, r in def.Regions do
			table.insert(defs, r)
		end
		local s = Regions.compile(def.Default.Id, defs, plan.Width, plan.Depth, plan.Width * 6, plan.Depth * 6)
		t.equal(
			Regions.find(s, (116 / plan.Width - 0.5) * plan.Width * 6, (104 / plan.Depth - 0.5) * plan.Depth * 6),
			"Plaza"
		)
		t.equal(
			Regions.find(s, (4 / plan.Width - 0.5) * plan.Width * 6, (4 / plan.Depth - 0.5) * plan.Depth * 6),
			"Suburbs"
		)
		local airport =
			Regions.find(s, (90 / plan.Width - 0.5) * plan.Width * 6, (160 / plan.Depth - 0.5) * plan.Depth * 6)
		t.equal(airport, "Airport")
	end)

	t.test("regiões: toda chave de AmbientConfig.Regions é id de região de algum mapa", function()
		local ids = {}
		for _, def in RegionConfig.Maps do
			for _, r in def.Regions do
				ids[r.Id] = true
			end
		end
		for key in AmbientConfig.Regions do
			t.truthy(ids[key])
		end
	end)
end

local TerrainMesh = require("../src/shared/Logic/TerrainMesh")

return function(t)
	t.test("chão único: só placas de chão visual dentro da malha ficam invisíveis", function()
		for _, name in { "Lot", "Wild", "Sand", "Base", "Slope", "Headland", "Meadow" } do
			t.truthy(TerrainMesh.isCovered(name, -100, 100, -100, 100))
		end
		for _, name in { "Road", "Walk", "Line", "Plaza", "Water", "Foam", "Quay", "Bay", "Inlet", "Bank", "Cloud" } do
			t.falsy(TerrainMesh.isCovered(name, -100, 100, -100, 100))
		end
	end)

	t.test("chão único: placa que passa da borda da malha continua visível", function()
		t.truthy(TerrainMesh.isCovered("Meadow", -3290, 3290, -3119, 3119))
		t.falsy(TerrainMesh.isCovered("Meadow", 3000, 4000, 0, 10))
		t.falsy(TerrainMesh.isCovered("Meadow", 0, 10, -3500, -3000))
		t.falsy(TerrainMesh.isCovered("Meadow", 4000, 5000, 4000, 5000))
	end)

	t.test("chão único: versão, mapa e escala precisam bater", function()
		local want = { LayoutVersion = 16, Map = "GardenVillage", Scale = 1.414 }
		t.truthy(TerrainMesh.matches({ LayoutVersion = 16, Map = "GardenVillage", Scale = 1.414 }, want))
		t.falsy(TerrainMesh.matches({ LayoutVersion = 15, Map = "GardenVillage", Scale = 1.414 }, want))
		t.falsy(TerrainMesh.matches({ LayoutVersion = 16, Map = "Other", Scale = 1.414 }, want))
		t.falsy(TerrainMesh.matches({ LayoutVersion = 16, Map = "GardenVillage", Scale = 1 }, want))
		t.falsy(TerrainMesh.matches({}, want))
	end)
end

local StreetMesh = require("../src/shared/Logic/StreetMesh")

return function(t)
	t.test("ruas únicas: só placas de rua são substituídas", function()
		for _, name in { "Road", "Walk", "Line", "Asphalt", "Runway" } do
			t.truthy(StreetMesh.isStreetSlab(name))
		end
		for _, name in { "Lot", "Plaza", "Water", "Sea", "Base", "Bank", "Wild", "Sand", "Quay" } do
			t.falsy(StreetMesh.isStreetSlab(name))
		end
	end)

	t.test("ruas únicas: nomes das malhas", function()
		t.truthy(StreetMesh.isStreetMesh("StreetAsphalt_1"))
		t.truthy(StreetMesh.isStreetMesh("StreetWalk_12"))
		t.truthy(StreetMesh.isStreetMesh("StreetRunway_3"))
		t.falsy(StreetMesh.isStreetMesh("Road"))
	end)

	t.test("ruas únicas: versão, mapa e escala precisam bater", function()
		local want = { LayoutVersion = 16, Map = "GardenVillage", Scale = 1 }
		t.truthy(StreetMesh.matches({ LayoutVersion = 16, Map = "GardenVillage", Scale = 1 }, want))
		t.falsy(StreetMesh.matches({ LayoutVersion = 15, Map = "GardenVillage", Scale = 1 }, want))
		t.falsy(StreetMesh.matches({ LayoutVersion = 16, Map = "Other", Scale = 1 }, want))
		t.falsy(StreetMesh.matches({ LayoutVersion = 16, Map = "GardenVillage", Scale = 2 }, want))
		t.falsy(StreetMesh.matches({}, want))
	end)
end

local Road = require("../src/shared/Logic/RoadGeometry")
local CityGen = require("../src/shared/Logic/CityGen")

return function(t)
	t.test("relevo em gramado livre conserva a borda e aborta antes de elevar um alvo", function()
		local grid = { Width = 12, Depth = 12, Kind = {}, Height = {}, Occupied = {} }
		for i = 1, 144 do
			grid.Kind[i], grid.Height[i] = "Lot", 0.05
		end
		local config = { X = 6, Z = 6, Radius = 3, Step = 0.36, Round = true }
		local place = { Grid = grid } :: any
		local mid = 6 * 12 + 6 + 1
		grid.Occupied[mid + 2] = true
		t.equal(CityGen.raisePocket(place, config, 0.05), 0)
		t.near(grid.Height[mid], 0.05)
		grid.Occupied[mid + 2] = false
		t.equal(CityGen.raisePocket(place, config, 0.05), 13)
		t.near(grid.Height[mid], 1.13)
		t.near(grid.Height[mid] - grid.Height[mid + 1], 0.36)
		t.near(grid.Height[mid + 3], 0.05)
	end)

	t.test("ligacao pos-geracao conecta asfalto e preserva calçada, sem mover alvos", function()
		local grid = { Width = 8, Depth = 8, Kind = {}, Height = {}, Occupied = {} }
		for z = 0, 7 do
			for x = 0, 7 do
				local edge = if x == 1 or x == 5 then "Road" else "Lot"
				grid.Kind[z * 8 + x + 1] = edge
				grid.Height[z * 8 + x + 1] = 0.15
			end
		end
		local section = { Axis = "X", First = 1, Last = 5, Edge = 2, Width = 4 }
		local before = table.clone(grid.Kind)
		local sample = 3 * 8 + 3 + 1
		grid.Occupied[sample] = true
		t.falsy(CityGen.connectRoad({ Grid = grid } :: any, section, 0.15, 0.3))
		for i, value in before do
			t.equal(grid.Kind[i], value)
		end
		grid.Occupied[sample] = nil
		t.truthy(CityGen.connectRoad({ Grid = grid } :: any, section, 0.15, 0.3))
		for x = 1, 5 do
			for z = 2, 5 do
				t.equal(grid.Kind[z * 8 + x + 1], "Road")
			end
		end
		t.equal(grid.Kind[1 * 8 + 3 + 1], "Walk")
	end)

	t.test("eixo continuo conserva as duas pontas e arredonda o canto em tangencia", function()
		local points = Road.round({ { -40, 0 }, { 0, 0 }, { 0, 40 } }, 12, 6)
		t.equal(#points, 9)
		t.equal(points[1][1], -40)
		t.equal(points[2][1], -12)
		t.equal(points[2][2], 0)
		t.equal(points[8][1], 0)
		t.equal(points[8][2], 12)
		t.equal(points[9][2], 40)
		for i = 2, #points do
			t.truthy(Road.distance(points[i - 1], points[i]) > 0)
			t.truthy(points[i][1] >= points[i - 1][1] and points[i][2] >= points[i - 1][2])
		end
		t.truthy(points[5][1] < 0 and points[5][2] > 0)
	end)

	t.test("canto curto preserva espaco para o proximo segmento", function()
		local points = Road.round({ { -3, 0 }, { 0, 0 }, { 0, 1 }, { 3, 1 } }, 12, 2)
		t.truthy(points[4][2] < points[5][2])
		t.truthy(points[4][2] < 0.5 and points[5][2] > 0.5)
	end)
end

-- Rede de ruas sem beco (CityGen.tidyStreets / deadEnds / plazaRing), LayoutVersion 18.
local CityPlans = require("../src/shared/Config/CityPlans")
local MapConfig = require("../src/shared/Config/MapConfig")
local DifficultyConfig = require("../src/shared/Config/DifficultyConfig")
local CityGen = require("../src/shared/Logic/CityGen")
local Rng = require("../src/shared/Logic/Rng")

local function road(width, ...)
	return { Width = width, Points = { ... } }
end

local OPTS = { Reach = 16, Trim = 6, Gap = 5, Blocked = {} }

return function(t)
	t.test("rede: toco curto depois do último cruzamento é cortado", function()
		local fixed = { road(3, { 10, -20 }, { 10, 20 }), road(3, { 30, -20 }, { 30, 20 }) }
		-- a grade supôs avenida em x 5, mas ela está em x 10
		local out = CityGen.tidyStreets(fixed, { road(2, { 5, 0 }, { 30, 0 }) }, OPTS)
		t.equal(#out, 3)
		t.near(out[3].Points[1][1], 10)
		t.near(out[3].Points[#out[3].Points][1], 30)
		t.equal(#CityGen.deadEnds(out), 4) -- só as pontas das duas avenidas
	end)

	t.test("rede: ponta solta estica até a rua da frente e para na beirada (sem cruzar o eixo)", function()
		local fixed = { road(3, { 0, 0 }, { 40, 0 }), road(3, { 0, 20 }, { 40, 20 }) }
		local out = CityGen.tidyStreets(fixed, { road(2, { 20, 0 }, { 20, 10 }) }, OPTS)
		t.equal(#out, 3)
		local tip = out[3].Points[#out[3].Points]
		t.near(tip[1], 20)
		t.near(tip[2], 20 - (1.5 + 0.5)) -- meia avenida + meia largura da rua / 2
		t.equal(#CityGen.deadEnds(out), 4) -- só as pontas das duas avenidas
	end)

	t.test("rede: rua sem saída longe de tudo some, e a vizinha que ficou solta também", function()
		local fixed = { road(3, { 0, -20 }, { 0, 20 }) }
		local streets = { road(2, { 0, 0 }, { 10, 0 }), road(2, { 10, 0 }, { 40, 0 }) }
		local out = CityGen.tidyStreets(fixed, streets, { Reach = 5, Trim = 6, Gap = 5, Blocked = {} })
		t.equal(#out, 1)
	end)

	t.test("rede: não estica para dentro de um buraco (marco) nem mexe na planta", function()
		local fixed = { road(3, { 0, 0 }, { 40, 0 }), road(3, { 0, 20 }, { 40, 20 }) }
		local streets = { road(2, { 20, 0 }, { 20, 10 }) }
		local out =
			CityGen.tidyStreets(fixed, streets, { Reach = 16, Trim = 6, Gap = 5, Blocked = { { 15, 12, 25, 18 } } })
		t.equal(#out, 2)
		t.near(streets[1].Points[2][2], 10) -- a entrada não muda
	end)

	t.test("rede: rua de grade colada e paralela a uma rua da planta some", function()
		local fixed = { road(3, { 0, 0 }, { 0, 40 }), road(3, { -10, 0 }, { 10, 0 }), road(3, { -10, 40 }, { 10, 40 }) }
		local out = CityGen.tidyStreets(fixed, { road(2, { 3, 0 }, { 3, 40 }) }, OPTS)
		t.equal(#out, 3)
	end)

	t.test("rede: anel da praça fechado, fora da elipse, e ponta dentro do anel conta como ligada", function()
		local safe = { 0, 0, 20, 20 }
		local ring = CityGen.plazaRing(safe, 3)
		local pts = ring.Points
		t.truthy(ring.Smooth)
		t.near(pts[1][1], pts[#pts][1])
		t.near(pts[1][2], pts[#pts][2])
		for _, p in pts do
			-- borda de dentro do anel (eixo - meia largura) fica 0,75 fora da elipse
			t.near(math.sqrt((p[1] - 10) ^ 2 + (p[2] - 10) ^ 2), 10 + 0.75 + 1.5)
		end
		local lines = { ring, road(2, { 10, 10 }, { 10, 40 }), road(3, { -5, 40 }, { 25, 40 }) }
		local ends = CityGen.deadEnds(lines, CityGen.plazaEllipse(safe, 3))
		t.equal(#ends, 2) -- só as duas pontas da avenida de baixo; a rua que entra na praça cruza o anel
	end)

	t.test("garden: nenhum beco no meio da cidade (só na costa, para a cidade de fora, e nos pátios)", function()
		local map
		for _, m in MapConfig do
			if m.Id == "GardenVillage" then
				map = m
			end
		end
		local source = CityPlans.GardenVillage
		for _, difficulty in DifficultyConfig do
			local k = difficulty.MapScale
			local plan = CityGen.scalePlan(source, k)
			local lines = CityGen.roadNetwork(plan, Rng.new(map.Seed))
			local ends = CityGen.deadEnds(lines, CityGen.plazaEllipse(plan.SafeZone, plan.Tidy.Ring))
			t.truthy(#ends <= 24, `{difficulty.Name}: {#ends} pontas soltas`)
			for _, p in ends do
				local x, z = p[1] / k, p[2] / k
				local edge = math.min(x, z, source.Width - x, source.Depth - z)
				local inArea = false
				for _, area in source.Areas do
					local r = area.Yard or area.Rect
					inArea = inArea or (x >= r[1] - 1 and x <= r[3] + 1 and z >= r[2] - 1 and z <= r[4] + 1)
				end
				t.truthy(edge <= 12 or inArea, `{difficulty.Name}: beco em ({x}, {z})`)
			end
		end
	end)
end

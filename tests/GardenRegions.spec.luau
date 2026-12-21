-- Etapa 02 (17/12): as quatro regiões novas do Garden Village (Financial, Industrial Complex, Mega Port, Upper City).
local Templates = require("../src/shared/Buildings/Templates")
local MapConfig = require("../src/shared/Config/MapConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local CityConfig = require("../src/shared/Config/CityConfig")
local DistrictConfig = require("../src/shared/Config/DistrictConfig")
local DifficultyConfig = require("../src/shared/Config/DifficultyConfig")
local ModelCatalog = require("../src/shared/Config/ModelCatalog")
local MatchConfig = require("../src/shared/Config/MatchConfig")
local RegionConfig = require("../src/shared/Config/RegionConfig")
local AmbientConfig = require("../src/shared/Config/AmbientConfig")
local CityGen = require("../src/shared/Logic/CityGen")
local MatchCity = require("../src/shared/Logic/MatchCity")
local Regions = require("../src/shared/Logic/Regions")
local Rng = require("../src/shared/Logic/Rng")

local NEW = { "Financial", "IndustrialComplex", "MegaPort", "UpperCity" }
local OLD = { "Plaza", "Stadium", "Park", "Airport", "Industrial", "Freight", "Downtown", "EastTowers" }

local map
for _, m in MapConfig do
	if m.Id == "GardenVillage" then
		map = m
	end
end
local difficulty
for _, d in DifficultyConfig do
	if d.Id == "Normal" then
		difficulty = d
	end
end

local function build()
	return CityGen.generate(
		CityPlans.GardenVillage,
		DistrictConfig[map.Style],
		Templates,
		Rng.new(map.Seed),
		CityConfig,
		difficulty.MapScale
	)
end

local function overlap(a, b)
	return a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4]
end

return function(t)
	local def = RegionConfig.Maps.GardenVillage
	local byId = {}
	for _, r in def.Regions do
		byId[r.Id] = r
	end

	t.test("garden: as quatro regiões novas existem e os IDs antigos continuam", function()
		for _, id in NEW do
			t.truthy(byId[id] ~= nil)
		end
		for _, id in OLD do
			t.truthy(byId[id] ~= nil)
		end
		t.equal(def.Default.Id, "Suburbs")
	end)

	t.test("garden: região nova não invade região antiga nem sai da planta", function()
		local plan = CityPlans.GardenVillage
		for _, id in NEW do
			for _, rect in byId[id].Rects :: any do
				t.truthy(rect[1] >= 0 and rect[2] >= 0 and rect[3] <= plan.Width and rect[4] <= plan.Depth)
				for _, other in def.Regions do
					if other.Id ~= id then
						for _, r2 in other.Rects :: any do
							t.falsy(overlap(rect, r2))
						end
					end
				end
			end
		end
	end)

	t.test("garden: praça segura e caminhos iniciais não mudaram de lugar na planta", function()
		local safe = CityPlans.GardenVillage.SafeZone
		-- LayoutVersion 17: raio 150 no Run, mesmo centro de antes
		t.equal(safe[1], 98.3)
		t.equal(safe[2], 86.28)
		t.equal(safe[3], 133.66)
		t.equal(safe[4], 122)
	end)

	t.test("garden: recomendações crescem com a região e o som das regiões está ligado", function()
		for _, id in NEW do
			t.truthy(string.find(byId[id].Recommended, "LV") ~= nil)
			t.truthy(string.find(byId[id].Recommended, "R") ~= nil)
		end
		t.truthy(AmbientConfig.Regions.Financial ~= nil)
		t.truthy(AmbientConfig.Regions.MegaPort ~= nil)
		t.truthy(AmbientConfig.Regions.UpperCity ~= nil)
	end)

	local layout = build()
	local infos = MatchCity.infos(layout.Placements, Templates, ModelCatalog, MatchConfig)
	local set = Regions.compile(
		def.Default.Id,
		def.Regions,
		CityPlans.GardenVillage.Width,
		CityPlans.GardenVillage.Depth,
		layout.Size[1],
		layout.Size[2]
	)
	local counts = {}
	for _, id in NEW do
		counts[id] = { n = 0, classes = {} }
	end
	for i, p in layout.Placements do
		local c = counts[Regions.find(set, p.X, p.Z)]
		if c then
			c.n += 1
			local class = infos[i].Class
			c.classes[class] = (c.classes[class] or 0) + 1
		end
	end

	t.test("garden: cada região nova tem muitos alvos pequenos além dos marcos (alvo secundário)", function()
		for _, id in NEW do
			t.truthy(counts[id].n >= 300)
			local small = 0
			for class, n in counts[id].classes do
				if class <= 5 then
					small += n
				end
			end
			t.truthy(small >= 100)
		end
	end)

	t.test("garden: classes de cada região batem com o nível recomendado (C7-9, C10-12)", function()
		local fin = counts.Financial.classes
		t.truthy((fin[7] or 0) >= 10 and (fin[8] or 0) >= 5 and (fin[9] or 0) >= 1) -- 19/12: centros de convenções e 1 museu do canto NE viraram prédio (pedido do Carlos)
		t.truthy((counts.IndustrialComplex.classes[10] or 0) >= 2)
		t.truthy((counts.MegaPort.classes[10] or 0) >= 2)
		local up = counts.UpperCity.classes
		t.truthy((up[11] or 0) >= 10 and (up[12] or 0) >= 10)
	end)

	t.test("garden: planta nova sem problemas e gerada duas vezes dá as mesmas posições", function()
		t.equal(#layout.Problems, 0)
		local again = build()
		t.equal(#again.Placements, #layout.Placements)
		for i, p in layout.Placements do
			local q = again.Placements[i]
			t.equal(q.Template, p.Template)
			t.equal(q.X, p.X)
			t.equal(q.Z, p.Z)
			t.equal(q.Rotation, p.Rotation)
		end
	end)

	t.test("garden: nenhuma construção dentro da água do porto nem da praça", function()
		local grid = layout.Grid
		for _, p in layout.Placements do
			local r = p.Cells
			for x = r[1], r[3] - 1 do
				for z = r[2], r[4] - 1 do
					local kind = grid.Kind[z * grid.Width + x + 1]
					if kind == "Water" then
						-- só navios (e a lança dos guindastes) ficam sobre a baía
						t.truthy(
							p.Template == "CargoShip"
								or p.Template == "CruiseShip"
								or p.Template == "SuspensionBridge"
								or p.Template == "Crane"
						)
					end
				end
			end
			t.falsy(CityGen.inSafeZone(layout.SafeZone :: any, p.X, p.Z))
		end
	end)

	t.test("garden: a bacia do porto conecta ao mar (boca sem faixa de terra)", function()
		local grid = layout.Grid
		local w, d, r = grid.Width, grid.Depth, grid.Harbor :: { number }
		-- da bacia, andando só por água (Water/Sea), chega no mar dentro da largura da bacia
		local start = ((r[2] + r[4]) // 2) * w + (r[1] + r[3]) // 2 + 1
		local seen, queue, head = { [start] = true }, { start }, 1
		local sea = false
		while head <= #queue and not sea do
			local i = queue[head]
			head += 1
			local x, z = (i - 1) % w, (i - 1) // w
			sea = grid.Kind[i] == "Sea" and x >= r[1] and x < r[3]
			for _, o in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local nx, nz = x + o[1], z + o[2]
				local j = nz * w + nx + 1
				local k = grid.Kind[j]
				if nx >= 0 and nz >= 0 and nx < w and nz < d and not seen[j] and (k == "Water" or k == "Sea") then
					seen[j] = true
					table.insert(queue, j)
				end
			end
		end
		t.truthy(sea)
		-- a boca tem a largura toda da bacia: cada coluna da bacia desce em água até o mar
		for x = r[1], r[3] - 1 do
			local z = r[4]
			while grid.Kind[z * w + x + 1] == "Water" do
				z += 1
			end
			t.equal(grid.Kind[z * w + x + 1], "Sea")
		end
	end)
end

-- Conta as fileiras de 4+ galpões em linha (Logic/ContainerYard.rows) em cada mapa e dificuldade.
-- Uso: lune run yardrows
local Templates = require("../src/shared/Buildings/Templates")
local MapConfig = require("../src/shared/Config/MapConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local CityConfig = require("../src/shared/Config/CityConfig")
local DistrictConfig = require("../src/shared/Config/DistrictConfig")
local DifficultyConfig = require("../src/shared/Config/DifficultyConfig")
local ContainerYardConfig = require("../src/shared/Config/ContainerYardConfig")
local CityGen = require("../src/shared/Logic/CityGen")
local ContainerYard = require("../src/shared/Logic/ContainerYard")
local Rng = require("../src/shared/Logic/Rng")

for _, map in MapConfig do
	for dname, difficulty in DifficultyConfig do
		local layout = CityGen.generate(
			CityPlans[map.Id],
			DistrictConfig[map.Style],
			Templates,
			Rng.new(map.Seed),
			CityConfig,
			difficulty.MapScale
		)
		local items, warehouses = {}, 0
		local fp = Templates.Warehouse.Footprint
		for index, p in layout.Placements do
			if p.Template == "Warehouse" then
				warehouses += 1
				local w, d = fp[1], fp[2]
				if math.round(p.Rotation / 90) % 2 == 1 then
					w, d = d, w
				end
				table.insert(items, { Index = index, X = p.X, Z = p.Z, W = w, D = d })
			end
		end
		local rows = ContainerYard.rows(ContainerYardConfig, items)
		local lines = {}
		for _, ids in rows do
			local p = layout.Placements[ids[1]]
			local near = {}
			for _, q in layout.Placements do
				if
					(q.Template == "Crane" or q.Template == "OilTank")
					and math.abs(q.X - p.X) < 70
					and math.abs(q.Z - p.Z) < 70
				then
					near[q.Template] = (near[q.Template] or 0) + 1
				end
			end
			table.insert(
				lines,
				`{#ids}@({math.round(p.X)},{math.round(p.Z)}) guindaste={near.Crane or 0} tanques={near.OilTank or 0}`
			)
		end
		print(`{map.Id} {dname}: {warehouses} galpões, {#rows} fileiras de 4+ {table.concat(lines, " ")}`)
	end
end

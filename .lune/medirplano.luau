-- Confere as medidas feitas à mão na planta (PocketTerrain, Links, ServiceAprons) nas três dificuldades e sugere o
-- gramado livre mais perto quando um platô não cabe mais. Também lista pedaços de rua soltos (sem ligação com a
-- rede principal). Só lê e imprime. Uso: lune run medirplano [GardenVillage]
local process = require("@lune/process")

local Templates = require("../src/shared/Buildings/Templates")
local MapConfig = require("../src/shared/Config/MapConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local CityConfig = require("../src/shared/Config/CityConfig")
local DistrictConfig = require("../src/shared/Config/DistrictConfig")
local DifficultyConfig = require("../src/shared/Config/DifficultyConfig")
local CityGen = require("../src/shared/Logic/CityGen")
local Rng = require("../src/shared/Logic/Rng")

local mapId = process.args[1] or "GardenVillage"
local map
for _, m in MapConfig do
	if m.Id == mapId then
		map = m
	end
end
assert(map, `mapa desconhecido: {mapId}`)
local plan = CityPlans[map.Id]

for _, difficulty in DifficultyConfig do
	local layout =
		CityGen.generate(plan, DistrictConfig[map.Style], Templates, Rng.new(map.Seed), CityConfig, difficulty.MapScale)
	local grid = layout.Grid
	local W = grid.Width
	print(
		`== {difficulty.Name} (escala {difficulty.MapScale}, malha {W} x {grid.Depth}): Problems {#layout.Problems}, alvos {#layout.Placements}, Links {layout.ConnectedRoadLinks}/{#((
			plan.Links or {}
		)[W] or {})}, Aprons {layout.ServiceApronCells}, platôs {layout.RaisedGroundCells}`
	)
	for _, p in layout.Problems do
		print("   problema: " .. p)
	end
	local ground = CityConfig.Heights.Lot
	local function free(x: number, z: number): boolean
		local i = if x >= 0 and z >= 0 and x < W and z < grid.Depth then z * W + x + 1 else nil
		return i ~= nil and not grid.Occupied[i] and grid.Kind[i] == "Lot" and grid.Height[i] == ground
	end
	for k, hill in (plan.PocketTerrain or {})[W] or {} do
		local center = hill.Z * W + hill.X + 1
		local raised = grid.Height[center] ~= ground
		local function fits(cx: number, cz: number, radius: number): boolean
			local safe = radius + 1
			for dz = -safe, safe do
				for dx = -safe, safe do
					if (not hill.Round or dx * dx + dz * dz <= safe * safe) and not free(cx + dx, cz + dz) then
						return false
					end
				end
			end
			return true
		end
		if raised then
			print(`   platô {k} ({hill.X}, {hill.Z}) ok`)
		else
			-- o mesmo raio primeiro; se não houver gramado, raios menores (até 8)
			for radius = hill.Radius, 8, -1 do
				local best, bx, bz = math.huge, nil, nil
				for dz = -150, 150 do
					for dx = -150, 150 do
						local d = dx * dx + dz * dz
						if d < best and fits(hill.X + dx, hill.Z + dz, radius) then
							best, bx, bz = d, hill.X + dx, hill.Z + dz
						end
					end
				end
				if bx then
					print(
						`   platô {k} ({hill.X}, {hill.Z}) NÃO CABE -> sugestão X = {bx}, Z = {bz}, Radius = {radius} (a {math.round(
							math.sqrt(best)
						)} células)`
					)
					break
				end
			end
		end
	end
	-- pedaços de rua: componentes de células Road (4 vizinhos)
	local seen = {}
	local parts = {}
	for i = 1, W * grid.Depth do
		if grid.Kind[i] == "Road" and not seen[i] then
			local list, k = { i }, 1
			seen[i] = true
			local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
			while k <= #list do
				local j = list[k]
				k += 1
				local x, z = (j - 1) % W, (j - 1) // W
				x0, z0, x1, z1 = math.min(x0, x), math.min(z0, z), math.max(x1, x), math.max(z1, z)
				for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
					local nx, nz = x + d[1], z + d[2]
					if nx >= 0 and nz >= 0 and nx < W and nz < grid.Depth then
						local n = nz * W + nx + 1
						if not seen[n] and grid.Kind[n] == "Road" then
							seen[n] = true
							table.insert(list, n)
						end
					end
				end
			end
			table.insert(parts, { n = #list, box = { x0, z0, x1, z1 } })
		end
	end
	table.sort(parts, function(a, b)
		return a.n > b.n
	end)
	print(`   pedaços de rua: {#parts} (maior {parts[1] and parts[1].n or 0} células)`)
	for k = 2, #parts do
		local b = parts[k].box
		print(`     solto: {parts[k].n} células, células x {b[1]}..{b[3]} z {b[2]}..{b[4]}`)
	end
end

-- As três cidades montadas de verdade (CityGen + CityTerrain + modelos), conferindo as 9 verificações do mapa
-- que dá para medir nos dados:
--   OVERLAPS: nenhuma peça entra em outra (chão, construções, decoração e barreiras, todas juntas);
--   FLOATING/NO FOOTING: toda construção apoiada no chão da célula mais alta que ocupa;
--   UNREACHABLE/NO WAY OUT: sem pulo na run, todo chão é degrau que dá para subir andando; cada zona tem
--     pontos de nascer na rua e encosta na zona seguinte;
--   SHOULDN'T REACH: paredes invisíveis em toda a costa (ninguém entra no mar), mais altas que o maior jogador;
local Templates = require("../src/shared/Buildings/Templates")
local MapConfig = require("../src/shared/Config/MapConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local CityConfig = require("../src/shared/Config/CityConfig")
local DistrictConfig = require("../src/shared/Config/DistrictConfig")
local DifficultyConfig = require("../src/shared/Config/DifficultyConfig")
local GrowthConfig = require("../src/shared/Config/GrowthConfig")
local MovementConfig = require("../src/shared/Config/MovementConfig")
local CityGen = require("../src/shared/Logic/CityGen")
local CityTerrain = require("../src/shared/Logic/CityTerrain")
local RoadGeometry = require("../src/shared/Logic/RoadGeometry")
local Horizon = require("../src/shared/Logic/Horizon")
local GardenExterior = require("../src/shared/Config/GardenExterior")
local AtmosphereConfig = require("../src/shared/Config/AtmosphereConfig")
local CityBoxes = require("../src/shared/Logic/CityBoxes")
local Rng = require("../src/shared/Logic/Rng")

local TOL = 0.001
local HASH = 24 -- tamanho da célula do índice espacial (studs)

local function slabBox(s)
	return {
		Min = { s.Pos[1] - s.Size[1] / 2, s.Pos[2] - s.Size[2] / 2, s.Pos[3] - s.Size[3] / 2 },
		Max = { s.Pos[1] + s.Size[1] / 2, s.Pos[2] + s.Size[2] / 2, s.Pos[3] + s.Size[3] / 2 },
		Role = s.Name,
	}
end

-- Procura pares que se interpenetram com um índice espacial em X/Z.
local function findOverlaps(boxes, limit)
	local buckets = {}
	local problems = {}
	for index, b in boxes do
		local big = (b.Max[1] - b.Min[1]) > HASH * 20 or (b.Max[3] - b.Min[3]) > HASH * 20
		if big then
			-- peças enormes (base, mar, paredes): confere contra todas no fim
			continue
		end
		for gx = math.floor(b.Min[1] / HASH), math.floor(b.Max[1] / HASH) do
			for gz = math.floor(b.Min[3] / HASH), math.floor(b.Max[3] / HASH) do
				local key = gx * 100000 + gz
				local bucket = buckets[key]
				if bucket == nil then
					bucket = {}
					buckets[key] = bucket
				end
				for _, other in bucket do
					if
						not (b.Owner == "costa" and boxes[other].Owner == "costa")
						and CityBoxes.overlaps(b, boxes[other], TOL)
					then
						table.insert(problems, `{b.Owner}:{b.Role} x {boxes[other].Owner}:{boxes[other].Role}`)
						if #problems >= limit then
							return problems
						end
					end
				end
				table.insert(bucket, index)
			end
		end
	end
	for index, b in boxes do
		local big = (b.Max[1] - b.Min[1]) > HASH * 20 or (b.Max[3] - b.Min[3]) > HASH * 20
		if big then
			for other, c in boxes do
				-- parede invisível da costa (20 studs) com outra da costa: sobrepor não faz mal
				local bothCoast = b.Owner == "costa" and c.Owner == "costa"
				if other ~= index and not bothCoast and CityBoxes.overlaps(b, c, TOL) then
					table.insert(problems, `{b.Owner}:{b.Role} x {c.Owner}:{c.Role}`)
					if #problems >= limit then
						return problems
					end
				end
			end
		end
	end
	return problems
end

return function(t)
	for _, map in MapConfig do
		for _, difficulty in DifficultyConfig do
			local plan = CityPlans[map.Id]
			local layout = CityGen.generate(
				plan,
				DistrictConfig[map.Style],
				Templates,
				Rng.new(map.Seed),
				CityConfig,
				difficulty.MapScale
			)
			local terrain = CityTerrain.generate(
				layout.Grid,
				map.Biome,
				Rng.new(map.Seed + 77),
				CityConfig,
				Templates,
				nil,
				plan.PocketTerrain and plan.PocketTerrain[layout.Grid.Width]
			)
			local name = `{map.Id} {difficulty.Name}`

			if map.Id == "GardenVillage" then
				local grid, size = layout.Grid, CityConfig.CellSize
				t.test(`{name}: rampas apoiadas sem degrau lateral duplo ou alvo`, function()
					local ramps = {}
					for _, s in terrain.Slabs do
						if s.Name ~= "Slope" then
							continue
						end
						t.falsy(s.Ghost)
						local box = slabBox(s)
						local dx = math.round(math.sin(math.rad(s.WedgeYaw)))
						local dz = math.round(math.cos(math.rad(s.WedgeYaw)))
						for x = box.Min[1] / size + grid.Width / 2, box.Max[1] / size + grid.Width / 2 - 1 do
							for z = box.Min[3] / size + grid.Depth / 2, box.Max[3] / size + grid.Depth / 2 - 1 do
								local i = z * grid.Width + x + 1
								t.falsy(grid.Occupied[i] or ramps[i])
								t.equal(grid.Kind[i], "Lot")
								t.near(box.Min[2], grid.Height[i])
								t.near(box.Max[2], grid.Height[i + dx + dz * grid.Width])
								ramps[i] = { dx, dz, s.Size[2] }
							end
						end
					end
					local function y(i, x, z)
						local r = ramps[i]
						return grid.Height[i] + (if r then r[3] * (1 + x * r[1] + z * r[2]) / 2 else 0)
					end
					for i in ramps do
						for _, dir in { -1, 1 } do
							for _, corner in { -1, 1 } do
								t.truthy(
									math.abs(y(i, dir, corner) - y(i + dir, -dir, corner))
										< MovementConfig.MaxStepHeight
								)
								t.truthy(
									math.abs(y(i, corner, dir) - y(i + dir * grid.Width, corner, -dir))
										< MovementConfig.MaxStepHeight
								)
							end
						end
					end
					for _, hill in plan.PocketTerrain[grid.Width] do
						for _, dir in { 1, -1, grid.Width, -grid.Width } do
							for d = hill.Top + 1, hill.Radius do
								t.truthy(ramps[hill.Z * grid.Width + hill.X + 1 + d * dir])
							end
						end
					end
				end)

				t.test(`{name}: baía aberta do porto à outra margem sem campo ou montanha`, function()
					local hx, hz = terrain.Half[1], terrain.Half[2]
					local x0, x1 = grid.Harbor[1] * size - hx, grid.Harbor[3] * size - hx
					local last = hz
					local cuts = CityConfig.GardenBay
					local shore = hz + cuts[#cuts][1]
					t.equal(#terrain.Decor, 0)
					for _, s in terrain.Slabs do
						local box = slabBox(s)
						if s.Name == "Bay" then
							t.truthy(s.Ghost)
							t.near(box.Min[3], last)
							t.near(box.Max[2], map.Biome.SeaLevel)
							t.truthy(box.Min[1] <= x0 and box.Max[1] >= x1)
							last = box.Max[3]
						elseif box.Max[3] > hz and box.Min[3] < shore and box.Max[1] > x0 and box.Min[1] < x1 then
							t.equal(s.Name, "Cloud")
						end
						if s.Name == "Headland" then
							t.truthy(s.Ghost and math.abs(s.Roll) == 90)
							t.near(box.Min[2], map.Biome.SeaLevel)
							t.near(box.Max[2], CityConfig.Heights.Wild)
						end
					end
					t.near(last, shore)
				end)

				t.test(`{name}: exterior por tier respeita a grade, o porto e o orçamento`, function()
					local hx, hz = terrain.Half[1], terrain.Half[2]
					local ends = Horizon.streetEnds(grid, size, AtmosphereConfig.OuterCity.Ends)
					local budgets = { Low = 510, Medium = 670, High = 850 }
					local count = 0
					for _, tier in { "Low", "Medium", "High" } do
						local pieces = Horizon.garden(map, grid, CityConfig, GardenExterior, tier, ends)
						t.truthy(#pieces > count and #pieces <= budgets[tier])
						count = #pieces
						local seen = {}
						local details = {}
						for _, p in pieces do
							local mark = p.Detail
							if mark and not details[mark.Key] then
								t.equal(tier, "High")
								t.truthy(p.Kind == "Home" or p.Kind == "FarShore")
								t.truthy(mark.Height >= p.SY and mark.Height < 110)
								details[mark.Key] = mark
							elseif mark then
								t.equal(mark, details[mark.Key])
								t.truthy(p.Kind == "Roof" or p.Kind == "Window")
							end
							t.falsy(p.Template)
							t.truthy(
								math.min(p.SX, p.SY, p.SZ) > 0 and math.max(p.SX, p.SY, p.SZ) <= CityConfig.SeaTile
							)
							local a = math.rad(p.Rotation)
							local rx = (math.abs(math.cos(a)) * p.SX + math.abs(math.sin(a)) * p.SZ) / 2
							local rz = (math.abs(math.sin(a)) * p.SX + math.abs(math.cos(a)) * p.SZ) / 2
							t.truthy(math.abs(p.X) - rx >= hx - TOL or math.abs(p.Z) - rz >= hz - TOL)
							if p.Kind == "Home" then
								t.truthy(p.X < -hx and p.SY < 20)
							elseif p.Kind == "Viaduct" then
								t.truthy(p.X - rx > hx)
							elseif p.Kind == "FarShore" then
								t.truthy(p.Z - rz >= hz + CityConfig.GardenBay[#CityConfig.GardenBay][1])
							elseif p.Kind == "Facade" or p.Kind == "FarTower" then
								t.truthy(p.Z < -hz or p.X > hx)
								seen[p.Kind .. (if p.X > hx then "E" else "N")] = true
							end
							if p.Z - rz < hz + CityConfig.GardenBay[#CityConfig.GardenBay][1] and p.Z + rz > hz then
								t.truthy(
									p.X + rx <= grid.Harbor[1] * size - hx or p.X - rx >= grid.Harbor[3] * size - hx
								)
							end
							seen[p.Kind] = true
						end
						local detailCount = 0
						for _ in details do
							detailCount += 1
						end
						t.equal(detailCount, if tier == "High" then 6 else 0)
						for _, kind in
							{
								"Home",
								"Bend",
								"Viaduct",
								"Pier",
								"FacadeE",
								"FacadeN",
								"FarTowerE",
								"FarTowerN",
								"FarShore",
								"Ridge",
								"Surf",
							}
						do
							t.truthy(seen[kind])
						end
					end
					t.equal(#layout.Spawns[1], 8)
				end)

				t.test(`{name}: pátios sem via interna e ligações externas mantidas`, function()
					local function cell(v)
						return math.floor(v * difficulty.MapScale * CityConfig.PlanUnit / size + 0.5)
					end
					for _, area in plan.Areas do
						local r = area.Yard
						if r then
							for z = cell(r[2]), cell(r[4]) - 1 do
								for x = cell(r[1]), cell(r[3]) - 1 do
									local k = grid.Kind[z * grid.Width + x + 1]
									t.falsy(k == "Road" or k == "Walk")
								end
							end
						end
					end
					t.equal(layout.ConnectedRoadLinks, #plan.Links[grid.Width])
					for _, p in { { 42, 230 }, { 150, 220 }, { 178, 224 }, { 198, 126 }, { 163, 161 }, { 55, 119 } } do
						t.equal(grid.Kind[cell(p[2]) * grid.Width + cell(p[1]) + 1], "Road")
					end
				end)

				t.test(`{name}: piso físico do platô e quatro acessos sem salto`, function()
					for _, hill in plan.PocketTerrain[grid.Width] do
						local center = hill.Z * grid.Width + hill.X + 1
						local y = CityConfig.Heights.Lot + (hill.Radius - hill.Top) * hill.Step
						t.near(grid.Height[center], y)
						local x, z = CityGen.cellToWorld(grid, size, hill.X + 0.5, hill.Z + 0.5)
						local solid = false
						for _, s in terrain.Slabs do
							if
								s.Name == "Lot"
								and math.abs(s.Pos[1] - x) < s.Size[1] / 2
								and math.abs(s.Pos[3] - z) < s.Size[3] / 2
							then
								t.near(s.Pos[2] + s.Size[2] / 2, y)
								t.near(s.Pos[2] - s.Size[2] / 2, -CityConfig.FloorDepth)
								solid = not s.Ghost
							end
						end
						t.truthy(solid)
						for _, dir in { 1, -1, grid.Width, -grid.Width } do
							for d = 0, hill.Radius do
								local i = center + d * dir
								t.falsy(grid.Occupied[i])
								t.near(
									grid.Height[i],
									CityConfig.Heights.Lot + hill.Step * (hill.Radius - math.max(d, hill.Top))
								)
							end
						end
					end
				end)

				t.test(`{name}: porto raso e profundo, mar exterior e espuma sem física`, function()
					local seen = {}
					for _, s in terrain.Slabs do
						local top = s.Pos[2] + s.Size[2] / 2
						if s.Name == "Water" then
							t.near(top, CityConfig.Heights.Water)
							t.falsy(s.Ghost)
							seen[if s.Color == map.Biome.Sea[1] then "Raso" else "Fundo"] = true
						elseif s.Name == "Inlet" or s.Name == "Quay" or s.Name == "Foam" then
							t.truthy(s.Ghost)
							seen[s.Name] = true
							if s.Name == "Inlet" then
								t.near(top, map.Biome.SeaLevel)
							end
						end
					end
					for _, k in { "Raso", "Fundo", "Quay", "Foam", "Inlet" } do
						t.truthy(seen[k])
					end
				end)

				t.test(
					`{name}: a curva oeste do aeroporto e a nova a sudoeste de East Towers substituem o pincel quadrado`,
					function()
						local strips = RoadGeometry.finish(layout, CityConfig)
						-- Amostras fora das transversais nas três escalas.
						local scale = difficulty.MapScale * CityConfig.PlanUnit / size
						for _, p in { { 70.5, 126.5 }, { 148, 116.25 }, { 156, 125.5 }, { 183.5, 74.5 } } do
							local x, z = p[1] * scale, p[2] * scale
							t.truthy(grid.Finish[math.floor(z) * grid.Width + math.floor(x) + 1])
							local wx, wz = CityGen.cellToWorld(grid, size, x, z)
							for _, slab in terrain.Slabs do
								if slab.Name == "Road" or slab.Name == "Walk" then
									t.falsy(
										math.abs(slab.Pos[1] - wx) < slab.Size[1] / 2
											and math.abs(slab.Pos[3] - wz) < slab.Size[3] / 2
									)
								end
							end
							local found = false
							for _, strip in strips do
								if strip.Name == "Avenue" then
									local a, b = strip.A, strip.B
									local dx, dz = b[1] - a[1], b[2] - a[2]
									local along = ((wx - a[1]) * dx + (wz - a[2]) * dz) / (dx * dx + dz * dz)
									if
										along >= 0
										and along <= 1
										and RoadGeometry.distance(
												{ wx, wz },
												{ a[1] + dx * along, a[2] + dz * along }
											)
											< size
									then
										found = true
										t.near(strip.Width, 3 * CityConfig.PlanUnit)
									end
								end
							end
							t.truthy(found)
						end
					end
				)
			end

			if plan.SafeZone then
				t.test(`{name}: praça segura central, livre de alvos e com spawn protegido`, function()
					local safe = layout.SafeZone
					t.truthy(safe ~= nil)
					local cx, cz = (safe[1] + safe[3]) / 2, (safe[2] + safe[4]) / 2
					-- todos os nascimentos (anel em volta do monumento) dentro da proteção
					t.truthy(#layout.Spawns[1] > 1)
					for _, spawn in layout.Spawns[1] do
						t.truthy(CityGen.inSafeZone(safe, spawn[1], spawn[3]))
					end
					-- elipse inscrita na praça: centro e meio das bordas dentro; cantos e fora da borda, fora
					t.truthy(CityGen.inSafeZone(safe, cx, cz))
					t.truthy(CityGen.inSafeZone(safe, safe[1] + 0.5, cz))
					t.truthy(CityGen.inSafeZone(safe, cx, safe[4] - 0.5))
					t.truthy(not CityGen.inSafeZone(safe, safe[1], safe[2]))
					t.truthy(not CityGen.inSafeZone(safe, safe[3] + 0.5, cz))
					t.truthy(not CityGen.inSafeZone(safe, cx, safe[4] + 0.5))
					t.truthy(#layout.Barriers == 0)
					for _, target in layout.Placements do
						t.truthy(not CityGen.inSafeZone(safe, target.X, target.Z))
						-- nem o terreno do alvo encosta na elipse (ponto das células mais perto do centro)
						local c = target.Cells
						local x0, z0 = CityGen.cellToWorld(layout.Grid, CityConfig.CellSize, c[1], c[2])
						local x1, z1 = CityGen.cellToWorld(layout.Grid, CityConfig.CellSize, c[3], c[4])
						t.truthy(not CityGen.inSafeZone(safe, math.clamp(cx, x0, x1), math.clamp(cz, z0, z1)))
					end
					-- sem água dentro da praça (a baía do Mega Port, etapa 02, fica longe dela)
					local grid = layout.Grid
					for i, kind in grid.Kind do
						if kind == "Water" then
							local wx, wz = CityGen.cellToWorld(
								grid,
								CityConfig.CellSize,
								(i - 1) % grid.Width + 0.5,
								(i - 1) // grid.Width + 0.5
							)
							t.truthy(not CityGen.inSafeZone(safe, wx, wz))
						end
					end
				end)
			end

			t.test(`{name}: planta sem problemas (marcos cabem, zonas limitam o tamanho)`, function()
				if #layout.Problems > 0 then
					error(table.concat(layout.Problems, "; "))
				end
			end)

			t.test(`{name}: geração é determinística`, function()
				local again = CityGen.generate(
					plan,
					DistrictConfig[map.Style],
					Templates,
					Rng.new(map.Seed),
					CityConfig,
					difficulty.MapScale
				)
				t.equal(#again.Placements, #layout.Placements)
				t.equal(again.Placements[#again.Placements].Template, layout.Placements[#layout.Placements].Template)
			end)

			t.test(`{name}: nenhuma peça dentro de outra (cidade montada inteira)`, function()
				local boxes = {}
				for _, s in terrain.Slabs do
					local b = slabBox(s)
					b.Owner = "chão"
					table.insert(boxes, b)
				end
				for _, p in layout.Placements do
					for _, b in CityBoxes.place(Templates[p.Template].Boxes, p.X, p.Y, p.Z, p.Rotation) do
						b.Owner = p.Template
						table.insert(boxes, b)
					end
				end
				for _, d in terrain.Decor do
					for _, b in CityBoxes.place(Templates[d.Template].Boxes, d.X, d.Y, d.Z, d.Rotation) do
						b.Owner = "decor " .. d.Template
						table.insert(boxes, b)
					end
				end
				for _, barrier in layout.Barriers do
					local b = slabBox({ Pos = barrier.Pos, Size = barrier.Size, Name = "Barrier" })
					b.Owner = "barreira"
					table.insert(boxes, b)
				end
				for _, wall in layout.Walls do
					local b = slabBox({ Pos = wall.Pos, Size = wall.Size, Name = "Wall" })
					b.Owner = "costa"
					table.insert(boxes, b)
				end
				local problems = findOverlaps(boxes, 10)
				if #problems > 0 then
					error(`{#problems}+ sobreposições: {table.concat(problems, "; ")}`)
				end
			end)

			t.test(`{name}: toda construção apoiada no chão (nada flutuando, nada afundado)`, function()
				local grid = layout.Grid
				for _, p in layout.Placements do
					local r = p.Cells
					local top = 0
					for x = r[1], r[3] - 1 do
						for z = r[2], r[4] - 1 do
							top = math.max(top, grid.Height[z * grid.Width + x + 1])
						end
					end
					t.near(p.Y, top)
					-- o modelo começa no chão (o bloco mais baixo encosta em Y = 0 do modelo)
					local lowest = math.huge
					for _, b in Templates[p.Template].Boxes do
						lowest = math.min(lowest, b.Pos[2] - b.Size[2] / 2)
					end
					t.near(lowest, 0)
				end
			end)

			t.test(
				`{name}: sem pulo dá para andar por tudo (degraus menores que {MovementConfig.MaxStepHeight})`,
				function()
					local grid = layout.Grid
					local function check(i: number, j: number)
						if grid.Kind[i] ~= "Sea" and grid.Kind[j] ~= "Sea" then
							t.truthy(math.abs(grid.Height[i] - grid.Height[j]) < MovementConfig.MaxStepHeight)
						end
					end
					for z = 0, grid.Depth - 1 do
						for x = 0, grid.Width - 2 do
							check(z * grid.Width + x + 1, z * grid.Width + x + 2)
						end
					end
					for z = 0, grid.Depth - 2 do
						for x = 0, grid.Width - 1 do
							check(z * grid.Width + x + 1, (z + 1) * grid.Width + x + 1)
						end
					end
				end
			)

			t.test(`{name}: cada zona tem lugar para nascer na rua e encosta na próxima`, function()
				for zone = 1, #plan.Zones do
					t.truthy(#layout.Spawns[zone] > 0)
				end
				for zone = 2, #plan.Zones do
					local touching = false
					for _, b in layout.Barriers do
						if b.Zone == zone then
							touching = true
						end
					end
					t.truthy(touching)
				end
			end)

			t.test(`{name}: nenhuma faixa da rua embaixo de uma barreira (não pisca)`, function()
				for _, sl in terrain.Slabs do
					if sl.Name == "Line" then
						local box = slabBox(sl)
						for _, b in layout.Barriers do
							local bb = slabBox({ Pos = b.Pos, Size = b.Size, Name = "Barrier" })
							local touchX = box.Min[1] < bb.Max[1] and box.Max[1] > bb.Min[1]
							local touchZ = box.Min[3] < bb.Max[3] and box.Max[3] > bb.Min[3]
							t.falsy(touchX and touchZ)
						end
					end
				end
			end)

			t.test(`{name}: a placa de cada área fica dentro da própria área`, function()
				local anchors = CityGen.zoneAnchors(layout, CityConfig.CellSize)
				t.equal(#anchors, #plan.Zones)
				for zone, a in anchors do
					t.equal(CityGen.zoneAt(layout, CityConfig.CellSize, a[1], a[3]), zone)
				end
			end)

			t.test(
				`{name}: nenhuma peça passa de 2048 studs (limite do Roblox) e o mar vai até o horizonte`,
				function()
					local far = 0
					for _, s in terrain.Slabs do
						t.truthy(s.Size[1] <= 2048 and s.Size[2] <= 2048 and s.Size[3] <= 2048)
						if s.Name == "Sea" or s.Name == "Meadow" then -- mar, ou campo no bioma Valley
							far = math.max(far, math.abs(s.Pos[1]) + s.Size[1] / 2)
						end
					end
					t.truthy(far >= terrain.Half[1] + CityConfig.SeaSize - 1)
				end
			)

			t.test(`{name}: a terra nunca encosta na borda da grade (mar em volta)`, function()
				local grid = layout.Grid
				for x = 0, grid.Width - 1 do
					t.equal(grid.Kind[x + 1], "Sea")
					t.equal(grid.Kind[(grid.Depth - 1) * grid.Width + x + 1], "Sea")
				end
				for z = 0, grid.Depth - 1 do
					t.equal(grid.Kind[z * grid.Width + 1], "Sea")
					t.equal(grid.Kind[z * grid.Width + grid.Width], "Sea")
				end
			end)

			t.test(
				`{name}: paredes invisíveis em toda a costa, mais altas que o maior jogador (SHOULDN'T REACH)`,
				function()
					local grid = layout.Grid
					local size = CityConfig.CellSize
					-- índice das paredes por célula do mundo
					local buckets = {}
					local function bucketKey(x, z)
						return math.floor(x / HASH) * 100000 + math.floor(z / HASH)
					end
					for _, wall in layout.Walls do
						-- VALOR CALCULADO: corpo ~5 studs por escala na escala máxima
						t.truthy(wall.Size[2] > 5 * GrowthConfig.MaxScale)
						local x0, x1 = wall.Pos[1] - wall.Size[1] / 2, wall.Pos[1] + wall.Size[1] / 2
						local z0, z1 = wall.Pos[3] - wall.Size[3] / 2, wall.Pos[3] + wall.Size[3] / 2
						for gx = math.floor(x0 / HASH), math.floor(x1 / HASH) do
							for gz = math.floor(z0 / HASH), math.floor(z1 / HASH) do
								local k = gx * 100000 + gz
								buckets[k] = buckets[k] or {}
								table.insert(buckets[k], { x0, z0, x1, z1 })
							end
						end
					end
					local function covered(px, pz)
						for _, r in buckets[bucketKey(px, pz)] or {} do
							if px >= r[1] - TOL and px <= r[3] + TOL and pz >= r[2] - TOL and pz <= r[4] + TOL then
								return true
							end
						end
						return false
					end
					local missing = 0
					for z = 0, grid.Depth - 1 do
						for x = 0, grid.Width - 1 do
							local i = z * grid.Width + x + 1
							if grid.Kind[i] ~= "Sea" then
								for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
									local j = (z + d[2]) * grid.Width + (x + d[1]) + 1
									if grid.Kind[j] == "Sea" then
										-- ponto no meio da borda, um pouco para o lado do mar
										local wx, wz =
											CityGen.cellToWorld(grid, size, x + 0.5 + d[1] * 0.5, z + 0.5 + d[2] * 0.5)
										if not covered(wx + d[1] * 0.1, wz + d[2] * 0.1) then
											missing += 1
										end
									end
								end
							end
						end
					end
					t.equal(missing, 0)
				end
			)
		end
	end
end

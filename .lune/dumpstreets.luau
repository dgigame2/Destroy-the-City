-- Despeja as pecas de rua do Ground (mesmo codigo do jogo, sem Studio): roads/walks/lines/asphalt/runway/avenuefinish.json
-- + vazios.json (onde o Baseplate aparece). Uso: lune run dumpstreets [GardenVillage] [1.414]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Templates = require("../src/shared/Buildings/Templates")
local MapConfig = require("../src/shared/Config/MapConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local CityConfig = require("../src/shared/Config/CityConfig")
local DistrictConfig = require("../src/shared/Config/DistrictConfig")
local CityGen = require("../src/shared/Logic/CityGen")
local CityTerrain = require("../src/shared/Logic/CityTerrain")
local RoadGeometry = require("../src/shared/Logic/RoadGeometry")
local Rng = require("../src/shared/Logic/Rng")

local mapId = process.args[1] or "GardenVillage"
local scale = tonumber(process.args[2]) or 1.414
local map
for _, m in MapConfig do
	if m.Id == mapId then
		map = m
	end
end
assert(map, `mapa desconhecido: {mapId}`)

local layout =
	CityGen.generate(CityPlans[map.Id], DistrictConfig[map.Style], Templates, Rng.new(map.Seed), CityConfig, scale)
local pockets = CityPlans[map.Id].PocketTerrain
local terrain = CityTerrain.generate(
	layout.Grid,
	map.Biome,
	Rng.new(map.Seed + 77),
	CityConfig,
	Templates,
	nil,
	if pockets then pockets[layout.Grid.Width] else nil,
	nil
)

local function r(n: number): number
	return math.round(n * 1000) / 1000
end
local function v3(a: { number }): { number }
	return { r(a[1]), r(a[2]), r(a[3]) }
end

local out = { roads = {}, walks = {}, lines = {}, asphalt = {}, runway = {}, avenuefinish = {} }
local FILE = { Road = "roads", Walk = "walks", Line = "lines", Asphalt = "asphalt", Runway = "runway" }

-- Slabs de rua (Material SmoothPlastic; colisao ligada; sem rotacao)
for _, s in terrain.Slabs do
	local key = FILE[s.Name]
	if key then
		assert(not s.WedgeYaw and not s.Roll, "slab de rua inclinada: " .. s.Name)
		local piece: any = {
			name = s.Name,
			pos = v3(s.Pos),
			size = v3(s.Size),
			rotY = 0,
			color = s.Color,
			material = "SmoothPlastic",
			transparency = if s.Invisible then 1 else 0,
			collide = not s.Ghost,
			query = not s.Ghost,
			touch = not s.Ghost,
		}
		local c = s.Checker
		if c then
			piece.texture = {
				id = CityConfig.CheckerTexture.Id,
				face = "Top",
				color = c.Color,
				studsU = c.Tile,
				studsV = c.Tile,
				offsetU = r(c.OffsetU),
				offsetV = r(c.OffsetV),
			}
		end
		table.insert(out[key], piece)
	end
end

-- AvenueFinish (copia de CityWorld.drawAvenues; Material Plastic, sem colisao)
local style = CityConfig.AvenueArt
local base = CityConfig.Heights.Walk + style.BaseLift
local surface = base + style.SurfaceLift
for _, strip in RoadGeometry.finish(layout, CityConfig) do
	local curb, line = strip.Name == "Curb", strip.Name == "TwoWayDivider"
	local top = if curb then base elseif line then surface + style.SurfaceLift else surface
	local thickness = if line then style.Thickness else top
	local y = top - thickness / 2
	local color = if curb then map.Biome.Walk elseif line then map.Biome.RoadLine else map.Biome.Road[1]
	local piece: any = {
		name = strip.Name,
		color = color,
		material = "Plastic",
		transparency = 0,
		collide = false,
		query = false,
		touch = false,
	}
	if strip.Name == "AvenueJoin" then
		piece.shape = "Cylinder"
		piece.pos = { r(strip.A[1]), r(y), r(strip.A[2]) }
		piece.size = { r(thickness), r(strip.Width), r(strip.Width) }
		piece.rotY, piece.rotZ = 0, 90
	else
		local dx, dz = strip.B[1] - strip.A[1], strip.B[2] - strip.A[2]
		piece.pos = { r((strip.A[1] + strip.B[1]) / 2), r(y), r((strip.A[2] + strip.B[2]) / 2) }
		piece.size = { r(strip.Width), r(thickness), r(math.sqrt(dx * dx + dz * dz)) }
		-- CFrame.lookAt: frente (-Z local) aponta de A para B => Orientation.Y = atan2(-dx, -dz)
		piece.rotY = r(math.deg(math.atan2(-dx, -dz)))
	end
	table.insert(out.avenuefinish, piece)
end

-- Vazios: onde nenhuma placa do terreno cobre o XZ (Baseplate, topo Y=0, aparece). Celulas de 3 studs.
local BX0, BX1, BZ0, BZ1, C = -1233, 1236, -1062, 1077, 3
local W, D = math.ceil((BX1 - BX0) / C), math.ceil((BZ1 - BZ0) / C)
local cover = table.create(W * D, 0) -- 0 vazio; 1 so submerso (topo<=0); 2 coberto acima do Baseplate
for _, s in terrain.Slabs do
	if s.Invisible or s.Name == "Wall" then
		continue
	end
	local top = s.Pos[2] + s.Size[2] / 2
	local v = if top > 0.001 then 2 else 1
	local x0 = math.max(0, math.floor((s.Pos[1] - s.Size[1] / 2 - BX0) / C + 0.5))
	local x1 = math.min(W - 1, math.ceil((s.Pos[1] + s.Size[1] / 2 - BX0) / C - 0.5))
	local z0 = math.max(0, math.floor((s.Pos[3] - s.Size[3] / 2 - BZ0) / C + 0.5))
	local z1 = math.min(D - 1, math.ceil((s.Pos[3] + s.Size[3] / 2 - BZ0) / C - 0.5))
	for z = z0, z1 do
		for x = x0, x1 do
			local i = z * W + x + 1
			if cover[i] < v then
				cover[i] = v
			end
		end
	end
end
local function rects(want: number): { { number } }
	local used, list = {}, {}
	for z = 0, D - 1 do
		for x = 0, W - 1 do
			local i = z * W + x + 1
			if cover[i] == want and not used[i] then
				local x1 = x
				while x1 + 1 < W and cover[z * W + x1 + 2] == want and not used[z * W + x1 + 2] do
					x1 += 1
				end
				local z1 = z
				local ok = true
				while ok and z1 + 1 < D do
					for xx = x, x1 do
						local j = (z1 + 1) * W + xx + 1
						if cover[j] ~= want or used[j] then
							ok = false
							break
						end
					end
					if ok then
						z1 += 1
					end
				end
				for zz = z, z1 do
					for xx = x, x1 do
						used[zz * W + xx + 1] = true
					end
				end
				table.insert(list, { BX0 + x * C, BZ0 + z * C, BX0 + (x1 + 1) * C, BZ0 + (z1 + 1) * C })
			end
		end
	end
	return list
end
local gapRects, subRects = rects(0), rects(1)
local gapArea = 0
for _, q in gapRects do
	gapArea += (q[3] - q[1]) * (q[4] - q[2])
end

local dir = "assets/blender/Ruas/dados/"
for key, list in out do
	fs.writeFile(dir .. key .. ".json", serde.encode("json", list, false))
end
fs.writeFile(
	dir .. "vazios.json",
	serde.encode("json", {
		nota = "Retangulos [x0,z0,x1,z1] (studs, celula 3) no bbox X -1233..1236, Z -1062..1077. sem_ground = nenhuma placa; so_submerso = so placas com topo<=0 (Baseplate topo 0 as esconde). Baseplate 2048x16x2048 centro (0,-8,0).",
		bbox = { BX0, BZ0, BX1, BZ1 },
		sem_ground = gapRects,
		so_submerso = subRects,
		grid = { width = layout.Grid.Width, depth = layout.Grid.Depth, harbor = layout.Grid.Harbor },
	}, false)
)
print(
	`{mapId} scale {scale}: Road {#out.roads} Walk {#out.walks} Line {#out.lines} Asphalt {#out.asphalt} Runway {#out.runway} AvenueFinish {#out.avenuefinish}`
)
print(
	`vazios: {#gapRects} retangulos ({gapArea} studs2); so_submerso {#subRects}; harbor {serde.encode(
		"json",
		layout.Grid.Harbor,
		false
	)}`
)

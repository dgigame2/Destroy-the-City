--!strict
--!native
-- Chão da cidade como dados puros (testável fora do Roblox): cada tipo de célula vira blocos (juntando
-- células vizinhas iguais num bloco só), faixas brancas nas ruas e na pista, a terra embaixo e o mar:
--   * a terra (formato da costa da Logic/CityGen) fica em cima de uma base, que aparece como uma beirada
--     entre a grama/areia e a água;
--   * o mar começa claro (raso, com espuma colada na costa) e escurece longe da terra;
--   * fora da cidade: ilhotas com árvores, pedras, barcos (ou icebergs) e uma cadeia de montanhas no horizonte.
-- Estilos do bioma (Border): Island (ilha verde), Beach (praia larga, mar turquesa), IceSea (mar de gelo),
-- Valley (cidade num vale: campo verde no lugar do mar -> faixa de árvores -> colinas -> serras, nuvens em bloco).
-- O jogador fica na terra (paredes invisíveis da costa, CityGen.Walls). Todos os blocos são alinhados aos
-- eixos e só se encostam.

local StadiumGrounds = if script then require(script.Parent.StadiumGrounds) else require("./StadiumGrounds")

export type RGB = { number }

export type Slab = {
	Name: string,
	Size: { number },
	Pos: { number }, -- centro
	Color: RGB,
	Invisible: boolean?,
	Ghost: boolean?, -- só visual: sem colisão/toque/consulta (chão de fora da grade)
	WedgeYaw: number?, -- cunha com lado alto em +Z local. Size continua sendo a caixa em eixos do mundo.
	Roll: number?, -- cunha deitada para o recorte diagonal da baía
	Material: string?, -- "Water"/"Ice": o Builder deixa liso e um pouco transparente
	Checker: Checker?, -- 2º tom do xadrez como textura no topo (CityConfig.CheckerTexture)
}

-- Textura do xadrez no topo de uma placa: quadrado de Tile studs (2x2 casas), tinta Color e deslocamentos
-- da textura (studs) para as casas caírem no mesmo lugar do mundo em toda placa.
export type Checker = { Tile: number, Color: RGB, OffsetU: number, OffsetV: number }

export type Decor = { Template: string, X: number, Y: number, Z: number, Rotation: number, Variant: number }

export type Result = {
	Slabs: { Slab },
	Decor: { Decor },
	Half: { number }, -- meia-largura da grade da cidade, X e Z
}

type Grid = {
	Width: number,
	Depth: number,
	Kind: { string },
	Height: { number },
	Zone: { number },
	District: { string },
	Occupied: { boolean },
	Finish: { [number]: boolean }?,
	Harbor: { number }?,
}
type Template = { Footprint: { number } }
type Biome = { [string]: any }
type Rng = {
	next: (any) -> number,
	int: (any, number, number) -> number,
	weighted: (any, { [string]: number }) -> string,
}

local CityTerrain = {}

local function slab(
	name: string,
	x0: number,
	y0: number,
	z0: number,
	x1: number,
	y1: number,
	z1: number,
	color: RGB
): Slab
	return {
		Name = name,
		Size = { x1 - x0, y1 - y0, z1 - z0 },
		Pos = { (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2 },
		Color = color,
	}
end

-- tipo de célula -> campo de cor do bioma
local BIOME_KEY = { Lot = "Ground", Wild = "Wild", Bank = "Walk" }

local function colorFor(biome: Biome, kind: string, parity: number): RGB
	local list = biome[BIOME_KEY[kind] or kind]
	if type(list[1]) == "table" then
		return list[parity % #list + 1]
	end
	return list
end

-- Tinta da textura para que a 1ª cor A coberta com opacidade alpha vire a 2ª cor B: A + (B - A) / alpha.
function CityTerrain.checkerTint(a: RGB, b: RGB, alpha: number): RGB
	local out = {}
	for k = 1, 3 do
		out[k] = math.clamp(math.floor(a[k] + (b[k] - a[k]) / alpha + 0.5), 0, 255)
	end
	return out
end

-- Deslocamento da textura num eixo. A textura mostra, em cada ponto do topo, a posição s = u + offset
-- (studs; u = distância da borda de onde o eixo começa). Queremos s = (posição no mundo - origem do xadrez),
-- módulo tile. Se o eixo corre ao contrário (flip), a imagem fica espelhada: compensa com meio quadrado.
function CityTerrain.checkerOffset(min: number, max: number, origin: number, tile: number, flip: boolean): number
	if flip then
		return (origin - max + tile / 2) % tile
	end
	return (min - origin) % tile
end

-- O eixo da textura que cai no X (ou no Z) do mundo corre ao contrário?
local function flips(t: any): (boolean, boolean)
	if t.SwapUV then
		return t.FlipV == true, t.FlipU == true
	end
	return t.FlipU == true, t.FlipV == true
end

-- Cor que a textura mostra no ponto (x, z) da placa, no mesmo modelo acima (só para os testes).
function CityTerrain.checkerAt(s: Slab, x: number, z: number, cfg: any): RGB
	local c = s.Checker
	if c == nil then
		return s.Color
	end
	local t = cfg.CheckerTexture
	local minX, maxX = s.Pos[1] - s.Size[1] / 2, s.Pos[1] + s.Size[1] / 2
	local minZ, maxZ = s.Pos[3] - s.Size[3] / 2, s.Pos[3] + s.Size[3] / 2
	local flipX, flipZ = flips(t)
	local ux = if flipX then maxX - x else x - minX
	local uz = if flipZ then maxZ - z else z - minZ
	local offX = if t.SwapUV then c.OffsetV else c.OffsetU
	local offZ = if t.SwapUV then c.OffsetU else c.OffsetV
	local col = math.floor(((ux + offX) % c.Tile) / (c.Tile / 2))
	local row = math.floor(((uz + offZ) % c.Tile) / (c.Tile / 2))
	if (col + row) % 2 == 1 then
		-- casa tingida: mistura da cor da placa com a tinta
		local a = t.Alpha
		return {
			s.Color[1] * (1 - a) + c.Color[1] * a,
			s.Color[2] * (1 - a) + c.Color[2] * a,
			s.Color[3] * (1 - a) + c.Color[3] * a,
		}
	end
	return s.Color
end

-- Junta células iguais (mesmo tipo, altura e cor do xadrez) em retângulos.
-- Com o xadrez em textura, a cor do xadrez sai da chave: a área inteira do tipo vira 1 retângulo.
local function cityGround(out: { Slab }, grid: Grid, biome: Biome, cfg: any, singleStreets: boolean?)
	-- Troca só o revestimento dos tiles da avenida. Altura, apoio e navegação ficam na malha.
	-- Com ruas únicas (malha do Blender) a avenida mantém Road/Walk: CityWorld descarta essas placas.
	local function surface(i: number): string
		local kind = grid.Kind[i]
		return if not singleStreets
				and grid.Finish
				and grid.Finish[i]
				and (kind == "Road" or kind == "Walk")
			then "Lot"
			else kind
	end
	local tex = cfg.CheckerTexture
	local textured = tex ~= nil and tex.Enabled
	local ox, oz = -grid.Width * cfg.CellSize / 2, -grid.Depth * cfg.CellSize / 2 -- origem do xadrez no mundo
	local cellsOf: { number } = {}
	local w, d, size = grid.Width, grid.Depth, cfg.CellSize
	local keys: { string } = {}
	local parity: { number } = {}
	-- chaves em cache por tipo -> altura -> n (xadrez em textura) ou paridade: mesmo texto, sem montar
	-- uma string por célula
	local cacheN, cacheP = {}, {}
	for z = 0, d - 1 do
		for x = 0, w - 1 do
			local i = z * w + x + 1
			local kind = surface(i)
			local n = cfg.Checker[kind]
			local port = grid.Harbor
			-- água clara só perto da borda: lados e fundo da bacia e, na boca aberta para o mar, perto do mar (igual ao mar)
			local shallow = false
			if kind == "Water" and port then
				local edge = math.min(x - port[1], port[3] - 1 - x, z - port[2])
				if z >= port[4] then
					local k = 0
					while z + k < d and grid.Kind[(z + k) * w + x + 1] == "Water" do
						k += 1
					end
					edge = math.min(edge, k - 1)
				end
				shallow = edge < cfg.ShallowCells
			end
			-- zonas do fim (jogador gigante): quadrados maiores (menos peças, mesmo visual na escala dele)
			if n and grid.Zone[i] >= cfg.BigCheckerZone then
				n *= 2
			end
			local p = if n then (x // n + z // n) % 2 elseif shallow then 1 else 0
			parity[i] = p
			local two = n ~= nil and type(biome[BIOME_KEY[kind] or kind][1]) == "table"
			cellsOf[i] = if two then n :: number else 0
			if kind == "Sea" then
				keys[i] = ""
				continue
			end
			local h = grid.Height[i]
			local useN = textured and two
			local cache = if useN then cacheN else cacheP
			local byHeight = cache[kind]
			if byHeight == nil then
				byHeight = {}
				cache[kind] = byHeight
			end
			local byTail = byHeight[h]
			if byTail == nil then
				byTail = {}
				byHeight[h] = byTail
			end
			local tail = if useN then n else p
			local key = byTail[tail]
			if key == nil then
				key = if useN then `{kind}|{h}|n{n}` else `{kind}|{h}|{p}`
				byTail[tail] = key
			end
			keys[i] = key
		end
	end
	local done: { boolean } = table.create(w * d, false)
	for z = 0, d - 1 do
		for x = 0, w - 1 do
			local i = z * w + x + 1
			if not done[i] and keys[i] ~= "" then
				local key = keys[i]
				local x1 = x
				while x1 + 1 < w and not done[z * w + x1 + 2] and keys[z * w + x1 + 2] == key do
					x1 += 1
				end
				local z1 = z
				local grow = true
				while grow and z1 + 1 < d do
					for xx = x, x1 do
						local j = (z1 + 1) * w + xx + 1
						if done[j] or keys[j] ~= key then
							grow = false
							break
						end
					end
					if grow then
						z1 += 1
					end
				end
				for zz = z, z1 do
					for xx = x, x1 do
						done[zz * w + xx + 1] = true
					end
				end
				local kind = surface(i)
				-- chão abaixo de 0 (rio rebaixado): lâmina fina no fundo; o resto começa em -FloorDepth (topo da terra)
				local h = grid.Height[i]
				local s = slab(
					kind,
					(x - w / 2) * size,
					if h < 0 then h - cfg.SunkLayer else -cfg.FloorDepth,
					(z - d / 2) * size,
					(x1 + 1 - w / 2) * size,
					h,
					(z1 + 1 - d / 2) * size,
					colorFor(biome, kind, if textured and cellsOf[i] > 0 then 0 else parity[i])
				)
				if kind == "Water" then
					s.Material = "Water"
					if parity[i] == 1 then
						s.Color = biome.Sea[1]
					end
				end
				if textured and cellsOf[i] > 0 then
					local tile = 2 * cellsOf[i] * size
					local x0, x1w = (x - w / 2) * size, (x1 + 1 - w / 2) * size
					local z0, z1w = (z - d / 2) * size, (z1 + 1 - d / 2) * size
					local flipX, flipZ = flips(tex)
					local offX = CityTerrain.checkerOffset(x0, x1w, ox, tile, flipX)
					local offZ = CityTerrain.checkerOffset(z0, z1w, oz, tile, flipZ)
					s.Checker = {
						Tile = tile,
						Color = CityTerrain.checkerTint(colorFor(biome, kind, 0), colorFor(biome, kind, 1), tex.Alpha),
						OffsetU = if tex.SwapUV then offZ else offX,
						OffsetV = if tex.SwapUV then offX else offZ,
					}
				end
				table.insert(out, s)
			end
		end
	end
end

-- Faixas brancas tracejadas no meio das ruas retas (fora dos cruzamentos) e as marcas da pista.
local function lines(out: { Slab }, grid: Grid, biome: Biome, cfg: any)
	local w, d, size = grid.Width, grid.Depth, cfg.CellSize
	local function kindAt(x: number, z: number): string?
		if x < 0 or z < 0 or x >= w or z >= d then
			return nil
		end
		return grid.Kind[z * w + x + 1]
	end
	-- rua/pista colada no mar não ganha faixa (a parede invisível da costa fica ali)
	local function nearSea(x: number, z: number): boolean
		for dx = -1, 1 do
			for dz = -1, 1 do
				if kindAt(x + dx, z + dz) == "Sea" then
					return true
				end
			end
		end
		return false
	end
	-- rua sem mar em volta, calculada uma vez por célula (era refeita a cada consulta)
	local road: { boolean } = table.create(w * d, false)
	for z = 0, d - 1 do
		for x = 0, w - 1 do
			local i = z * w + x + 1
			road[i] = grid.Kind[i] == "Road" and not nearSea(x, z)
		end
	end
	local function isRoad(x: number, z: number): boolean
		return x >= 0 and z >= 0 and x < w and z < d and road[z * w + x + 1]
	end
	-- Locais ficam sem eixo. Nas coletoras do cais e das fábricas cabe o tracejado curto.
	local function markable(i: number, other: number, half: number): boolean
		if not grid.Finish then
			return true
		end
		local district = grid.District[i]
		return not grid.Finish[i]
			and not grid.Finish[other]
			and not grid.Occupied[i]
			and not grid.Occupied[other]
			and (half >= 3 or district == "Port" or district == "Refinery" or district == "Airport")
	end
	local color = biome.RoadLine
	-- faixa nova nunca encosta por dentro em outra (cruzamentos cortados pela margem natural)
	local placed: { { number } } = {}
	local function addLine(x0: number, y0: number, z0: number, x1: number, y1: number, z1: number)
		for _, r in placed do
			if x0 < r[2] and x1 > r[1] and z0 < r[4] and z1 > r[3] then
				return
			end
		end
		table.insert(placed, { x0, x1, z0, z1 })
		table.insert(out, slab("Line", x0, y0, z0, x1, y1, z1, color))
	end
	local top, roadTop = cfg.LineTop, cfg.Heights.Road
	local every = math.max(1, cfg.LineEvery // size)
	-- rua que corre em X: a faixa fica na borda entre duas linhas de rua, com rua dos dois lados e
	-- não-rua acima e abaixo da largura da rua (assim não entra em cruzamento)
	for z = 1, d - 1 do
		for x = 0, w - 1, every do
			local up, down = 0, 0
			while isRoad(x, z - 1 - up) do
				up += 1
			end
			while isRoad(x, z + down) do
				down += 1
			end
			local straight = up >= 2 and up == down and up <= 5
			-- no meio da rua entre duas áreas fica a barreira: sem faixa ali (piscava embaixo dela)
			local sameZone = grid.Zone[(z - 1) * w + x + 1] == grid.Zone[z * w + x + 1]
			if
				straight
				and sameZone
				and markable(z * w + x + 1, (z - 1) * w + x + 1, up)
				and isRoad(x + 1, z)
				and isRoad(x + 1, z - 1)
				and isRoad(x - 1, z)
				and isRoad(x - 1, z - 1)
			then
				local cx, cz = (x + 0.5 - w / 2) * size, (z - d / 2) * size
				local half = math.min(cfg.LineDash, size) / 2
				addLine(cx - half, roadTop, cz - 0.4, cx + half, top, cz + 0.4)
			end
		end
	end
	for x = 1, w - 1 do
		for z = 0, d - 1, every do
			local left, right = 0, 0
			while isRoad(x - 1 - left, z) do
				left += 1
			end
			while isRoad(x + right, z) do
				right += 1
			end
			local straight = left >= 2 and left == right and left <= 5
			local sameZone = grid.Zone[z * w + x] == grid.Zone[z * w + x + 1]
			if
				straight
				and sameZone
				and markable(z * w + x + 1, z * w + x, left)
				and isRoad(x, z + 1)
				and isRoad(x - 1, z + 1)
				and isRoad(x, z - 1)
				and isRoad(x - 1, z - 1)
			then
				local cx, cz = (x - w / 2) * size, (z + 0.5 - d / 2) * size
				local half = math.min(cfg.LineDash, size) / 2
				addLine(cx - 0.4, roadTop, cz - half, cx + 0.4, top, cz + half)
			end
		end
	end
	-- pista: faixa central tracejada no comprimento (as pistas da planta correm em Z)
	local runwayTop = cfg.Heights.Runway
	for x = 0, w - 1 do
		for z = 0, d - 1, 2 do
			if kindAt(x, z) == "Runway" and kindAt(x - 1, z) == "Runway" and kindAt(x + 1, z) == "Runway" then
				local runLeft = 0
				while kindAt(x - 1 - runLeft, z) == "Runway" do
					runLeft += 1
				end
				local runRight = 0
				while kindAt(x + 1 + runRight, z) == "Runway" do
					runRight += 1
				end
				-- sem faixa embaixo de avião parado na pista (o pneu encostaria na pintura)
				if
					runLeft == runRight
					and kindAt(x, z + 1) == "Runway"
					and not nearSea(x, z)
					and not nearSea(x, z + 1)
					and not grid.Occupied[z * w + x + 1]
					and not grid.Occupied[(z + 1) * w + x + 1]
				then
					local cx, cz = (x + 0.5 - w / 2) * size, (z + 1 - d / 2) * size
					addLine(cx - 0.6, runwayTop, cz - 3, cx + 0.6, top, cz + 3)
				end
			end
		end
	end
	-- pátio do aeroporto: divisões de vaga (branco, ao longo de Z) e faixas de taxiway (amarelo, ao longo de X) a cada
	-- Bay células; a linha corta onde há construção/avião (Occupied) e perto do mar. Poucas peças finas, só visual.
	local apron = cfg.Apron
	if apron then
		local function isApron(x: number, z: number): boolean
			return kindAt(x, z) == "Asphalt"
				and grid.District[z * w + x + 1] == "Airport"
				and not grid.Occupied[z * w + x + 1]
				and not nearSea(x, z)
		end
		local asphaltTop, half = cfg.Heights.Asphalt, apron.Width / 2
		-- run: segmentos contínuos de pátio ao longo de um eixo (a = fixo, b = corre)
		local function runs(count: number, ok: (b: number) -> boolean, emit: (b0: number, b1: number) -> ())
			local start: number? = nil
			for b = 0, count do
				local on = b < count and ok(b)
				if on and start == nil then
					start = b
				elseif not on and start then
					if b - start >= apron.MinRun then
						emit(start, b)
					end
					start = nil
				end
			end
		end
		for x = apron.Bay, w - 1, apron.Bay do
			local cx = (x - w / 2) * size
			runs(d, function(z)
				return isApron(x - 1, z) and isApron(x, z)
			end, function(z0, z1)
				-- a divisão branca para antes de cada faixa amarela (linhas de z múltiplo de Bay): nada se sobrepõe
				local a = z0
				for b = z0 + 1, z1 do
					if b == z1 or b % apron.Bay == 0 then
						local za = (a - d / 2) * size + (if a % apron.Bay == 0 then half else 0)
						local zb = (b - d / 2) * size - (if b % apron.Bay == 0 then half else 0)
						if zb > za then
							table.insert(out, slab("Line", cx - half, asphaltTop, za, cx + half, top, zb, color))
						end
						a = b
					end
				end
			end)
		end
		for z = apron.Bay, d - 1, apron.Bay do
			local cz = (z - d / 2) * size
			runs(w, function(x)
				return isApron(x, z - 1) and isApron(x, z)
			end, function(x0, x1)
				table.insert(
					out,
					slab(
						"Line",
						(x0 - w / 2) * size,
						asphaltTop,
						cz - half,
						(x1 - w / 2) * size,
						top,
						cz + half,
						apron.Color
					)
				)
			end)
		end
	end
	-- vagas do estacionamento do estádio (Logic/StadiumGrounds): uma faixa em cada divisa entre vagas
	local grounds = cfg.StadiumGrounds
	local lot = grounds and StadiumGrounds.lot(grid)
	local parking = lot and StadiumGrounds.parking(lot, grounds)
	if parking then
		local half, asphaltTop = grounds.LineWidth / 2, cfg.Heights.Asphalt
		for _, row in parking.Rows do
			for x = row[1], row[3], grounds.StallWidth do
				local cx = (x - w / 2) * size
				local z0, z1 = (row[2] - d / 2) * size + 0.5, (row[4] - d / 2) * size - 0.5
				addLine(cx - half, asphaltTop, z0, cx + half, top, z1)
			end
		end
	end
end

-- Retângulos (em células) que cobrem as células com a mesma chave (chave nil = fora).
local function greedy(w: number, d: number, keyOf: (number, number) -> string?): { { any } }
	local keys: { string | false } = {}
	for z = 0, d - 1 do
		for x = 0, w - 1 do
			keys[z * w + x + 1] = keyOf(x, z) or false
		end
	end
	local done: { boolean } = table.create(w * d, false)
	local rects = {}
	for z = 0, d - 1 do
		for x = 0, w - 1 do
			local i = z * w + x + 1
			local key = keys[i]
			if key and not done[i] then
				local x1 = x
				while x1 + 1 < w and not done[z * w + x1 + 2] and keys[z * w + x1 + 2] == key do
					x1 += 1
				end
				local z1 = z
				local grow = true
				while grow and z1 + 1 < d do
					for xx = x, x1 do
						local j = (z1 + 1) * w + xx + 1
						if done[j] or keys[j] ~= key then
							grow = false
							break
						end
					end
					if grow then
						z1 += 1
					end
				end
				for zz = z, z1 do
					for xx = x, x1 do
						done[zz * w + xx + 1] = true
					end
				end
				table.insert(rects, { x, z, x1 + 1, z1 + 1, key })
			end
		end
	end
	return rects
end

-- Distância (em células, contando diagonais) de cada célula de mar até a terra, até `limit`.
local function seaDistance(grid: Grid, limit: number): { number }
	local w, d = grid.Width, grid.Depth
	local dist: { number } = {}
	local queue = {}
	for i = 1, w * d do
		if grid.Kind[i] ~= "Sea" then
			dist[i] = 0
			table.insert(queue, i)
		else
			dist[i] = math.huge
		end
	end
	local head = 1
	while head <= #queue do
		local i = queue[head]
		head += 1
		if dist[i] >= limit then
			continue
		end
		local x, z = (i - 1) % w, (i - 1) // w
		for dx = -1, 1 do
			for dz = -1, 1 do
				local nx, nz = x + dx, z + dz
				if nx >= 0 and nz >= 0 and nx < w and nz < d then
					local j = nz * w + nx + 1
					if dist[j] > dist[i] + 1 then
						dist[j] = dist[i] + 1
						table.insert(queue, j)
					end
				end
			end
		end
	end
	return dist
end

-- Terra embaixo de toda célula de terra (aparece como beirada entre o chão e a água).
local function base(out: { Slab }, grid: Grid, biome: Biome, cfg: any)
	local w, d, size = grid.Width, grid.Depth, cfg.CellSize
	local check = cfg.BaseCheckCells
	local baseKeys = { ["0"] = {}, ["1"] = {} } -- texto da chave em cache por paridade -> topo
	-- xadrez só na beirada da costa (o resto fica escondido embaixo do chão: um bloco só)
	local rects = greedy(w, d, function(x, z)
		local i = z * w + x + 1
		if grid.Kind[i] == "Sea" then
			return nil
		end
		local coastal = false
		for dx = -1, 1 do
			for dz = -1, 1 do
				local nx, nz = x + dx, z + dz
				if nx >= 0 and nz >= 0 and nx < w and nz < d and grid.Kind[nz * w + nx + 1] == "Sea" then
					coastal = true
				end
			end
		end
		-- embaixo do rio rebaixado a terra para antes (a lâmina de água fica em cima dela)
		local h = grid.Height[i]
		local top = if h < 0 then h - cfg.SunkLayer else -cfg.FloorDepth
		local tag = if coastal then tostring((x // check + z // check) % 2) else "0"
		local byTop = baseKeys[tag]
		local key = byTop[top]
		if key == nil then
			key = tag .. "|" .. top
			byTop[top] = key
		end
		return key
	end)
	for _, r in rects do
		local key = string.split(r[5], "|")
		local color = biome.Base[if key[1] == "1" then 2 else 1]
		table.insert(
			out,
			slab(
				"Base",
				(r[1] - w / 2) * size,
				-cfg.BaseDepth,
				(r[2] - d / 2) * size,
				(r[3] - w / 2) * size,
				tonumber(key[2]) :: number,
				(r[4] - d / 2) * size,
				color
			)
		)
	end
end

-- Segue o recorte real do cais (inclusive as duas pontas das ruas). Uma face e uma
-- lâmina de espuma por trecho reto. As duas ficam acima da água e abaixo do piso seco.
local function quay(out: { Slab }, grid: Grid, biome: Biome, cfg: any)
	local port = grid.Harbor
	if not port then
		return
	end
	-- até a borda sul: a boca do porto (água da planta até o mar) ganha o mesmo cais; água com mar não tem cais
	local r = { port[1], port[2], port[3], grid.Depth }
	local size, style = cfg.CellSize, cfg.Harbor
	local function emit(x: number, z: number, dx: number, dz: number, nx: number, nz: number, y: number)
		local function band(name: string, from: number, to: number, top: number, color: RGB)
			local xa, za = (x - grid.Width / 2) * size + nx * from, (z - grid.Depth / 2) * size + nz * from
			local xb, zb = (x + dx - grid.Width / 2) * size + nx * to, (z + dz - grid.Depth / 2) * size + nz * to
			local s = slab(name, math.min(xa, xb), y, math.min(za, zb), math.max(xa, xb), top, math.max(za, zb), color)
			s.Ghost = true
			table.insert(out, s)
		end
		band("Quay", 0, style.Lip, 0, style.Face)
		band("Foam", style.Lip, style.Lip + style.Foam, y + style.Lift, biome.Foam)
	end
	for _, horizontal in { true, false } do
		local a, b = if horizontal then 1 else 2, if horizontal then 2 else 1
		for fixed = r[b], r[b + 2] - 1 do
			for _, sign in { -1, 1 } do
				local start = nil
				for j = r[a], r[a + 2] do
					local x, z = if horizontal then j else fixed, if horizontal then fixed else j
					local i = z * grid.Width + x + 1
					local neighbor = i - sign * (if horizontal then grid.Width else 1)
					local other = grid.Kind[neighbor]
					if j < r[a + 2] and grid.Kind[i] == "Water" and other ~= "Water" and other ~= "Sea" then
						start = start or j
					elseif start then
						local edge = fixed + (if sign < 0 then 1 else 0)
						if horizontal then
							emit(start, edge, j - start, 0, 0, sign, grid.Height[i - 1])
						else
							-- Recua as pontas para as duas espumas não se sobreporem nos cantos.
							local inset = (style.Lip + style.Foam) / size
							emit(edge, start + inset, 0, j - start - 2 * inset, sign, 0, grid.Height[i - grid.Width])
						end
						start = nil
					end
				end
			end
		end
	end
end

-- Mar dentro da grade: raso (claro) perto da terra, fundo (escuro) longe; espuma colada na costa.
local function innerSea(out: { Slab }, grid: Grid, biome: Biome, cfg: any)
	local w, d, size = grid.Width, grid.Depth, cfg.CellSize
	if biome.Border == "Valley" then
		-- Só a janela sul do Mega Port abre para água além da barreira. O vale continua nas demais saídas.
		local port = grid.Harbor
		local shore = {}
		if port then
			for x = port[1], port[3] - 1 do
				local z = d
				while z > port[4] and grid.Kind[(z - 1) * w + x + 1] == "Sea" do
					z -= 1
				end
				shore[x] = z
			end
		end
		for _, r in
			greedy(w, d, function(x, z)
				if grid.Kind[z * w + x + 1] ~= "Sea" then
					return nil
				end
				local edge = shore[x]
				if not edge or z < edge then
					return "Meadow"
				end
				return if z == edge then "Surf" elseif z - edge < cfg.ShallowCells then "Shallow" else "Deep"
			end)
		do
			local x0, z0 = (r[1] - w / 2) * size, (r[2] - d / 2) * size
			local x1, z1 = (r[3] - w / 2) * size, (r[4] - d / 2) * size
			if r[5] == "Meadow" then
				table.insert(out, slab("Meadow", x0, -cfg.BaseDepth, z0, x1, cfg.Heights.Wild, z1, biome.Meadow[1]))
			else
				local s = slab(
					"Inlet",
					x0,
					-cfg.BaseDepth,
					z0,
					x1,
					biome.SeaLevel,
					z1,
					biome.Sea[if r[5] == "Deep" then 2 else 1]
				)
				s.Ghost, s.Material = true, "Water"
				table.insert(out, s)
				if r[5] == "Surf" then
					local foam = slab(
						"Foam",
						x0,
						biome.SeaLevel,
						z0,
						x1,
						biome.SeaLevel + cfg.Harbor.Lift,
						z0 + cfg.Harbor.Foam,
						biome.Foam
					)
					foam.Ghost = true
					table.insert(out, foam)
				end
			end
		end
		return
	end
	local top = biome.SeaLevel
	local dist = seaDistance(grid, cfg.ShallowCells + 1)
	local material = if biome.Border == "IceSea" then "Ice" else "Water"
	local rects = greedy(w, d, function(x, z)
		local i = z * w + x + 1
		if grid.Kind[i] ~= "Sea" then
			return nil
		end
		return if dist[i] <= cfg.ShallowCells then "Shallow" else "Deep"
	end)
	for _, r in rects do
		local color = if r[5] == "Shallow" then biome.Sea[1] else biome.Sea[2]
		local x0, z0 = (r[1] - w / 2) * size, (r[2] - d / 2) * size
		local x1, z1 = (r[3] - w / 2) * size, (r[4] - d / 2) * size
		local water = slab("Sea", x0, -cfg.BaseDepth, z0, x1, top, z1, color)
		water.Material = material
		table.insert(out, water)
	end
	-- espuma (ou borda de gelo quebrado): faixa fina por cima da água, colada na costa
	local foam = greedy(w, d, function(x, z)
		local i = z * w + x + 1
		return if grid.Kind[i] == "Sea" and dist[i] == 1 then "Foam" else nil
	end)
	for _, r in foam do
		local x0, z0 = (r[1] - w / 2) * size, (r[2] - d / 2) * size
		local x1, z1 = (r[3] - w / 2) * size, (r[4] - d / 2) * size
		table.insert(out, slab("Foam", x0, top, z0, x1, top + cfg.FoamHeight, z1, biome.Foam))
	end
end

-- A baía substitui o campo, sem sobrepor duas superfícies. Cada trecho tem duas cunhas
-- deitadas sobre a água, da linha d'água até o gramado, formando as diagonais da costa.
local function gardenBay(out: { Slab }, hx: number, hz: number, port: { number }, biome: Biome, cfg: any)
	local left, right = port[1] * cfg.CellSize - hx, port[3] * cfg.CellSize - hx
	local top, sea = cfg.Heights.Wild, biome.SeaLevel
	local cuts = cfg.GardenBay
	for i = 2, #cuts do
		local a, b = cuts[i - 1], cuts[i]
		local z0, z1 = hz + a[1], hz + b[1]
		local x0, x1 = left - math.max(a[2], b[2]), right + math.max(a[3], b[3])
		local water = slab("Bay", x0, -cfg.BaseDepth, z0, x1, sea, z1, b[4])
		water.Ghost = true -- mar distante opaco, sem camadas de vidro
		table.insert(out, water)
		for side = 2, 3 do
			local west = side == 2
			local low, high = if west then -hx else x1, if west then x0 else hx
			local land = slab("Meadow", low, -cfg.BaseDepth, z0, high, top, z1, biome.Meadow[1])
			land.Ghost = true
			table.insert(out, land)
			local width = math.abs(b[side] - a[side])
			local x = if west then x0 else x1 - width
			local bank = slab("Headland", x, sea, z0, x + width, top, z1, biome.Meadow[1])
			local opens = b[side] > a[side]
			bank.Ghost, bank.WedgeYaw, bank.Roll = true, if opens then 180 else 0, if west == opens then 90 else -90
			table.insert(out, bank)
		end
	end
end

-- Mar fora da grade até o horizonte: peças de no máximo MaxPart studs (limite do Roblox: 2048 por lado),
-- em faixas em volta da grade, até SeaSize de distância. Só se encostam.
local function outerSea(out: { Slab }, hx: number, hz: number, biome: Biome, cfg: any, port: { number }?)
	local valley = biome.Border == "Valley"
	local top = if valley then cfg.Heights.Wild else biome.SeaLevel
	local reach, tile = cfg.SeaSize, cfg.SeaTile
	local y0 = if valley then -cfg.BaseDepth else top - cfg.OuterSeaDepth
	local material = if biome.Border == "IceSea" then "Ice" elseif valley then nil else "Water"
	local color = if valley then biome.Meadow[1] else biome.Sea[2] -- campo: uma cor só (sem quadrado em volta da cidade)
	-- cortes em X e Z: bordas da grade e passos de `tile` para fora
	local function cuts(half: number): { number }
		local list = { -half, half }
		local d = half
		while d < half + reach do
			d = math.min(d + tile, half + reach)
			table.insert(list, d)
			table.insert(list, 1, -d)
		end
		-- a grade em si também em pedaços (se for maior que uma peça)
		local inner = {}
		local n = math.ceil(2 * half / tile)
		for k = 1, n - 1 do
			table.insert(inner, -half + k * 2 * half / n)
		end
		for _, v in inner do
			table.insert(list, v)
		end
		table.sort(list)
		return list
	end
	local xs, zs = cuts(hx), cuts(hz)
	local bayEnd = hz
	if biome.GardenCoast and port then
		gardenBay(out, hx, hz, port, biome, cfg)
		bayEnd += cfg.GardenBay[#cfg.GardenBay][1]
	end
	for i = 1, #xs - 1 do
		for j = 1, #zs - 1 do
			local x0, x1, z0, z1 = xs[i], xs[i + 1], zs[j], zs[j + 1]
			if z0 == hz and x0 >= -hx and x1 <= hx then
				z0 = bayEnd
			end
			local inside = x0 >= -hx - 0.01 and x1 <= hx + 0.01 and z0 >= -hz - 0.01 and z1 <= hz + 0.01
			if not inside then
				local p = slab(if valley then "Meadow" else "Sea", x0, y0, z0, x1, top, z1, color)
				p.Material = material
				local tex = cfg.CheckerTexture
				if valley and tex ~= nil and tex.Enabled then
					p.Ghost = true -- só para ver: sem colisão (a costa invisível já barra o jogador)
					-- mesmo xadrez de 2 tons do chão da cidade (Lot), alinhado ao mesmo ponto de origem do mundo
					local checkerTile = 2 * cfg.Checker.Lot * cfg.CellSize
					local flipX, flipZ = flips(tex)
					local offX = CityTerrain.checkerOffset(x0, x1, -hx, checkerTile, flipX)
					local offZ = CityTerrain.checkerOffset(z0, z1, -hz, checkerTile, flipZ)
					p.Checker = {
						Tile = checkerTile,
						Color = CityTerrain.checkerTint(biome.Ground[1], biome.Ground[2], tex.Alpha),
						OffsetU = if tex.SwapUV then offZ else offX,
						OffsetV = if tex.SwapUV then offX else offZ,
					}
				elseif valley then
					p.Ghost = true
				end
				table.insert(out, p)
			end
		end
	end
end

type Circle = { X: number, Z: number, R: number }

-- Lugar livre (círculos não se encostam) fora da área [-hx, hx] x [-hz, hz] (+ folga), até `far` dela.
local function freeSpot(
	rng: Rng,
	used: { Circle },
	hx: number,
	hz: number,
	near: number,
	far: number,
	radius: number
): (number?, number?)
	for _ = 1, 40 do
		local x = (rng:next() * 2 - 1) * (hx + far)
		local z = (rng:next() * 2 - 1) * (hz + far)
		local outside = math.abs(x) - radius > hx + near or math.abs(z) - radius > hz + near
		if outside then
			local ok = true
			for _, c in used do
				if (c.X - x) ^ 2 + (c.Z - z) ^ 2 < (c.R + radius) ^ 2 then
					ok = false
					break
				end
			end
			if ok then
				table.insert(used, { X = x, Z = z, R = radius })
				return x, z
			end
		end
	end
	return nil, nil
end

local function footprintRadius(templates: { [string]: Template }, name: string): number
	local f = templates[name].Footprint
	return math.sqrt(f[1] ^ 2 + f[2] ^ 2) / 2 + 1
end

local function addDecor(decor: { Decor }, rng: Rng, name: string, x: number, y: number, z: number)
	table.insert(decor, {
		Template = name,
		X = x,
		Y = y,
		Z = z,
		Rotation = rng:int(0, 3) * 90,
		Variant = rng:int(1, 1000000),
	})
end

-- Ilhotas: um bloco de areia (ou neve) saindo da água e um gramado em cima, com árvores.
local function islets(
	result: Result,
	rng: Rng,
	biome: Biome,
	templates: { [string]: Template },
	used: { Circle },
	cfg: any
)
	local hx, hz = result.Half[1], result.Half[2]
	local top = biome.SeaLevel
	for _ = 1, cfg.Islets do
		local size = cfg.IsletSize[1] + rng:next() * (cfg.IsletSize[2] - cfg.IsletSize[1])
		local x, z = freeSpot(rng, used, hx, hz, cfg.IsletNear, cfg.IsletFar, size * 0.86)
		if x == nil or z == nil then
			continue
		end
		local sx, sz = size * (0.8 + rng:next() * 0.4), size * (0.8 + rng:next() * 0.4)
		local beach = slab("Islet", x - sx / 2, top, z - sz / 2, x + sx / 2, top + 1, z + sz / 2, biome.Sand[1])
		table.insert(result.Slabs, beach)
		local gx, gz = sx * 0.62, sz * 0.62
		table.insert(
			result.Slabs,
			slab("Islet", x - gx / 2, top + 1, z - gz / 2, x + gx / 2, top + 2, z + gz / 2, biome.Ground[1])
		)
		-- árvores numa grade dentro do gramado
		local step = 14
		local nx, nz = math.max(1, math.floor(gx / step)), math.max(1, math.floor(gz / step))
		for i = 0, nx - 1 do
			for j = 0, nz - 1 do
				if rng:next() < 0.7 then
					local name = rng:weighted(biome.MarginDecor)
					local f = templates[name].Footprint
					if math.max(f[1], f[2]) <= step - 1 then
						local px = x - gx / 2 + (i + 0.5) * gx / nx
						local pz = z - gz / 2 + (j + 0.5) * gz / nz
						addDecor(result.Decor, rng, name, px, top + 2, pz)
					end
				end
			end
		end
	end
end

-- Barcos, pedras ou icebergs boiando no mar em volta.
local function seaDecor(
	result: Result,
	rng: Rng,
	biome: Biome,
	templates: { [string]: Template },
	used: { Circle },
	cfg: any
)
	local hx, hz = result.Half[1], result.Half[2]
	for _ = 1, cfg.SeaDecorCount do
		local name = rng:weighted(biome.SeaDecor)
		local radius = footprintRadius(templates, name)
		local x, z = freeSpot(rng, used, hx, hz, cfg.SeaDecorNear, cfg.IsletFar, radius)
		if x and z then
			addDecor(result.Decor, rng, name, x, biome.SeaLevel, z)
		end
	end
end

-- Pedras e barcos no mar de dentro da grade, longe da costa (fora do alcance do jogador).
local function innerSeaDecor(
	result: Result,
	grid: Grid,
	rng: Rng,
	biome: Biome,
	templates: { [string]: Template },
	used: { Circle },
	cfg: any
)
	local w, d, size = grid.Width, grid.Depth, cfg.CellSize
	local dist = seaDistance(grid, 100)
	local spacing = cfg.InnerDecorSpacing
	for z = spacing // 2, d - 1, spacing do
		for x = spacing // 2, w - 1, spacing do
			local i = z * w + x + 1
			if grid.Kind[i] == "Sea" and dist[i] >= cfg.InnerDecorMinCells and rng:next() < cfg.InnerDecorChance then
				local name = rng:weighted(biome.SeaDecor)
				local radius = footprintRadius(templates, name)
				-- todo o modelo em cima de mar a mais de 2 células da terra
				local reach = math.ceil(radius / size)
				local jitter = spacing * 0.3
				if dist[i] - reach - math.ceil(jitter) >= 2 then
					-- fora da grade certinha (não fica enfileirado)
					local jx, jz = (rng:next() * 2 - 1) * jitter, (rng:next() * 2 - 1) * jitter
					local wx, wz = (x + 0.5 + jx - w / 2) * size, (z + 0.5 + jz - d / 2) * size
					local free = true
					for _, c in used do
						if (c.X - wx) ^ 2 + (c.Z - wz) ^ 2 < (c.R + radius) ^ 2 then
							free = false
							break
						end
					end
					if free then
						table.insert(used, { X = wx, Z = wz, R = radius })
						addDecor(result.Decor, rng, name, wx, biome.SeaLevel, wz)
					end
				end
			end
		end
	end
end

-- Cadeia de montanhas no horizonte: blocos empilhados, cada um menor, com o topo de neve (ou mais claro).
local function mountains(result: Result, rng: Rng, biome: Biome, used: { Circle }, cfg: any)
	local hx, hz = result.Half[1], result.Half[2]
	local top = biome.SeaLevel
	for _ = 1, cfg.Mountains do
		local width = cfg.MountainSize[1] + rng:next() * (cfg.MountainSize[2] - cfg.MountainSize[1])
		local x, z = freeSpot(rng, used, hx, hz, cfg.MountainNear, cfg.MountainFar, width * 0.72)
		if x == nil or z == nil then
			continue
		end
		local levels = rng:int(3, 5)
		local height = width * (0.35 + rng:next() * 0.25)
		local y = top
		local colors = biome.Mountain
		for level = 1, levels do
			local f = 1 - (level - 1) / levels * 0.8
			local sx, sz = width * f, width * f * (0.75 + rng:next() * 0.2)
			local h = height / levels
			local color = if level == levels then biome.MountainTop else colors[(level - 1) % #colors + 1]
			table.insert(
				result.Slabs,
				slab("Mountain", x - sx / 2, y, z - sz / 2, x + sx / 2, y + h, z + sz / 2, color)
			)
			y += h
		end
	end
end

-- Peças grandes demais (grade da cidade maior que 2048 studs na escala Insane) viram pedaços que só se encostam.
local function splitBig(result: Result, max: number)
	local list = {}
	for _, s in result.Slabs do
		local nx, nz = math.ceil(s.Size[1] / max), math.ceil(s.Size[3] / max)
		if nx * nz == 1 then
			table.insert(list, s)
			continue
		end
		local x0, z0 = s.Pos[1] - s.Size[1] / 2, s.Pos[3] - s.Size[3] / 2
		local w, d = s.Size[1] / nx, s.Size[3] / nz
		for i = 0, nx - 1 do
			for j = 0, nz - 1 do
				local piece = table.clone(s)
				piece.Size = { w, s.Size[2], d }
				piece.Pos = { x0 + (i + 0.5) * w, s.Pos[2], z0 + (j + 0.5) * d }
				table.insert(list, piece)
			end
		end
	end
	result.Slabs = list
end

-- Vale: grupos de árvores no campo logo depois da cidade (faixa de vegetação). Só cenário.
local function valleyTrees(
	result: Result,
	rng: Rng,
	biome: Biome,
	templates: { [string]: Template },
	used: { Circle },
	cfg: any
)
	local v = cfg.Valley
	local hx, hz = result.Half[1], result.Half[2]
	for _ = 1, v.TreeGroups do
		local x, z = freeSpot(rng, used, hx, hz, v.TreeBand[1], v.TreeBand[2], 4)
		if x == nil or z == nil then
			continue
		end
		table.remove(used) -- o centro do grupo não ocupa lugar; cada árvore ocupa o seu
		for _ = 1, rng:int(v.TreesPerGroup[1], v.TreesPerGroup[2]) do
			local name = rng:weighted(biome.MarginDecor)
			local radius = footprintRadius(templates, name)
			local a, d = rng:next() * math.pi * 2, rng:next() * v.GroupRadius
			local tx, tz = x + math.cos(a) * d, z + math.sin(a) * d
			local free = math.abs(tx) - radius > hx + v.TreeBand[1] or math.abs(tz) - radius > hz + v.TreeBand[1]
			for _, c in used do
				if free and (c.X - tx) ^ 2 + (c.Z - tz) ^ 2 < (c.R + radius) ^ 2 then
					free = false
				end
			end
			if free then
				table.insert(used, { X = tx, Z = tz, R = radius })
				addDecor(result.Decor, rng, name, tx, cfg.Heights.Wild, tz)
			end
		end
	end
end

-- Vale: morros em degraus com base larga. `kind` = "Hills" (perto, baixos, verdes) ou "Ranges" (serras
-- longe, altas, verde -> rocha; neve só nos picos mais altos).
local function valleyMountains(result: Result, rng: Rng, biome: Biome, used: { Circle }, cfg: any, kind: string)
	local v = cfg.Valley[kind]
	local hx, hz = result.Half[1], result.Half[2]
	for _ = 1, v.Count do
		local width = v.Size[1] + rng:next() * (v.Size[2] - v.Size[1])
		local x, z = freeSpot(rng, used, hx, hz, v.Band[1], v.Band[2], width * 0.72)
		if x == nil or z == nil then
			continue
		end
		local levels = rng:int(v.Levels[1], v.Levels[2])
		local height = width * (v.Height[1] + rng:next() * (v.Height[2] - v.Height[1]))
		local stretch = 0.6 + rng:next() * 0.4 -- crista comprida num dos eixos
		local alongX = rng:next() < 0.5
		local colors = biome[v.Colors]
		local snowy = height >= cfg.Valley.SnowAbove
		local y = cfg.Heights.Wild
		local cx, cz = x, z
		local lastX, lastZ = width, width
		for level = 1, levels do
			local f = 1 - (level - 1) / levels * v.Taper
			local sx, sz = width * f, width * f * stretch
			if not alongX then
				sx, sz = sz, sx
			end
			-- cada degrau anda um pouco para um lado (crista irregular), sem sair de cima do degrau de baixo
			if level > 1 then
				cx += (rng:next() * 2 - 1) * (lastX - sx) / 2
				cz += (rng:next() * 2 - 1) * (lastZ - sz) / 2
			end
			lastX, lastZ = sx, sz
			local h = height / levels * (0.7 + rng:next() * 0.6)
			local color = if level == levels and snowy then biome.MountainTop else colors[math.min(level, #colors)]
			table.insert(
				result.Slabs,
				slab("Mountain", cx - sx / 2, y, cz - sz / 2, cx + sx / 2, y + h, cz + sz / 2, color)
			)
			y += h
		end
	end
end

-- Nuvens em bloco: grupos espaçados, de tamanhos e alturas variados (base larga e dois montinhos em cima).
local function valleyClouds(result: Result, rng: Rng, used: { Circle }, cfg: any)
	local v = cfg.Valley.Clouds
	local hx, hz = result.Half[1], result.Half[2]
	local placed: { Circle } = {}
	local white = { 255, 255, 255 }
	for _ = 1, v.Count * 8 do
		if #placed >= v.Count then
			break
		end
		local w = v.Size[1] + rng:next() * (v.Size[2] - v.Size[1])
		local x = (rng:next() * 2 - 1) * (hx + v.Spread)
		local z = (rng:next() * 2 - 1) * (hz + v.Spread)
		-- só fora da cidade (em cima dela ficariam nas paredes invisíveis da costa)
		local free = math.abs(x) - w > hx or math.abs(z) - w > hz
		-- longe das outras nuvens e de qualquer morro (serra alta furaria a nuvem)
		for _, c in placed do
			if free and (c.X - x) ^ 2 + (c.Z - z) ^ 2 < (c.R + w) ^ 2 then
				free = false
			end
		end
		for _, c in used do
			if free and (c.X - x) ^ 2 + (c.Z - z) ^ 2 < (c.R + w) ^ 2 then
				free = false
			end
		end
		if free then
			table.insert(placed, { X = x, Z = z, R = w })
			local y = v.Height[1] + rng:next() * (v.Height[2] - v.Height[1])
			local d, h = w * (0.45 + rng:next() * 0.2), w * 0.14
			local split = x - w / 2 + w * (0.45 + rng:next() * 0.15)
			table.insert(result.Slabs, slab("Cloud", x - w / 2, y, z - d / 2, x + w / 2, y + h, z + d / 2, white))
			table.insert(
				result.Slabs,
				slab("Cloud", x - w * 0.35, y + h, z - d * 0.3, split, y + h * 2.2, z + d * 0.3, white)
			)
			table.insert(
				result.Slabs,
				slab("Cloud", split, y + h, z - d * 0.25, x + w * 0.38, y + h * 1.6, z + d * 0.25, white)
			)
		end
	end
end

-- Piso físico nos quatro acessos dos platôs. Completa só o vão de um degrau, com
-- a face alta encostada no próximo. As diagonais ficam livres de cunhas cruzadas.
local function slopes(out: { Slab }, grid: Grid, pockets: { any }, biome: Biome, cfg: any)
	local size, w = cfg.CellSize, grid.Width
	for _, hill in pockets do
		for yaw = 0, 270, 90 do
			local dx, dz = math.round(math.sin(math.rad(yaw))), math.round(math.cos(math.rad(yaw)))
			for d = 1, hill.Radius do
				local x, z = hill.X - dx * d, hill.Z - dz * d
				local function rise(offset: number): number?
					local i = (z - dx * offset) * w + x + dz * offset + 1
					local j = i + dz * w + dx
					if grid.Kind[i] ~= "Lot" or grid.Kind[j] ~= "Lot" or grid.Occupied[i] or grid.Occupied[j] then
						return nil
					end
					local h = grid.Height[i]
					if h >= cfg.Heights.Lot and math.abs(grid.Height[j] - h - hill.Step) < 0.001 then
						return h
					end
					return nil
				end
				-- No platô redondo o arco recua nas diagonais. Concentrar as rampas
				-- nos quatro eixos evita uma diferença lateral de dois degraus.
				local reach = if hill.Round then math.min(d - 1, hill.Top // 2) else d - 1
				local u = -reach
				while u <= reach do
					local h = rise(u)
					if not h then
						u += 1
						continue
					end
					local first = u
					repeat
						u += 1
					until u > reach or rise(u) ~= h
					local mid = (first + u - 1) / 2
					local cx = (x + dz * mid + 0.5 - w / 2) * size
					local cz = (z - dx * mid + 0.5 - grid.Depth / 2) * size
					local sx = if dx == 0 then (u - first) * size else size
					local sz = if dz == 0 then (u - first) * size else size
					local ramp = slab(
						"Slope",
						cx - sx / 2,
						h,
						cz - sz / 2,
						cx + sx / 2,
						h + hill.Step,
						cz + sz / 2,
						biome.Ground[1]
					)
					ramp.WedgeYaw = yaw
					table.insert(out, ramp)
				end
			end
		end
	end
end

-- pause (opcional, cliente): cede o frame entre fases; não usa Rng, o terreno sai igual
function CityTerrain.generate(
	grid: Grid,
	biome: Biome,
	rng: Rng,
	cfg: any,
	templates: { [string]: Template },
	pause: (() -> ())?,
	pockets: { any }?,
	singleStreets: boolean?
): Result
	local function rest()
		if pause then
			pause()
		end
	end
	local size = cfg.CellSize
	local hx, hz = grid.Width * size / 2, grid.Depth * size / 2
	local result: Result = { Slabs = {}, Decor = {}, Half = { hx, hz } }
	local out = result.Slabs
	cityGround(out, grid, biome, cfg, singleStreets)
	if biome.GardenCoast and pockets then
		slopes(out, grid, pockets, biome, cfg)
	end
	quay(out, grid, biome, cfg)
	rest()
	lines(out, grid, biome, cfg)
	rest()
	base(out, grid, biome, cfg)
	rest()
	innerSea(out, grid, biome, cfg)
	outerSea(out, hx, hz, biome, cfg, grid.Harbor)
	local used: { Circle } = {}
	if biome.Border == "Valley" then
		-- No Garden as cristas e árvores seguem os bairros em Horizon, sem sorteio em cima da baía.
		if not (biome.GardenCoast and grid.Harbor) then
			valleyTrees(result, rng, biome, templates, used, cfg)
			valleyMountains(result, rng, biome, used, cfg, "Hills")
			valleyMountains(result, rng, biome, used, cfg, "Ranges")
		end
		valleyClouds(result, rng, used, cfg)
		splitBig(result, cfg.SeaTile)
		return result
	end
	innerSeaDecor(result, grid, rng, biome, templates, used, cfg)
	mountains(result, rng, biome, used, cfg)
	islets(result, rng, biome, templates, used, cfg)
	seaDecor(result, rng, biome, templates, used, cfg)
	splitBig(result, cfg.SeaTile)
	return result
end

return CityTerrain

--!strict
--!native
-- Quadra do estádio: tudo o que fica em volta do Stadium dentro dos bairros "Stadium" e "StadiumParking"
-- (CityPlans). Medido em células na quadra real (CityConfig.StadiumGrounds), então não estica com a
-- dificuldade: vagas do estacionamento, carros parados, guarita e cancela na entrada (leste), fonte com bola e
-- bandeiras na frente, portão largo com 2 pilares, postes/bancos/bandeiras no caminho da frente, árvores,
-- canteiros e arbustos no gramado, e a cerca em volta da quadra inteira (vão aberto na frente e na entrada).
-- `paint` diz quais células (gramado ou praça) viram calçada normal da cidade (Walk), para os caminhos
-- aparecerem; `layout` devolve as peças. Funções puras: quem chama (CityGen) sobe a altura das células
-- pintadas, chama `layout` com elas em `hooks.Paved` e só depois troca o tipo para Walk (`inside` trata Walk
-- como a calçada da rua, fora da quadra). As faixas das vagas (CityTerrain) usam o mesmo `parking`.

local StadiumGrounds = {}

export type Rect = { number } -- células {x0, z0, x1, z1}, x1/z1 exclusivos
export type Piece = { Template: string, Rect: Rect, Rotation: number }
export type Stall = { Rect: Rect, Rotation: number }
export type Parking = { Stalls: { Stall }, Rows: { Rect }, Lane: Rect }
-- planta do gramado: um modelo fixo (Template) ou sorteado entre vários (Mix = pesos), Count vezes
export type LawnEntry = { Template: string?, Mix: { [string]: number }?, Count: number }
export type Config = {
	StallWidth: number,
	StallDepth: number,
	LaneWidth: number,
	Margin: number,
	EntranceRoom: number,
	Cars: number,
	LineWidth: number,
	FenceRun: number,
	FrontGap: number,
	Fountain: number,
	FlagOffset: number,
	Walkway: number,
	StadiumRing: number,
	LinkWidth: number,
	SidePath: number,
	PathStep: number,
	LawnStep: number,
	Filler: { LawnEntry },
	Benches: number,
	Bins: number,
	Lawn: { LawnEntry },
}
-- Size: células (largura x, fundo z) que o modelo ocupa com o giro; Ok: regra extra de quem chama
-- (distância mínima do catálogo), nil = tudo pode; Paved: células que `paint` escolheu (não são gramado).
export type Hooks = {
	Size: (name: string, rotation: number) -> (number, number),
	Ok: ((name: string, r: Rect) -> boolean)?,
	Placed: ((name: string, r: Rect) -> ())?, -- avisa cada peça aceita (para `Ok` contar as da própria quadra)
	Paved: { [number]: boolean }?,
}
type Grid = {
	Width: number,
	Depth: number,
	Kind: { string },
	District: { string },
	Edge: { boolean },
	Occupied: { boolean },
}
type Rng = { int: (any, number, number) -> number, weighted: (any, { [string]: number }) -> string }

StadiumGrounds.Block = table.freeze({ Stadium = true, StadiumParking = true })
StadiumGrounds.ParkingDistrict = "StadiumParking"

local OUTSIDE = { Road = true, Walk = true, Sea = true }

local function index(grid: Grid, x: number, z: number): number?
	if x < 0 or z < 0 or x >= grid.Width or z >= grid.Depth then
		return nil
	end
	return z * grid.Width + x + 1
end

-- Célula de terreno da quadra (sem rua nem calçada)?
function StadiumGrounds.inside(grid: Grid, x: number, z: number): boolean
	local i = index(grid, x, z)
	return i ~= nil and StadiumGrounds.Block[grid.District[i]] == true and not OUTSIDE[grid.Kind[i]]
end

-- Célula da borda da quadra (onde passa a cerca)?
function StadiumGrounds.border(grid: Grid, x: number, z: number): boolean
	local inside = StadiumGrounds.inside
	return inside(grid, x, z)
		and not (
			inside(grid, x - 1, z)
			and inside(grid, x + 1, z)
			and inside(grid, x, z - 1)
			and inside(grid, x, z + 1)
		)
end

-- Asfalto do estacionamento (retângulo que envolve as células), ou nil.
function StadiumGrounds.lot(grid: { Width: number, Depth: number, Kind: { string }, District: { string } }): Rect?
	local x0, z0, x1, z1 = math.huge, math.huge, -1, -1
	for z = 0, grid.Depth - 1 do
		for x = 0, grid.Width - 1 do
			local i = z * grid.Width + x + 1
			if grid.District[i] == StadiumGrounds.ParkingDistrict and grid.Kind[i] == "Asphalt" then
				x0, z0 = math.min(x0, x), math.min(z0, z)
				x1, z1 = math.max(x1, x + 1), math.max(z1, z + 1)
			end
		end
	end
	return if x1 > x0 then { x0, z0, x1, z1 } else nil
end

-- Vagas: fileira norte (frente do carro para o corredor, giro 180), corredor e fileira sul (giro 0), da
-- borda oeste até EntranceRoom antes da borda leste. O corredor vai até a borda leste (entrada).
function StadiumGrounds.parking(lot: Rect, cfg: Config): Parking?
	local w, d, lane = cfg.StallWidth, cfg.StallDepth, cfg.LaneWidth
	local x0, x1 = lot[1] + cfg.Margin, lot[3] - cfg.EntranceRoom
	local z0 = lot[2] + cfg.Margin
	local count = (x1 - x0) // w
	if count < 1 or z0 + d + lane > lot[4] then
		return nil
	end
	local rows: { { any } } = { { z0, 180 } }
	if z0 + 2 * d + lane <= lot[4] then
		table.insert(rows, { z0 + d + lane, 0 })
	end
	local result: Parking = { Stalls = {}, Rows = {}, Lane = { x0, z0 + d, lot[3], z0 + d + lane } }
	for _, row in rows do
		local rz, rotation = row[1], row[2]
		table.insert(result.Rows, { x0, rz, x0 + count * w, rz + d })
		for k = 0, count - 1 do
			table.insert(result.Stalls, { Rect = { x0 + k * w, rz, x0 + (k + 1) * w, rz + d }, Rotation = rotation })
		end
	end
	return result
end

-- Frente do estádio: direção (+1 = sul, giro 180), 1ª fileira na frente, última fileira da quadra (cerca) e
-- as colunas do vão [gx0, gx1).
local function front(grid: Grid, stadium: Rect, rotation: number, cfg: Config)
	local cx = (stadium[1] + stadium[3]) / 2
	local dir = if rotation == 180 then 1 else -1
	local first = if dir > 0 then stadium[4] else stadium[2] - 1
	local last = first
	while StadiumGrounds.inside(grid, math.floor(cx), last + dir) do
		last += dir
	end
	local half = cfg.FrontGap // 2
	return cx, dir, first, last, math.floor(cx) - half, math.floor(cx) + half
end

-- Chão da quadra só com calçada creme (Walk), grama (Lot) e o asfalto do estacionamento, como na maquete:
-- cada gramado fica emoldurado por calçada. Devolve (calçada, grama): células de gramado ou praça
-- (Lot/Plaza) que viram calçada — faixa dentro da cerca, anel largo em volta do estádio, caminho do vão até o
-- estádio, ligação do estádio ao estacionamento, moldura do estacionamento, caminhos laterais (frente até o
-- estacionamento) e travessas no meio dos lados — e a praça que sobra, que vira grama. A praça embaixo do
-- estádio (ocupada) também vira calçada.
function StadiumGrounds.paint(grid: Grid, stadium: Rect, rotation: number, cfg: Config): ({ number }, { number })
	local inside = StadiumGrounds.inside
	local cx, _, first, last, gx0, gx1 = front(grid, stadium, rotation, cfg)
	-- caixa da quadra e os caminhos laterais, no meio de cada faixa de grama entre o anel e a cerca
	local bx0, bx1 = math.huge, -1
	for z = 0, grid.Depth - 1 do
		for x = 0, grid.Width - 1 do
			if inside(grid, x, z) then
				bx0, bx1 = math.min(bx0, x), math.max(bx1, x)
			end
		end
	end
	local side = cfg.SidePath
	local function sidePath(a: number, b: number): number?
		return if b - a + 1 >= side + 4 then (a + b + 1) // 2 - side // 2 else nil
	end
	local westPath = sidePath(bx0 + cfg.Walkway, stadium[1] - cfg.StadiumRing - 1)
	local eastPath = sidePath(stadium[3] + cfg.StadiumRing, bx1 - cfg.Walkway)
	local midZ = (stadium[2] + stadium[4]) // 2 - side // 2
	local function nearAsphalt(x: number, z: number): boolean
		for dz = -side, side do
			for dx = -side, side do
				local j = index(grid, x + dx, z + dz)
				if j and grid.Kind[j] == "Asphalt" and inside(grid, x + dx, z + dz) then
					return true
				end
			end
		end
		return false
	end
	local zFront0, zFront1 = math.min(first, last), math.max(first, last)
	local lot = StadiumGrounds.lot(grid)
	local half = cfg.LinkWidth // 2
	local lx0, lx1 = math.floor(cx) - half, math.floor(cx) + half
	local lz0, lz1 = math.huge, -math.huge
	if lot then
		if lot[4] <= stadium[2] then
			lz0, lz1 = lot[4], stadium[2] - 1
		elseif lot[2] >= stadium[4] then
			lz0, lz1 = stadium[4], lot[2] - 1
		end
	end
	local ring, walk = cfg.StadiumRing, cfg.Walkway
	local function nearEdge(x: number, z: number): boolean
		for dz = -walk, walk do
			for dx = -walk, walk do
				if not inside(grid, x + dx, z + dz) then
					return true
				end
			end
		end
		return false
	end
	local function onPath(x: number, p: number?): boolean
		return p ~= nil and x >= p and x < p + side
	end
	local walks, grass = {}, {}
	for z = 0, grid.Depth - 1 do
		for x = 0, grid.Width - 1 do
			local i = z * grid.Width + x + 1
			local kind = grid.Kind[i]
			if (kind == "Lot" or kind == "Plaza") and inside(grid, x, z) then
				local dx = math.max(stadium[1] - x, x - stadium[3] + 1, 0)
				local dz = math.max(stadium[2] - z, z - stadium[4] + 1, 0)
				if
					grid.Occupied[i]
					or math.max(dx, dz) <= ring
					or (x >= gx0 and x < gx1 and z >= zFront0 and z <= zFront1)
					or (x >= lx0 and x < lx1 and z >= lz0 and z <= lz1)
					or onPath(x, westPath)
					or onPath(x, eastPath)
					or (z >= midZ and z < midZ + side)
					or nearEdge(x, z)
					or nearAsphalt(x, z)
				then
					table.insert(walks, i)
				elseif kind == "Plaza" then
					table.insert(grass, i)
				end
			end
		end
	end
	return walks, grass
end

-- Peças da quadra. `stadium` = células do estádio; `rotation` 180 = frente para +Z (sul), 0 = para -Z.
-- Chame depois de pintar as calçadas (`paint`): árvores e canteiros só vão no gramado (Lot) que sobrou.
function StadiumGrounds.layout(
	grid: Grid,
	stadium: Rect,
	rotation: number,
	cfg: Config,
	rng: Rng,
	hooks: Hooks
): { Piece }
	local pieces: { Piece } = {}
	local taken: { [number]: boolean } = {}
	local paved = hooks.Paved or {}
	local function lawn(i: number): boolean
		return grid.Kind[i] == "Lot" and not paved[i]
	end
	local function free(r: Rect): boolean
		for x = r[1], r[3] - 1 do
			for z = r[2], r[4] - 1 do
				local i = index(grid, x, z)
				if
					i == nil
					or not StadiumGrounds.inside(grid, x, z)
					or grid.Occupied[i]
					or grid.Edge[i]
					or taken[i]
				then
					return false
				end
			end
		end
		return true
	end
	local function add(name: string, r: Rect, rot: number): boolean
		if not free(r) or (hooks.Ok ~= nil and not hooks.Ok(name, r)) then
			return false
		end
		for x = r[1], r[3] - 1 do
			for z = r[2], r[4] - 1 do
				taken[index(grid, x, z) :: number] = true
			end
		end
		table.insert(pieces, { Template = name, Rect = r, Rotation = rot })
		if hooks.Placed then
			hooks.Placed(name, r)
		end
		return true
	end
	-- enfeite: fora da linha da cerca e (se pedido) só no gramado. Poste nunca na calçada pintada: na calçada
	-- (Walk) o poste é o da rua, com o braço por cima dela (regra do CityRules).
	local function addDecor(name: string, r: Rect, rot: number, lawnOnly: boolean): boolean
		for x = r[1], r[3] - 1 do
			for z = r[2], r[4] - 1 do
				local i = index(grid, x, z)
				if
					i == nil
					or StadiumGrounds.border(grid, x, z)
					or (lawnOnly and not lawn(i))
					or (name == "Lamp" and paved[i])
				then
					return false
				end
			end
		end
		return add(name, r, rot)
	end
	local gaps: { Rect } = {}

	-- estacionamento: carros em vagas sorteadas, guarita e cancela na entrada leste
	local lot = StadiumGrounds.lot(grid)
	local parking = lot and StadiumGrounds.parking(lot, cfg)
	if parking then
		local order = {}
		for k = 1, #parking.Stalls do
			order[k] = k
		end
		for k = #order, 2, -1 do
			local j = rng:int(1, k)
			order[k], order[j] = order[j], order[k]
		end
		for k = 1, math.min(cfg.Cars, #order) do
			local stall = parking.Stalls[order[k]]
			add("Car", stall.Rect, stall.Rotation)
		end
		-- coluna da cerca no corredor: a última célula da quadra a leste
		local lane = parking.Lane
		local col = lane[3] - 1
		while StadiumGrounds.inside(grid, col + 1, lane[2]) do
			col += 1
		end
		local gate = { col, lane[2], col + 1, lane[4] }
		table.insert(gaps, gate)
		add("GateArm", gate, 90)
		add("GuardBooth", { col - 2, lane[2] - 2, col, lane[2] }, 180)
	end

	-- frente: portão largo com 2 pilares, fonte entre o estádio e a cerca, bandeiras dos dois lados
	local cx, dir, first, last, gx0, gx1 = front(grid, stadium, rotation, cfg)
	if dir > 0 then
		table.insert(gaps, { gx0, first, gx1, grid.Depth })
	else
		table.insert(gaps, { gx0, 0, gx1, first + 1 })
	end
	local pw, pd = hooks.Size("GatePillar", 0)
	local pz = if dir > 0 then last - pd + 1 else last
	add("GatePillar", { gx0 - pw, pz, gx0, pz + pd }, 0)
	add("GatePillar", { gx1, pz, gx1 + pw, pz + pd }, 0)
	local room = math.abs(last - first) -- fileiras livres entre o estádio e a cerca
	local f = cfg.Fountain
	if room >= f + 1 then
		local fx = math.floor(cx - f / 2 + 0.5)
		local fz = if dir > 0 then first + (room - f) // 2 else first - (room - f) // 2 - f + 1
		add("BallFountain", { fx, fz, fx + f, fz + f }, rotation)
	end
	for _, side in { -1, 1 } do
		local x = math.floor(cx + side * cfg.FlagOffset)
		add("Flag", { x - 1, first + dir, x + 1, first + dir + 1 }, rotation)
	end
	-- beiras do caminho da frente: poste, banco e bandeira se revezando, virados para o caminho
	local cycle = { "Lamp", "Bench", "Flag" }
	local k = 0
	while (1 + k * cfg.PathStep) < room - 1 do
		local z = first + dir * (1 + k * cfg.PathStep)
		local name = cycle[k % #cycle + 1]
		for _, side in { -1, 1 } do
			local rot = if side < 0 then 270 else 90 -- frente do modelo para o caminho
			local w, d = hooks.Size(name, rot)
			local x0 = if side < 0 then gx0 - w else gx1
			local z0 = if dir > 0 then z else z - d + 1
			addDecor(name, { x0, z0, x0 + w, z0 + d }, rot, false)
		end
		k += 1
	end

	-- gramado que sobrou: árvores, canteiros e arbustos em pontos de uma grade, em ordem sorteada
	local x0, z0, x1, z1 = math.huge, math.huge, -1, -1
	for z = 0, grid.Depth - 1 do
		for x = 0, grid.Width - 1 do
			if StadiumGrounds.inside(grid, x, z) then
				x0, z0, x1, z1 = math.min(x0, x), math.min(z0, z), math.max(x1, x), math.max(z1, z)
			end
		end
	end
	-- ordem sorteada (espalha bancos e lixeiras por todos os gramados)
	local function shuffle(list: { { number } })
		for n = #list, 2, -1 do
			local j = rng:int(1, n)
			list[n], list[j] = list[j], list[n]
		end
	end
	local function isWalk(x: number, z: number): boolean
		local i = index(grid, x, z)
		return i ~= nil and paved[i] == true
	end

	-- bancos na beira da grama, virados para a calçada do lado; lixeira na ponta do banco
	-- (giro do banco pela calçada: norte 0, sul 180, oeste 90, leste 270 — a frente do modelo é -Z)
	local SIDES = { { 0, -1, 0 }, { 0, 1, 180 }, { -1, 0, 90 }, { 1, 0, 270 } }
	local seats = {}
	for z = z0, z1 do
		for x = x0, x1 do
			local i = index(grid, x, z)
			if i and lawn(i) then
				for _, s in SIDES do
					if isWalk(x + s[1], z + s[2]) then
						table.insert(seats, { x, z, s[1], s[2], s[3] })
					end
				end
			end
		end
	end
	shuffle(seats)
	local benches, bins = 0, 0
	for _, seat in seats do
		if benches >= cfg.Benches then
			break
		end
		local x, z, sx, sz, rot = seat[1], seat[2], seat[3], seat[4], seat[5]
		local w, d = hooks.Size("Bench", rot)
		local r = { x, z, x + w, z + d }
		-- o banco inteiro na beira (todas as células com a calçada do mesmo lado)
		local edge = true
		for ex = r[1], r[3] - 1 do
			for ez = r[2], r[4] - 1 do
				edge = edge and isWalk(ex + sx, ez + sz)
			end
		end
		if edge and addDecor("Bench", r, rot, true) then
			benches += 1
			local bx, bz = if sx == 0 then r[3] else x, if sx == 0 then z else r[4]
			if bins < cfg.Bins and addDecor("Bin", { bx, bz, bx + 1, bz + 1 }, 0, true) then
				bins += 1
			end
		end
	end
	-- lixeiras nas esquinas dos caminhos (grama com calçada em dois lados que se cruzam)
	local corners = {}
	for z = z0, z1 do
		for x = x0, x1 do
			local i = index(grid, x, z)
			if i and lawn(i) and (isWalk(x - 1, z) or isWalk(x + 1, z)) and (isWalk(x, z - 1) or isWalk(x, z + 1)) then
				table.insert(corners, { x, z })
			end
		end
	end
	shuffle(corners)
	for _, c in corners do
		if bins < cfg.Bins and addDecor("Bin", { c[1], c[2], c[1] + 1, c[2] + 1 }, 0, true) then
			bins += 1
		end
	end

	-- plantas espalhadas por igual em todos os gramados: cada uma vai no ponto da grade mais longe de tudo o
	-- que já tem (árvores, arbustos e canteiros grandes primeiro; os enfeites baratos tapam os buracos)
	local spots = {}
	local step = cfg.LawnStep
	for z = z0 + step // 2, z1, step do
		for x = x0 + step // 2, x1, step do
			local i = index(grid, x, z)
			if i and lawn(i) and StadiumGrounds.inside(grid, x, z) then
				table.insert(spots, { x, z, math.huge, rng:next() })
			end
		end
	end
	local function mark(mx: number, mz: number)
		for _, s in spots do
			local dx, dz = s[1] - mx, s[2] - mz
			s[3] = math.min(s[3], dx * dx + dz * dz)
		end
	end
	for _, p in pieces do
		mark((p.Rect[1] + p.Rect[3] - 1) / 2, (p.Rect[2] + p.Rect[4] - 1) / 2)
	end
	local queue = {}
	for _, group in { cfg.Lawn, cfg.Filler } do
		local left, more = {}, true
		for j, entry in group do
			left[j] = entry.Count
		end
		while more do
			more = false
			for j, entry in group do
				if left[j] > 0 then
					table.insert(queue, entry)
					left[j] -= 1
					more = true
				end
			end
		end
	end
	local used: { [any]: boolean } = {}
	for _, entry in queue do
		-- modelo fixo ou sorteado no lugar (Mix): árvores e arbustos variados
		local name = entry.Template or rng:weighted(entry.Mix :: { [string]: number })
		table.sort(spots, function(a, b)
			if a[3] ~= b[3] then
				return a[3] > b[3]
			end
			return a[4] < b[4]
		end)
		for _, spot in spots do
			if not used[spot] then
				local rot = rng:int(0, 3) * 90
				local w, d = hooks.Size(name, rot)
				local ax, az = spot[1] - w // 2, spot[2] - d // 2
				if addDecor(name, { ax, az, ax + w, az + d }, rot, true) then
					used[spot] = true
					mark(ax + (w - 1) / 2, az + (d - 1) / 2)
					break
				end
			end
		end
	end

	-- cerca: fileiras na borda norte/sul da quadra (giro 0) e colunas na borda leste/oeste (giro 270, a
	-- ponta -X do modelo vai para -Z). Pedaços de FenceRun células; a sobra de cada trecho vira pilar.
	local function gap(x: number, z: number): boolean
		for _, r in gaps do
			if x >= r[1] and x < r[3] and z >= r[2] and z < r[4] then
				return true
			end
		end
		return false
	end
	local function edgeZ(x: number, z: number): boolean
		return StadiumGrounds.inside(grid, x, z)
			and (not StadiumGrounds.inside(grid, x, z - 1) or not StadiumGrounds.inside(grid, x, z + 1))
	end
	local function edgeX(x: number, z: number): boolean
		return StadiumGrounds.inside(grid, x, z)
			and not edgeZ(x, z)
			and (not StadiumGrounds.inside(grid, x - 1, z) or not StadiumGrounds.inside(grid, x + 1, z))
	end
	local run = cfg.FenceRun
	local function emit(cells: { { number } }, horizontal: boolean)
		local c = 1
		while c <= #cells do
			local cell = cells[c]
			local r = if horizontal
				then { cell[1], cell[2], cell[1] + run, cell[2] + 1 }
				else { cell[1], cell[2], cell[1] + 1, cell[2] + run }
			if c + run - 1 <= #cells and add("StadiumFence", r, if horizontal then 0 else 270) then
				c += run
			else
				add("StadiumFencePost", { cell[1], cell[2], cell[1] + 1, cell[2] + 1 }, 0)
				c += 1
			end
		end
	end
	local function usable(x: number, z: number): boolean
		local i = index(grid, x, z) :: number
		return not gap(x, z) and not taken[i] and not grid.Occupied[i]
	end
	for z = 0, grid.Depth - 1 do
		local cells = {}
		for x = 0, grid.Width do
			if x < grid.Width and edgeZ(x, z) and usable(x, z) then
				table.insert(cells, { x, z })
			elseif #cells > 0 then
				emit(cells, true)
				cells = {}
			end
		end
	end
	for x = 0, grid.Width - 1 do
		local cells = {}
		for z = 0, grid.Depth do
			if z < grid.Depth and edgeX(x, z) and usable(x, z) then
				table.insert(cells, { x, z })
			elseif #cells > 0 then
				emit(cells, false)
				cells = {}
			end
		end
	end
	return pieces
end

return StadiumGrounds

--!strict
-- Horizonte falso (puro, testável no Lune): silhuetas de prédios e morros num anel em volta da cidade, para o mapa
-- parecer vasto. Só dados: o cliente (client/City/HorizonClient) vira Part. Determinístico pela semente do mapa.
-- Coordenadas em studs, grade centrada na origem (CityGen.cellToWorld). Tone: 0 (claro, = AtmosphereColor) .. 1 (escuro, = AtmosphereDecay); mais longe = mais claro.

local Rng = require("./Rng")
local RoadGeometry = require("./RoadGeometry")

export type ExteriorDetail = { Key: string, Height: number, Yaw: number }

export type Piece = {
	Kind: string,
	Color: { number }?,
	Wedge: boolean?,
	X: number,
	Y: number, -- centro vertical (a base fica em y = 0)
	Z: number,
	SX: number,
	SY: number,
	SZ: number,
	Rotation: number, -- graus em Y
	Tone: number,
	Detail: ExteriorDetail?, -- a primeira peca ancora o modelo que substitui o grupo
	Template: string?, -- cidade de fora: nome do modelo da cidade (Logic de Buildings/Templates)
	Variant: number?,
	Scale: number?, -- cidade de fora (Giant): fator de ampliação do modelo
}

export type StreetEnd = {
	Side: string, -- "N" (z mínimo) | "S" | "W" (x mínimo) | "E": lado da grade por onde a rua sai
	Pos: number, -- coordenada do eixo da rua ao longo da borda (x em N/S, z em W/E), em studs
	From: number, -- onde a rua da ilha termina (z em N/S, x em W/E), em studs
	Width: number, -- largura do asfalto em studs
}

local Horizon = {}

local function between(rng: Rng.Rng, range: { number }): number
	return range[1] + rng:next() * (range[2] - range[1])
end

-- sizeX/sizeZ = tamanho da grade; border = Biome.Border; cfg = AtmosphereConfig; counts = cfg.Counts[tier]
function Horizon.generate(seed: number, sizeX: number, sizeZ: number, border: string, cfg: any, counts: any): { Piece }
	local rng = Rng.new(seed + 4242)
	local band = cfg.Ring[border] or cfg.Ring[cfg.DefaultBorder]
	local half = math.sqrt(sizeX * sizeX + sizeZ * sizeZ) / 2 -- do centro ao canto: a faixa nunca encosta na grade
	local pieces: { Piece } = {}

	local function place(count: number, make: (x: number, z: number, angle: number, tone: number) -> ())
		for k = 1, count do
			-- ângulo espalhado por igual + sobra aleatória (nada de fileira reta)
			local angle = (k - 1 + rng:next() * 0.8) / count * 2 * math.pi
			local frac = rng:next()
			local dist = half + band.Inner + frac * (band.Outer - band.Inner)
			make(
				math.cos(angle) * dist,
				math.sin(angle) * dist,
				angle,
				cfg.Tone.Near + frac * (cfg.Tone.Far - cfg.Tone.Near)
			)
		end
	end

	place(counts.Skyline, function(x, z, angle, tone)
		local rot = math.deg(angle) + (rng:next() - 0.5) * 40
		local w, d, h =
			between(rng, cfg.Skyline.Width), between(rng, cfg.Skyline.Depth), between(rng, cfg.Skyline.Height)
		table.insert(
			pieces,
			{ Kind = "Skyline", X = x, Y = h / 2, Z = z, SX = w, SY = h, SZ = d, Rotation = rot, Tone = tone }
		)
		if rng:next() < cfg.Skyline.Chance then
			local h2 = h * (0.4 + rng:next() * 0.4)
			table.insert(pieces, {
				Kind = "Skyline",
				X = x + math.cos(angle + math.pi / 2) * w * 0.7,
				Y = h2 / 2,
				Z = z + math.sin(angle + math.pi / 2) * w * 0.7,
				SX = w * 0.7,
				SY = h2,
				SZ = d * 0.8,
				Rotation = rot,
				Tone = tone,
			})
		end
	end)

	place(counts.Hills, function(x, z, angle, tone)
		local rot = math.deg(angle) + (rng:next() - 0.5) * 60
		local w, h = between(rng, cfg.Hills.Width), between(rng, cfg.Hills.Height)
		local top = w * cfg.Hills.Taper
		-- 2 degraus: base larga e topo menor (silhueta de morro)
		table.insert(pieces, {
			Kind = "Hill",
			X = x,
			Y = h * 0.3,
			Z = z,
			SX = w,
			SY = h * 0.6,
			SZ = w * 0.8,
			Rotation = rot,
			Tone = tone,
		})
		table.insert(pieces, {
			Kind = "Hill",
			X = x,
			Y = h * 0.6 + h * 0.2,
			Z = z,
			SX = top,
			SY = h * 0.4,
			SZ = top * 0.8,
			Rotation = rot,
			Tone = tone,
		})
	end)

	return pieces
end

-- Pontas de rua da ilha perto de cada borda da grade (puro): a cidade de fora continua EXATAMENTE essas ruas, sem
-- ruas soltas. Em cada faixa (coluna/linha) acha a célula "Road" mais perto da borda; vale se ela abre uma rua
-- (>= ec.MinStreak células seguidas para dentro), a rua começa a até ec.MaxInside células da borda e tem no máximo
-- ec.MaxWidth células de largura (mais largo = rua paralela à borda, não entra). grid = CityGen.Grid.
function Horizon.streetEnds(grid: any, cellSize: number, ec: any): { StreetEnd }
	local out: { StreetEnd } = {}
	local W, D = grid.Width, grid.Depth
	local function scan(side: string, lanes: number, kindAt: (a: number, d: number) -> string)
		local cur: { s: number, e: number, d: number }? = nil
		local runs: { { s: number, e: number, d: number } } = {}
		for a = 0, lanes - 1 do
			local d0: number? = nil
			for d = 0, ec.MaxInside do
				if kindAt(a, d) == "Road" then
					d0 = d
					break
				end
			end
			local ok = d0 ~= nil
			if d0 then
				for t = 0, ec.MinStreak - 1 do
					if kindAt(a, d0 + t) ~= "Road" then
						ok = false
						break
					end
				end
			end
			if ok and d0 then
				if cur and a == cur.e + 1 then
					cur.e = a
					cur.d = math.min(cur.d, d0)
				else
					cur = { s = a, e = a, d = d0 }
					table.insert(runs, cur)
				end
			else
				cur = nil
			end
		end
		for _, r in runs do
			local n = r.e - r.s + 1
			if n <= ec.MaxWidth then
				local along = ((r.s + r.e + 1) / 2 - lanes / 2) * cellSize
				local from
				if side == "N" then
					from = (r.d - D / 2) * cellSize
				elseif side == "S" then
					from = (D / 2 - r.d) * cellSize
				elseif side == "W" then
					from = (r.d - W / 2) * cellSize
				else
					from = (W / 2 - r.d) * cellSize
				end
				table.insert(out, { Side = side, Pos = along, From = from, Width = n * cellSize })
			end
		end
	end
	local function K(x: number, z: number): string
		return grid.Kind[z * W + x + 1] or "Sea"
	end
	scan("N", W, function(a, d)
		return K(a, d)
	end)
	scan("S", W, function(a, d)
		return K(a, D - 1 - d)
	end)
	scan("W", D, function(a, d)
		return K(d, a)
	end)
	scan("E", D, function(a, d)
		return K(W - 1 - d, a)
	end)
	return out
end

-- Cidade de fora (visual, sem colisão): a cidade continua além da borda da grade com a mesma linguagem da ilha:
-- grade ortogonal de ruas com calçada (largura das ruas e avenidas da ilha), terrenos com grama e os MESMOS
-- modelos de casa, prédio médio e torre (Template/Variant; o cliente monta/clona). Os terrenos mais perto da borda
-- enchem primeiro, até Counts.Blocks: o tier decide até onde a cidade vai (ruas e chão acompanham). Só nos biomas
-- de cfg.OuterCity.Borders. counts = cfg.Counts[tier].
function Horizon.outerCity(
	seed: number,
	sizeX: number,
	sizeZ: number,
	border: string,
	cfg: any,
	counts: any,
	ends: { StreetEnd }?
): { Piece }
	local oc = cfg.OuterCity
	local pieces: { Piece } = {}
	if not oc.Borders[border] then
		return pieces
	end
	local rng = Rng.new(seed + 7373)
	local hx, hz = sizeX / 2, sizeZ / 2
	local pitch, gap, reach = oc.Pitch, oc.Gap, oc.Reach
	local far = gap + reach
	local hwD = gap + reach * oc.Highway.At -- distância da borda da grade até a rodovia

	local function beyond(x: number, z: number): number
		return math.max(math.abs(x) - hx, math.abs(z) - hz) -- distância da borda da grade (quadrada)
	end

	-- centros de torres: perto da borda, em lados e pontos aleatórios
	local centers: { { number } } = {}
	for _ = 1, oc.Downtowns do
		local off = between(rng, oc.DowntownAt)
		local side, along = rng:int(1, 4), rng:next() * 2 - 1
		local cx, cz
		if side <= 2 then
			cx, cz = (if side == 1 then 1 else -1) * (hx + off), along * hz
		else
			cx, cz = along * hx, (if side == 3 then 1 else -1) * (hz + off)
		end
		table.insert(centers, { cx, cz })
	end
	local function crossRoad(e: StreetEnd): number
		local edge = if e.Side == "N" or e.Side == "S" then hz + gap else hx + gap
		return (math.floor(edge / pitch) + 1) * pitch
	end
	local function nearestCenter(x: number, z: number): number
		local best = math.huge
		for _, c in centers do
			best = math.min(best, math.sqrt((c[1] - x) ^ 2 + (c[2] - z) ^ 2))
		end
		return best
	end

	-- terrenos: centro de cada quarteirão da grade, fora da cidade e da faixa da rodovia, do mais perto ao mais longe
	-- rua da ilha que continua para fora: o terreno não pode ficar em cima dela
	local function onEnd(x: number, z: number): boolean
		for _, e in ends or {} do
			local alongX = e.Side == "N" or e.Side == "S"
			local along, out = if alongX then x else z, if alongX then z else x
			local past = if e.Side == "N" or e.Side == "W" then out < e.From else out > e.From
			local nearT = math.abs(out) <= crossRoad(e) + pitch / 2
			local bend = if e.Width >= oc.AvenueWidth * 2 then oc.EndBend else 0
			if past and nearT and math.abs(along - e.Pos) < e.Width / 2 + oc.WalkWidth + oc.EndClear + bend then
				return true
			end
		end
		return false
	end
	local cands: { { number } } = {}
	local nx, nz = math.floor((hx + far) / pitch), math.floor((hz + far) / pitch)
	for i = -nx - 1, nx do
		for j = -nz - 1, nz do
			local x, z = (i + 0.5) * pitch, (j + 0.5) * pitch
			local d = beyond(x, z)
			if d > gap + pitch * 0.5 and d < far and math.abs(d - hwD) > pitch * 0.7 and not onEnd(x, z) then
				table.insert(cands, { x, z, d + rng:next() * pitch * 0.5 })
			end
		end
	end
	table.sort(cands, function(a, b)
		return a[3] < b[3]
	end)
	local taken, lastD = 0, gap
	for _, c in cands do
		if taken >= counts.Blocks then
			break
		end
		local x, z = c[1], c[2]
		lastD = math.max(lastD, beyond(x, z))
		if rng:next() >= oc.EmptyLot then
			taken += 1
			local nearDown = nearestCenter(x, z)
			local kind = "House"
			if nearDown < oc.DowntownRadius then
				kind = "Tower"
			elseif nearDown < oc.DowntownRadius * 2 then
				kind = "Mid"
			end
			local list = oc.Models[kind]
			table.insert(pieces, {
				Kind = kind,
				Template = list[rng:int(1, #list)],
				Variant = rng:int(0, 1), -- 2 cores por modelo: poucas uniões para o cliente fazer
				X = x,
				Y = oc.GroundTop,
				Z = z,
				SX = pitch,
				SY = 1,
				SZ = pitch,
				Rotation = rng:int(0, 3) * 90,
				Tone = 0,
			})
		end
	end

	-- a cidade vai até o último terreno usado (mais uma quadra de folga)
	local depth = math.min(far, lastD + pitch)
	local ex, ez = hx + depth, hz + depth
	local ix, iz = hx + gap, hz + gap
	local function ground(x0: number, z0: number, x1: number, z1: number)
		table.insert(pieces, {
			Kind = "Ground",
			X = (x0 + x1) / 2,
			Y = oc.FloorTop - 0.15,
			Z = (z0 + z1) / 2,
			SX = x1 - x0,
			SY = 0.3,
			SZ = z1 - z0,
			Rotation = 0,
			Tone = 0,
		})
	end
	ground(-ex, -ez, ex, -iz)
	ground(-ex, iz, ex, ez)
	ground(-ex, -iz, -ix, iz)
	ground(ix, -iz, ex, iz)

	-- ruas: calçada (Walk) por baixo e rua (Road) por cima; a cada AvenueEvery linhas, uma avenida mais larga
	local function strip(x0: number, z0: number, x1: number, z1: number, width: number, kind: string, top: number)
		local sx, sz = math.abs(x1 - x0), math.abs(z1 - z0)
		if sx < 1 and sz < 1 then
			return
		end
		local diagonal = sx >= 1 and sz >= 1
		table.insert(pieces, {
			Kind = kind,
			X = (x0 + x1) / 2,
			Y = top - 0.15,
			Z = (z0 + z1) / 2,
			SX = if sx < 1 or diagonal then width else sx,
			SY = 0.3,
			SZ = if diagonal then math.sqrt(sx * sx + sz * sz) + 0.2 elseif sz < 1 then width else sz,
			Rotation = if diagonal then math.deg(math.atan2(x1 - x0, z1 - z0)) else 0,
			Tone = 0,
		})
	end
	local function street(x0: number, z0: number, x1: number, z1: number, avenue: boolean)
		local w = if avenue then oc.AvenueWidth else oc.StreetWidth
		strip(x0, z0, x1, z1, w + oc.WalkWidth * 2, "Walk", oc.WalkTop)
		strip(x0, z0, x1, z1, w, "Road", oc.RoadTop)
	end
	-- ruas da ilha que saem pela borda (ends): continuam até o fim da cidade de fora; as ruas em grade só ficam fora
	-- das faixas da ilha (nos cantos e ao longo da borda), onde não há rua da ilha para continuar
	local function endStreet(e: StreetEnd)
		local w, a = e.Width, e.Pos
		local function wide(x0: number, z0: number, x1: number, z1: number)
			strip(x0, z0, x1, z1, w + oc.WalkWidth * 2, "Walk", oc.WalkTop)
			strip(x0, z0, x1, z1, w, "Road", oc.RoadTop)
		end
		-- A avenida cenografica faz uma curva suave e desemboca na transversal, sem pista infinita.
		local alongX = e.Side == "N" or e.Side == "S"
		local dir = if e.Side == "N" or e.Side == "W" then -1 else 1
		local rim = if alongX then iz else ix
		local limit = if alongX then ez else ex
		local stop = math.min(crossRoad(e), limit)
		local function point(pos: number, out: number): RoadGeometry.Point
			if alongX then
				return { pos, out }
			end
			return { out, pos }
		end
		if w < oc.AvenueWidth * 2 or stop - rim < oc.EndBend * 2 then
			local p0, p1 = point(a, e.From), point(a, dir * stop)
			wide(p0[1], p0[2], p1[1], p1[2])
			return
		end
		local sideways = if a > 0 then -oc.EndBend else oc.EndBend
		local points = RoadGeometry.round({
			point(a, e.From),
			point(a, dir * rim),
			point(a + sideways, dir * (rim + (stop - rim) * 0.58)),
			point(a + sideways, dir * stop),
		}, oc.EndBend, oc.EndCurveSteps)
		for i = 1, #points - 1 do
			local p0, p1 = points[i], points[i + 1]
			if RoadGeometry.distance(p0, p1) > 0.1 then
				wide(p0[1], p0[2], p1[1], p1[2])
			end
		end
	end
	for k = -math.floor(ex / pitch), math.floor(ex / pitch) do
		local x, av = k * pitch, k % oc.AvenueEvery == 0
		if math.abs(x) > ix then
			street(x, -ez, x, ez, av)
		elseif ends == nil then
			street(x, iz, x, ez, av)
			street(x, -ez, x, -iz, av)
		end
	end
	for k = -math.floor(ez / pitch), math.floor(ez / pitch) do
		local z, av = k * pitch, k % oc.AvenueEvery == 0
		if math.abs(z) > iz then
			street(-ex, z, ex, z, av)
		elseif ends == nil then
			street(ix, z, ex, z, av)
			street(-ex, z, -ix, z, av)
		end
	end
	for _, e in ends or {} do
		endStreet(e)
	end

	-- rodovia elevada em anel (4 lados) + pilares, só se cabe dentro da cidade deste tier
	local hw = oc.Highway
	if hwD < depth then
		local rx, rz = hx + hwD, hz + hwD
		local function deck(x0: number, z0: number, x1: number, z1: number)
			table.insert(pieces, {
				Kind = "Highway",
				X = (x0 + x1) / 2,
				Y = hw.Height,
				Z = (z0 + z1) / 2,
				SX = math.max(math.abs(x1 - x0), hw.Width),
				SY = hw.Thick,
				SZ = math.max(math.abs(z1 - z0), hw.Width),
				Rotation = 0,
				Tone = 0,
			})
			if counts.Pillars > 0 then
				local len = math.max(math.abs(x1 - x0), math.abs(z1 - z0))
				for p = 1, math.floor(len / counts.Pillars) do
					local f = (p - 0.5) / math.floor(len / counts.Pillars)
					table.insert(pieces, {
						Kind = "Pillar",
						X = x0 + (x1 - x0) * f,
						Y = hw.Height / 2,
						Z = z0 + (z1 - z0) * f,
						SX = hw.Width * 0.3,
						SY = hw.Height,
						SZ = hw.Width * 0.3,
						Rotation = 0,
						Tone = 0,
					})
				end
			end
		end
		deck(-rx, -rz, rx, -rz)
		deck(-rx, rz, rx, rz)
		deck(-rx, -rz, -rx, rz)
		deck(rx, -rz, rx, rz)
	end

	-- Bairro dos Gigantes: faixa além do fim da cidade de fora (a costa invisível da ilha, CityGen.Walls, já impede o
	-- jogador de chegar aqui). Chão próprio (GiantGround), avenida em anel (GiantWalk/GiantRoad), um pátio (GiantPad)
	-- sob cada gigante e as torres maiores da cidade em escala enorme. Só visual; nada aqui entra em Wrecks nem XP.
	local gc = oc.Giants
	local g0, g1 = depth + gc.Gap, gc.MaxFromEdge
	if (counts.Giants or 0) > 0 and g1 - g0 >= gc.MinBand then
		local gx0, gz0, gx1, gz1 = hx + g0, hz + g0, hx + g1, hz + g1
		local function slabBox(kind: string, x0: number, z0: number, x1: number, z1: number, top: number)
			table.insert(pieces, {
				Kind = kind,
				X = (x0 + x1) / 2,
				Y = top - 0.15,
				Z = (z0 + z1) / 2,
				SX = x1 - x0,
				SY = 0.3,
				SZ = z1 - z0,
				Rotation = 0,
				Tone = 0,
			})
		end
		-- chão do anel (4 lados, sem sobrepor)
		slabBox("GiantGround", -gx1, -gz1, gx1, -gz0, oc.FloorTop)
		slabBox("GiantGround", -gx1, gz0, gx1, gz1, oc.FloorTop)
		slabBox("GiantGround", -gx1, -gz0, -gx0, gz0, oc.FloorTop)
		slabBox("GiantGround", gx0, -gz0, gx1, gz0, oc.FloorTop)
		-- avenida em anel no meio da faixa (calçada por baixo, asfalto por cima)
		local mid = (g0 + g1) / 2
		local rx, rz = hx + mid, hz + mid
		local aw = gc.AvenueWidth
		for _, loop in { { aw + oc.WalkWidth * 2, "GiantWalk", oc.WalkTop }, { aw, "GiantRoad", oc.RoadTop } } do
			local w, kind, top = loop[1], loop[2], loop[3]
			slabBox(kind, -rx - w / 2, -rz - w / 2, rx + w / 2, -rz + w / 2, top)
			slabBox(kind, -rx - w / 2, rz - w / 2, rx + w / 2, rz + w / 2, top)
			slabBox(kind, -rx - w / 2, -rz + w / 2, -rx + w / 2, rz - w / 2, top)
			slabBox(kind, rx - w / 2, -rz + w / 2, rx + w / 2, rz - w / 2, top)
		end
		-- gigantes: posições espalhadas (distância mínima pelo tamanho), longe da avenida
		local placed: { { number } } = {} -- x, z, raio
		for _ = 1, counts.Giants * gc.Tries do
			if #placed >= counts.Giants then
				break
			end
			local scale = between(rng, gc.Scale)
			local radius = scale * gc.Footprint / 2
			local d = between(rng, { g0 + radius + gc.Edge, g1 - radius - gc.Edge })
			if d > g0 and math.abs(d - mid) > radius + aw then
				local side, along = rng:int(1, 4), rng:next() * 2 - 1
				local x, z
				if side <= 2 then
					x, z = (if side == 1 then 1 else -1) * (hx + d), along * (hz + d)
				else
					x, z = along * (hx + d), (if side == 3 then 1 else -1) * (hz + d)
				end
				local free = true
				for _, o in placed do
					if (o[1] - x) ^ 2 + (o[2] - z) ^ 2 < ((o[3] + radius) * gc.Spacing) ^ 2 then
						free = false
						break
					end
				end
				if free then
					table.insert(placed, { x, z, radius })
					slabBox("GiantPad", x - radius, z - radius, x + radius, z + radius, oc.WalkTop)
					table.insert(pieces, {
						Kind = "Giant",
						Template = gc.Models[rng:int(1, #gc.Models)],
						Variant = rng:int(0, 1),
						Scale = scale,
						X = x,
						Y = oc.WalkTop,
						Z = z,
						SX = 1,
						SY = 1,
						SZ = 1,
						Rotation = rng:int(0, 3) * 90,
						Tone = 0,
					})
				end
			end
		end
	end
	return pieces
end

-- O cenário do Garden usa apenas peças do cliente. Os três níveis mantêm os mesmos
-- pontos de fuga, mudando só as fachadas, a densidade e a resolução das curvas.
function Horizon.garden(map: any, grid: any, city: any, cfg: any, tier: string, ends: { StreetEnd }): { Piece }
	local pieces: { Piece } = {}
	local detail, colors = cfg.Tiers[tier], cfg.Colors
	local hx, hz = grid.Width * city.CellSize / 2, grid.Depth * city.CellSize / 2
	local floor, sea = city.Heights.Wild, map.Biome.SeaLevel
	local function add(
		kind: string,
		x: number,
		base: number,
		z: number,
		w: number,
		h: number,
		d: number,
		rgb: { number },
		yaw: number?,
		wedge: boolean?
	)
		table.insert(pieces, {
			Kind = kind,
			X = x,
			Y = base + h / 2,
			Z = z,
			SX = w,
			SY = h,
			SZ = d,
			Color = rgb,
			Rotation = yaw or 0,
			Wedge = wedge,
			Tone = 0,
		})
	end
	-- Preserva todos os blocos do grupo como reserva, inclusive telhado/janelas.
	local function markDetail(first: number, key: string, height: number, yaw: number)
		local mark = { Key = key, Height = height, Yaw = yaw }
		for i = first, #pieces do
			pieces[i].Detail = mark
		end
	end
	-- O lado alto de cada cunha fica em +Z local. O cume deslocado quebra a simetria.
	local function ridge(
		side: string,
		along: number,
		back: number,
		span: number,
		height: number,
		depth: number,
		rgb: { number }
	)
		local ns = side == "N" or side == "S"
		local cross = if ns then hz else hx
		local pos = (cross + back) * (if side == "W" or side == "N" then -1 else 1)
		for _, dir in { -1, 1 } do
			local run = span * (if dir < 0 then 0.58 else 0.42)
			local center = along + dir * run / 2
			local yaw = if ns then -90 * dir elseif dir == 1 then 180 else 0
			add(
				"Ridge",
				if ns then center else pos,
				floor,
				if ns then pos else center,
				depth,
				height,
				run,
				rgb,
				yaw,
				true
			)
		end
	end
	for _, r in cfg.Ridges do
		local north = r[1] == "N" or r[1] == "S"
		ridge(
			r[1],
			r[2] * (if north then hx else hz),
			r[3],
			r[4],
			r[5],
			r[6],
			if r[1] == "W" or r[1] == "S" then colors.Foothill else colors.Ridge
		)
	end

	local function strip(
		kind: string,
		a: { number },
		b: { number },
		base: number,
		width: number,
		height: number,
		rgb: { number },
		offset: number?
	)
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local len = RoadGeometry.distance(a, b)
		local k = (offset or 0) / len
		add(
			kind,
			(a[1] + b[1]) / 2 + dz * k,
			base,
			(a[2] + b[2]) / 2 - dx * k,
			width,
			height,
			len + width * 0.18,
			rgb,
			math.deg(math.atan2(dx, dz))
		)
	end

	-- Os ramais começam do lado de fora, na direção das ruas reais. Desaparecem
	-- atrás dos taludes, sem levar a estrada por cima da parede ou do gramado jogável.
	local road, house = cfg.Street, cfg.Home
	local function approach(side: string, target: number): number
		local west = side == "W"
		local along = target * (if west then hz else hx)
		local axis, best = along, math.huge
		for _, e in ends do
			if e.Side == side and math.abs(e.Pos - along) < best then
				axis, best = e.Pos, math.abs(e.Pos - along)
			end
		end
		local function at(back: number, shift: number)
			return if west then { -hx - back, axis + shift } else { axis + shift, -hz - back }
		end
		local points = RoadGeometry.round({
			at(road.Width, 0),
			at(road.Run * 0.72, 0),
			at(road.Run, -road.Turn),
		}, road.Bend, detail.Steps)
		for i = 2, #points do
			local a, b = points[i - 1], points[i]
			strip("Verge", a, b, floor, road.Width + 2 * road.Verge, city.Heights.Walk, map.Biome.Walk)
			strip("Bend", a, b, floor + city.Heights.Walk, road.Width, city.Heights.Road, map.Biome.Road[1])
		end
		ridge(side, axis - road.Turn, road.Run, road.Run, house.Height[3] * 2, road.Bend, colors.Bank)
		return axis
	end
	for _, target in cfg.NorthRoads do
		approach("N", target)
	end
	local previous: { number }? = nil
	for block, target in cfg.Blocks do
		local axis = approach("W", target)
		-- Coletora curta na frente das casas, terminando nas duas curvas extremas.
		local corner = { -hx - road.Setback - block % 2 * road.Verge, axis }
		if previous then
			strip("Lane", previous, corner, floor, road.Lane, city.Heights.Walk + city.Heights.Road, map.Biome.Road[1])
		end
		previous = corner
		for _, dir in { -1, 1 } do
			for i = 1, detail.Homes do
				local x, z = -hx - house.Front - (i - 1) * house.Pitch, axis + dir * house.Pitch
				local v = block + i + dir
				local h = house.Height[v % #house.Height + 1]
				local walls, roofs = map.Palette.Wall, map.Palette.Roof
				local first = #pieces + 1
				add("Home", x, floor, z, house.Width, h, house.Depth, walls[v % #walls + 1])
				for _, sign in { -1, 1 } do
					add(
						"Roof",
						x,
						floor + h,
						z + sign * house.Depth / 4,
						house.Width + 2,
						house.Roof,
						house.Depth / 2,
						roofs[v % #roofs + 1],
						if sign == 1 then 180 else 0,
						true
					)
				end
				add("Window", x + house.Width / 2, floor + h * 0.35, z, 0.6, h * 0.38, house.Depth * 0.68, colors.Glass)
				local key = cfg.Detail.Homes[block]
				if tier == cfg.Detail.Tier and key and dir == -1 and i == 1 then
					markDetail(first, key, h + house.Roof, 90)
				end
			end
			local treeX, treeZ = -hx - house.Front, axis + dir * house.Pitch * 1.8
			local tree = cfg.Tree
			add("Trunk", treeX, floor, treeZ, tree.Trunk, tree.Height, tree.Trunk, map.Palette.Trunk[1])
			add(
				"Canopy",
				treeX,
				floor + tree.Height,
				treeZ,
				tree.Crown,
				tree.Crown,
				tree.Crown,
				colors.Leaf,
				tree.Angle
			)
		end
	end

	-- Faixa intermediária entre os prédios jogáveis e as serras. A semente de
	-- cada grupo independe do tier para a silhueta permanecer no mesmo lugar.
	local function towers(groups: { any }, east: boolean, far: boolean)
		local t = cfg.Tower
		for index, group in groups do
			local rng = Rng.new(map.Seed + index + group[2])
			for i = 1, group[3] do
				local along = group[1] * (if east then hz else hx) + (i - (group[3] + 1) / 2) * t.Pitch
				local back = group[2] + i % 2 * t.Stagger
				local x, z = if east then hx + back else along, if east then along else -hz - back
				local w, d = between(rng, t.Width), between(rng, t.Depth)
				local h = group[4] * (if i == math.ceil(group[3] / 2) then 1 else 0.35 + 0.48 * rng:next())
				local rgb = if far
					then (if i % 2 == 0 then colors.FarLight else colors.FarTower)
					else (if i % 2 == 0 then colors.Glass else colors.Stone)
				local yaw = if east then -90 else 0
				add(if far then "FarTower" else "Facade", x, floor, z, w, h, d, rgb, yaw)
				if i % 2 == 0 or detail.Rows > 1 then
					add(
						"Crown",
						x,
						floor + h,
						z,
						w * 0.68,
						h * t.Crown,
						d * 0.74,
						if far then rgb else colors.Crown,
						yaw
					)
				end
				if not far then
					for row = 1, detail.Windows do
						add(
							"Window",
							if east then x - d / 2 else x,
							floor + h * row / (detail.Windows + 1),
							if east then z else z + d / 2,
							w * 0.82,
							h * 0.08,
							1,
							if i % 2 == 0 then colors.Stone else colors.Glass,
							yaw
						)
					end
				end
			end
		end
	end
	towers(cfg.North, false, false)
	towers(cfg.East, true, false)
	towers(cfg.FarNorth, false, true)
	towers(cfg.FarEast, true, true)

	-- Um único tabuleiro a leste, paralelo à Upper City, apoiado nas duas encostas.
	local bridge = cfg.Bridge
	local path = {}
	for _, p in bridge.Path do
		table.insert(path, { hx + p[1], hz * p[2] })
	end
	local curve = RoadGeometry.round(path, bridge.Bend, detail.Steps)
	-- Os dois segmentos de cada guarda-corpo compartilham o vértice na curva.
	local function rail(i: number, dir: number): { number }
		local a, b = curve[math.max(1, i - 1)], curve[math.min(#curve, i + 1)]
		local k = dir * (bridge.Width - bridge.Thick) / (2 * RoadGeometry.distance(a, b))
		return { curve[i][1] + (b[2] - a[2]) * k, curve[i][2] - (b[1] - a[1]) * k }
	end
	for i, p in curve do
		if i == 1 or i == #curve then
			ridge("E", p[2], p[1] - hx, bridge.Bend * 2, bridge.Height * 1.35, bridge.Bend, colors.Bank)
		else
			add("Pier", p[1], floor, p[2], bridge.Pier, bridge.Height - floor, bridge.Pier, colors.Pier)
		end
		if i > 1 then
			local a = curve[i - 1]
			strip("Viaduct", a, p, bridge.Height, bridge.Width, bridge.Thick, colors.Deck)
			for _, dir in { -1, 1 } do
				strip(
					"Rail",
					rail(i - 1, dir),
					rail(i, dir),
					bridge.Height + bridge.Thick,
					bridge.Thick / 2,
					bridge.Thick / 2,
					colors.Rail
				)
			end
		end
	end

	-- O friso segue exatamente as diagonais do terreno. A margem oposta fica
	-- além do último corte, com um vão livre entre os dois grupos de silhuetas.
	local cuts, shore, port = city.GardenBay, cfg.Shore, grid.Harbor
	local finish = cuts[#cuts][1]
	for side = 2, 3 do
		local dir = if side == 2 then -1 else 1
		local mouth = port[if side == 2 then 1 else 3] * city.CellSize - hx
		local prev = { mouth, hz }
		for i = 2, #cuts do
			local p = { mouth + dir * cuts[i][side], hz + cuts[i][1] }
			if i == 2 then
				-- Recua a ponta inclinada para manter até os cantos do friso fora da grade.
				local inset = shore.Fringe / (p[2] - hz)
				prev = { mouth + (p[1] - mouth) * inset, hz + shore.Fringe }
			end
			strip("Coast", prev, p, floor, shore.Fringe, shore.Rise, colors.Sand, dir * shore.Fringe / 2)
			strip("Surf", prev, p, sea, shore.Foam, shore.Rise, colors.Surf, -dir * shore.Foam / 2)
			prev = p
		end
		ridge(
			"S",
			mouth,
			finish + shore.Offset * 2,
			shore.Offset * 5,
			shore.Height,
			shore.Offset * 1.8,
			colors.Shoreline
		)
		for i = 1, detail.Rows + 3 do
			local size = cfg.Tower.Pitch
			local height = shore.Height * (0.38 + (i * 3 % 5) * 0.17)
			local first = #pieces + 1
			add(
				"FarShore",
				mouth - dir * i * size,
				floor,
				hz + finish + size,
				size * 0.7,
				height,
				size * 0.8,
				colors.FarTower
			)
			local variants = cfg.Detail.Bay[side]
			local key = variants and variants[i]
			if tier == cfg.Detail.Tier and key then
				markDetail(first, key, height, 180)
			end
		end
	end
	return pieces
end

-- Atmosphere do tier: densidade do bioma x multiplicador, Haze somado (teto 10, o máximo do Roblox).
function Horizon.fog(
	baseDensity: number,
	baseHaze: number,
	fog: { DensityMul: number, HazeAdd: number }
): (number, number)
	return math.min(1, baseDensity * fog.DensityMul), math.min(10, baseHaze + fog.HazeAdd)
end

-- A fachada distante tem dois prismas no volume do modelo original, sem janelas nem studs.
function Horizon.simpleFacade(piece: Piece, footprint: { number }, height: number): (Piece, Piece)
	local scale = piece.Scale or 1
	local w, h, d = footprint[1] * scale, height * scale, footprint[2] * scale
	local roof = math.min(h * 0.2, math.min(w, d) * 0.34)
	local function form(kind: string, sx: number, sy: number, sz: number, base: number): Piece
		return {
			Kind = kind,
			X = piece.X,
			Y = base + sy / 2,
			Z = piece.Z,
			SX = sx,
			SY = sy,
			SZ = sz,
			Rotation = piece.Rotation,
			Tone = piece.Tone,
		}
	end
	return form("Facade", w, h - roof, d, piece.Y), form("FacadeRoof", w * 0.76, roof, d * 0.76, piece.Y + h - roof)
end

return Horizon

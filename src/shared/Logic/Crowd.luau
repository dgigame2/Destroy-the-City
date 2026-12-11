--!strict
-- Lógica pura das pessoas da cidade: andar pela grade de ruas, fugir do tornado e volume do grito.

local Crowd = {}

export type Grid = { Width: number, Depth: number, Kind: { string } }

local DIRS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

local function walkable(grid: Grid, kinds: { [string]: boolean }, x: number, z: number): boolean
	if x < 0 or z < 0 or x >= grid.Width or z >= grid.Depth then
		return false
	end
	return kinds[grid.Kind[z * grid.Width + x + 1]] == true
end
Crowd.walkable = walkable

-- Próxima célula ao passear: segue reto (chance `straight`), senão vira; só volta se for beco.
-- `roll` e `pick` em [0,1) vêm de fora (testável). Retorna a nova direção (dx, dz) ou nil se preso.
function Crowd.wander(
	grid: Grid,
	kinds: { [string]: boolean },
	x: number,
	z: number,
	dx: number,
	dz: number,
	straight: number,
	roll: number,
	pick: number
): (number?, number?)
	if (dx ~= 0 or dz ~= 0) and roll < straight and walkable(grid, kinds, x + dx, z + dz) then
		return dx, dz
	end
	local options = {}
	for _, d in DIRS do
		local back = d[1] == -dx and d[2] == -dz and (dx ~= 0 or dz ~= 0)
		local ahead = d[1] == dx and d[2] == dz
		if not back and not ahead and walkable(grid, kinds, x + d[1], z + d[2]) then
			table.insert(options, d)
		end
	end
	if #options == 0 and walkable(grid, kinds, x + dx, z + dz) and (dx ~= 0 or dz ~= 0) then
		return dx, dz -- não tem curva: segue reto
	end
	if #options == 0 and walkable(grid, kinds, x - dx, z - dz) and (dx ~= 0 or dz ~= 0) then
		return -dx, -dz -- beco: volta
	end
	if #options == 0 then
		return nil, nil
	end
	local d = options[math.min(#options, math.floor(pick * #options) + 1)]
	return d[1], d[2]
end

-- Fuga: vizinho andável que mais afasta do tornado (tx, tz em células). nil = nenhum melhora.
function Crowd.flee(
	grid: Grid,
	kinds: { [string]: boolean },
	x: number,
	z: number,
	tx: number,
	tz: number
): (number?, number?)
	local best, bx, bz = (x - tx) ^ 2 + (z - tz) ^ 2, nil, nil
	for _, d in DIRS do
		local nx, nz = x + d[1], z + d[2]
		if walkable(grid, kinds, nx, nz) then
			local dist = (nx - tx) ^ 2 + (nz - tz) ^ 2
			if dist > best then
				best, bx, bz = dist, d[1], d[2]
			end
		end
	end
	return bx, bz
end

export type ScreamConfig = {
	NearDist: number,
	FarDist: number,
	MinVolume: number,
	MaxVolume: number,
	PerExtra: number,
	ExtraCap: number,
	Floor: number?, -- fundo de multidão: piso de volume enquanto alguém grita (nil/0 = silêncio além de FarDist)
	FloorDist: number?, -- distância em que a curva chega no piso (> FarDist)
}

-- Volume de UMA pessoa gritando a `dist` da câmera: perto = alto, em FarDist = MinVolume.
-- Sem Floor: além de FarDist = 0. Com Floor: desce de MinVolume até Floor em FloorDist e fica no piso.
function Crowd.screamVolume(cfg: ScreamConfig, dist: number): number
	if dist <= cfg.NearDist then
		return cfg.MaxVolume
	end
	if dist < cfg.FarDist then
		local t = (dist - cfg.NearDist) / (cfg.FarDist - cfg.NearDist)
		return cfg.MaxVolume + (cfg.MinVolume - cfg.MaxVolume) * t
	end
	local floor = cfg.Floor or 0
	local floorDist = cfg.FloorDist or cfg.FarDist
	if floor <= 0 or floorDist <= cfg.FarDist then
		return floor
	end
	local t = math.min(1, (dist - cfg.FarDist) / (floorDist - cfg.FarDist))
	return cfg.MinVolume + (floor - cfg.MinVolume) * t
end

-- Várias gritando: vale a mais perta, cada outra acima do piso soma um pouco, nunca passa de MaxVolume.
-- Só no piso (todas longe) = o piso, sem somar nada: o fundo é fixo.
function Crowd.crowdVolume(cfg: ScreamConfig, dists: { number }): number
	local floor = cfg.Floor or 0
	local loudest, heard = 0, 0
	for _, d in dists do
		local v = Crowd.screamVolume(cfg, d)
		loudest = math.max(loudest, v)
		if v > floor then
			heard += 1
		end
	end
	if loudest == 0 then
		return 0
	end
	return math.min(cfg.MaxVolume, loudest + cfg.PerExtra * math.min(math.max(heard - 1, 0), cfg.ExtraCap))
end

-- Primeira zona (Skills.zones) que contém o ponto (x, z). Retorna índice e distância ao centro, ou nil.
function Crowd.inZone(zones: { { X: number, Z: number, R: number } }, x: number, z: number): (number?, number?)
	for k, zone in zones do
		local dx, dz = x - zone.X, z - zone.Z
		local d = math.sqrt(dx * dx + dz * dz)
		if d <= zone.R then
			return k, d
		end
	end
	return nil, nil
end

-- PULL: o ponto (x, z) está no alcance e no cone da frente (dir unitária, minDot = cosseno do meio-ângulo)?
-- Retorna a distância ao tornado ou nil.
function Crowd.inPull(
	cx: number,
	cz: number,
	dirX: number,
	dirZ: number,
	reach: number,
	minDot: number,
	x: number,
	z: number
): number?
	local dx, dz = x - cx, z - cz
	local d = math.sqrt(dx * dx + dz * dz)
	if d > reach then
		return nil
	end
	if d < 1e-3 or (dx * dirX + dz * dirZ) / d >= minDot then
		return d
	end
	return nil
end

export type SwallowConfig = { Turns: number, Rise: number, EndScale: number, Spin: number }

-- Engolida pelo tornado, genérico (serve pra qualquer coisa puxada em espiral): `t` em [0,1].
-- Começa no ângulo/raio onde foi pega; acelera (t²) fechando a espiral até o eixo.
-- Retorna: ângulo em volta do eixo (rad), raio, altura extra, escala e giro do próprio corpo (rad).
function Crowd.swallow(cfg: SwallowConfig, t: number, startAngle: number, startRadius: number)
	t = math.clamp(t, 0, 1)
	local e = t * t
	return startAngle + cfg.Turns * 2 * math.pi * e,
		startRadius * (1 - e),
		cfg.Rise * t,
		1 + (cfg.EndScale - 1) * e,
		cfg.Spin * 2 * math.pi * t
end

return Crowd

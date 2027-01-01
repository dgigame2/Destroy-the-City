--!strict
-- Lógica pura das pessoas da cidade: andar pela grade de ruas, fugir do tornado e volume do grito.

local Crowd = {}

export type Grid = { Width: number, Depth: number, Kind: { string } }

-- Quantas pessoas o servidor aceita pagar agora (balde de fichas): devolve (aceitas, fichas que sobram).
function Crowd.eatGrant(
	cfg: { PerSecond: number, Burst: number },
	tokens: number,
	elapsed: number,
	count: unknown
): (number, number)
	local filled = math.min(cfg.Burst, tokens + math.max(0, elapsed) * cfg.PerSecond)
	if type(count) ~= "number" or not (count >= 1) then -- NaN, negativo ou outro tipo
		return 0, filled
	end
	local granted = math.min(math.floor(math.min(count, cfg.Burst)), math.floor(filled))
	return granted, filled - granted
end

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
-- Com `last` (direção atual), `roll` e `pick` em [0,1): segue reto (chance `straight`) ou sorteia entre os lados que
-- afastam de verdade, para o grupo se espalhar em vez de correr todo pela mesma rua.
local FLEE_SIDE = 0.35 -- quanto da direção precisa apontar para longe do tornado
function Crowd.flee(
	grid: Grid,
	kinds: { [string]: boolean },
	x: number,
	z: number,
	tx: number,
	tz: number,
	last: { number }?,
	straight: number?,
	roll: number?,
	pick: number?
): (number?, number?)
	local ax, az = x - tx, z - tz
	local away = math.sqrt(ax * ax + az * az)
	local best, bx, bz = away * away, nil, nil
	local sides = {}
	for _, d in DIRS do
		local nx, nz = x + d[1], z + d[2]
		if walkable(grid, kinds, nx, nz) then
			local dist = (nx - tx) ^ 2 + (nz - tz) ^ 2
			if dist > best then
				best, bx, bz = dist, d[1], d[2]
			end
			if d[1] * ax + d[2] * az >= FLEE_SIDE * away then
				if last and d[1] == last[1] and d[2] == last[2] and (roll or 1) < (straight or 0) then
					return d[1], d[2]
				end
				table.insert(sides, d)
			end
		end
	end
	if last and #sides > 1 then
		local d = sides[math.min(#sides, math.floor((pick or 0) * #sides) + 1)]
		return d[1], d[2]
	end
	return bx, bz
end

-- Separação ao andar: há alguém a menos de `apart` na direção (dx, dz)? Devolve o lado andável com mais espaço livre
-- (também a volta), ou nil para seguir normal. `margin` = quanto espaço a mais o lado precisa ter (senão a pessoa
-- ficaria indo e voltando entre duas). Com (tx, tz), só lados que não levam ao tornado. Tudo em células.
function Crowd.part(
	grid: Grid,
	kinds: { [string]: boolean },
	x: number,
	z: number,
	dx: number,
	dz: number,
	others: { { number } },
	apart: number,
	margin: number,
	tx: number?,
	tz: number?
): (number?, number?)
	local function room(sx: number, sz: number): number
		local free = apart
		for _, o in others do
			local ox, oz = o[1] - x, o[2] - z
			local dist = math.sqrt(ox * ox + oz * oz)
			if dist < free and ox * sx + oz * sz >= dist * 0.5 then
				free = dist
			end
		end
		return free
	end
	local ahead = if (dx ~= 0 or dz ~= 0) and walkable(grid, kinds, x + dx, z + dz) then room(dx, dz) else -margin
	if ahead >= apart then
		return nil, nil
	end
	local best, bx, bz = ahead + margin, nil, nil
	for _, d in DIRS do
		local safe = tx == nil or tz == nil or d[1] * (x - tx) + d[2] * (z - tz) >= 0
		if safe and walkable(grid, kinds, x + d[1], z + d[2]) then
			local free = room(d[1], d[2])
			if free > best then
				best, bx, bz = free, d[1], d[2]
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

export type SwallowConfig = { Turns: number, Rise: number, EndScale: number, Tilt: number }

-- Engolida pelo tornado, genérico (serve pra qualquer coisa puxada em espiral): `t` em [0,1].
-- Começa no ângulo/raio onde foi pega; acelera (t²) fechando a espiral até o eixo.
-- Primeiro resiste no chão enquanto o corpo deita; depois sai do chão.
-- Retorna: ângulo em volta do eixo (rad), raio, altura extra, escala e inclinação do corpo (rad).
function Crowd.swallow(cfg: SwallowConfig, t: number, startAngle: number, startRadius: number)
	t = math.clamp(t, 0, 1)
	local e = t * t
	local tip = math.clamp((t - 0.1) / 0.4, 0, 1)
	local lift = math.clamp((t - 0.2) / 0.8, 0, 1)
	return startAngle + cfg.Turns * 2 * math.pi * e,
		startRadius * (1 - e),
		cfg.Rise * lift * lift * (3 - 2 * lift),
		1 + (cfg.EndScale - 1) * e,
		cfg.Tilt * tip * tip * (3 - 2 * tip)
end

export type FallConfig = {
	Seconds: number,
	Lie: number,
	Fade: number,
	Bounce: { Amount: number, Damp: number, Freq: number },
}

-- Queda de quem foi atingido por uma skill: t = segundos desde o início. Retorna (inclinação do corpo em rad, de 0 em pé
-- a pi/2 deitado; transparência de 0 a 1; acabou?). Cai (t²), bate no chão e quica de volta (Bounce: amplitude em rad
-- que some em Damp, Freq rad/s), fica deitada Lie segundos e some em Fade.
-- reduced (movimento reduzido): já nasce deitada, sem a queda nem o quique.
function Crowd.fall(cfg: FallConfig, t: number, reduced: boolean): (number, number, boolean)
	local u = math.clamp(t / cfg.Seconds, 0, 1)
	local pitch = math.pi / 2
	if not reduced then
		pitch = math.pi / 2 * u * u
		local landed = t - cfg.Seconds
		if landed > 0 then
			local b = cfg.Bounce
			pitch -= b.Amount * math.exp(-b.Damp * landed) * math.abs(math.sin(b.Freq * landed))
		end
	end
	local fadeStart = cfg.Seconds + cfg.Lie
	local alpha = math.clamp((t - fadeStart) / cfg.Fade, 0, 1)
	return pitch, alpha, t >= fadeStart + cfg.Fade
end

export type LimpConfig = { Damp: number, Freq: number, Swing: number, Rest: { number } }

-- Membro mole depois do golpe: ângulos (x, y, z em rad) de um Motor6D, t segundos desde a queda. Balança com Swing
-- (rad), amortece em Damp e acomoda em Rest (x, y, z). phase (0..1, por membro) muda a frequência para os membros
-- não balançarem juntos; side (+1/-1) espelha o z do repouso. reduced: sem balanço, já no repouso.
function Crowd.limp(cfg: LimpConfig, t: number, phase: number, side: number, reduced: boolean): (number, number, number)
	local env = if reduced then 0 else math.exp(-cfg.Damp * math.max(t, 0))
	local settle = 1 - env
	local swing = if reduced then 0 else cfg.Swing * env * math.sin(cfg.Freq * (1 + 0.5 * phase) * t)
	return cfg.Rest[1] * settle + swing,
		cfg.Rest[2] * settle + swing * 0.5,
		cfg.Rest[3] * side * settle + swing * (0.5 + phase)
end

-- Instantes (em segundos da skill) a conferir entre from e to: do começo ao fim em passos de no máximo step e no
-- máximo maxCount pontos. Assim uma zona rápida (ou um frame longo, ou um evento que chegou atrasado) não pula
-- ninguém. to < from = nada; to == from = só to.
function Crowd.sampleTimes(from: number, to: number, step: number, maxCount: number): { number }
	if to < from then
		return {}
	end
	if to == from then
		return { to }
	end
	local n = math.clamp(math.ceil((to - from) / step), 1, math.max(maxCount - 1, 1))
	local times = {}
	for i = 0, n do
		table.insert(times, from + (to - from) * i / n)
	end
	return times
end

-- Para onde a pessoa tomba (direção horizontal unitária): para longe do centro da zona; no centro exato vale o
-- sorteio (random em [0,1)).
function Crowd.fallDirection(x: number, z: number, centerX: number, centerZ: number, random: number): (number, number)
	local dx, dz = x - centerX, z - centerZ
	local length = math.sqrt(dx * dx + dz * dz)
	if length < 1e-3 then
		local a = random * math.pi * 2
		return math.cos(a), math.sin(a)
	end
	return dx / length, dz / length
end

-- Visual da pessoa nº `index` (de 0 em diante): uma sim, uma não é amigo; os genéricos vêm primeiro, então amigos
-- nunca passam da metade. Sem amigos, só genéricos.
function Crowd.template<T>(looks: { T }, friends: { T }, index: number): T
	local half = index // 2
	if index % 2 == 1 and #friends > 0 then
		return friends[half % #friends + 1]
	end
	return looks[(if #friends > 0 then half else index) % #looks + 1]
end

return Crowd

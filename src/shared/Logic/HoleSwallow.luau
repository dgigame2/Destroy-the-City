--!strict
-- Construção sugada pelo Black Hole do Void Storm (puro, testável no Lune). Usado em client/City/WreckPresenter.
-- Cada construção vai do lote até o centro REAL do núcleo (BlackHole.core) num arco que fecha: devagar no começo,
-- cada vez mais rápido, sempre diminuindo a distância (nunca sobe de novo). Perto do fim o telhado (mais rápido)
-- chega antes da parede. Só aparência; o dano é do servidor.

local HoleSwallow = {}

export type Config = {
	MinSeconds: number,
	MaxSeconds: number,
	NearSeconds: number,
	NearRadii: number,
	SecondsPerStud: number,
	PerHeight: number,
	LateSeconds: number,
	TiltMin: number,
	TiltMax: number,
	Turns: number,
	Lift: number,
	LiftMax: number,
	ShrinkFrom: number,
	EndScale: number,
}

local TAU = math.pi * 2

local function smooth(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end

-- Duração (s): 0,65..1,05 pela distância e pela altura; objeto já perto do núcleo (< NearRadii x raio) usa NearSeconds;
-- `late` = o buraco já acabou (a confirmação do servidor chegou depois): fechamento curto LateSeconds.
function HoleSwallow.seconds(height: number, dist: number, coreR: number, late: boolean, cfg: Config): number
	if late then
		return cfg.LateSeconds
	end
	if dist < coreR * cfg.NearRadii then
		return cfg.NearSeconds
	end
	local s = cfg.MinSeconds + dist * cfg.SecondsPerStud + math.max(height, 0) * cfg.PerHeight
	return math.clamp(s, cfg.MinSeconds, cfg.MaxSeconds)
end

-- Progresso do corpo no tempo global p (0..1): antes de `breakAt` todos andam juntos; depois cada corpo anda a
-- `speed` x (telhado > 1 chega antes). Contínuo em breakAt; nunca passa de 1.
function HoleSwallow.progress(p: number, breakAt: number, speed: number): number
	if p <= breakAt then
		return math.max(p, 0)
	end
	return math.min(breakAt + (p - breakAt) * speed, 1)
end

-- Pose em p (0..1). d0 = distância horizontal inicial ao núcleo, a0 = ângulo inicial (rad, plano XZ),
-- rel0 = altura do lote menos altura do centro (normalmente negativa), dir = sentido do arco (+1/-1), tilt0 = inclinação (graus).
-- Devolve: distância horizontal, ângulo, altura relativa ao centro, inclinação (graus, para o núcleo) e escala (1 -> EndScale).
function HoleSwallow.pose(
	p: number,
	d0: number,
	a0: number,
	rel0: number,
	dir: number,
	tilt0: number,
	cfg: Config
): (number, number, number, number, number)
	p = math.clamp(p, 0, 1)
	local e = p ^ 1.7 -- devagar no começo, acelera
	local dist = d0 * (1 - e)
	local angle = a0 + dir * cfg.Turns * TAU * e
	-- sobe do lote em arco (zero no começo e no fim) além de convergir para a altura do centro
	local lift = math.min(d0, cfg.LiftMax) * cfg.Lift * math.sin(math.pi * p) * (1 - p)
	local height = rel0 * (1 - e) + lift
	local tilt = tilt0 * smooth(p / 0.15) * (1 + 1.6 * smooth((p - 0.5) / 0.5))
	local scale = 1 - (1 - cfg.EndScale) * smooth((p - cfg.ShrinkFrom) / (1 - cfg.ShrinkFrom))
	return dist, angle, height, tilt, scale
end

-- Inclinação inicial (graus, TiltMin..TiltMax) estável pela semente (id da construção).
function HoleSwallow.tilt(noise: number, cfg: Config): number
	return cfg.TiltMin + (cfg.TiltMax - cfg.TiltMin) * math.clamp(noise, 0, 1)
end

-- Atraso de início (s): varia em dezenas de milissegundos para formar um fluxo (noise 0..1).
function HoleSwallow.delay(noise: number, stagger: number): number
	return math.clamp(noise, 0, 1) * stagger
end

-- Limite de tamanho de um caco: o menor entre o teto absoluto e a fração da menor medida da construção.
function HoleSwallow.pieceCap(footprint: number, fraction: number, cap: number): number
	return math.min(cap, math.max(footprint * fraction, 0.4))
end

return HoleSwallow

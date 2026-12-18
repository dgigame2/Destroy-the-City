--!strict
-- Movimento da Máquina Climática da praça (puro, testável no Lune): triângulo de pulsação,
-- fase e escala dos anéis que saem dos canhões, flash da lente.

export type Cannon = {
	Cycle: number,
	Stagger: number,
	FlashAt: number,
	Flash: number,
	Before: number,
	After: number,
	GrowFrom: number,
	GrowTo: number,
	FadeIn: number,
	FadeOut: number,
}

local MachineMotion = {}

-- 0 → 1 → 0 a cada 1.0 de x
function MachineMotion.tri(x: number): number
	return 1 - math.abs(2 * (x % 1) - 1)
end

-- progresso (0..1) do anel j (0..2) do canhão no tempo t
function MachineMotion.ringProgress(cfg: Cannon, t: number, j: number): number
	return (t / cfg.Cycle + j * cfg.Stagger) % 1
end

-- escala do anel no progresso u: cresce ao sair e some nas pontas (nunca 0 exato)
function MachineMotion.ringScale(cfg: Cannon, u: number): number
	local s = cfg.GrowFrom + (cfg.GrowTo - cfg.GrowFrom) * u
	local fadeOut = math.min(1, (1 - u) / cfg.FadeOut)
	local fadeIn = math.min(1, u / cfg.FadeIn)
	return math.max(s * fadeOut * fadeIn, 0.001)
end

-- ponto do anel: de (primeiro - Before*passo) até (último + After*passo); a e b = primeiro e último anel
function MachineMotion.ringLerp(cfg: Cannon, a: number, b: number, u: number): number
	local step = b - a
	local from = a - step * cfg.Before
	local to = b + step * cfg.After
	return from + (to - from) * u
end

-- flash da lente: sobe até o pico em FlashAt do ciclo e volta a 1 na metade
function MachineMotion.lensScale(cfg: Cannon, t: number): number
	local p = (t / cfg.Cycle) % 1
	if p < cfg.FlashAt then
		return 1 + cfg.Flash * (p / cfg.FlashAt)
	elseif p < 0.5 then
		return 1 + cfg.Flash * (1 - (p - cfg.FlashAt) / (0.5 - cfg.FlashAt))
	end
	return 1
end

return MachineMotion

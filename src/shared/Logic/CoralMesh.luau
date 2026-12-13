--!strict
-- Coral de malha do Coral Crush (puro, testável no Lune): tamanho de cada peça em cada instante.
-- Só aparência; o cliente (client/City/CoralMeshFx) vira CFrame/Size. O dano é do servidor (Skills/SkillService).

local CoralMesh = {}

export type Phase = { Delay: number, Time: number }

-- crescimento de uma peça (0 antes de `delay`, 1 depois de `delay + time`), com "back": passa de 1 no meio
-- e volta. overshoot 0 = sem passar (sai rápido e assenta devagar).
function CoralMesh.grow(t: number, delay: number, time: number, overshoot: number): number
	local u = math.clamp((t - delay) / time, 0, 1)
	if u <= 0 then
		return 0
	end
	local p = u - 1
	return 1 + (overshoot + 1) * p * p * p + overshoot * p * p
end

-- quanto o fim já "afundou" (0 = ainda não começou, 1 = acabou), começa devagar e acelera (quadrático)
function CoralMesh.closing(t: number, duration: number, sink: number): number
	local c = 1 - math.clamp((duration - t) / sink, 0, 1)
	return c * c
end

-- escala da malha (modelo feito com base de raio `modelRadius` em escala 1) para cobrir a zona de raio `radius`
function CoralMesh.fit(radius: number, modelRadius: number): number
	return radius / modelRadius
end

-- fim da última fase (segundos): o coral fica completo neste instante
function CoralMesh.total(phases: { [string]: Phase }): number
	local last = 0
	for _, p in phases do
		last = math.max(last, p.Delay + p.Time)
	end
	return last
end

-- fração do tamanho final de uma peça em t: cresce na sua fase e encolhe até (1 - shrink) no fim.
-- reduced = movimento reduzido: já nasce cheio e não encolhe.
function CoralMesh.scale(
	t: number,
	duration: number,
	phase: Phase,
	overshoot: number,
	sink: number,
	shrink: number,
	reduced: boolean
): number
	if reduced then
		return 1
	end
	local g = CoralMesh.grow(t, phase.Delay, phase.Time, overshoot)
	return g * (1 - shrink * CoralMesh.closing(t, duration, sink))
end

return CoralMesh

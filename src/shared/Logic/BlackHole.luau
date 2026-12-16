--!strict
-- Buraco negro do Void Storm (puro, testável no Lune): tamanho e giro do visual em cada instante.
-- Só aparência; o cliente (client/City/BlackHoleFx) vira CFrame/Size. O dano é do servidor (Skills/SkillService).

local BlackHole = {}

-- quanto o fim já "fechou" (0 = ainda não começou a implodir, 1 = acabou)
local function closing(t: number, duration: number, implode: number): number
	return 1 - math.clamp((duration - t) / implode, 0, 1)
end

-- fração do tamanho cheio (0..1) em t segundos de uma skill que dura `duration`:
-- nasce com `start`, cresce até 1 em `grow` s (sai rápido, assenta devagar) e implode até 0 nos últimos `implode` s
-- (começa devagar e fecha cada vez mais rápido)
function BlackHole.scale(t: number, duration: number, grow: number, implode: number, start: number): number
	local up = math.clamp(t / grow, 0, 1)
	up = start + (1 - start) * up * (2 - up)
	local c = closing(t, duration, implode)
	return up * (1 - c * c)
end

-- multiplicador do giro: 1 o tempo todo e sobe até 1 + extra enquanto implode (o redemoinho acelera ao fechar)
function BlackHole.boost(t: number, duration: number, implode: number, extra: number): number
	local c = closing(t, duration, implode)
	return 1 + extra * c * c
end

-- escala da malha para a largura total ficar `span` x o raio da zona (baseWidth = largura da malha em escala 1)
function BlackHole.fit(radius: number, span: number, baseWidth: number, fraction: number): number
	return radius * span / baseWidth * fraction
end

local function smooth(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end

-- fase da skill: "Form" (0..form s), "Suck", "Charge" (último `charge` s antes da implosão), "Implode" (últimos `implode` s).
-- devolve o nome e o progresso 0..1 dentro da fase
function BlackHole.phase(t: number, duration: number, form: number, charge: number, implode: number): (string, number)
	local implodeAt = duration - implode
	local chargeAt = implodeAt - charge
	if t < form then
		return "Form", math.clamp(t / form, 0, 1)
	elseif t < chargeAt then
		return "Suck", math.clamp((t - form) / (chargeAt - form), 0, 1)
	elseif t < implodeAt then
		return "Charge", math.clamp((t - chargeAt) / charge, 0, 1)
	end
	return "Implode", math.clamp((t - implodeAt) / implode, 0, 1)
end

-- energia da luz/brilho 0..1: sobe rápido na formação, cresce devagar na sucção, sobe na sobrecarga e cai na implosão
-- (o pico de luz fica em `flash`)
function BlackHole.energy(t: number, duration: number, form: number, charge: number, implode: number): number
	local name, p = BlackHole.phase(t, duration, form, charge, implode)
	if name == "Form" then
		return 0.55 * p * (2 - p)
	elseif name == "Suck" then
		return 0.55 + 0.25 * smooth(p)
	elseif name == "Charge" then
		return 0.8 + 0.2 * p * p
	end
	return 1 - smooth(p)
end

-- pulso curto de luz branca no começo da implosão (0..1; pico em peak, some em 1)
function BlackHole.flash(t: number, duration: number, implode: number, peak: number): number
	local p = math.clamp((t - (duration - implode)) / implode, 0, 1)
	if p <= 0 then
		return 0
	elseif p < peak then
		return smooth(p / peak)
	end
	return 1 - smooth((p - peak) / (1 - peak))
end

-- detrito que cai em espiral: age 0..1 (vida inteira), r0 raio inicial, a0 ângulo inicial, k giro.
-- o raio encolhe com (1-age)^1.6 e a velocidade angular cresce ao chegar perto (como uma órbita que fecha)
function BlackHole.spiral(age: number, r0: number, a0: number, k: number): (number, number)
	local rest = 1 - math.clamp(age, 0, 0.98)
	local radius = r0 * rest ^ 1.6
	local angle = a0 + k * (rest ^ -0.6 - 1) / 0.6
	return radius, angle
end

-- peso da pós-processamento pela distância da câmera ao buraco (1 perto, 0 longe; radius = raio da zona)
function BlackHole.cameraWeight(distance: number, radius: number, near: number, far: number): number
	local d = (distance / math.max(radius, 1e-3) - near) / (far - near)
	local k = 1 - math.clamp(d, 0, 1)
	return k * k
end

-- junta o peso de vários buracos sem somar demais: 1 - produto(1 - w). Um só vale w; muitos tendem a 1 (nunca passa)
function BlackHole.combine(weights: { number }): number
	local rest = 1
	for _, w in weights do
		rest *= 1 - math.clamp(w, 0, 1)
	end
	return 1 - rest
end

-- Centro 3D e raio da esfera preta no instante t: a MESMA conta do desenho (BlackHoleFx.update) e do destino das
-- construções sugadas (BlackHoleTargets), para o prédio chegar onde o núcleo está de verdade.
-- cfg = BlackHoleFxConfig (GrowSeconds, ImplodeSeconds, StartScale, SpanRadii, BaseWidth, Height, CoreDiameter).
-- Devolve: altura do centro acima do chão da zona, raio da esfera, escala s.
function BlackHole.core(
	radius: number,
	t: number,
	duration: number,
	cfg: any,
	reduced: boolean
): (number, number, number)
	local fraction =
		BlackHole.scale(t, duration, cfg.GrowSeconds, cfg.ImplodeSeconds, if reduced then 1 else cfg.StartScale)
	local s = math.max(BlackHole.fit(radius, cfg.SpanRadii, cfg.BaseWidth, fraction), 0.01)
	return cfg.Height * s, cfg.CoreDiameter * 0.5 * s, s
end

return BlackHole

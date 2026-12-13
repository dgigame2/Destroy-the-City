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

return BlackHole

--!strict
-- Onda do Tidal Surge (puro, testável no Lune): quanto da onda aparece em cada instante e para onde ela olha.
-- Só aparência; o cliente (client/City/TidalWaveFx) vira CFrame/Size. O dano é do servidor (Skills/SkillService).

local TidalWave = {}

-- Conservador: o canto mais distante do retângulo horizontal deve caber no círculo da skill.
function TidalWave.fitRadius(radius: number, x: number, z: number, width: number, depth: number): (number, number)
	local outerX, outerZ = math.abs(x) + width / 2, math.abs(z) + depth / 2
	local reach = math.sqrt(outerX * outerX + outerZ * outerZ)
	local scale = if reach > radius then radius / reach else 1
	return scale, math.max(0, radius - reach * scale)
end

-- Usa um ajuste por eixo nas duas sequências, preservando o movimento dos quadros.
function TidalWave.frameScale(
	radius: number,
	grow: number,
	reference: { number },
	span: { number }
): (number, number, number)
	local r = radius * grow
	return r * span[1] / reference[1], r * span[2] / reference[2], r * span[3] / reference[3]
end

-- fração do tamanho cheio (0..1) em t segundos de uma skill que dura `duration`:
-- nasce pequena (start), cresce até 1 em `rise` s (sai rápido, assenta devagar) e encolhe até `finish` nos últimos `sink` s
function TidalWave.scale(t: number, duration: number, rise: number, sink: number, start: number, finish: number): number
	local up = math.clamp(t / rise, 0, 1)
	up = start + (1 - start) * up * (2 - up)
	local out = math.clamp((duration - t) / sink, 0, 1)
	return up * (finish + (1 - finish) * out)
end

-- A crista dobra mais rápido nos últimos quadros.
function TidalWave.fold(t: number, duration: number, sink: number): number
	return (1 - math.clamp((duration - t) / sink, 0, 1)) ^ 2
end

-- posição na quebra (1..n, com fração) em t segundos, interpolando a timeline { { fração, quadro }, ... }
function TidalWave.position(t: number, duration: number, timeline: { { number } }): number
	local x = math.clamp(t / duration, 0, 1)
	for i = 2, #timeline do
		local a, b = timeline[i - 1], timeline[i]
		if x <= b[1] then
			return a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1])
		end
	end
	return timeline[#timeline][2]
end

-- quadro inteiro (malha) mais perto dessa posição
function TidalWave.frame(t: number, duration: number, timeline: { { number } }): number
	return math.floor(TidalWave.position(t, duration, timeline) + 0.5)
end

-- Tamanho e centro entre dois quadros: a malha troca poucas vezes por segundo, mas a caixa muda sem saltos.
function TidalWave.box(
	geometry: { { Size: { number }, Center: { number } } },
	position: number
): ({ number }, { number })
	local i = math.clamp(math.floor(position), 1, #geometry)
	local a, b = geometry[i], geometry[math.min(i + 1, #geometry)]
	local k = math.clamp(position - i, 0, 1)
	local size, center = {}, {}
	for axis = 1, 3 do
		size[axis] = a.Size[axis] + (b.Size[axis] - a.Size[axis]) * k
		center[axis] = a.Center[axis] + (b.Center[axis] - a.Center[axis]) * k
	end
	return size, center
end

-- When a rounded keyframe begins, rather than the authoring key's midpoint.
function TidalWave.frameStart(timeline: { { number } }, index: number): number
	local hit = index - 0.5
	for i = 2, #timeline do
		local a, b = timeline[i - 1], timeline[i]
		if a[2] <= hit and b[2] >= hit and b[2] > a[2] then
			return a[1] + (b[1] - a[1]) * (hit - a[2]) / (b[2] - a[2])
		end
	end
	return timeline[1][1]
end

function TidalWave.timeline24(legacy: { { number } }, impact: number): { { number } }
	return {
		{ 0, 1 },
		{ 0.18, 5 },
		{ 0.45, 8.5 },
		{ TidalWave.frameStart(legacy, impact), 13.5 }, -- frame 14: lip meets the ground
		{ 0.66, 14.55 },
		{ 1, 20 },
	}
end

-- giro em Y (radianos, CFrame.Angles(0, yaw, 0)) para a FRENTE da malha apontar para (dx, dz).
-- No Studio a frente (túnel) da malha ficou em +Z, ou seja, o oposto do LookVector (testado: com -Z ela andava de ré).
function TidalWave.yaw(dx: number, dz: number): number
	return -math.atan2(dz, dx) + math.pi / 2
end

return TidalWave

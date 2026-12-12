--!strict
-- Rachaduras de lava do Volcanic Cataclysm (puro, testável no Lune): quais peças usar, quando cada anel abre,
-- sumiço, giro, pontos de jato e contas da erupção. O cliente (client/City/MagmaCrackFx) vira CFrame/Size.
-- Só aparência: o dano é do servidor (Logic/Skills + SkillService).

local MagmaCracks = {}

-- escala da malha (disco de raio `modelRadius` em escala 1) para cobrir `span` x a zona de raio `radius`
function MagmaCracks.fit(radius: number, modelRadius: number, span: number): number
	return radius * span / modelRadius
end

-- nomes das peças de uma qualidade (prefixo "Magma2_" ou "Magma2Low_"), em ordem
function MagmaCracks.pieces(offsets: { [string]: any }, prefix: string): { string }
	local list = {}
	for name in offsets do
		if string.sub(name, 1, #prefix) == prefix then
			table.insert(list, name)
		end
	end
	table.sort(list)
	return list
end

-- anel (1..n) pelo número no fim do nome ("Magma2_Lava_3" -> 3)
function MagmaCracks.ring(name: string): number
	return tonumber(string.match(name, "_(%d+)$")) or 1
end

-- tipo pela parte do meio do nome ("Magma2Low_Brasa_4" -> "Brasa")
function MagmaCracks.kind(name: string): string
	return string.match(name, "_(%a+)_%d+$") or "Rocha"
end

-- segundo (desde o Q) em que o anel começa a abrir: do centro para fora
function MagmaCracks.ringStart(
	rings: { number },
	ring: number,
	modelRadius: number,
	delay: number,
	seconds: number
): number
	local r = rings[math.clamp(ring, 1, #rings)]
	return delay + r / modelRadius * seconds
end

-- quanto a peça já abriu (0..1), saída rápida que assenta devagar (cúbica)
function MagmaCracks.reveal(t: number, start: number, time: number): number
	local u = math.clamp((t - start) / time, 0, 1)
	local p = 1 - u
	return 1 - p * p * p
end

-- fim da abertura (o último anel assentou)
function MagmaCracks.openEnd(rings: { number }, modelRadius: number, open: any): number
	return MagmaCracks.ringStart(rings, #rings, modelRadius, open.Delay, open.Seconds) + open.RingTime
end

-- transparência no sumiço: 0 durante `hold`, depois sobe até 1 em `fade` segundos
function MagmaCracks.fadeOut(since: number, hold: number, fade: number): number
	return math.clamp((since - hold) / fade, 0, 1)
end

-- giro em Y (rad) que leva o -Z local para a direção do Q (dx, dz); sem direção = 0
function MagmaCracks.yaw(dx: number, dz: number): number
	if dx * dx + dz * dz < 1e-4 then
		return 0
	end
	return math.atan2(-dx, -dz)
end

-- ponto (x, z) do modelo girado por `yaw` (igual a CFrame.Angles(0, yaw, 0)) e escalado
function MagmaCracks.rotate(x: number, z: number, yaw: number, scale: number): (number, number)
	local c, s = math.cos(yaw), math.sin(yaw)
	return (x * c + z * s) * scale, (-x * s + z * c) * scale
end

-- atraso do jato: mais longe do centro, mais tarde (stagger segundos na borda do disco)
function MagmaCracks.jetDelay(x: number, z: number, modelRadius: number, stagger: number): number
	return math.clamp(math.sqrt(x * x + z * z) / modelRadius, 0, 1) * stagger
end

-- raio da zona a partir do raio da explosão que o servidor manda (Burst.Size e Size em raios do tornado)
function MagmaCracks.zoneRadius(burstRadius: number, size: number, burstSize: number?): number
	if burstSize == nil or burstSize <= 0 then
		return burstRadius
	end
	return burstRadius * size / burstSize
end

-- quantidade de partículas/peças pela qualidade (fxScale), nunca abaixo de `min`
function MagmaCracks.count(base: number, fxScale: number, min: number): number
	return math.max(min, math.floor(base * fxScale + 0.5))
end

-- força da tremida pela distância da câmera (1 perto, 0 a partir de `range`)
function MagmaCracks.falloff(distance: number, range: number): number
	return math.clamp(1 - distance / range, 0, 1)
end

return MagmaCracks

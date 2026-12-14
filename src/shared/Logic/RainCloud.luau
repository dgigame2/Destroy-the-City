--!strict
-- Nuvem de chuva do Hurricane (Eye of the Storm), puro: como a nuvem segue o tornado e quantas gotas por segundo.
-- Só aparência; o cliente (client/City/RainFx) vira Parts/partículas. O dano é do servidor (Skills/SkillService).

local RainCloud = {}

-- passo de suavização: anda a fração 1 - e^(-rate*dt) do que falta (igual em qualquer FPS)
function RainCloud.follow(current: number, target: number, dt: number, rate: number): number
	if dt <= 0 or rate <= 0 then
		return current
	end
	return current + (target - current) * (1 - math.exp(-rate * dt))
end

-- gotas por segundo para cobrir a área: densidade x área do círculo, no máximo `max`
function RainCloud.dropRate(radius: number, density: number, max: number): number
	return math.min(max, math.max(0, density) * math.pi * radius * radius)
end

-- largura da nuvem para uma zona de raio `radius`: fração do raio, entre os limites
function RainCloud.width(radius: number, fraction: number, minWidth: number, maxWidth: number): number
	return math.clamp(radius * fraction, minWidth, maxWidth)
end

return RainCloud

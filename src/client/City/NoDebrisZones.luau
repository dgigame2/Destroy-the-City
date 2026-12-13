--!strict
-- Zonas de skills com SkillConfig.NoDebris (Maelstrom): construção que cai dentro delas não deixa destroço (pilha de blocos nem peças
-- voando). Só aparência no cliente: o servidor continua dando dano, XP e recompensa iguais. SkillFx registra; CityClient pergunta.

local NoDebrisZones = {}

export type Zone = { X: number, Z: number, R: number, Radius: number, Until: number }
local zones: { Zone } = {}

-- `radius` = alcance da zona (inclui o estouro final); `suckRadius` = raio do redemoinho (o que cai é sugado para o centro X, Z);
-- `seconds` = quanto tempo a zona vale (duração da skill + folga para o estouro final chegar pela rede).
function NoDebrisZones.add(x: number, z: number, radius: number, suckRadius: number, seconds: number)
	local nowClock = os.clock()
	for i = #zones, 1, -1 do
		if zones[i].Until < nowClock then
			table.remove(zones, i)
		end
	end
	table.insert(zones, { X = x, Z = z, R = radius, Radius = suckRadius, Until = nowClock + seconds })
end

-- A zona que cobre o ponto (nil = fora de todas).
function NoDebrisZones.at(x: number, z: number): Zone?
	local nowClock = os.clock()
	for _, zone in zones do
		if zone.Until >= nowClock and (x - zone.X) ^ 2 + (z - zone.Z) ^ 2 <= zone.R * zone.R then
			return zone
		end
	end
	return nil
end

return NoDebrisZones

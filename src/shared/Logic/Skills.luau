--!strict
-- Skills (Q) do tornado, puras: onde estão as zonas de cada skill a cada instante (servidor e cliente
-- calculam igual a partir do início, da origem e da direção), quanto duram e o tamanho da explosão final.
-- Números em Config/SkillConfig (tudo em raios do tornado de quem usa).

local Skills = {}

export type Zone = { X: number, Z: number, R: number }

-- Skill da forma (cada forma tem a sua; formas além da lista usam a última).
function Skills.forForm(skills: { any }, form: number): (number, any)
	local index = math.clamp(form, 1, #skills)
	return index, skills[index]
end

-- Skill mirada (def.Aim): ponto pedido pelo cliente -> ponto válido (até Aim.Range raios do tornado).
-- nil = não mira (skill sem Aim, ou ponto ausente / não finito).
function Skills.aimPoint(def: any, casterX: number, casterZ: number, radius: number, x: any, z: any): (number?, number?)
	if def.Aim == nil or type(x) ~= "number" or type(z) ~= "number" then
		return nil, nil
	end
	local dx, dz = x - casterX, z - casterZ
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance ~= distance or distance == math.huge then
		return nil, nil
	end
	local scale = math.min(1, def.Aim.Range * radius / math.max(distance, 1e-6))
	return casterX + dx * scale, casterZ + dz * scale
end

-- Skill mirada que sem ponto seguiria o dono (Aim.Min): nunca nasce embaixo dele. Sem mira (celular, mouse fora do
-- chão) ou mirada perto demais, o ponto vai Aim.Min raios à frente, na direção (dirX, dirZ) unitária.
function Skills.aimFront(
	def: any,
	casterX: number,
	casterZ: number,
	radius: number,
	x: number?,
	z: number?,
	dirX: number,
	dirZ: number
): (number?, number?)
	local min = def.Aim and def.Aim.Min
	if min == nil then
		return x, z
	end
	if x ~= nil and z ~= nil and math.sqrt((x - casterX) ^ 2 + (z - casterZ) ^ 2) >= min * radius then
		return x, z
	end
	return casterX + dirX * min * radius, casterZ + dirZ * min * radius
end

local aimedDefs: { [any]: any } = {}

-- A mesma skill, parada no ponto mirado (a origem passa a ser o ponto).
function Skills.aimed(def: any): any
	local copy = aimedDefs[def]
	if copy == nil then
		copy = table.clone(def)
		copy.Move = "Fixed"
		copy.Ahead = 0
		aimedDefs[def] = copy
	end
	return copy
end

local drawnDefs: { [any]: any } = {}

-- A skill como o DESENHO a conta: sem Hit (a hitbox maior/adiantada que cobre o desenho todo). Só o visual usa isto;
-- servidor e pessoas usam a def inteira.
function Skills.drawn(def: any): any
	if def.Hit == nil then
		return def
	end
	local copy = drawnDefs[def]
	if copy == nil then
		copy = table.clone(def)
		copy.Hit = nil
		drawnDefs[def] = copy
	end
	return copy
end

-- Quanto tempo a skill dura (Line: até chegar no fim do caminho).
function Skills.duration(def: any): number
	if def.Move == "Line" then
		return def.Travel / def.Speed
	end
	return def.Duration or 0
end

export type Area = { X0: number, Z0: number, X1: number, Z1: number, R: number }

-- Área que a skill cobre no chão se for usada agora (tutorial): da 1ª à última zona. Line = faixa; as outras = círculo.
function Skills.area(def: any, x: number, z: number, dirX: number, dirZ: number, radius: number): Area
	local first = Skills.zones(def, 0, x, z, x, z, dirX, dirZ, radius)[1]
	if def.Move == "Orbit" then
		return { X0 = x, Z0 = z, X1 = x, Z1 = z, R = (def.Orbit + def.Size) * radius }
	elseif def.Move ~= "Line" then
		return { X0 = first.X, Z0 = first.Z, X1 = first.X, Z1 = first.Z, R = first.R }
	end
	local reach = (def.Travel + (if def.Hit then def.Hit.To else 0)) * radius
	return { X0 = first.X, Z0 = first.Z, X1 = x + dirX * reach, Z1 = z + dirZ * reach, R = first.R }
end

-- Dano numa construção que fica na área até o fim, sem os bônus por destruição. dps = dano por segundo do tornado.
-- Na Line a zona passa por cima: só conta o tempo em que ela cobre um ponto.
function Skills.damage(def: any, dps: number): number
	local seconds = Skills.duration(def)
	if def.Move == "Line" then
		seconds = math.min(seconds, 2 * (if def.Hit then def.Hit.Size else def.Size) / def.Speed)
	end
	return dps * ((def.CityRate or 0) * seconds + (if def.Burst then def.Burst.City else 0))
end

-- Zonas no tempo t (segundos desde o início). caster = posição atual do tornado; origin/dir = de quando usou;
-- radius = raio do tornado de quem usou.
function Skills.zones(
	def: any,
	t: number,
	casterX: number,
	casterZ: number,
	originX: number,
	originZ: number,
	dirX: number,
	dirZ: number,
	radius: number
): { Zone }
	local duration = Skills.duration(def)
	local progress = if duration > 0 then math.clamp(t / duration, 0, 1) else 1
	local size = def.Size * radius * (1 + (def.Grow or 0) * progress)
	local move = def.Move
	-- Hit (Line): hitbox que cobre o desenho todo: o centro vai à frente do ponto do desenho (Lead raios, de From a To
	-- ao longo da duração) e o raio é Hit.Size em vez de Size
	local lead = 0
	local hit = def.Hit
	if hit then
		lead = (hit.From + (hit.To - hit.From) * progress) * radius
		size = hit.Size * radius * (1 + (def.Grow or 0) * progress)
	end
	if move == "Self" then
		return { { X = casterX, Z = casterZ, R = size } }
	elseif move == "Fixed" then
		local ahead = (def.Ahead or 0) * radius
		return { { X = originX + dirX * ahead, Z = originZ + dirZ * ahead, R = size } }
	elseif move == "Line" then
		local along = math.min(def.Speed * t, def.Travel) * radius + lead
		local side = 0
		if def.Wobble then
			side = math.sin(t * def.Wobble) * radius * 0.8 -- zigue-zague
		end
		return {
			{ X = originX + dirX * along - dirZ * side, Z = originZ + dirZ * along + dirX * side, R = size },
		}
	elseif move == "Orbit" then
		local orbit = def.Orbit * radius
		local left = duration - t
		if def.Return and left < def.Return then
			orbit *= math.max(left, 0) / def.Return -- voltando para o tornado
		end
		local zones = {}
		for k = 1, def.Count do
			local a = t * def.Spin + (k - 1) * math.pi * 2 / def.Count
			table.insert(zones, { X = casterX + math.cos(a) * orbit, Z = casterZ + math.sin(a) * orbit, R = size })
		end
		return zones
	end
	return {}
end

-- Onde estoura no fim: Orbit volta para o tornado; o resto estoura na última posição da zona.
function Skills.burstAt(
	def: any,
	casterX: number,
	casterZ: number,
	originX: number,
	originZ: number,
	dirX: number,
	dirZ: number,
	radius: number
): (number, number)
	if def.Move == "Orbit" then
		return casterX, casterZ
	end
	local zone = Skills.zones(def, Skills.duration(def), casterX, casterZ, originX, originZ, dirX, dirZ, radius)[1]
	return zone.X, zone.Z
end

-- Multiplicador da explosão final pelo que a skill destruiu (até o limite).
function Skills.burstMult(def: any, collected: number): number
	local burst = def.Burst
	if burst == nil then
		return 0
	end
	return 1 + math.min(collected, burst.Cap) * burst.PerItem
end

return Skills

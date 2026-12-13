--!strict
-- Orbs de vento (Config/OrbConfig): regras puras, sem Instances.
-- Um "campo" guarda as orbs de UM jogador (id -> posição XZ e tipo, índice em OrbConfig.Tiers). O servidor (Match/OrbService) pega as que o
-- tornado encosta, tira as que ficaram longe e põe novas num anel em volta dele.

local Orbs = {}

export type Field = {
	Next: number,
	Count: number,
	X: { [number]: number },
	Z: { [number]: number },
	Tier: { [number]: number },
}

function Orbs.new(): Field
	return { Next = 0, Count = 0, X = {}, Z = {}, Tier = {} }
end

function Orbs.add(field: Field, x: number, z: number, tier: number?): number
	field.Next += 1
	local id = field.Next
	field.X[id], field.Z[id], field.Tier[id] = x, z, tier or 1
	field.Count += 1
	return id
end

-- Devolve os ids tirados e o tipo de cada um (mesma ordem).
local function removeWhere(field: Field, keep: (number) -> boolean): ({ number }, { number })
	local gone, tiers = {}, {}
	for id in field.X do
		if not keep(id) then
			table.insert(gone, id)
		end
	end
	table.sort(gone) -- ordem fixa (testes e rede)
	for i, id in gone do
		tiers[i] = field.Tier[id]
		field.X[id], field.Z[id], field.Tier[id] = nil, nil, nil
		field.Count -= 1
	end
	return gone, tiers
end

local function dist2(field: Field, id: number, x: number, z: number): number
	local dx, dz = field.X[id] - x, field.Z[id] - z
	return dx * dx + dz * dz
end

-- Pega (e tira do campo) as orbs a até `reach` do ponto (+ `extra[tipo]`, ex.: metade do tamanho da orb).
-- Devolve os ids pegos e o tipo de cada um.
function Orbs.take(field: Field, x: number, z: number, reach: number, extra: { number }?): ({ number }, { number })
	return removeWhere(field, function(id)
		local r = reach + (if extra then extra[field.Tier[id]] or 0 else 0)
		return dist2(field, id, x, z) > r * r
	end)
end

-- Como take, mas só até `limit` orbs de uma vez (skills que recolhem orbs: teto por tick). Devolve ids e tipos.
function Orbs.takeUpTo(
	field: Field,
	x: number,
	z: number,
	reach: number,
	extra: { number }?,
	limit: number
): ({ number }, { number })
	local n = 0
	return removeWhere(field, function(id)
		local r = reach + (if extra then extra[field.Tier[id]] or 0 else 0)
		if n >= limit or dist2(field, id, x, z) > r * r then
			return true
		end
		n += 1
		return false
	end)
end

-- Tira UMA orb pelo id (Storm Orb que ninguém pegou). Devolve se existia.
function Orbs.remove(field: Field, id: number): boolean
	if field.X[id] == nil then
		return false
	end
	field.X[id], field.Z[id], field.Tier[id] = nil, nil, nil
	field.Count -= 1
	return true
end

-- Tira as orbs mais longe que `far` do ponto (o jogador andou para longe). Devolve os ids.
function Orbs.prune(field: Field, x: number, z: number, far: number): { number }
	local f2 = far * far
	return (removeWhere(field, function(id)
		return dist2(field, id, x, z) <= f2
	end))
end

-- Tira todas (saiu da partida). Devolve os ids.
function Orbs.clear(field: Field): { number }
	return (removeWhere(field, function()
		return false
	end))
end

-- Grupinho solto de até `count` pontos em volta de (x, z): o 1º no centro, os outros ao acaso num círculo de
-- raio `spread`, a pelo menos `minDist` uns dos outros (sem alinhar nem encavalar). `rand` devolve [0, 1).
-- Ponto que não acha lugar em 8 tentativas fica de fora (o grupinho sai menor).
function Orbs.cluster(
	x: number,
	z: number,
	count: number,
	spread: number,
	minDist: number,
	rand: () -> number
): { { number } }
	local points = { { x, z } }
	local min2 = minDist * minDist
	for _ = 2, count do
		for _ = 1, 8 do
			local r = spread * math.sqrt(rand())
			local a = rand() * 2 * math.pi
			local px, pz = x + math.cos(a) * r, z + math.sin(a) * r
			local ok = true
			for _, p in points do
				local dx, dz = p[1] - px, p[2] - pz
				if dx * dx + dz * dz < min2 then
					ok = false
					break
				end
			end
			if ok then
				table.insert(points, { px, pz })
				break
			end
		end
	end
	return points
end

-- Sorteia o tipo pelos pesos (u em [0, 1)). Devolve o índice.
function Orbs.pickTier(weights: { number }, u: number): number
	local total = 0
	for _, w in weights do
		total += w
	end
	local acc = 0
	for i, w in weights do
		acc += w
		if u * total < acc then
			return i
		end
	end
	return #weights
end

-- Ponto no anel [inner, outer] em volta de (cx, cz), com u e v em [0, 1). Uniforme por área: o anel de fora não
-- fica mais vazio que o de dentro.
function Orbs.ringPoint(cx: number, cz: number, inner: number, outer: number, u: number, v: number): (number, number)
	local r = math.sqrt(inner * inner + u * (outer * outer - inner * inner))
	local a = v * 2 * math.pi
	return cx + math.cos(a) * r, cz + math.sin(a) * r
end

-- XP de uma orb: fração da barra do nível atual, nunca menos que `min` (a barra sempre anda).
function Orbs.xp(bar: number, share: number, min: number): number
	return math.max(bar * share, min)
end

-- Sequência de coletas (o som sobe de tom): continua se a anterior foi há até `window` s, até `cap`.
function Orbs.streak(count: number, lastAt: number, now: number, window: number, cap: number): number
	if now - lastAt > window then
		return 1
	end
	return math.min(count + 1, cap)
end

-- ---- BUFFS (orbs de buff e Storm Orb) -------------------------------------------------------------------------
-- Estado de um jogador: por Kind ("Xp", "Build") a força (Mult) e o instante em que acaba (Until, relógio do servidor).
export type Buff = { Mult: number, Until: number }
export type Buffs = { [string]: Buff }

-- Soma um buff. Mesmo tipo: vale o MAIS FORTE e o tempo SOMA ao que resta, até `maxSeconds`. O teto nunca encurta o
-- que já resta (prêmio longo + orb de buff não perde tempo). Devolve o estado novo do tipo.
function Orbs.addBuff(buffs: Buffs, kind: string, mult: number, seconds: number, now: number, maxSeconds: number): Buff
	local old = buffs[kind]
	local left = if old and old.Until > now then old.Until - now else 0
	local strongest = if old and left > 0 then math.max(old.Mult, mult) else mult
	local new = { Mult = strongest, Until = now + math.max(left, math.min(left + seconds, maxSeconds)) }
	buffs[kind] = new
	return new
end

-- Multiplicador ativo do tipo (1 = nenhum ou acabou).
function Orbs.buffMult(buffs: Buffs, kind: string, now: number): number
	local b = buffs[kind]
	return if b and b.Until > now then b.Mult else 1
end

-- A orb de buff pode ser pega de graça? A 1ª de cada grupo ("Buff" / "Storm") é amostra; depois só com compra.
function Orbs.freeSample(given: { [string]: boolean }, group: string): boolean
	return given[group] ~= true
end

-- Uma orb de buff pode NASCER? Antes da amostra sempre; depois só se houver produto para vender (id ~= 0).
function Orbs.canSpawnBuff(given: { [string]: boolean }, group: string, productId: number): boolean
	return given[group] ~= true or productId ~= 0
end

-- Pode mostrar a oferta de compra agora? (sem spam: no mínimo `cooldown` s entre ofertas)
function Orbs.canOffer(lastOffer: number, now: number, cooldown: number): boolean
	return now - lastOffer >= cooldown
end

return Orbs

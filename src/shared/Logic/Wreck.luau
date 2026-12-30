--!strict
-- Destroços (puro, testável no Lune). AUDITORIA §8.3.
--   * pick: QUAL destroço (tamanho P/M/G/GG pelo footprint, família, variante 1..3, giro de 90° e espelho),
--     sorteado pela semente = BuildingId. Todo cliente escolhe o MESMO, sem rede.
--   * collapse: o desabamento (afunda e inclina) em t 0..1, sem física.
--   * pieces / piece: pedaços que voam no desabamento (arco balístico), quantidade pelo teto do Tier.

local Wreck = {}

export type Pick = { Size: string, Family: string, Variant: number, Rotation: number, Mirror: boolean }

type Config = {
	Sizes: { { Name: string, MaxArea: number } },
	Families: { [string]: { string } }, -- família -> padrões no nome do template
	DefaultFamily: string,
	Variants: number,
}

local function hash(seed: number, salt: number): number
	local h = bit32.bxor(bit32.band(seed * 2654435761, 0xFFFFFFFF), bit32.band(salt * 2246822519, 0xFFFFFFFF))
	h = bit32.band(bit32.bxor(h, bit32.rshift(h, 15)) * 2246822519, 0xFFFFFFFF)
	h = bit32.bxor(h, bit32.rshift(h, 13))
	return h
end

-- 0..1 determinístico para (semente, sal).
function Wreck.noise(seed: number, salt: number): number
	return (hash(seed, salt) % 100003) / 100003
end

-- Tamanho pelo footprint (área em studs²).
function Wreck.size(w: number, d: number, cfg: Config): string
	local area = w * d
	for _, s in cfg.Sizes do
		if area <= s.MaxArea then
			return s.Name
		end
	end
	return cfg.Sizes[#cfg.Sizes].Name
end

-- Família pelo nome do template (padrões do WreckConfig); sem padrão = DefaultFamily.
function Wreck.family(template: string, cfg: Config): string
	local lower = string.lower(template)
	-- ordem fixa (pairs não tem ordem): famílias em ordem alfabética
	local names = {}
	for name in cfg.Families do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		for _, pattern in cfg.Families[name] do
			if string.find(lower, string.lower(pattern), 1, true) then
				return name
			end
		end
	end
	return cfg.DefaultFamily
end

function Wreck.pick(id: number, template: string, w: number, d: number, cfg: Config): Pick
	return {
		Size = Wreck.size(w, d, cfg),
		Family = Wreck.family(template, cfg),
		Variant = 1 + hash(id, 1) % cfg.Variants,
		Rotation = (hash(id, 2) % 4) * 90,
		Mirror = hash(id, 3) % 2 == 1,
	}
end

-- Desabamento em t (0..1): quanto afundou (x altura) e quanto inclinou (graus) em volta de um eixo sorteado.
-- Começa devagar (o prédio "segura") e acelera (ease-in).
function Wreck.collapse(t: number, height: number, maxTilt: number, sink: number): (number, number)
	local k = math.clamp(t, 0, 1) ^ 2
	return height * sink * k, maxTilt * k
end

-- Eixo horizontal (x, z) em volta do qual um prédio tomba para o lado de (dx, dz): o topo anda para esse lado
-- (Rodrigues: o topo vai para (-uz, ux)). nil se a direção for nula.
function Wreck.fallAxis(dx: number, dz: number): (number?, number?)
	local len = math.sqrt(dx * dx + dz * dz)
	if len < 1e-6 then
		return nil, nil
	end
	return dz / len, -dx / len
end

export type Piece = { Vx: number, Vy: number, Vz: number, Ox: number, Oz: number }

export type Chunk = { Floor: number, X: number, Y: number, Z: number, W: number, H: number, D: number }

-- Parede de w x h x d partida em até `count` blocos que enchem o volume: andares de 2 metades, o corte troca de lado a
-- cada andar e cai fora do meio (semente = id). Y a partir da base; andar 1 = o de baixo.
function Wreck.chunks(id: number, w: number, h: number, d: number, count: number): { Chunk }
	local list: { Chunk } = {}
	if count < 2 then
		return { { Floor = 1, X = 0, Y = h / 2, Z = 0, W = w, H = h, D = d } }
	end
	local floors = math.floor(count / 2)
	local tall = h / floors
	for i = 1, floors do
		local cut = 0.35 + 0.3 * Wreck.noise(id, 220 + i)
		local y = (i - 0.5) * tall
		if i % 2 == 1 then
			table.insert(list, { Floor = i, X = w * (cut - 1) / 2, Y = y, Z = 0, W = w * cut, H = tall, D = d })
			table.insert(list, { Floor = i, X = w * cut / 2, Y = y, Z = 0, W = w * (1 - cut), H = tall, D = d })
		else
			table.insert(list, { Floor = i, X = 0, Y = y, Z = d * (cut - 1) / 2, W = w, H = tall, D = d * cut })
			table.insert(list, { Floor = i, X = 0, Y = y, Z = d * cut / 2, W = w, H = tall, D = d * (1 - cut) })
		end
	end
	return list
end

-- Pedaços de um objeto quando já há `room` vagas de `total`: o primeiro usa todos (`want`), os seguintes cada vez menos,
-- nunca abaixo de `min`. 0 = sem vaga.
function Wreck.share(want: number, room: number, total: number, min: number): number
	if room < min or total <= 0 then
		return 0
	end
	return math.clamp(math.ceil(want * room / total), min, math.max(want, min))
end

export type Shard = { Size: { number }, Shift: { number }, Source: number }

-- Quebra um objeto feito de partes (`sizes`) em `count` pedaços: ficam as maiores partes e, se faltar, a maior se divide
-- ao meio no lado mais comprido. Source = índice da parte de origem (cor); Shift = deslocamento dentro dela.
function Wreck.split(sizes: { { number } }, count: number): { Shard }
	local list: { Shard } = {}
	for i, s in sizes do
		table.insert(list, { Size = { s[1], s[2], s[3] }, Shift = { 0, 0, 0 }, Source = i })
	end
	local function volume(s: Shard): number
		return s.Size[1] * s.Size[2] * s.Size[3]
	end
	table.sort(list, function(a, b)
		local va, vb = volume(a), volume(b)
		return if va == vb then a.Source < b.Source else va > vb
	end)
	while #list > math.max(count, 0) do
		table.remove(list)
	end
	while #list > 0 and #list < count do
		local big = list[1]
		for _, s in list do
			if volume(s) > volume(big) then
				big = s
			end
		end
		local axis = if big.Size[1] >= big.Size[2] and big.Size[1] >= big.Size[3]
			then 1
			elseif big.Size[2] >= big.Size[3] then 2
			else 3
		local half = { Size = table.clone(big.Size), Shift = table.clone(big.Shift), Source = big.Source }
		big.Size[axis] /= 2
		half.Size[axis] /= 2
		big.Shift[axis] -= big.Size[axis] / 2
		half.Shift[axis] += half.Size[axis] / 2
		table.insert(list, half)
	end
	return list
end

-- Posição do pedaço em t segundos (arco balístico); para no chão (y = 0).
function Wreck.piece(p: Piece, t: number, gravity: number, startY: number): (number, number, number, boolean)
	local y = startY + p.Vy * t - 0.5 * gravity * t * t
	if y <= 0 then
		-- tempo do impacto (raiz positiva) -> fica parado ali
		local disc = p.Vy * p.Vy + 2 * gravity * startY
		local tHit = (p.Vy + math.sqrt(math.max(disc, 0))) / gravity
		return p.Ox + p.Vx * tHit, 0, p.Oz + p.Vz * tHit, true
	end
	return p.Ox + p.Vx * t, y, p.Oz + p.Vz * t, false
end

return Wreck

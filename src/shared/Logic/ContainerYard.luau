--!strict
-- Pátio de contêineres (pura): decide se um galpão/tanque é desenhado como pátio e monta as pilhas
-- dentro da pegada, em fileiras com corredores. Nada aqui usa o RNG do layout: o sorteio é um hash
-- da posição + semente, então o layout e as células ocupadas ficam intactos.

local ContainerYard = {}

export type Config = {
	Seed: number,
	Chance: { [string]: number },
	Size: { number },
	Gap: number,
	StacksPerBlock: number,
	Aisle: number,
	RowAisle: number,
	Margin: number,
	MaxLevels: number,
	LevelWeights: { number },
	EmptyChance: number,
	Roles: { string },
	Detail: { DoorThick: number, BarWidth: number, BarX: number, RibDepth: number, RibWidth: number, RibZ: { number } },
	RowMin: number,
	LinkDist: number,
}

export type Slot = { X: number, Y: number, Z: number, Role: string, Left: boolean, Right: boolean }
export type Part = { Size: { number }, Pos: { number }, Role: string }

local MOD = 4294967296

-- Hash determinístico em [0, 1) (inteiros < 2^53, sem perda de precisão).
function ContainerYard.hash(seed: number, a: number, b: number, c: number): number
	local h = (seed * 73856093 + a * 19349663 + b * 83492791 + c * 2654435) % MOD
	for _ = 1, 3 do
		h = bit32.bxor(h, bit32.rshift(h, 15))
		h = (h * 40503 + 12345) % MOD
		h = bit32.bxor(h, bit32.rshift(h, 13))
	end
	return h / MOD
end

local function rounded(v: number): number
	return math.floor(v * 4 + 0.5)
end

-- Este galpão/tanque nesta posição vira pátio?
function ContainerYard.shouldSwap(cfg: Config, name: string, x: number, z: number): boolean
	local chance = cfg.Chance[name]
	if chance == nil then
		return false
	end
	return ContainerYard.hash(cfg.Seed, rounded(x), rounded(z), 0) < chance
end

export type Item = { Index: number, X: number, Z: number, W: number, D: number }

-- Grupos de galpões vizinhos: cada um a no máximo LinkDist (studs, centro a centro) de outro do grupo, sem exigir
-- o mesmo eixo. Só grupos com RowMin ou mais entram; cada grupo sai ordenado pelo eixo de maior extensão.
function ContainerYard.rows(cfg: Config, items: { Item }): { { number } }
	local parent: { number } = {}
	for i = 1, #items do
		parent[i] = i
	end
	local function find(i: number): number
		while parent[i] ~= i do
			parent[i] = parent[parent[i]]
			i = parent[i]
		end
		return i
	end
	local limit = cfg.LinkDist * cfg.LinkDist
	for i = 1, #items do
		for j = i + 1, #items do
			local dx, dz = items[i].X - items[j].X, items[i].Z - items[j].Z
			if dx * dx + dz * dz <= limit then
				parent[find(i)] = find(j)
			end
		end
	end
	local groups: { [number]: { Item } } = {}
	for i, it in items do
		local root = find(i)
		groups[root] = groups[root] or {}
		table.insert(groups[root], it)
	end
	local rows: { { number } } = {}
	for _, group in groups do
		if #group >= cfg.RowMin then
			local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
			for _, it in group do
				minX, maxX = math.min(minX, it.X), math.max(maxX, it.X)
				minZ, maxZ = math.min(minZ, it.Z), math.max(maxZ, it.Z)
			end
			local alongX = maxX - minX >= maxZ - minZ
			table.sort(group, function(a, b)
				if alongX then
					return a.X < b.X
				end
				return a.Z < b.Z
			end)
			local ids = {}
			for _, it in group do
				table.insert(ids, it.Index)
			end
			table.insert(rows, ids)
		end
	end
	return rows
end

-- Modo de cada galpão de uma fileira: "Small" nas pontas (1 pilha baixa), "Yard" no meio; em fileiras
-- longas um galpão fica a cada 3 (nunca 2 galpões seguidos). Retorna índice -> modo (galpão desenhado = ausente).
function ContainerYard.plan(cfg: Config, items: { Item }): { [number]: string }
	local modes: { [number]: string } = {}
	for _, ids in ContainerYard.rows(cfg, items) do
		local n = #ids
		for i, index in ids do
			local mode = "Yard"
			if i == 1 or i == n then
				mode = "Small"
			elseif n > 4 and i >= 3 and i <= n - 2 and (i - 3) % 3 == 0 then
				mode = ""
			end
			if mode ~= "" and modes[index] ~= "Yard" then
				modes[index] = mode
			end
		end
	end
	return modes
end

-- Pilha baixa (2 contêineres) no centro da pegada, para as pontas de uma fileira.
function ContainerYard.small(cfg: Config, x: number, z: number): { Slot }
	local pick = ContainerYard.hash(cfg.Seed, rounded(x), rounded(z), 4000)
	return {
		{ X = 0, Y = 0, Z = 0, Role = cfg.Roles[math.floor(pick * #cfg.Roles) + 1], Left = true, Right = true },
		{
			X = 0,
			Y = cfg.Size[2],
			Z = 0,
			Left = true,
			Right = true,
			Role = cfg.Roles[math.floor(ContainerYard.hash(cfg.Seed, rounded(x), rounded(z), 4001) * #cfg.Roles) + 1],
		},
	}
end

local function pickLevels(cfg: Config, roll: number): number
	local total = 0
	for _, w in cfg.LevelWeights do
		total += w
	end
	local acc = 0
	for level, w in cfg.LevelWeights do
		acc += w / total
		if roll < acc then
			return level
		end
	end
	return #cfg.LevelWeights
end

-- Pilhas dentro da pegada w x d (centrada na origem): colunas de 2,9 de largura em blocos separados por
-- corredor, fileiras de 7,6 de comprimento separadas por corredor. Y = base do contêiner (0, 2,8, 5,6).
function ContainerYard.layout(cfg: Config, x: number, z: number, w: number, d: number): { Slot }
	local cw, ch, cl = cfg.Size[1], cfg.Size[2], cfg.Size[3]
	local availW, availD = w - cfg.Margin * 2, d - cfg.Margin * 2
	-- fileiras (no sentido de Z)
	local rows = math.max(0, math.floor((availD + cfg.RowAisle) / (cl + cfg.RowAisle)))
	-- colunas (no sentido de X), com corredor a cada StacksPerBlock
	local xs: { number } = {}
	local edgeL: { boolean } = {}
	local edgeR: { boolean } = {}
	local cursor = 0
	local inBlock = 0
	while true do
		local need = cw + (if inBlock == 0 and #xs > 0 then cfg.Aisle else cfg.Gap)
		if #xs == 0 then
			need = cw
		end
		if cursor + need > availW + 1e-6 then
			break
		end
		cursor += need
		table.insert(xs, cursor - cw / 2)
		table.insert(edgeL, inBlock == 0)
		inBlock = (inBlock + 1) % cfg.StacksPerBlock
		table.insert(edgeR, inBlock == 0)
	end
	local slots: { Slot } = {}
	if #xs > 0 then
		edgeR[#xs] = true
	end
	if rows == 0 or #xs == 0 then
		return slots
	end
	local usedD = rows * cl + (rows - 1) * cfg.RowAisle
	for row = 1, rows do
		local zc = -usedD / 2 + cl / 2 + (row - 1) * (cl + cfg.RowAisle)
		for col, xc in xs do
			local lx = xc - cursor / 2
			local px, pz = rounded(x), rounded(z)
			if ContainerYard.hash(cfg.Seed, px, pz, 1000 + row * 64 + col) >= cfg.EmptyChance then
				local levels = pickLevels(cfg, ContainerYard.hash(cfg.Seed, px, pz, 2000 + row * 64 + col))
				for level = 1, math.min(levels, cfg.MaxLevels) do
					local pick = ContainerYard.hash(cfg.Seed, px, pz, 3000 + row * 640 + col * 8 + level)
					table.insert(slots, {
						X = lx,
						Y = (level - 1) * ch,
						Z = zc,
						Role = cfg.Roles[math.floor(pick * #cfg.Roles) + 1],
						Left = edgeL[col],
						Right = edgeR[col],
					})
				end
			end
		end
	end
	return slots
end

-- Peças de UM contêiner no lugar do slot. detail = false: só o corpo liso (gráfico Low). Detalhado (igual ao
-- ContainerStack): corpo, placa da porta (ToyMetal) e duas barras brancas (Trim) na ponta -Z e costelas
-- (RibZ) só nas laterais que ficam à mostra (fora do bloco, de frente para o corredor).
function ContainerYard.parts(cfg: Config, slot: Slot, detail: boolean): { Part }
	local cw, ch, cl = cfg.Size[1], cfg.Size[2], cfg.Size[3]
	local function part(sx: number, sy: number, sz: number, x: number, y: number, z: number, role: string): Part
		return { Size = { sx, sy, sz }, Pos = { x, y + sy / 2, z }, Role = role }
	end
	local list = { part(cw, ch, cl, slot.X, slot.Y, slot.Z, slot.Role) }
	if not detail then
		return list
	end
	local d = cfg.Detail
	local frontZ = slot.Z - cl / 2
	table.insert(list, part(cw, ch - 0.2, d.DoorThick, slot.X, slot.Y + 0.1, frontZ - d.DoorThick / 2, "ToyMetal"))
	for _, side in { -1, 1 } do
		table.insert(
			list,
			part(d.BarWidth, ch * 0.7, 0.15, slot.X + side * d.BarX, slot.Y + 0.3, frontZ - d.DoorThick - 0.075, "Trim")
		)
	end
	for _, side in { -1, 1 } do
		if (side < 0 and slot.Left) or (side > 0 and slot.Right) then
			for _, rz in d.RibZ do
				table.insert(
					list,
					part(
						d.RibDepth,
						ch * 0.8,
						d.RibWidth,
						slot.X + side * (cw / 2 + d.RibDepth / 2),
						slot.Y + 0.3,
						slot.Z + rz,
						slot.Role
					)
				)
			end
		end
	end
	return list
end

return ContainerYard

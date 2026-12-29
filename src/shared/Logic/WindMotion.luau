--!strict
local WindMotion = {}

local triggers: { [string]: "Auto" | "Skill" | "Burst" } = table.freeze({
	BabyDragon = "Auto",
	Barrel = "Burst",
	CargoShip = "Skill",
	Cow = "Burst",
	Crane = "Auto",
	Helicopter = "Auto",
	Hydrant = "Auto",
	Jet = "Skill",
	Meteor = "Burst",
	MiniBlackHole = "Skill",
	Plane = "Skill",
	Rocket = "Skill",
	Satellite = "Auto",
	Shark = "Auto",
	Skyscraper = "Skill",
	Train = "Burst",
})
WindMotion.Triggers = triggers

function WindMotion.supported(id: string): boolean
	return triggers[id] ~= nil
end

function WindMotion.partName(i: number): string
	return string.format("Part%03d", i)
end

-- Intersect the ray from the box centre toward the caster with its nearest face.
function WindMotion.face(box: { number }, x: number, z: number): (number, number)
	local cx, cz = (box[1] + box[3]) / 2, (box[2] + box[4]) / 2
	local dx, dz = x - cx, z - cz
	if dx == 0 and dz == 0 then
		return cx, box[2]
	end
	local sx = if dx == 0 then math.huge else (box[3] - cx) / math.abs(dx)
	local sz = if dz == 0 then math.huge else (box[4] - cz) / math.abs(dz)
	local scale = math.min(sx, sz)
	return cx + dx * scale, cz + dz * scale
end

-- Alvos do mais perto ao mais longe do tornado (a ordem em que o efeito chega neles).
function WindMotion.nearestFirst(ids: { number }, x: number, z: number, box: (number) -> { number }): { number }
	local order = table.clone(ids)
	local away = {}
	for _, id in ids do
		local b = box(id)
		away[id] = ((b[1] + b[3]) / 2 - x) ^ 2 + ((b[2] + b[4]) / 2 - z) ^ 2
	end
	table.sort(order, function(a, b)
		return if away[a] ~= away[b] then away[a] < away[b] else a < b
	end)
	return order
end

-- Direção (lx, lz) girada por `angle`: o caminho do objeto que cruza a frente do jogador.
function WindMotion.crossDir(lx: number, lz: number, angle: number): (number, number)
	local c, s = math.cos(-angle), math.sin(-angle)
	return lx * c + lz * s, lz * c - lx * s
end

export type Stop = { Id: number, With: { number } } -- With = construções atingidas junto (inclui a própria)

-- Paradas da animação na ordem dos golpes. Só as `max` mais altas viram parada; as outras vão com a mais perto.
-- across = em fila pelo caminho que cruza a frente; senão, da mais perto à mais longe do tornado.
function WindMotion.stops(
	ids: { number },
	x: number,
	z: number,
	box: (number) -> { number },
	height: (number) -> number,
	max: number?,
	across: number?
): { Stop }
	local picked = table.clone(ids)
	table.sort(picked, function(a, b)
		local ha, hb = height(a), height(b)
		return if ha ~= hb then ha > hb else a < b
	end)
	local rest = {}
	while max and #picked > max do
		table.insert(rest, table.remove(picked) :: number)
	end
	local order = WindMotion.nearestFirst(picked, x, z, box)
	local function middle(id: number): (number, number)
		local b = box(id)
		return (b[1] + b[3]) / 2, (b[2] + b[4]) / 2
	end
	if across and #order > 1 then
		local cx, cz = 0, 0
		for _, id in order do
			local mx, mz = middle(id)
			cx += mx / #order
			cz += mz / #order
		end
		local dx, dz = WindMotion.crossDir(cx - x, cz - z, across)
		table.sort(order, function(a, b)
			local ax, az = middle(a)
			local bx, bz = middle(b)
			local pa, pb = ax * dx + az * dz, bx * dx + bz * dz
			return if pa ~= pb then pa < pb else a < b
		end)
	end
	local stops: { Stop } = {}
	for _, id in order do
		table.insert(stops, { Id = id, With = { id } })
	end
	for _, id in rest do
		local mx, mz = middle(id)
		local best, bestAway = stops[1], math.huge
		for _, stop in stops do
			local sx, sz = middle(stop.Id)
			local away = (sx - mx) ^ 2 + (sz - mz) ^ 2
			if away < bestAway then
				best, bestAway = stop, away
			end
		end
		table.insert(best.With, id)
	end
	return stops
end

function WindMotion.frame(seconds: number, impact: number, lead: number): number
	return if seconds < lead then seconds * impact / lead * 60 else (impact + seconds - lead) * 60
end

return WindMotion

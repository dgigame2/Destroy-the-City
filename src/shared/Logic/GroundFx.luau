--!strict
-- Chão do tornado (puro, sem Instances): onde ficam os pedaços da área de contato, o caminho das rajadas
-- e o caminho do material que sobe do chão para a primeira volta do funil.
-- Unidades: "R" = raio de contato (studs = R * valor). Ângulo: x = cos a, z = -sin a (anti-horário visto de cima,
-- o mesmo sentido do giro do funil em TornadoVfx).

local Rng = if script then require(script.Parent.Rng) else require("./Rng")

local GroundFx = {}

export type Patch = { X: number, Z: number, Size: number, Aspect: number, Yaw: number, Wedge: boolean }
export type PatchDef = { Count: number, Holes: number, BiasX: number, BiasZ: number }
export type Path = { A0: number, Sweep: number, R0: number, R1: number }
export type Rise = { A0: number, Turn: number, R0: number, R1: number, Height: number }

local GOLDEN = 2.399963229728653 -- ângulo áureo: qualquer começo da lista já cobre a área toda (menos qualidade = menos peças, mesma mancha)
local EDGE = 1.12 -- bordas passam um pouco de R
local HOLE_RADIUS = 0.17

local function smooth(x: number): number
	local t = math.clamp(x, 0, 1)
	return t * t * (3 - 2 * t)
end

local function profile(points: { { number } }, t: number): number
	for i = 2, #points do
		local p, q = points[i - 1], points[i]
		if t <= q[1] then
			return p[2] + (q[2] - p[2]) * (t - p[1]) / (q[1] - p[1])
		end
	end
	return points[#points][2]
end

-- Raio de contato em studs: largura do corpo na altura `at` (0..1) do modelo, em unidades do modelo * unit * scale.
-- Tornado alto e fino -> área menor; baixo e largo -> área maior.
function GroundFx.contactRadius(modelProfile: { { number } }, unit: number, at: number, scale: number): number
	return profile(modelProfile, at) * unit * scale
end

-- Pedaços irregulares (blocos e cunhas) em volta da ponta. Mesma semente = mesma mancha em todo cliente.
-- Buracos: pontos onde o piso aparece. Peças perto da borda são menores e mais soltas.
function GroundFx.layout(def: PatchDef, seed: number): { Patch }
	local rng = Rng.new(seed)
	local holes: { { number } } = {}
	for i = 1, def.Holes do
		local a = rng:next() * math.pi * 2
		local d = 0.3 + 0.5 * rng:next()
		holes[i] = { math.cos(a) * d, -math.sin(a) * d }
	end
	local out: { Patch } = {}
	local tries = 0
	while #out < def.Count and tries < def.Count * 40 do
		tries += 1
		local i = tries
		local u = (i * 0.6180339887) % 1
		local d = EDGE * u ^ 0.62 -- mais peças perto da ponta
		local a = i * GOLDEN + rng:next() * 0.5
		local x = math.cos(a) * d + def.BiasX * 0.22 * (1 - d / EDGE)
		local z = -math.sin(a) * d + def.BiasZ * 0.22 * (1 - d / EDGE)
		local size = (0.13 + 0.2 * rng:next()) * (1 - 0.45 * d / EDGE)
		local blocked = false
		for _, h in holes do
			local dx, dz = x - h[1], z - h[2]
			if math.sqrt(dx * dx + dz * dz) < HOLE_RADIUS + size * 0.45 then
				blocked = true
				break
			end
		end
		if not blocked then
			table.insert(out, {
				X = x,
				Z = z,
				Size = size,
				Aspect = 0.5 + rng:next() * 0.9,
				Yaw = rng:next() * math.pi * 2,
				Wedge = rng:next() < 0.35,
			})
		end
	end
	return out
end

-- Rajada: t 0..1. Posição (x, z), transparência-inversa (alpha 0..1) e subida (0..1, o fim levanta um pouco).
function GroundFx.streak(path: Path, t: number): (number, number, number, number)
	local a = path.A0 + path.Sweep * t
	local r = path.R0 + (path.R1 - path.R0) * t ^ 1.15
	local alpha = smooth(t / 0.2) * (1 - smooth((t - 0.55) / 0.45))
	return math.cos(a) * r, -math.sin(a) * r, alpha, smooth((t - 0.6) / 0.4)
end

-- Material subindo: t 0..1. Sai do chão (R0) e entra na volta do funil (R1) subindo `Height` (em R).
-- Devolve x, y, z, escala (0..1) e alpha (0..1, some devagar nas pontas).
function GroundFx.rise(p: Rise, t: number): (number, number, number, number, number)
	local a = p.A0 + p.Turn * t
	local r = p.R0 + (p.R1 - p.R0) * smooth(t)
	local y = p.Height * smooth(t) ^ 0.8
	local alpha = smooth(t / 0.14) * (1 - smooth((t - 0.62) / 0.38))
	return math.cos(a) * r, y, -math.sin(a) * r, 0.55 + 0.45 * smooth(t / 0.3), alpha
end

return GroundFx

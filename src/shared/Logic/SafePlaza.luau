--!strict
-- Praça segura (pura, testável no Lune): onde cada coisa fica dentro da elipse da SAFE ZONE.
--   * nascimentos em anel em volta do monumento do centro (vários jogadores nascem juntos sem se empilhar);
-- Nada disso é alvo: é cenário montado pelo cliente (CityWorld). bounds = {x0, z0, x1, z1} em studs.

export type Spot = { X: number, Z: number, Rotation: number }
export type Decor = { Template: string, X: number, Z: number, Rotation: number }
export type Plaza = {
	Center: { number },
	Radius: { number }, -- meio-eixos da elipse (X, Z)
	Spawns: { Spot },
	Decor: { Decor },
	Gates: { Spot }, -- entradas (ponta da elipse), Rotation = de frente para fora
}

export type Config = {
	Spawns: number,
	SpawnRing: number, -- fração do raio
}

local SafePlaza = {}

local GATES = { 0, 90, 180, 270 } -- leste, sul, oeste, norte (graus a partir de +X, girando para +Z)

function SafePlaza.layout(bounds: { number }, cfg: Config): Plaza
	local cx, cz = (bounds[1] + bounds[3]) / 2, (bounds[2] + bounds[4]) / 2
	local rx, rz = (bounds[3] - bounds[1]) / 2, (bounds[4] - bounds[2]) / 2
	local plaza: Plaza = { Center = { cx, cz }, Radius = { rx, rz }, Spawns = {}, Decor = {}, Gates = {} }
	for k = 0, cfg.Spawns - 1 do
		-- meio passo de giro: os nascimentos ficam entre os caminhos, não em cima deles
		local a = math.rad((k + 0.5) * 360 / cfg.Spawns)
		table.insert(plaza.Spawns, {
			X = cx + math.cos(a) * rx * cfg.SpawnRing,
			Z = cz + math.sin(a) * rz * cfg.SpawnRing,
			Rotation = 0,
		})
	end
	for _, g in GATES do
		local a = math.rad(g)
		table.insert(plaza.Gates, {
			X = cx + math.cos(a) * rx,
			Z = cz + math.sin(a) * rz,
			Rotation = g,
		})
	end
	return plaza
end

-- Dentro da elipse (mesma regra do servidor, CityGen.inSafeZone)?
function SafePlaza.inside(plaza: Plaza, x: number, z: number): boolean
	local dx, dz = (x - plaza.Center[1]) / plaza.Radius[1], (z - plaza.Center[2]) / plaza.Radius[2]
	return dx * dx + dz * dz <= 1
end

-- Interseção da elipse protegida com o envelope da pegada (conservador para peças giradas).
function SafePlaza.overlaps(bounds: { number }?, x: number, z: number, rotation: number, footprint: { number }): boolean
	if not bounds then
		return false
	end
	local cx, cz = (bounds[1] + bounds[3]) / 2, (bounds[2] + bounds[4]) / 2
	local rx, rz = (bounds[3] - bounds[1]) / 2, (bounds[4] - bounds[2]) / 2
	local r = math.rad(rotation)
	local c, s = math.abs(math.cos(r)), math.abs(math.sin(r))
	local w, d = footprint[1] / 2, footprint[2] / 2
	local hx, hz = c * w + s * d, s * w + c * d
	local dx = math.max(0, math.abs(x - cx) - hx) / rx
	local dz = math.max(0, math.abs(z - cz) - hz) / rz
	return dx * dx + dz * dz <= 1
end

return SafePlaza

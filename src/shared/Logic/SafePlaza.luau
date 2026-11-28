--!strict
-- Praça segura (pura, testável no Lune): onde cada coisa fica dentro da elipse da SAFE ZONE.
--   * nascimentos em anel em volta do monumento do centro (vários jogadores nascem juntos sem se empilhar);
--   * caminhos largos em cruz, do centro até as quatro entradas (as ruas chegam nas pontas da elipse);
--   * bancos, canteiros e postes num anel perto da borda, pulando as entradas (o miolo fica livre);
--   * uma placa em cada entrada.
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
	DecorRing: number,
	DecorStep: number, -- graus entre peças do anel
	GateGap: number, -- graus livres de cada lado das entradas
	DecorCycle: { string }, -- modelos em sequência no anel
}

local SafePlaza = {}

local GATES = { 0, 90, 180, 270 } -- leste, sul, oeste, norte (graus a partir de +X, girando para +Z)

local function gap(a: number, b: number): number
	local d = math.abs((a - b) % 360)
	return math.min(d, 360 - d)
end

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
	local n = 0
	for deg = 0, 359, cfg.DecorStep do
		local free = true
		for _, g in GATES do
			if gap(deg, g) < cfg.GateGap then
				free = false
			end
		end
		if free then
			n += 1
			local a = math.rad(deg)
			-- frente do modelo (-Z local) virada para o centro da praça
			local x, z = cx + math.cos(a) * rx * cfg.DecorRing, cz + math.sin(a) * rz * cfg.DecorRing
			local rotation = math.deg(math.atan2(x - cx, z - cz))
			table.insert(plaza.Decor, {
				Template = cfg.DecorCycle[(n - 1) % #cfg.DecorCycle + 1],
				X = x,
				Z = z,
				Rotation = rotation,
			})
		end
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

return SafePlaza

--!strict
-- Horizonte falso (puro, testável no Lune): silhuetas de prédios e morros num anel em volta da cidade, para o mapa
-- parecer vasto. Só dados: o cliente (client/City/HorizonClient) vira Part. Determinístico pela semente do mapa.
-- Coordenadas em studs, grade centrada na origem (CityGen.cellToWorld). Tone: 0 (claro, = AtmosphereColor) .. 1 (escuro, = AtmosphereDecay); mais longe = mais claro.

local Rng = require("./Rng")

export type Piece = {
	Kind: string, -- "Skyline" | "Hill"
	X: number,
	Y: number, -- centro vertical (a base fica em y = 0)
	Z: number,
	SX: number,
	SY: number,
	SZ: number,
	Rotation: number, -- graus em Y
	Tone: number,
}

local Horizon = {}

local function between(rng: Rng.Rng, range: { number }): number
	return range[1] + rng:next() * (range[2] - range[1])
end

-- sizeX/sizeZ = tamanho da grade; border = Biome.Border; cfg = AtmosphereConfig; counts = cfg.Counts[tier]
function Horizon.generate(seed: number, sizeX: number, sizeZ: number, border: string, cfg: any, counts: any): { Piece }
	local rng = Rng.new(seed + 4242)
	local band = cfg.Ring[border] or cfg.Ring[cfg.DefaultBorder]
	local half = math.sqrt(sizeX * sizeX + sizeZ * sizeZ) / 2 -- do centro ao canto: a faixa nunca encosta na grade
	local pieces: { Piece } = {}

	local function place(count: number, make: (x: number, z: number, angle: number, tone: number) -> ())
		for k = 1, count do
			-- ângulo espalhado por igual + sobra aleatória (nada de fileira reta)
			local angle = (k - 1 + rng:next() * 0.8) / count * 2 * math.pi
			local frac = rng:next()
			local dist = half + band.Inner + frac * (band.Outer - band.Inner)
			make(
				math.cos(angle) * dist,
				math.sin(angle) * dist,
				angle,
				cfg.Tone.Near + frac * (cfg.Tone.Far - cfg.Tone.Near)
			)
		end
	end

	place(counts.Skyline, function(x, z, angle, tone)
		local rot = math.deg(angle) + (rng:next() - 0.5) * 40
		local w, d, h =
			between(rng, cfg.Skyline.Width), between(rng, cfg.Skyline.Depth), between(rng, cfg.Skyline.Height)
		table.insert(
			pieces,
			{ Kind = "Skyline", X = x, Y = h / 2, Z = z, SX = w, SY = h, SZ = d, Rotation = rot, Tone = tone }
		)
		if rng:next() < cfg.Skyline.Chance then
			local h2 = h * (0.4 + rng:next() * 0.4)
			table.insert(pieces, {
				Kind = "Skyline",
				X = x + math.cos(angle + math.pi / 2) * w * 0.7,
				Y = h2 / 2,
				Z = z + math.sin(angle + math.pi / 2) * w * 0.7,
				SX = w * 0.7,
				SY = h2,
				SZ = d * 0.8,
				Rotation = rot,
				Tone = tone,
			})
		end
	end)

	place(counts.Hills, function(x, z, angle, tone)
		local rot = math.deg(angle) + (rng:next() - 0.5) * 60
		local w, h = between(rng, cfg.Hills.Width), between(rng, cfg.Hills.Height)
		local top = w * cfg.Hills.Taper
		-- 2 degraus: base larga e topo menor (silhueta de morro)
		table.insert(
			pieces,
			{
				Kind = "Hill",
				X = x,
				Y = h * 0.3,
				Z = z,
				SX = w,
				SY = h * 0.6,
				SZ = w * 0.8,
				Rotation = rot,
				Tone = tone,
			}
		)
		table.insert(pieces, {
			Kind = "Hill",
			X = x,
			Y = h * 0.6 + h * 0.2,
			Z = z,
			SX = top,
			SY = h * 0.4,
			SZ = top * 0.8,
			Rotation = rot,
			Tone = tone,
		})
	end)

	return pieces
end

-- Atmosphere do tier: densidade do bioma x multiplicador, Haze somado (teto 10, o máximo do Roblox).
function Horizon.fog(
	baseDensity: number,
	baseHaze: number,
	fog: { DensityMul: number, HazeAdd: number }
): (number, number)
	return math.min(1, baseDensity * fog.DensityMul), math.min(10, baseHaze + fog.HazeAdd)
end

return Horizon

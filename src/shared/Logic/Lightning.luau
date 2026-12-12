--!strict
-- Desenho do raio (puro): pontos do zigue-zague, relativos ao ponto de impacto, do céu até o chão.

local Lightning = {}

export type Point = { X: number, Y: number, Z: number }

-- segments trechos de (0, height, 0) até (0, 0, 0); os pontos do meio desviam até jitter para os lados.
-- random devolve 0..1 (math.random no jogo; fixo no teste).
function Lightning.bolt(height: number, segments: number, jitter: number, random: () -> number): { Point }
	local points: { Point } = {}
	local n = math.max(1, math.floor(segments))
	for i = 0, n do
		local x, z = 0, 0
		if i > 0 and i < n then
			x = (random() * 2 - 1) * jitter
			z = (random() * 2 - 1) * jitter
		end
		table.insert(points, { X = x, Y = height * (1 - i / n), Z = z })
	end
	return points
end

return Lightning

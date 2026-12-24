--!strict
-- Geometria pura para saber se uma construção tapa a câmera (client/City/OcclusionFade).

local Occlusion = {}

-- O segmento A→B cruza a caixa centrada na origem com meias medidas (hx, hy, hz)? Pontos no espaço da caixa.
-- Começar ou terminar dentro também conta (câmera dentro do prédio).
function Occlusion.segmentHitsBox(
	ax: number,
	ay: number,
	az: number,
	bx: number,
	by: number,
	bz: number,
	hx: number,
	hy: number,
	hz: number
): boolean
	local from, to = 0, 1
	local function slab(a: number, b: number, half: number): boolean
		local d = b - a
		if math.abs(d) < 1e-6 then
			return math.abs(a) <= half
		end
		local t1, t2 = (-half - a) / d, (half - a) / d
		from = math.max(from, math.min(t1, t2))
		to = math.min(to, math.max(t1, t2))
		return from <= to
	end
	return slab(ax, bx, hx) and slab(ay, by, hy) and slab(az, bz, hz)
end

-- Decide se a construção some. Câmera dentro/colada sempre; a que está sob o tornado nunca por outro motivo;
-- as demais só se taparem pontos suficientes do funil.
function Occlusion.shouldFade(eyeNear: boolean, underTornado: boolean, hits: number, needed: number): boolean
	return eyeNear or (not underTornado and hits >= needed)
end

return Occlusion

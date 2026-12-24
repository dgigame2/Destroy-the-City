--!strict
-- Trilha de brilho (puro): fora do local recomendado, acende quase só o que fica na direção dele. Sem seta e sem marca:
-- o jogador é puxado pelo brilho. Dentro do local, quem filtra é a região (TutorialClient).

local HighlightTrail = {}

export type Config = { Cone: number, Near: number, Sparse: number }

-- (px, pz) jogador, (ox, oz) objeto, (gx, gz) destino. Na frente (cosseno >= Cone) acende em todo o alcance;
-- para os outros lados, só 1 a cada Sparse e só até Near.
function HighlightTrail.lit(
	cfg: Config,
	px: number,
	pz: number,
	ox: number,
	oz: number,
	gx: number,
	gz: number,
	id: number
): boolean
	local dx, dz, tx, tz = ox - px, oz - pz, gx - px, gz - pz
	local d, t = math.sqrt(dx * dx + dz * dz), math.sqrt(tx * tx + tz * tz)
	if d > 0 and t > 0 and (dx * tx + dz * tz) / (d * t) >= cfg.Cone then
		return true
	end
	return d <= cfg.Near and id % cfg.Sparse == 0
end

return HighlightTrail

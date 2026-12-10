--!strict
-- Passos do tutorial do core loop e dica de "parado" (puro, testável no Lune; o TutorialClient desenha).
-- Passos: destroy (1ª destruição) -> fill (encher a barra) -> evolve (tocar EVOLVE) -> recap (resumo) -> off.
-- O save só guarda `Done` (sobe e nunca desce). Quem já fez nunca vê o tutorial de novo.

local UiLayout = require("./UiLayout")

local Tutorial = {}

export type Stage = "off" | "destroy" | "fill" | "evolve" | "recap"

export type State = {
	Done: boolean, -- salvo: já fez o 1º EVOLVE (ou save antigo com nível > 1)
	Evolved: boolean, -- evoluiu nesta sessão (mostra o resumo uma vez)
	RecapElapsed: number, -- segundos desde o EVOLVE
	Destroyed: boolean, -- destruiu algo nesta sessão
	CanEvolve: boolean,
	Level: number,
	Xp: number,
}

-- Em qual passo está. Quem já fez antes (Done) e não evoluiu agora: off.
function Tutorial.stage(s: State, recapSeconds: number): Stage
	if s.Evolved then
		return if s.RecapElapsed < recapSeconds then "recap" else "off"
	end
	if s.Done then
		return "off"
	end
	if s.CanEvolve then
		return "evolve"
	end
	-- destruiu ou já tem XP (orb conta): hora de encher a barra
	if s.Destroyed or s.Xp > 0 then
		return "fill"
	end
	return "destroy"
end

-- UIs liberadas t segundos depois do fim do resumo (schedule em ordem de At). Lista de chaves.
function Tutorial.unlocked(schedule: { { Key: string, At: number } }, t: number): { string }
	local out = {}
	for _, item in schedule do
		if t >= item.At then
			table.insert(out, item.Key)
		end
	end
	return out
end

-- Dica de parado: ainda parado há `still` s, nos primeiros níveis, sem menu aberto. No tutorial só no passo "fill"
-- (no "destroy" as setas do FirstGuide já guiam; no "evolve"/"recap" o objetivo é o botão).
function Tutorial.shouldHint(
	still: number,
	stillSeconds: number,
	level: number,
	maxLevel: number,
	menuOpen: boolean,
	stage: Stage
): boolean
	return (stage == "off" or stage == "fill") and not menuOpen and level <= maxLevel and still >= stillSeconds
end

-- Parado ou não: a distância andada desde a última amostra só conta acima do limite (ruído do tornado).
function Tutorial.moved(dx: number, dz: number, minDistance: number): boolean
	return dx * dx + dz * dz >= minDistance * minDistance
end

-- Orb ou construção? Distâncias em studs (nil = não existe). Orb ganha se estiver até `ratio` x a distância
-- da construção (orb dá XP mais rápido e quase sempre está perto). "none" se não há nenhuma.
function Tutorial.hintKind(orbDist: number?, buildingDist: number?, ratio: number): "orb" | "building" | "none"
	if orbDist and buildingDist then
		return if orbDist <= buildingDist / ratio then "orb" else "building"
	end
	if orbDist then
		return "orb"
	end
	if buildingDist then
		return "building"
	end
	return "none"
end

-- Seta presa na borda: (sx, sy) é onde o alvo cai na tela (pode estar fora). Devolve o ponto dentro do retângulo
-- [margin, w-margin] x [margin, maxY] e o ângulo (graus, 0 = aponta para cima, horário) para o alvo.
-- maxY mantém a seta longe do analógico e do pulo (embaixo).
function Tutorial.edgeArrow(
	w: number,
	h: number,
	sx: number,
	sy: number,
	margin: number,
	maxY: number
): (number, number, number)
	local cx, cy = w / 2, h / 2
	local dx, dy = sx - cx, sy - cy
	local angle = math.deg(math.atan2(dx, -dy))
	local halfW, halfH = cx - margin, (maxY - margin) / 2
	local midY = margin + halfH
	local ox, oy = sx - cx, sy - midY
	local k = math.max(math.abs(ox) / halfW, math.abs(oy) / halfH, 1)
	return cx + ox / k, midY + oy / k, angle
end

-- Lugar do banner: centralizado em x, topo em `topY`; encolhe (até minK) e/ou anda para a direita até não
-- cobrir o analógico nem o pulo (zones). Devolve x do centro, topo y, escala k, ou nil se nem no mínimo cabe.
function Tutorial.place(
	viewW: number,
	viewH: number,
	topY: number,
	w: number,
	h: number,
	maxK: number,
	minK: number,
	gap: number,
	pad: number
): (number?, number, number)
	local zones = UiLayout.touchZones(viewW, viewH, pad)
	local k = maxK
	while k >= minK - 1e-6 do
		local bw, bh = w * k, h * k
		local x0 = (viewW - bw) / 2
		-- candidatos: centro e logo à direita de cada zona
		local candidates = { x0 }
		for _, z in zones do
			table.insert(candidates, z.X1 + gap)
		end
		for _, cx0 in candidates do
			if cx0 >= gap and cx0 + bw <= viewW - gap then
				local r = UiLayout.rect(cx0, topY, bw, bh)
				local hit = false
				for _, z in zones do
					if UiLayout.intersects(r, z, gap) then
						hit = true
						break
					end
				end
				if not hit then
					return cx0 + bw / 2, topY, k
				end
			end
		end
		k -= 0.05
	end
	return nil, topY, minK
end

return Tutorial

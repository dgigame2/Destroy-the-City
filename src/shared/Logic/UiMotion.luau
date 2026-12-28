--!strict
local UiMotion = {}

-- Leque abaixo da barra de XP. Alternar o alcance evita uma fileira uniforme.
function UiMotion.arrow(
	c: {
		Count: number,
		RadiusX: number,
		RadiusY: number,
		Spread: number,
		Inner: number,
		Spin: number,
	},
	i: number
): (number, number, number)
	local t = (i - 1) / (c.Count - 1) - 0.5
	local angle = t * math.pi * c.Spread
	local radius = if math.min(i, c.Count + 1 - i) % 2 == 0 then c.Inner else 1
	return math.sin(angle) * radius * c.RadiusX, math.cos(angle) * radius * c.RadiusY, math.sign(t) * c.Spin
end

function UiMotion.gained(before: number?, after: number?): boolean
	return before ~= nil and after ~= nil and after > before
end

-- Limiares diferentes evitam reiniciar a cascata quando o scroll oscila na borda.
function UiMotion.inView(top: number, height: number, viewport: number, threshold: number): boolean
	if height <= 0 or viewport <= 0 then
		return false
	end
	local visible = math.min(viewport, top + height) - math.max(0, top)
	return visible >= math.min(height, viewport) * threshold
end

function UiMotion.delay(index: number, count: number, step: number, limit: number): number
	return (index - 1) * math.min(step, limit / math.max(count - 1, 1))
end

-- Página (índice, de 1) que começa mais perto da posição. starts = começo de cada página, em ordem; elas podem ter
-- alturas diferentes. 0 = nenhuma página.
function UiMotion.page(at: number, starts: { number }): number
	local best = 0
	for i, start in starts do
		if best == 0 or math.abs(at - start) < math.abs(at - starts[best]) then
			best = i
		end
	end
	return best
end

-- Onde a rolagem parada deve alinhar: o começo da página mais perto, e só se faltar no máximo near; longe disso
-- devolve nil (fica onde o jogador parou).
function UiMotion.snap(at: number, starts: { number }, near: number): number?
	local goal = starts[UiMotion.page(at, starts)]
	local first, last = starts[1], starts[#starts]
	if goal == nil or math.abs(math.clamp(at, first, last) - goal) > near then
		return nil
	end
	return goal
end

-- Largura do preenchimento de uma barra em cápsula: 0 some; pouco progresso já desenha a cápsula inteira (w = h).
function UiMotion.fill(fraction: number, w: number, h: number): number
	if fraction ~= fraction or fraction <= 0 then
		return 0
	end
	return math.max(math.min(fraction, 1) * w, h)
end

-- Desenho do botão de compra: idle > prompt (janela do Roblox aberta) > paid (pago, falta o servidor entregar) > idle.
-- Eventos: "prompt", "cancel", "paid", "confirm" (posse publicada pelo servidor) e "expire" (sem resposta).
function UiMotion.purchase(state: string, event: string): string
	if event == "confirm" or event == "expire" then
		return "idle"
	elseif state == "paid" or (state == "prompt" and event == "paid") then
		return "paid"
	end
	return if event == "prompt" then "prompt" else "idle" -- "paid" depois da entrega chega atrasado: nada a esperar
end

return UiMotion

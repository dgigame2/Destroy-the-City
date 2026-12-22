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

-- Página (de 0) que a rolagem parada deve alinhar. at = posição em páginas. Só a que mais aparece, e só se faltar no
-- máximo near; longe disso devolve nil (fica onde o jogador parou).
function UiMotion.page(at: number, count: number, near: number): number?
	local goal = math.round(at)
	if math.abs(at - goal) > near then
		return nil
	end
	return math.clamp(goal, 0, math.max(count - 1, 0))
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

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

return UiMotion

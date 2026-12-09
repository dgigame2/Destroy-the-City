--!strict
-- Ciclo do puxão (pura): uma peça nasce na borda, vai para o centro e recomeça. Ela está invisível nas duas
-- pontas, então o recomeço nunca aparece e o puxão parece contínuo.

local PullCycle = {}

-- Devolve along (0 = borda, 1 = centro) e visível (0 a 1). fadeIn/fadeOut são frações do ciclo.
function PullCycle.at(t: number, pass: number, offset: number, fadeIn: number, fadeOut: number): (number, number)
	local along = (t / pass + offset) % 1
	return along, math.min(along / fadeIn, (1 - along) / fadeOut, 1)
end

return PullCycle

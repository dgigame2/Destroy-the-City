-- Recompensa visual de derrubar alguém (client/City/KillFx): o tornado derrotado se solta em pedaços, que giram para dentro
-- de quem derrubou; esse incha um instante e brilha. Todos veem. Só aparência.
return table.freeze({
	Seconds = 0.95,
	MaxDistance = 700, -- studs da câmera: mais longe não anima
	Spread = 0.3, -- fração do tempo entre o primeiro e o último pedaço soltar
	Swallow = table.freeze({ Turns = 1.1, SpinTurns = 1, Rise = 1.4, EndScale = 0.08, Direction = -1 }), -- Logic/Swallow
	Sizes = table.freeze({ EndScale = 0.08, ShrinkFrom = 0, SizeSteps = 4 }), -- encolhe em degraus (mudar Size custa caro)
	Pieces = table.freeze({ Low = 8, Medium = 16, High = 26 }) :: { [string]: number },
	Puffs = 26, -- por segundo, na cor do derrotado
	Pulse = 0.16, -- quanto quem derrubou incha
	PulseSeconds = 0.5,
	Glow = 0.25, -- transparência do brilho no começo
})

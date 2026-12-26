--!strict
-- Movimento das ofertas e avisos (client/Ui/OfferFx), no jeito da SHOP. Tempos em s; tamanhos em px.
return table.freeze({
	Enter = 0.3, -- entrada com mola
	From = 0.6,
	Exit = 0.18, -- saída encolhendo
	To = 0.4,
	Shine = 1.1, -- brilho diagonal
	ShineRest = 2.4,
	ShineClear = 0.6, -- transparência da faixa
	ShineAngle = 20,
	Twinkle = 0.5,
	TwinkleRest = 1.1,
	TwinkleSize = 9,
	Sparks = 14, -- rajada (metade no tier Low)
	SparkSize = 10,
	SparkTime = 0.7,
	Near = 45,
	Far = 95,
	Gold = "FFE27A",
	-- selos do HUD (OfferMedallion): sunburst que sai da borda, brilho rápido e elementos se mexendo; igual nos três
	Burst = table.freeze({
		Reach = 1.26, -- lado do sunburst / diâmetro do selo (sai ~13% de cada lado)
		Bars = 6, -- cada barra vira 2 raios (tier Low: 4)
		BarsLow = 4,
		Width = 0.13, -- largura da barra / lado
		Spread = 0.2, -- quanto o matiz abre de um raio ao último (toque arco-íris)
		Sat = 0.62,
		Hold = 0.28, -- transparência no miolo do raio (cresce até 1 na ponta)
		Spin = 18, -- s por volta
		Pulse = 1.07,
		PulseTime = 1.3,
	}),
	Gloss = table.freeze({ Time = 0.7, Rest = 1.5 }), -- brilho que passa pelo selo
	-- botão arco-íris (REVIVE & EVOLVE): as cores andam; Lap = s por volta, Step = s entre trocas
	Rainbow = table.freeze({ Lap = 5, Step = 0.05, Sat = 0.78, Value = 0.92, EdgeSat = 0.35, LipValue = 0.42 }),
	Float = table.freeze({ Rise = 3, Tilt = 3, Time = 1.1, Beat = 1.07 }), -- ícone, título e faixa de baixo
})

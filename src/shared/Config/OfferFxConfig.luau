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
})

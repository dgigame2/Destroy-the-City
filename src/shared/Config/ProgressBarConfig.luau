--!strict
-- Barra de progresso padrão do jogo (client/Ui/ProgressBar): cápsula grossa. Frações são da altura da barra.
return table.freeze({
	Outline = table.freeze({ Share = 0.11, Min = 2, Max = 7 }), -- contorno preto
	Gap = table.freeze({ Share = 0.05, Min = 1, Max = 4 }), -- folga entre o trilho e o preenchimento
	Track = "1A1C26",
	Lighten = 0.28, -- topo do preenchimento
	Darken = 0.25, -- base do preenchimento
	Text = 0.6, -- tamanho do texto
	Shine = table.freeze({ Y = 0.14, H = 0.14, Transparency = 0.4 }),
	Stripes = table.freeze({ Every = 1.5, Max = 4, Angle = 30, Transparency = 0.86, MinH = 8 }), -- Every em alturas; Max pelo limite de 20 pontos do UIGradient
	Colors = table.freeze({
		Xp = "16AEEB",
		Hp = "EB4646",
		Shield = "3DA8DA", -- vida de quem está com escudo
		Streak = "A83CEB",
		Quest = "22B4F2",
		QuestDone = "45C738",
		Death = "FF8A1C",
		FreeSkin = "45C9A8",
	}),
})

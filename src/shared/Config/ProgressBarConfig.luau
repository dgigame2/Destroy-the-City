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
		Xp = "FFC21F",
		XpReady = "45C738", -- já dá para EVOLVE/REBIRTH; o botão usa o mesmo verde (UiConfig.LowPoly.Colors.ready)
		Hp = "EB4646",
		Shield = "3DA8DA", -- vida de quem está com escudo
		Streak = "A83CEB",
		Quest = "3FB6EE",
		QuestDone = "5CC9B1",
		Death = "FF8A1C",
		FreeSkin = "FFB81F",
		Reward = "FFC247", -- presentes por tempo (janela REWARDS, dourado como o cabeçalho dela)
	}),
})

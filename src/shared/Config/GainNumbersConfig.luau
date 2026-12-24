--!strict
-- Números de ganho no estilo "+N XP" (amarelo com contorno preto): client/City/GainNumbers. Medidas em px da tela.
return table.freeze({
	Color = { 255, 216, 0 },
	Outline = 3.5, -- espessura do contorno preto
	-- XP: um número por construção destruída; nasce nela e voa até o tornado (valor = parte do XP que a barra recebeu)
	Xp = table.freeze({
		TextH = 30, -- altura do texto (celular: TextHMobile)
		TextHMobile = 24,
		Fly = 0.7, -- s da saída da construção até o tornado
		Stagger = 0.04, -- s entre um número e o seguinte (tornado grande derruba dezenas de uma vez)
		Max = 20, -- teto de números ao mesmo tempo; o excedente é somado nos que já saem (o total não muda)
		Window = 1.5, -- s: destruições recentes que ainda podem receber o XP que acabou de chegar
		Wait = 0.3, -- s esperando a destruição chegar quando o XP chegou primeiro; depois disso, sem número
		Pending = 60, -- destruições guardadas (as mais antigas saem)
	}),
	-- outros ganhos (Gears, peças): ponto aleatório da faixa de CIMA da tela (fração da tela; abaixo da barra de XP, acima do
	-- tornado, longe dos painéis dos lados), sem cair em cima de outro número. O rótulo inteiro fica dentro da tela.
	Area = table.freeze({
		X0 = 0.22,
		X1 = 0.78,
		Y0 = 0.17,
		Y1 = 0.36,
		TextH = 36,
		TextHMobile = 30,
		Seconds = 1.7,
		Rise = 44, -- px que sobe enquanto some
		GapX = 10, -- px livres entre dois números (horizontal e vertical)
		GapY = 6,
		Margin = 8, -- px mínimos até a borda da tela
		Tries = 10,
		Max = 6,
		Merge = 0.5, -- s: ganhos seguidos do mesmo tipo viram um número só
	}),
})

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
	-- Scrap de uma construção (só na lição do Scrap): sai dela logo depois do XP
	Scrap = table.freeze({ Color = { 120, 235, 255 }, Delay = 0.25 }),
	-- dano dos seus ataques (skill, objeto e PULL): sobe da construção atingida; a que caiu mostra maior e em vermelho
	Hit = table.freeze({
		Color = { 255, 140, 40 },
		KillColor = { 255, 70, 50 },
		KillScale = 1.2,
		TextH = 34,
		TextHMobile = 27,
		Seconds = 1.1,
		Each = 3, -- atingiu mais que isso de uma vez: um número só, com a soma
		Merge = 0.7, -- s: golpes seguidos na mesma construção somam no mesmo número
		Max = 8,
	}),
	-- construção atingida que ficou de pé: pisca e treme (client/City/HitReact)
	React = table.freeze({
		Seconds = 0.25,
		Every = 0.5, -- s até a mesma reagir de novo
		Flash = 0.35, -- transparência do branco no começo
		Shake = 0.02, -- balanço = fração da altura, entre ShakeMin e ShakeMax studs
		ShakeMin = 0.25,
		ShakeMax = 1.2,
		Speed = 55,
		Max = 5,
		LowMax = 2, -- celular fraco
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

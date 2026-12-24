--!strict
-- Abertura de caixa em 3D (client/Ui/CrateScene, Logic/CrateOpening). Só as caixas com modelo em SkillAssets
-- ("DE_Crate_<Id>") usam; as outras seguem com a abertura antiga. Tempos em s, ângulos em graus, medidas em studs.
return table.freeze({
	Prefix = "DE_Crate_",
	Pop = 0.34, -- surge crescendo
	Land = 0.42, -- bate no chão
	DropFrom = 1,
	Turns = table.freeze({ -- giro para os lados: { tempo, ângulo }
		table.freeze({ 0, -190 }),
		table.freeze({ 0.42, 30 }),
		table.freeze({ 0.74, -34 }),
		table.freeze({ 1.06, 34 }),
		table.freeze({ 1.35, 16 }),
	}),
	Rattle = 1.35, -- começa a tremer, a luz vaza pela fresta
	Open = 1.75,
	LidAngle = 118,
	PrizeDelay = 0.05,
	Stagger = 0.13, -- entre os objetos do BUY 3
	Rise = 0.65,
	Labels = 2.35, -- nome e NEW! / STAR UP!
	End = 2.75, -- botões; o objeto segue girando
	AutoRate = 1.8, -- AUTO OPEN: a mesma cena mais rápida, para caber em WindConfig.AutoCrateSeconds
	SpinFast = 620, -- giro extra ao sair da caixa
	SpinIdle = 80, -- por segundo
	Camera = table.freeze({
		Fov = 30,
		Closed = table.freeze({ Focus = 2.7, Distance = 16.5, Pitch = 17 }),
		Opened = table.freeze({ Focus = 2.6, Distance = 21, Pitch = 25 }), -- mais do alto: a luz de dentro aparece
	}),
	Prize = table.freeze({
		From = 1.4,
		To = 5.6,
		Forward = 1.6,
		Size = table.freeze({ [1] = 4.1, [3] = 2.8 }),
		Apart = 3.4,
	}),
	-- mais de 3 objetos (BUY 10): fileira em cima da caixa e o resto dos dois lados dela
	Many = table.freeze({
		Stagger = 0.05,
		Late = 0.65, -- atrasa Labels e End: os últimos ainda estão subindo
		Opened = table.freeze({ Focus = 6, Distance = 25, Pitch = 17 }), -- mais longe, para caber tudo
		TopShare = 0.6, -- parte dos objetos na fileira de cima
		Top = 11,
		Side = 4.6,
		Size = 2.8,
		Pitch = 6.6, -- distância máxima entre colunas; em janela estreita encolhe
		Fill = 0.68, -- objeto / coluna, quando a coluna aperta
		Burst = 4, -- confete por objeto
	}),
	Rays = table.freeze({ Bars = 8, BarsLow = 5, Reach = 1.6, Spin = 16 }),
	Dust = table.freeze({ Count = 14, Low = 6, Size = 9 }),
	Reserve = 88, -- px embaixo para os botões
	ReserveOk = 106, -- botão único OK (mais alto) com a moldura do tutorial
	ReserveHide = 152, -- com o HIDE por cima do STOP
	Bites = table.freeze({}), -- a tampa morde: { tempo, ângulo }
	BiteTime = 0.34,
	Suck = false, -- true = no Rattle a luz é puxada para dentro da caixa antes de abrir
	Dark = 0, -- quanto o fundo escurece até abrir (0..1)
	Accent = false, -- segunda cor dos raios, do anel e do confete
	-- por caixa: o que muda em cima dos números acima
	Special = table.freeze({
		OP = table.freeze({ -- cai girando, morde 3 vezes, suga tudo e explode
			Pop = 0.5,
			Land = 0.62,
			DropFrom = 3,
			Turns = table.freeze({
				table.freeze({ 0, -560 }),
				table.freeze({ 0.66, 22 }),
				table.freeze({ 1.0, 22 }),
				table.freeze({ 1.22, -26 }),
				table.freeze({ 1.45, -26 }),
				table.freeze({ 1.68, 0 }),
				table.freeze({ 2.3, 0 }),
				table.freeze({ 2.9, 14 }),
			}),
			Bites = table.freeze({
				table.freeze({ 0.78, 24 }),
				table.freeze({ 1.26, 30 }),
				table.freeze({ 1.76, 46 }),
			}),
			Rattle = 2.2,
			Open = 3,
			Rise = 0.85,
			Labels = 3.75,
			End = 4.2,
			SpinFast = 900,
			Suck = true,
			Dark = 0.6,
			Accent = table.freeze({ 255, 200, 40 }),
			Dust = table.freeze({ Count = 26, Low = 10, Size = 12 }),
			Rays = table.freeze({ Bars = 11, BarsLow = 6, Reach = 1.9, Spin = 26 }),
		}),
	}),
})

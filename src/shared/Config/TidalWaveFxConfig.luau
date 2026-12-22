-- Visual da onda do Tidal Surge / Typhoon (client/City/TidalWaveFx). Só aparência: dano e trajeto em Config/SkillConfig.
-- A onda QUEBRA trocando de malha: 12 quadros (assets/blender/build_wave_break.py), de marola a lâmina de espuma.
-- Largura em X, altura em Y, frente em +Z. Todos os quadros usam a mesma origem (chão, meio da onda).

return table.freeze({
	Mesh = "M_WaveBreak%02d", -- MeshParts em ReplicatedStorage.Assets (assets/malhas.luau). Sem elas, o SkillFx usa o visual antigo (Look "Tide")
	-- Máximo de cada eixo nas sequências de 12 e 24 quadros. Os spans são por raio de dano.
	RefSize = table.freeze({ 22.45, 14.202, 36.431 }),
	BodySpan = table.freeze({ 1.56, 0.84, 1.16 }),
	-- quadro (1..12) em cada fração da duração; entre os pontos, interpola
	Timeline = table.freeze({
		table.freeze({ 0, 1 }),
		table.freeze({ 0.18, 3 }),
		table.freeze({ 0.45, 4.5 }),
		table.freeze({ 0.66, 7 }), -- o lábio bate no chão
		table.freeze({ 1, 10 }),
	}),
	ImpactFrame = 7,
	BreakOffsets = table.freeze({ 0.38, 0.19, 0, -0.2, -0.38 }),
	LowBreakOffsets = table.freeze({ 0.28, -0.28 }),
	BreakStepSeconds = 0.045,
	ImpactPuff = 8, -- por trecho da crista, não pela largura toda de uma vez
	LowImpactPuff = 5,
	FaceSeconds = 0.42,
	FaceRate = 38,
	LowFaceRate = 11,
	Frames = table.freeze({ -- tamanho e centro de cada quadro (studs do modelo, de Wave_Break.json)
		table.freeze({ Size = table.freeze({ 20.05, 5.885, 20.698 }), Center = table.freeze({ 0.025, 2.943, -2.851 }) }),
		table.freeze({
			Size = table.freeze({ 20.268, 10.487, 20.361 }),
			Center = table.freeze({ 0.025, 5.243, -3.05 }),
		}),
		table.freeze({
			Size = table.freeze({ 20.548, 13.481, 20.267 }),
			Center = table.freeze({ 0.056, 6.741, -3.081 }),
		}),
		table.freeze({
			Size = table.freeze({ 20.943, 14.048, 23.005 }),
			Center = table.freeze({ 0.144, 7.024, -1.516 }),
		}),
		table.freeze({
			Size = table.freeze({ 21.311, 14.186, 24.694 }),
			Center = table.freeze({ 0.219, 7.093, -0.367 }),
		}),
		table.freeze({
			Size = table.freeze({ 21.529, 13.744, 25.763 }),
			Center = table.freeze({ 0.219, 6.872, 0.461 }),
		}),
		table.freeze({
			Size = table.freeze({ 21.747, 12.673, 27.293 }),
			Center = table.freeze({ 0.219, 6.337, 1.552 }),
		}),
		table.freeze({
			Size = table.freeze({ 21.918, 11.019, 29.428 }),
			Center = table.freeze({ 0.195, 5.509, 2.978 }),
		}),
		table.freeze({ Size = table.freeze({ 22.019, 9.049, 31.419 }), Center = table.freeze({ 0.137, 4.524, 3.788 }) }),
		table.freeze({ Size = table.freeze({ 22.12, 5.798, 33.561 }), Center = table.freeze({ 0.078, 2.899, 4.525 }) }),
		table.freeze({ Size = table.freeze({ 22.232, 3.174, 35.215 }), Center = table.freeze({ 0.025, 1.587, 4.828 }) }),
		table.freeze({ Size = table.freeze({ 22.45, 1.237, 36.431 }), Center = table.freeze({ 0.025, 0.619, 5.015 }) }),
	}),
	StartScale = 0.2, -- nasce com esta fração do tamanho
	FoamSeconds = 0.43,
	BackwashSeconds = 0.34,
	BackwashDistance = 0.28,
	WakeSeconds = 0.43,
	WakeCadence = 0.085,
	LowWakeCadence = 0.15,
	SplashLobes = 8,
	LowSplashLobes = 4,
	SplashDroplets = 16,
	LowSplashDroplets = 4,
	DebrisCount = 9,
	LowDebrisCount = 3,
	ArrivalDrain = 0.24,
	ArrivalHold = 0.075, -- cobre o intervalo entre o último frame e o evento visual do servidor
	-- 20/12: recuo da água antes da onda subir + spray de névoa na crista + nuvem no impacto (estudo de vídeos reais de onda)
	DrawSeconds = 0.3, -- a água à frente afunda/recua por este tempo antes da onda crescer
	TroughColor = table.freeze({ 18, 96, 128 }),
	TroughAlpha = 0.5, -- opacidade máxima da faixa de água recuada
	SprayRate = 68, -- partículas/s de névoa soltas pela crista (x tamanho da onda)
	LowSprayRate = 22,
	SprayFold = 1.6, -- a crista solta mais névoa quando cai (x 1 + fold)
	SplashPuff = 56, -- partículas da nuvem de spray no impacto
	LowSplashPuff = 16,
	FoamColor = table.freeze({ 170, 245, 238 }),
	ShallowColor = table.freeze({ 36, 178, 174 }),
	RiseSeconds = 0.35, -- tempo até o tamanho cheio (a viagem nominal dura 1,375 s)
	SinkSeconds = 0.40, -- só a quebra visual no último quarto do percurso
	Bob = 0.03, -- balanço vertical (fração da altura); 0 com movimento reduzido
})

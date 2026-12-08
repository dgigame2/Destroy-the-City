--!strict
-- O jogador é um tornado. Números do crescimento (fórmulas em Logic/Tornado, testadas no Lune).
-- Calibragem do ritmo: `lune run xprate` (Garden Village).
--   Nível 1: raio 6, 30 de dano/s. Vida das construções: MatchConfig.Resistance (~5 s na forma em que abrem).
-- Nível máximo: MaxLevels[rebirths + 1]; cada rebirth libera exatamente uma forma nova, no 1º nível novo
-- (15, 19, 23, 27). Decidido em 26/11 (antes 15/17/20/24/29: o 1º rebirth não trazia forma nova).
-- Subir de nível é na mão: a barra enche, o XP continua juntando e o jogador aperta EVOLVE (R), que sobe todos os níveis pagos.

return table.freeze({
	MaxLevels = table.freeze({ 14, 18, 22, 26, 29 }), -- por quantidade de rebirths (0 a 4)
	Tick = 0.2, -- segundos entre cada checagem de contato (servidor)
	MaxTargets = 24, -- construções atingidas por tick, no máximo

	-- XP da barra de cada nível (28/11, mapa 2x). Calibrada com o bot (`lune run xprate`): cada nível novo de um
	-- ciclo leva 2/3/4/5 min (1 rebirth), 4/5/6/7 (2), 6/7/8/9 (3) e 8/9/10 (4); ciclo 0 de 0,3 a 1,2 min; cada barra
	-- >= 8% acima da anterior. Bot solo: ~136 min no total (a tabela de 26/11 dava 90 min no mapa 2x).
	-- 04/12: barras 15-29 recalibradas para as mesmas metas no mapa com os prédios em mesh (o bot dava 257 min,
	-- com paredes de 24 min no L22 e no L23). Barras 1-14 iguais.
	-- Conta: minutos da barra x XP/min do nível x bônus do ciclo em que o nível estreia.
	Xp = table.freeze({
		-- sem rebirth (1 a 14)
		40,
		44,
		64,
		130,
		170,
		250,
		340,
		370,
		450,
		640,
		700,
		2100,
		2300,
		3400,
		-- 1 rebirth (15 a 18): Hurricane no 15
		27000,
		51000,
		85000,
		120000,
		-- 2 rebirths (19 a 22): Typhoon no 19
		440000,
		490000,
		660000,
		720000,
		-- 3 rebirths (23 a 26): Firenado no 23
		1850000,
		6600000,
		7200000,
		7800000,
		-- 4 rebirths (27 a 29): Void Storm no 27
		43000000,
		63000000,
		69000000,
	}),

	-- EVOLVE: segundos da animação e da proteção. FormSeconds = virou outra forma (o tornado para).
	-- Durante a animação não leva nem dá dano em jogadores; continua destruindo a cidade.
	Evolve = table.freeze({
		Seconds = 0.6,
		FormSeconds = 1.2,
		ChangeAt = 0.75, -- fração da animação em que a forma nova aparece
		SpinBoost = 3,
		WindStart = 2, -- o vento vem de fora (múltiplos do raio) e fecha no tornado
		Flash = 0.5, -- segundos do clarão (forma nova e rebirth)
	}),

	-- Crescimento por nível (L-1 vezes o passo)
	Radius = table.freeze({ Base = 6, Step = 1.6 }), -- studs
	Dps = table.freeze({ Base = 30, Growth = 1.25 }), -- dano por segundo
	WalkSpeed = table.freeze({ Base = 22.4, Step = 1.12 }), -- +40% em 07/12 (antes 16 e 0.8)
	RootToGround = 3, -- studs entre a raiz do personagem e o pé do funil

	Camera = table.freeze({
		Padding = 1.08,
		MinMaxDistance = 160,
		MaxDistanceScale = 1.35,
		TransitionSeconds = 0.55,
		ShiftLockShift = 0.35, -- shift lock: sobe o foco isso x raio externo (tornado desce, mira fica à frente)
		ShiftLockPitchShift = 1, -- soma isso x seno da inclinação (olhando de cima precisa subir mais)
		ShiftLockSharpness = 12, -- rapidez da entrada/saída desse ajuste
	}),

	Visual = table.freeze({
		StormTint = table.freeze({ 23, 25, 33 }),
		SmokeTint = 0.76,
		CloudTint = 0.87,
		SmokeTransparency = 0.08,
		CloudTransparency = 0.12,
		BandEdgeTransparency = 0.16,
		BandCenterTransparency = 0.04,
		SmokeLightInfluence = 0.28,
		BandWidthAtBase = 0.4,
		BandWidthAtTop = 1.3,
		BandSegments = 12, -- escala com o tier de qualidade
		BandCurve = 0.15,
		ContourWidthScale = 0.45,
		ContourEdgeTransparency = 0.65,
		ContourCenterTransparency = 0.27,
		OrbitRadiusScale = 0.52,
		SmokeWidthScale = 1.7,
		CoreWidthScale = 1.56,
		CoreTransparency = 0.11,
		CoreEdgeTransparency = 0.38,
		CameraClearEnter = 1.25,
		CameraClearExit = 1.5,
		CameraClearTransparency = 0.86,
	}),

	RebirthFx = table.freeze({
		Colors = table.freeze({
			table.freeze({ From = 1, Color = table.freeze({ 78, 241, 128 }) }),
			table.freeze({ From = 2, Color = table.freeze({ 28, 150, 255 }) }),
			table.freeze({ From = 3, Color = table.freeze({ 174, 78, 255 }) }),
			table.freeze({ From = 4, Color = table.freeze({ 255, 195, 40 }) }),
		}),
		Heights = table.freeze({ 0.12, 0.30, 0.48, 0.67, 0.85 }),
		Arc = math.rad(175),
		Stagger = math.rad(92),
		Rise = 0.085,
		Width = 0.021, -- fraction of funnel height
		TipWidth = 0.16,
		BaseRadius = 0.15,
		Clearance = 1.10,
		Segments = 10,
		Spin = 1.7, -- radians per second
	}),

	BurstWind = table.freeze({
		Seconds = 0.32,
		Bands = 2,
		Segments = 8,
		Arc = 1.35, -- radianos por fita
		Sweep = 4.8, -- radianos percorridos durante a rajada
		RadiusStart = 0.55,
		RadiusEnd = 1.28,
		HeightStart = 0.12,
		HeightEnd = 0.54,
		AimDrift = 0.42,
		Width = 0.30,
		TailWidth = 0.32,
		EdgeColor = table.freeze({ 65, 104, 148 }),
		CenterColor = table.freeze({ 223, 247, 255 }),
	}),

	-- Rebirth: volta ao nível 1; cada um multiplica o XP por XpFactor (3x, 9x, 27x, 81x), dá +10% de dano
	-- e aumenta o nível máximo. x3 (26/11, antes x2): refazer os níveis antigos leva ~1/3 do tempo deles.
	Rebirth = table.freeze({ XpFactor = 3, DamageBonus = 0.1 }),

	-- Medidas da forma visual em múltiplos do raio. Spin em voltas/s, Twist em radianos.
	-- Height calibrado para o tamanho visto (altura x largura do modelo) subir ~1,4x a cada forma, sem saltos.
	Forms = table.freeze({
		table.freeze({
			From = 1,
			Name = "Breeze",
			Color = { 135, 190, 220 },
			Height = 1.55,
			Base = 0.12,
			Top = 0.55,
			Bend = 0.22,
			Crown = 0,
			Density = 0.52,
			Spin = 1.1,
			Twist = 2.1,
			Bands = 2,
		}),
		table.freeze({
			From = 4,
			Name = "Dust Devil",
			Color = { 204, 147, 89 },
			Height = 1.62,
			Base = 0.23,
			Top = 0.48,
			Bend = 0.18,
			Crown = 0.65,
			Density = 0.72,
			Spin = 1.8,
			Twist = 3.45,
			Bands = 2,
		}),
		table.freeze({
			From = 8,
			Name = "Tornado",
			Color = { 117, 139, 165 },
			Height = 1.77,
			Base = 0.18,
			Top = 0.96,
			Bend = 0.08,
			Crown = 1.8,
			Density = 0.88,
			Spin = 1.5,
			Twist = 2.85,
			Bands = 3,
		}),
		table.freeze({
			From = 12,
			Name = "Supertornado",
			Color = { 105, 111, 155 },
			Height = 1.62,
			Base = 0.5,
			Top = 0.84,
			Bend = 0.08,
			Crown = 1.65,
			Density = 0.96,
			Spin = 1.3,
			Twist = 2.45,
			Bands = 3,
		}),
		table.freeze({
			From = 15,
			Name = "Hurricane",
			Color = { 65, 97, 170 },
			Height = 1.58,
			Base = 0.42,
			Top = 1,
			Bend = 0,
			Crown = 2.2,
			Density = 1,
			Spin = 1.1,
			Twist = 2.95,
			Bands = 3,
		}),
		table.freeze({
			From = 19,
			Name = "Typhoon",
			Color = { 64, 202, 213 },
			Height = 1.97,
			Base = 0.26,
			Top = 0.95,
			Bend = 0.18,
			Crown = 1.65,
			Density = 0.94,
			Spin = 1.65,
			Twist = 3.15,
			Bands = 3,
		}),
		table.freeze({
			From = 23,
			Name = "Firenado",
			Color = { 247, 114, 39 },
			Height = 2.14,
			Base = 0.36,
			Top = 0.67,
			Bend = 0.14,
			Crown = 1,
			Density = 0.85,
			Spin = 1.95,
			Twist = 3.75,
			Bands = 3,
		}),
		table.freeze({
			From = 27,
			Name = "Void Storm",
			Color = { 144, 74, 207 },
			Height = 2.6,
			Base = 0.62,
			Top = 1,
			Bend = 0.05,
			Crown = 2.2,
			Density = 1,
			Spin = 1.25,
			Twist = 3.2,
			Bands = 3,
		}),
	}),
})

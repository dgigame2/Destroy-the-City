--!strict
-- O jogador é um tornado. Números do crescimento (fórmulas em Logic/Tornado, testadas no Lune).
-- Calibragem do ritmo: `lune run xprate` (Garden Village).
--   Nível 1: raio 6, 30 de dano/s. Vida das construções: MatchConfig.Resistance (~5 s na forma em que abrem).
-- Nível máximo: MaxLevels[rebirths + 1] = 14 + rebirths (04/12: cada rebirth libera só +1 nível, antes +4 e x3 de XP).
-- Cada nível novo tem uma forma nova (15 Hurricane, 16 Typhoon, 17 Firenado, 18 Void Storm, 19 Ash Twister, 20 Maelstrom, 21 Reefbreaker, 22 Twin Vortex, 23 Obsidian Fang, 24 Magma Titan); depois disso o Magma Titan
-- se repete até a gente fazer mais formas (é só somar entradas em Forms com From = 25, 26...).
-- Subir de nível é na mão: a barra enche, o XP continua juntando e o jogador aperta EVOLVE (R), que sobe todos os níveis pagos.

return table.freeze({
	MaxLevels = table.freeze({ 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24 }), -- por quantidade de rebirths (0 a 10)
	Tick = 0.2, -- segundos entre cada checagem de contato (servidor)
	MaxTargets = 24, -- construções atingidas por tick, no máximo

	-- XP da barra de cada nível (28/11, mapa 2x). Calibrada com o bot (`lune run xprate`): ciclo 0 de 0,3 a 1,2 min por nível.
	-- 04/12: um nível novo por rebirth. A barra do nível 14+N leva 5 min no ciclo N em que estreia,
	-- depois encolhe em 1,6x a cada rebirth (ciclo de ~13 min, igual do 1º ao 10º rebirth); cada barra >= 8% acima da anterior.
	-- Conta: minutos da barra x XP/min do nível (bot, no ciclo em que estreia) x bônus do ciclo (1,6^N). Barras 1-14 iguais.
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
		-- 1 rebirth a mais por nível (15 a 24); a barra do nível 14+N é a do ciclo N
		36000,
		76000,
		160000,
		540000, -- 12/12: dobrado (era 270000): último nível do 4º rebirth
		930000, -- 16/12: dobrado e depois reduzido (era 560000, 1120000 dobrado): último nível do 5º rebirth
		990000,
		1200000,
		2400000,
		15000000,
		22000000,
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

	-- Rebirth: volta ao nível 1; cada um multiplica o XP por XpFactor (1,6x, 2,6x, 4,1x... 110x no 10º), dá +10% de dano
	-- e sobe o nível máximo em 1. 04/12: x1,6 (antes x3, que passava de 59000x em 10 rebirths): refazer os níveis
	-- antigos leva 1/1,6 do tempo a cada rebirth. Velocidade permanente: +WalkSpeedStep por rebirth, até +WalkSpeedMax
	-- (nos 4 primeiros). O rebirth não dá mais Object Crate (WindConfig.RebirthCrates = 0).
	Friend = table.freeze({ XpPerFriend = 0.1, MaxFriends = 5 }), -- +10% de XP por amigo no servidor, até +50%
	-- XpBonus = multiplicador fixo por quantidade de rebirths (16/12: do 5º em diante menor que 1,6^N, que dava 10/17/27/43/69/110);
	-- sem entrada = XpFactor ^ rebirths. Nada disso é salvo: só os rebirths vão no save.
	Rebirth = table.freeze({
		XpFactor = 1.6,
		XpBonus = table.freeze({ [5] = 8.2, [6] = 11.2, [7] = 17.2, [8] = 22.7, [9] = 29.7, [10] = 49.7 }),
		DamageBonus = 0.1,
		WalkSpeedStep = 0.5,
		WalkSpeedMax = 2,
	}),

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
			From = 16,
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
			From = 17,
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
			From = 18,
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
		table.freeze({
			From = 19,
			Name = "Ash Twister",
			Color = { 142, 145, 148 },
			Height = 2.75,
			Base = 0.55,
			Top = 1,
			Bend = 0.12,
			Crown = 2.2,
			Density = 1,
			Spin = 1.1,
			Twist = 3,
			Bands = 3,
		}),
		table.freeze({
			From = 20,
			Name = "Maelstrom",
			Color = { 47, 123, 184 },
			Height = 2.9,
			Base = 0.6,
			Top = 1.1,
			Bend = 0.1,
			Crown = 2.4,
			Density = 1,
			Spin = 1,
			Twist = 3,
			Bands = 3,
		}),
		table.freeze({
			From = 21,
			Name = "Reefbreaker",
			Color = { 42, 163, 138 },
			Height = 2.8,
			Base = 0.55,
			Top = 1.1,
			Bend = 0.1,
			Crown = 2.4,
			Density = 1,
			Spin = 1,
			Twist = 3,
			Bands = 3,
		}),
		table.freeze({
			From = 22,
			Name = "Twin Vortex",
			Color = { 118, 138, 164 },
			Height = 2.8,
			Base = 0.55,
			Top = 1.1,
			Bend = 0.1,
			Crown = 2.4,
			Density = 1,
			Spin = 1.1,
			Twist = 3,
			Bands = 3,
		}),
		table.freeze({
			From = 23,
			Name = "Obsidian Fang",
			Color = { 110, 50, 170 },
			Height = 2.8,
			Base = 0.55,
			Top = 1.1,
			Bend = 0.1,
			Crown = 2.4,
			Density = 1,
			Spin = 1.2,
			Twist = 3,
			Bands = 3,
		}),
		table.freeze({
			From = 24,
			Name = "Magma Titan",
			Color = { 200, 40, 20 },
			Height = 2.8,
			Base = 0.55,
			Top = 1.5,
			Bend = 0.1,
			Crown = 2.4,
			Density = 1,
			Spin = 1.1,
			Twist = 3,
			Bands = 3,
		}),
	}),
})

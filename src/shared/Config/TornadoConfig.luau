--!strict
-- O jogador é um tornado. Números do crescimento (fórmulas em Logic/Tornado, testadas no Lune).
-- Calibragem do ritmo: `lune run xprate` (Garden Village).
--   Nível 1: raio 6, 30 de dano/s. Vida das construções: MatchConfig.Resistance (~5 s na forma em que abrem).
-- Nível máximo: MaxLevels[rebirths + 1] = 14 + rebirths (04/12: cada rebirth libera só +1 nível, antes +4 e x3 de XP).
-- Cada nível novo tem uma forma nova (15 Hurricane, 16 Typhoon, 17 Ash Twister, 18 Firenado, 19 Reefbreaker, 20 Maelstrom, 21 Twin Vortex, 22 Void Storm, 23 Obsidian Fang, 24 Magma Titan); depois disso o Magma Titan
-- se repete até a gente fazer mais formas (é só somar entradas em Forms com From = 25, 26...).
-- Subir de nível é na mão: a barra enche, o XP continua juntando e o jogador aperta EVOLVE (R), que sobe todos os níveis pagos.

return table.freeze({
	MaxLevels = table.freeze({ 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24 }), -- por quantidade de rebirths (0 a 10)
	-- Níveis infinitos: quem tem o último teto (24, 10 rebirths) continua além dele. A barra do nível L > 24 é a do 24
	-- x XpFactor^(L-24); raio e velocidade passam a crescer devagar e param no Max (mapa e câmera). Forma = a do 24.
	-- MaxLevel é a trava de segurança dos números (barra do 100 ~3,6e31, nada vira inf).
	Infinite = table.freeze({
		MaxLevel = 100,
		XpFactor = 2,
		Radius = table.freeze({ Growth = 0.03, Max = 90 }), -- L24 = 56; chega no teto perto do L40
		WalkSpeed = table.freeze({ Growth = 0.01, Max = 80 }), -- L24 = 60; sem o perk de rebirth (+2)
	}),
	Tick = 0.2, -- segundos entre cada checagem de contato (servidor)
	MaxTargets = 24, -- construções atingidas por tick, no máximo

	-- L1-15 mantêm o começo e o primeiro retorno. L16+ pesa mais no fim de cada ciclo.
	-- Calibrado no Garden Village Normal com lune run xprate; o ganho de XP do rebirth acelera a volta.
	Xp = table.freeze({
		-- sem rebirth (1 a 14)
		26, -- 1 a 4: ~1:30 até o nível 5 (28/12; eram 49, 54, 78 e 158, e quem joga de verdade leva ~3x o simulador)
		29,
		36,
		62,
		207,
		304,
		414,
		450,
		548,
		779,
		852,
		2560,
		2800,
		4761,
		-- 1 rebirth a mais por nível (15 a 24); a barra do nível 14+N é a do ciclo N
		96830,
		386400,
		1106300,
		2944000,
		8613500,
		19895000,
		46805000,
		133400000,
		296700000,
		548550000,
	}),

	-- 21/12: barras ~x1,22 (1-14) e ~x1,7-2,3 (15-24) para os ciclos de rebirth durarem 6:00 + 1:45 cada (.lune/rebirthtime).
	-- 26/12: barras 14-24 (a do nível do rebirth de cada ciclo) +15%.
	-- Barras de REFERÊNCIA das orbs: o XP da orb é Share x esta barra (a de antes de 21/12), então subir Xp não
	-- aumenta o XP de cada orb. Só o OrbService usa.
	OrbBar = table.freeze({
		21, -- 1 a 4 acompanham o corte das barras de 28/12
		24,
		30,
		51,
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
		36000,
		160000,
		540000,
		1500000,
		4100000,
		9400000,
		21000000,
		60000000,
		125000000,
		231000000,
	}),

	-- EVOLVE: segundos da animação (a proteção é PvpConfig.Shield.Evolve). FormSeconds = virou outra forma. O tornado não para.
	-- Durante a animação não leva nem dá dano em jogadores; continua destruindo a cidade.
	Evolve = table.freeze({
		Seconds = 0.6,
		FormSeconds = 1.2,
		AutoSeconds = 1.5, -- barra cheia até evoluir sozinho (Settings: AUTO EVOLVE; botão e tecla R valem antes)
		-- passe FAST EVOLVE: sem espera, animação x Scale, brilho próprio
		Fast = table.freeze({ Scale = 0.5, Glow = table.freeze({ 90, 240, 255 }) }),
		ChangeAt = 0.75, -- fração da animação em que a forma nova aparece
		SpinBoost = 3,
		WindStart = 2, -- o vento vem de fora (múltiplos do raio) e fecha no tornado
		Flash = 0.5, -- segundos do clarão (forma nova e rebirth)
	}),

	-- Crescimento por nível (L-1 vezes o passo)
	Radius = table.freeze({ Base = 6, Growth = 0.102 }), -- studs; +10,2% por nível sobre o anterior (17/12; antes +1,6 fixo: L24 42,8 -> 56)
	Dps = table.freeze({ Base = 30, Growth = 1.25 }), -- dano por segundo
	WalkSpeed = table.freeze({ Base = 22.4, Growth = 0.044 }), -- +4,4% por nível sobre o anterior (17/12; antes +1,12 fixo: L24 48,2 -> 60,3)
	-- 25/12: pessoas e orbs crescem de leve com o SEU tornado (só visual). PerSecond baixo: a volta no rebirth mal se nota.
	WorldScale = table.freeze({ Min = 0.85, Max = 1.3, Step = 0.02, PerSecond = 0.04 }),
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

	-- Construção entre a câmera e o tornado (ou com a câmera dentro) fica transparente (client/City/OcclusionFade)
	Occlusion = table.freeze({
		Transparency = 0.85,
		Interval = 0.05, -- segundos entre checagens
		FadeSeconds = 0.15,
		Margin = 4, -- câmera a menos disto (studs) de uma construção: ela some
		LowSample = 0.45, -- alturas do funil testadas (fração da altura): meio e topo
		HighSample = 0.75,
		SideSpread = 1, -- x raio: pontos laterais na altura de cima
		MinHits = 2, -- de 4 pontos tapados para considerar que cobre o tornado
		ExitMargin = 1, -- folga para voltar (senão pisca na borda); maior prende o prédio sumido de longe (câmera alta)
		EndTrim = 0.8, -- x raio do tornado: ignora o que está colado nele ou atrás
		MinHeight = 8, -- coisas baixas (banco, arbusto) não somem
		Cell = 64, -- célula da grade de busca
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

	-- Rebirth: volta ao nível ReturnLevels[rebirths] (28/12; antes 1; o último vale para os seguintes); cada um multiplica o XP por XpFactor (1,6x, 2,6x, 4,1x... 110x no 10º), dá +10% de dano
	-- e sobe o nível máximo em 1. 04/12: x1,6 (antes x3, que passava de 59000x em 10 rebirths): refazer os níveis
	-- antigos leva 1/1,6 do tempo a cada rebirth. Velocidade permanente: +WalkSpeedStep por rebirth, até +WalkSpeedMax
	-- (nos 4 primeiros). Caixas grátis: WindConfig.RebirthCrates.
	Friend = table.freeze({ XpPerFriend = 0.1, MaxFriends = 5 }), -- +10% de XP por amigo no servidor, até +50%
	Rebirth = table.freeze({
		XpFactor = 1.6,
		DamageBonus = 0.1,
		WalkSpeedStep = 0.5,
		WalkSpeedMax = 2,
		ReturnLevels = table.freeze({ 4, 4, 8, 8, 12, 12, 15 }),
	}),

	-- Medidas da forma visual em múltiplos do raio. Spin em voltas/s, Twist em radianos.
	-- Height/Base/Top/Bend/Crown são do NÍVEL (porte). Shape = modelo cuja largura vista a forma mantém (24/12).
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
			Name = "Ash Twister",
			Shape = "Firenado",
			Color = { 142, 145, 148 },
			Height = 2.14,
			Base = 0.36,
			Top = 0.67,
			Bend = 0.14,
			Crown = 1,
			Density = 1,
			Spin = 1.1,
			Twist = 3,
			Bands = 3,
		}),
		table.freeze({
			From = 18,
			Name = "Firenado",
			Shape = "Void Storm",
			Color = { 247, 114, 39 },
			Height = 2.6,
			Base = 0.62,
			Top = 1,
			Bend = 0.05,
			Crown = 2.2,
			Density = 0.85,
			Spin = 1.95,
			Twist = 3.75,
			Bands = 3,
		}),
		table.freeze({
			From = 19,
			Name = "Reefbreaker",
			Shape = "Ash Twister",
			Color = { 42, 163, 138 },
			Height = 2.75,
			Base = 0.55,
			Top = 1,
			Bend = 0.12,
			Crown = 2.2,
			Density = 1,
			Spin = 1,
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
			Name = "Twin Vortex",
			Shape = "Reefbreaker",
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
			From = 22,
			Name = "Void Storm",
			Shape = "Twin Vortex",
			Color = { 144, 74, 207 },
			Height = 2.8,
			Base = 0.55,
			Top = 1.1,
			Bend = 0.1,
			Crown = 2.4,
			Density = 1,
			Spin = 1.25,
			Twist = 3.2,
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

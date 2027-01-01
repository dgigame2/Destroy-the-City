--!strict
-- PvP entre tornados. Fórmulas em Logic/Pvp (testadas no Lune); servidor em server/Match/PvpService.
-- Vida = Hp.Base * Hp.Growth^(nível-1): nível 1 = 100, nível 16 = ~1.540.

return table.freeze({
	Hp = table.freeze({ Base = 100, Growth = 1.2 }),

	-- PULL (clique / botão no celular; antes BLAST): círculo em volta do tornado inteiro (28/12; antes era um cone).
	-- Segurando: puxa e dá um pouco de dano o tempo todo (Pull.Hold). Ao soltar (ou num toque): puxão e explosão pequena.
	Burst = table.freeze({
		Cooldown = 0.6, -- segundos (conferido no servidor)
		-- 29/12: 65% do alcance antigo (era 2.4 e 9.6 na cidade). Um círculo só: o desenhado é o que pega cidade e tornados
		Reach = 1.56, -- alcance = raio do tornado x isto + ReachExtra
		ReachExtra = 6.24,
		HpShare = 0.12, -- dano em tornados = 12% da vida máxima de QUEM ataca (igual contra igual: ~9 rajadas)
		CitySeconds = 0.6, -- dano em construções = este tanto de segundos do dano passivo
	}),
	-- Golpe de um objeto equipado que pega outro tornado (jogador ou bot), 30/12: metade de um PULL, no máximo um a cada
	-- Every segundos na mesma vítima, com qualquer quantidade de objetos e estrelas. Mesmas travas do PULL.
	ObjectHit = table.freeze({ HpShare = 0.06, Every = 1 }),
	-- Segurar carrega (hora do servidor): até TapSeconds conta como toque; em MaxHold o círculo está cheio (alcance x HoldReach).
	-- Segurar NÃO pode render mais dano por segundo que tocar sem parar (teste em Pvp.spec): a vantagem é alcance e puxão.
	-- Puxão em tornado (PvP): só iguais ou menores, no máximo PlayerStuds por vez, e quem foi puxado fica
	-- ImmuneSeconds sem poder ser puxado de novo (ainda leva dano). Explosão sai PullSeconds depois do puxão.
	Pull = table.freeze({
		TapSeconds = 0.15,
		MaxHold = 1.0,
		HoldReach = 1.5,
		HoldSpeed = 0.6, -- velocidade de andar enquanto segura
		SlowAfter = 0.3, -- só fica lento depois de segurar este tanto (segundos); toque/clique rápido não desacelera
		PullSeconds = 0.2,
		PlayerStuds = 4,
		ImmuneSeconds = 1.5,
		Orbs = 4, -- orbs puxadas ao soltar, no máximo (dão o XP de sempre: sem teto o PULL viraria aspirador)
		-- Enquanto segura, a cada tique do servidor (TornadoConfig.Tick)
		Hold = table.freeze({
			Seconds = 4, -- segurou isto tudo: solta sozinho
			HpShare = 0.05, -- dano em tornados por SEGUNDO (parte da vida máxima de quem ataca)
			City = 0.4, -- dano em construções por segundo = este tanto do dano passivo
			ImmuneSeconds = 0.5, -- puxões curtos em outro tornado, com esta pausa: dá para tentar fugir
			Orbs = 1, -- orbs por tique
			Debris = 0.35, -- segundos entre uma leva de destroços e outra (só desenho)
		}),
		MaxCharging = 4.5, -- rede de segurança: soltar nunca chegou (cliente travado/exploit), o servidor solta
	}),
	-- Círculo no chão enquanto segura o PULL: é a área que o servidor usa. Rival = cor do disco dos outros.
	-- Cores em RGB.
	-- Desenho do alcance no chão, igual em todos os ataques (client/City/AreaFill + SkillRangeOutline)
	AreaLook = table.freeze({
		Slices = 40, -- fatias do círculo inteiro
		LowSlices = 24, -- celular fraco
		-- opacidade do meio (0) até a borda (1)
		Fill = table.freeze({
			table.freeze({ 0, 0 }),
			table.freeze({ 0.4, 0.03 }),
			table.freeze({ 0.8, 0.13 }),
			table.freeze({ 1, 0.36 }),
		}),
		Bold = 1.15, -- espessura da borda (x a linha normal)
		FadeIn = 0.14, -- segundos para aparecer
	}),
	PullArea = table.freeze({
		Color = table.freeze({ 120, 230, 255 }),
		Rival = table.freeze({ 255, 90, 90 }),
		Opacity = 0.95,
		Inflow = 0.55, -- segundos de cada onda que corre da borda até o tornado
		Fade = 0.35, -- segundos para sumir depois de soltar
	}),
	-- Skill do objeto (G): círculo em cada ponto onde ele bate, até o golpe. Raio = PerRadius x raio do tornado, no
	-- mínimo Min (o tamanho da explosão do carro)
	ObjectArea = table.freeze({
		Color = table.freeze({ 255, 42, 18 }),
		PerRadius = 1.1,
		Min = 7,
		Slices = 16,
		Fade = 0.2,
		Wait = 1, -- segundos que o aviso do servidor tem para chegar depois do G
	}),
	-- Destroços: de cada construção no círculo sai até PerTarget pedaços que voam para o tornado (client/City/WreckPresenter)
	PullDebris = table.freeze({ Targets = 8, PerTarget = 2, Seconds = 0.6, Size = 0.14, Hold = 1 }),
	-- Celular: tocar na tela (fora de botões/analógico) = PULL. Toque que se mexe mais que SlopPx ou dura mais que
	-- TapSeconds sem soltar não é tap: se ficou parado vira segurar (carga), se mexeu é câmera e é ignorado.
	TouchTap = table.freeze({ SlopPx = 12, TapSeconds = 0.25 }),

	-- Animação do PULL (client/City/PullFx; poses em Logic/PullPose). Malhas de SkillAssets/PullFx, geradas em
	-- assets/blender/PullFx (pull_core.py tem estes mesmos números). Só desenho: nada aqui muda alcance ou dano.
	-- Tamanhos em x raio do tornado; H0/H1/H das fitas e ondas em x altura da forma (raio x Forms.Height); H dos anéis
	-- em x raio. Tempos em segundos. Curvas = {tempo, valor}. Angle 0 = direção do ataque. Nada encosta no chão.
	-- Qualidade (Particles x Effects) corta do fim das listas até o mínimo; a primeira onda de choque aparece sempre.
	PullFx = table.freeze({
		Grow = 1.1, -- o desenho um pouco maior que o corpo do tornado
		ReleaseMinCharge = 0.1, -- carga mínima para a animação de soltar (abaixo disso = toque)
		ReleaseFade = 0.06, -- ao soltar, os anéis da carga somem neste tempo
		SecondWaveScale = 0.6, -- qualidade abaixo disto fica só com a primeira onda
		Glow = 1, -- emissivo das malhas
		FlashGlow = 0.35, -- brilho a mais no clarão
		-- Size/Center da malha com escala 1 (o pivô é o eixo do tornado, não o centro da malha)
		Pieces = table.freeze({
			WindRibbon_Short = { Size = { 0.9615, 0.0812, 0.4909 }, Center = { 0.5193, 0, -0.2454 } },
			WindRibbon_Long = { Size = { 1.3027, 0.1113, 0.6053 }, Center = { 0.3487, 0, -0.3026 } },
			ChargeSpiral = { Size = { 1.7038, 0.16, 1.3362 }, Center = { 0.1481, 0.08, -0.1949 } },
			ReleaseSpiral = { Size = { 1.8699, 1, 1.74 }, Center = { 0.065, 0.5, -0.0773 } },
			ShockWave = { Size = { 2, 0.42, 2 }, Center = { 0, 0, -0.0168 } },
			ShockWave_Threads = { Size = { 1.8448, 0.3624, 2.009 }, Center = { 0.1084, 0.0188, -0.0295 } },
		}),
		Pitch = table.freeze({ WindRibbon_Short = 0.55, WindRibbon_Long = 0.38 }), -- abertura da espiral de cada malha
		Suction = table.freeze({
			Power = 1.9,
			Alpha = table.freeze({ { 0, 0 }, { 0.02, 0.8 }, { 0.06, 1 }, { 0.17, 1 }, { 0.2, 0.7 }, { 0.225, 0 } }),
		}),
		Tap = table.freeze({
			Fat = 1.1,
			Min = 4,
			Ribbons = table.freeze({
				{
					Mesh = "WindRibbon_Long",
					Angle = -50,
					R0 = 1.4,
					R1 = 0.62,
					H0 = 0.5,
					H1 = 0.6,
					Tilt = 8,
					Extra = 20,
					Delay = 0,
				},
				{
					Mesh = "WindRibbon_Long",
					Angle = 40,
					R0 = 1.3,
					R1 = 0.5,
					H0 = 0.36,
					H1 = 0.48,
					Tilt = -6,
					Extra = 30,
					Delay = 0,
				},
				{
					Mesh = "WindRibbon_Long",
					Angle = 165,
					R0 = 1.12,
					R1 = 0.58,
					H0 = 0.62,
					H1 = 0.68,
					Tilt = 9,
					Extra = 10,
					Delay = 0.008,
				},
				{
					Mesh = "WindRibbon_Long",
					Angle = 95,
					R0 = 1.15,
					R1 = 0.42,
					H0 = 0.24,
					H1 = 0.38,
					Tilt = 5,
					Extra = 30,
					Delay = 0.012,
				},
				{
					Mesh = "WindRibbon_Short",
					Angle = 5,
					R0 = 1.5,
					R1 = 0.66,
					H0 = 0.7,
					H1 = 0.72,
					Tilt = 10,
					Extra = 0,
					Delay = 0.005,
				},
				{
					Mesh = "WindRibbon_Short",
					Angle = -100,
					R0 = 1.12,
					R1 = 0.46,
					H0 = 0.34,
					H1 = 0.5,
					Tilt = -5,
					Extra = 20,
					Delay = 0.016,
				},
				{
					Mesh = "WindRibbon_Short",
					Angle = -30,
					R0 = 1.45,
					R1 = 0.5,
					H0 = 0.32,
					H1 = 0.44,
					Tilt = 4,
					Extra = 0,
					Delay = 0.016,
				},
			}),
		}),
		Charge = table.freeze({
			MinRings = 3,
			Rings = table.freeze({
				{ R = 0.8, H = 0.32, Tilt = 6, Phase = 0, Speed = 1 },
				{ R = 0.98, H = 0.68, Tilt = -7, Phase = 130, Speed = 0.85 },
				{ R = 0.88, H = 0.5, Tilt = 8, Phase = 250, Speed = 1.15 },
				{ R = 1.06, H = 0.88, Tilt = 6, Phase = 60, Speed = 0.95 },
			}),
			Spin = table.freeze({ { 0, 3 }, { 0.3, 4 }, { 0.6, 8 }, { 0.85, 13 }, { 1, 15 }, { 1.15, 11 } }), -- rad/s
			Tighten = table.freeze({
				{ 0.15, 1.12 },
				{ 0.3, 1.12 },
				{ 0.6, 1.2 },
				{ 0.85, 0.95 },
				{ 0.97, 0.88 },
				{ 1.02, 1.08 },
				{ 1.15, 0.95 },
			}),
			Alpha = table.freeze({
				{ 0.1, 0 },
				{ 0.15, 0.06 },
				{ 0.3, 0.38 },
				{ 0.6, 0.62 },
				{ 0.85, 0.9 },
				{ 1, 1 },
				{ 1.15, 0.85 },
			}),
			Flash = table.freeze({ { 0.93, 0 }, { 1, 1 }, { 1.12, 0 } }),
			Threads = table.freeze({
				Mesh = "WindRibbon_Short",
				Count = 4,
				Min = 2,
				Loop = 0.36,
				From = 1.4,
				To = 0.45,
				H = 0.42,
				Tilt = 8,
				Alpha = table.freeze({ { 0.58, 0 }, { 0.72, 0.8 }, { 1, 1 }, { 1.15, 0.75 } }),
			}),
			-- vento no círculo inteiro: anéis na borda e fitas que correm dela até o tornado. R em x alcance; H e Thick em x raio
			Field = table.freeze({
				Alpha = table.freeze({ { 0.12, 0 }, { 0.3, 0.9 } }),
				Rings = table.freeze({
					{ R = 0.98, H = 0.16, Phase = 0, Speed = 0.35 },
					{ R = 0.72, H = 0.3, Phase = 140, Speed = 0.5 },
				}),
				Thick = 2.4,
				Mesh = "WindRibbon_Long",
				Count = 9,
				Min = 4,
				Loop = 0.8,
				To = 0.5, -- onde a fita acaba, em x raio
				H0 = 0.2,
				H1 = 0.9,
			}),
		}),
		Release = table.freeze({
			Fat = 0.95,
			Min = 5,
			Ribbons = table.freeze({
				{
					Mesh = "WindRibbon_Long",
					Angle = -55,
					R0 = 1.85,
					R1 = 0.62,
					H0 = 0.3,
					H1 = 0.62,
					Tilt = 7,
					Extra = 60,
					Delay = 0,
				},
				{
					Mesh = "WindRibbon_Long",
					Angle = 35,
					R0 = 1.75,
					R1 = 0.66,
					H0 = 0.42,
					H1 = 0.76,
					Tilt = -5,
					Extra = 70,
					Delay = 0,
				},
				{
					Mesh = "WindRibbon_Long",
					Angle = 130,
					R0 = 1.45,
					R1 = 0.55,
					H0 = 0.24,
					H1 = 0.52,
					Tilt = 6,
					Extra = 60,
					Delay = 0,
				},
				{
					Mesh = "WindRibbon_Long",
					Angle = -140,
					R0 = 1.4,
					R1 = 0.7,
					H0 = 0.52,
					H1 = 0.84,
					Tilt = 8,
					Extra = 50,
					Delay = 0.01,
				},
				{
					Mesh = "WindRibbon_Long",
					Angle = -10,
					R0 = 1.85,
					R1 = 0.52,
					H0 = 0.2,
					H1 = 0.44,
					Tilt = 0,
					Extra = 50,
					Delay = 0.01,
				},
				{
					Mesh = "WindRibbon_Short",
					Angle = 55,
					R0 = 1.8,
					R1 = 0.68,
					H0 = 0.6,
					H1 = 0.8,
					Tilt = 8,
					Extra = 40,
					Delay = 0.005,
				},
				{
					Mesh = "WindRibbon_Short",
					Angle = -40,
					R0 = 1.9,
					R1 = 0.72,
					H0 = 0.66,
					H1 = 0.86,
					Tilt = 9,
					Extra = 40,
					Delay = 0.015,
				},
				{
					Mesh = "WindRibbon_Short",
					Angle = 180,
					R0 = 1.35,
					R1 = 0.48,
					H0 = 0.34,
					H1 = 0.56,
					Tilt = -5,
					Extra = 40,
					Delay = 0.015,
				},
			}),
			Spirals = table.freeze({
				Min = 1,
				Phases = table.freeze({ -70, 50, 170 }),
				Spin = 200,
				R0 = 1.2,
				R1 = 0.72,
				H0 = 0.22,
				H1 = 0.42,
				Tall = 0.95,
				Alpha = table.freeze({ { 0.02, 0 }, { 0.08, 0.8 }, { 0.17, 0.95 }, { 0.2, 0.6 }, { 0.225, 0 } }),
			}),
		}),
		Shock = table.freeze({
			Seconds = 0.24,
			Waves = table.freeze({
				{
					Tap = { R = 2.4, Push = 0, Band = 1.3 },
					Charged = { R = 3.6, Push = 0, Band = 1.8 },
					H = 0.52,
					Tilt = 2,
					Delay = 0,
					MinCharge = 0,
				},
				{
					Tap = { R = 1.6, Push = 0, Band = 0.9 },
					Charged = { R = 2.6, Push = 0, Band = 1.3 },
					H = 0.74,
					Tilt = 3,
					Delay = 0.04,
					MinCharge = 0.5,
				},
			}),
			Scale = table.freeze({ { 0, 0.36 }, { 0.04, 0.68 }, { 0.08, 0.88 }, { 0.16, 0.97 }, { 0.24, 1 } }),
			Band = table.freeze({ { 0, 0.5 }, { 0.04, 1 }, { 0.08, 1.15 }, { 0.16, 0.8 }, { 0.24, 0.35 } }),
			Alpha = table.freeze({ { 0, 0.85 }, { 0.04, 0.95 }, { 0.08, 1 }, { 0.16, 0.45 }, { 0.24, 0 } }),
			ThreadLead = table.freeze({ { 0, 1 }, { 0.08, 1.03 }, { 0.24, 0.9 } }),
			Flash = table.freeze({ { 0, 0.7 }, { 0.06, 0.35 }, { 0.12, 0 } }),
			ThreadSpin = 70, -- graus que os fios giram durante a onda
		}),
	}),

	-- Skills (Q) de cada forma: Config/SkillConfig.

	-- Proteção ao recompor (derrota em PvP) ou nascer: Spawn segundos a partir do controle de volta.
	-- Quem está protegido NÃO ataca jogadores (nem puxa/empurra), mas pode destruir a cidade. O do EVOLVE dura
	-- Evolve segundos (a animação, em TornadoConfig.Evolve, é mais curta) e também não deixa atacar jogadores.
	-- Na 1ª entrada fica protegido enquanto carrega; o Spawn só conta depois do remote Loaded, ou de LoadMax s sem ele
	-- (= HOLD_SECONDS do CityClient).
	-- Kill: quem abate ganha estes segundos para fugir; passa de Regen.Delay, então a vida já volta a subir dentro dele.
	Shield = table.freeze({ Spawn = 15, Evolve = 2, Kill = 5, LoadMax = 60 }),
	-- Derrota em PvP: perde DeathXpLoss (fração) do XP já acumulado na barra do nível atual. Nunca cai de nível,
	-- forma nem rebirth; moedas e coleção ficam. O jogador pode reviver (Revive Here / Revive & Evolve).
	DeathXpLoss = 0.25,

	-- Regenera fora de combate: Share da vida máxima por segundo, depois de Delay segundos sem levar dano
	Regen = table.freeze({ Delay = 4, Share = 0.05 }),

	-- Só luta quem tem até LevelGap níveis de diferença. Quem já está brigando continua podendo por FightSeconds
	-- depois do último golpe (evoluir não serve para fugir). NoticeEvery = intervalo do aviso na tela.
	LevelGap = 3, -- inclusive, nos dois sentidos
	FreeFightLevel = 20, -- os dois neste nível ou acima: LevelGap não vale (RebirthGap continua)
	RebirthGap = 2, -- diferença máxima de rebirths (proposta; mesmo nível com muito mais rebirth rende mais dano de cidade)
	FightSeconds = 10,
	NoticeEvery = 3,

	-- Recompensa de derrubar outro tornado (experimento): +Share de XP de DESTRUIÇÃO por Seconds. Não tira XP de
	-- ninguém, não acumula nem renova enquanto ativo, não vale Scrap/Gears/outras fontes. PairCooldown = segundos
	-- até a MESMA dupla (nos dois sentidos) render recompensa (bônus e placar) de novo.
	DestroyBoost = table.freeze({ Share = 0.15, Seconds = 30 }),
	PairCooldown = 120,
})

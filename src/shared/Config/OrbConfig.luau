--!strict
-- Orbs de vento: bolinhas de vento espalhadas em volta de cada jogador. O tornado encosta e pega na hora
-- (qualquer nível), cada uma dá um pouco de XP. Cada jogador tem as próprias orbs (só ele vê): sempre há
-- várias por perto, sem disputa. Servidor: Match/OrbService. Cliente: City/OrbClient. Regras: Logic/Orbs.

export type Tier = {
	Name: string, -- também o modelo: SkillAssets/Orb_<Name>, com o movimento em OrbMotionConfig
	Weight: number, -- chance de nascer (peso: Comum 80 de 100 = 80%)
	Share: number, -- XP = esta fração da barra do nível atual...
	MinXp: number, -- ...e nunca menos que isto (nível 1: barra de 40 daria quase 0)
	Size: number, -- tamanho base (studs); a esfera tem Size x Visual.ShellScale
	Color: { number }, -- cor do EFEITO: XP = verde, dano = vermelho, Storm = branco-elétrico (a duração fica só no texto)
	Aura: number, -- tamanho do halo atrás da orb (multiplica o Size x Visual.Halo.Scale)
	Ring: number, -- tamanho do anel do estouro (multiplica o Size)
	Burst: number, -- partículas do estouro na coleta (x multiplicador do gráfico)
	Pitch: number, -- multiplica o tom do som (a rara/épica soa diferente)
	-- Orbs de BUFF (índices 4+ de Tiers; Weight 0 = nunca saem no sorteio comum, ver Buff abaixo). Sem Kind = orb comum.
	Kind: string?, -- "Xp" (multiplica o XP) ou "Build" (multiplica o dano em construções; PvP não)
	Mult: number?, -- força do buff (2 = dobro)
	Seconds: number?, -- duração (soma, até Buff.MaxSeconds)
	Label: string?, -- texto do HUD/aviso: "2x XP"
	Storm: boolean?, -- a ORB DA TEMPESTADE (nasce por relógio, com aviso e seta; não sai em grupinho)
	Paid: boolean?, -- só com compra: nunca dá o buff de graça (nem amostra); sem ProductId não nasce
}

local function tier(t: Tier): Tier
	return table.freeze(t)
end

return table.freeze({
	-- 10/12 (teste do usuário): antes 22 orbs até 110 studs, só apareciam já perto. Agora carregam bem mais longe.
	Count = 48, -- orbs em volta de cada jogador (24/12: 64 -> 48, usuário pediu menos orbs)
	-- anel onde nascem, a partir da borda do tornado (studs)
	SpawnMin = 14,
	SpawnMax = 240,
	Despawn = 320, -- a orb que ficou mais longe que isso (a partir da borda) some e nasce outra perto
	Reach = 2.5, -- pega a orb a até (raio do tornado + isso + metade do tamanho dela)
	-- 10/12 (usuário): orbs em GRUPINHOS soltos para pegar várias em sequência (tic-tic-tic subindo de tom).
	-- Antes eram fileiras retas (estranho, pareciam trilho na rua). Agora cada grupinho espalha as orbs ao acaso
	-- num círculo de Spread studs, sem alinhar; o tipo de cada orb é sorteado sozinho.
	Cluster = table.freeze({
		Min = 2, -- orbs por grupinho
		Max = 5,
		Spread = 16, -- raio do grupinho (studs)
		MinDist = 5, -- distância mínima entre duas orbs do grupinho (não encavalar)
	}),
	ClustersPerTick = 3, -- no máximo tantos grupinhos novos por checagem (a cada Tick)
	Tick = 0.2, -- segundos entre as checagens do servidor
	-- avisos grandes ao pegar (client/City/BigNotice): Y = fração da altura da tela; px de design (x altura / 720)
	Notice = table.freeze({
		XpColor = { 120, 255, 130 }, -- título do cartão do buff de XP
		NewsY = 0.31, -- faixa social (Ui/SocialBanner)
		CardY = 0.36, -- cartão grande: buff, Gears, caixa nova
		NewsW = 520,
		NewsH = 190,
		NewsSeconds = 2.6,
		BuildColor = { 255, 120, 90 },
		ObjectColor = { 255, 200, 0 }, -- NEW OBJECT!: cartão grande com a imagem do objeto
		ObjectSeconds = 4,
		BarY = 0.08, -- voa para a barra de XP
		Fly = 0.35,
		MinScale = 0.55,
		MaxScale = 1.4,
	}),
	-- faixa que leva até a Storm e às raras (client/City/OrbStrip): px de design x (escala do HUD x Scale)
	Strip = table.freeze({
		W = 300,
		H = 54,
		Radius = 14,
		Scale = 1.5,
		MinScale = 0.7, -- celular
		Gap = 14, -- até a barra de XP (cabe a pílula do preço, que passa da borda de cima)
		Icon = 66,
		IconX = 12,
		TextX = 48,
		TextW = 142,
		Text = 21,
		ArrowX = 208,
		Arrow = 32,
		DistanceX = 259,
		DistanceW = 62,
		Small = 17,
		PillW = 64,
		PillH = 30,
		Every = 0.1, -- segundos entre as atualizações da seta
		Grace = 2, -- o aviso chega antes da orb: espera isto para concluir que ela sumiu
		PaidSeconds = 20, -- orb paga: a faixa some sozinha (sempre há raras no mapa; não pode virar anúncio fixo)
	}),
	Tries = 6, -- tentativas de achar um lugar livre (chão do mapa, fora da SAFE ZONE e de construção) por orb

	-- Tipos. O XP é fração da barra do nível atual (vale igual no nível 1 e depois do rebirth) com um mínimo:
	-- a barra sempre anda. Comum 0,2% (~500 por nível), Rara 0,6%, Épica 1,75%. Com 1,6x mais orbs e em fileiras
	-- pega-se bem mais por minuto: o XP direto das orbs foi reduzido em 50%, sem mexer nos buffs.
	Tiers = table.freeze({
		tier({
			Name = "Common",
			Weight = 80,
			Share = 0.002,
			MinXp = 0.5,
			Size = 4,
			Color = { 120, 230, 140 },
			Aura = 2,
			Ring = 2.2,
			Burst = 8,
			Pitch = 1,
		}),
		tier({
			Name = "Rare",
			Weight = 17,
			Share = 0.006,
			MinXp = 1.5,
			Size = 5.5,
			Color = { 45, 235, 90 },
			Aura = 2.4,
			Ring = 2.6,
			Burst = 16,
			Pitch = 0.85,
		}),
		tier({
			Name = "Epic",
			Weight = 3,
			Share = 0.0175,
			MinXp = 4,
			Size = 7,
			Color = { 140, 255, 70 },
			Aura = 2.9,
			Ring = 3,
			Burst = 30,
			Pitch = 0.7,
		}),
		-- ---- orbs de buff (índice 4 a 7) + Storm Orb (8) + orb paga (9). Share/MinXp: XP pequeno junto (a barra anda).
		tier({
			Name = "BuffXp15",
			Weight = 0,
			Share = 0.002,
			MinXp = 0.5,
			Size = 5.5,
			Color = { 40, 255, 110 },
			Aura = 2.4,
			Ring = 2.6,
			Burst = 16,
			Pitch = 1.2,
			Kind = "Xp",
			Mult = 2,
			Seconds = 15,
			Label = "2x XP",
		}),
		tier({
			Name = "BuffXp30x15",
			Weight = 0,
			Share = 0.002,
			MinXp = 0.5,
			Size = 5.5,
			Color = { 40, 255, 110 },
			Aura = 2.4,
			Ring = 2.6,
			Burst = 16,
			Pitch = 1.1,
			Kind = "Xp",
			Mult = 1.5,
			Seconds = 30,
			Label = "1.5x XP",
		}),
		tier({
			Name = "BuffXp30",
			Weight = 0,
			Share = 0.002,
			MinXp = 0.5,
			Size = 6,
			Color = { 40, 255, 110 },
			Aura = 2.6,
			Ring = 2.8,
			Burst = 22,
			Pitch = 1,
			Kind = "Xp",
			Mult = 2,
			Seconds = 30,
			Label = "2x XP",
		}),
		tier({
			Name = "BuffBuild30",
			Weight = 0,
			Share = 0.002,
			MinXp = 0.5,
			Size = 6,
			Color = { 255, 60, 60 },
			Aura = 2.6,
			Ring = 2.8,
			Burst = 22,
			Pitch = 0.9,
			Kind = "Build",
			Mult = 2,
			Seconds = 60,
			Label = "2x BUILDING DAMAGE",
			Paid = true, -- só comprada: é uma das orbs raras do servidor
		}),
		tier({
			Name = "Storm",
			Weight = 0,
			Share = 0.025, -- 2,5% da barra do nível
			MinXp = 10,
			Size = 12,
			Color = { 190, 235, 255 },
			Aura = 3.2,
			Ring = 3.4,
			Burst = 50,
			Pitch = 0.6,
			Kind = "Xp",
			Mult = 2,
			Seconds = 60,
			Label = "2x XP",
			Storm = true,
		}),
		-- orb PAGA (Developer Product "BuffXp3x60" do ProductConfig): encostar só oferece a compra
		tier({
			Name = "BuffXp3x60",
			Weight = 0,
			Share = 0.002,
			MinXp = 0.5,
			Size = 10,
			Color = { 40, 255, 110 },
			Aura = 2.8,
			Ring = 3,
			Burst = 30,
			Pitch = 0.8,
			Kind = "Xp",
			Mult = 3,
			Seconds = 60,
			Label = "3x XP",
			Paid = true,
		}),
	}),

	-- BUFFS (orbs do chão e Storm Orb). Mesmo tipo (Kind): o MAIS FORTE corre primeiro, o mais fraco
	-- depois; o tempo de cada força SOMA até MaxSeconds.
	-- O multiplicador entra no servidor, POR CIMA do Forever/rebirth (TornadoService.pay / damageBonus).
	Buff = table.freeze({
		MaxSeconds = 90,
		RewardMaxSeconds = 1800, -- teto da soma dos buffs de prêmio de mesma força (Daily e Free Gifts)
		Chance = 0.02, -- chance de cada orb de um grupinho novo ser de buff (raras), sorteada entre os BuffTiers
		BuffTiers = table.freeze({ 4, 5, 6 }), -- índices em Tiers, com peso (mesma ordem)
		BuffWeights = table.freeze({ 40, 30, 20 }),
		MaxOnField = 1, -- no máximo tantas orbs de buff ao mesmo tempo em volta do jogador
		-- ORBS RARAS (pagas): RareCount ao mesmo tempo, espalhadas pelo mapa, iguais para o servidor todo, com aviso
		-- grande, alternando os tipos. São as ÚNICAS que custam Robux (24/12). Quem encosta leva a janela de compra e a orb some do chão; sem compra, ela volta
		-- ali para o próximo. Some de vez quando alguém compra ou depois de RareLife.
		RareTiers = table.freeze({ 9, 7 }), -- 3x XP e 2x dano em construções
		RareCount = 3,
		RareTries = 60, -- pontos sorteados no mapa por tentativa de nascer
		RareFirst = 60, -- segundos depois de o servidor ligar
		RareStagger = 15, -- entre um nascimento e outro (os avisos não se atropelam)
		RareEvery = 30, -- segundos entre uma sumir de vez e a próxima nascer
		RareApart = 300, -- studs: distância mínima entre duas raras
		RareLife = 300, -- some depois disso, se ninguém comprar
		RareHold = 120, -- janela sem resposta por tanto tempo: a orb volta ao chão
		-- Storm Orb: nasce sozinha a esta distância do jogador, de tempos em tempos
		StormTier = 8,
		StormEvery = 180, -- segundos entre uma e outra (por jogador, só com o jogador em partida)
		StormFirst = 60, -- a 1ª da sessão sai antes (gancho cedo: o jogador conhece a Storm logo)
		StormTries = 24, -- tentativas de achar chão livre no anel (cidade densa: 6 não bastavam)
		StormRetry = 5, -- sem lugar livre agora: tenta de novo em tantos segundos (não espera o ciclo inteiro)
		StormMin = 80,
		StormMax = 120,
		StormLife = 120, -- some se ninguém pegar em tantos segundos
		-- As orbs de buff do chão e a Storm são GRÁTIS; só as raras (tier.Paid) oferecem compra (remote OrbOffer),
		-- recomprada a cada orb. Produto: Config/ProductConfig, Key = nome do tipo. ProductId 0 = a orb não nasce.
		-- Buff COMPRADO soma até RewardMaxSeconds (não MaxSeconds): duas compras seguidas não perdem tempo pago.
		-- VIP (atributos do PerkService): PerkOrbReach soma no alcance de coleta (ímã); PerkBuffTime multiplica a
		-- duração dos buffs e o teto MaxSeconds.
		OfferCooldown = 120,
	}),

	-- visual (cliente)
	Visual = table.freeze({
		-- orb RARA (paga): farol que se vê de tornado grande (px na tela; studs do pilar de luz)
		Rare = table.freeze({ Glow = 260, TextMax = 38, Pillar = 600, PillarWidth = 14, Ring = 60 }),
		-- plaquinha das orbs de buff, logo acima da esfera (o modelo já tem o número dentro): ícone + "2x" + duração. Width x Height (pixels) é o TAMANHO
		-- MÁXIMO; além de FullDist studs da câmera encolhe junto com a distância, até MinScale. Range conta
		-- da câmera, que fica centenas de studs atrás com o tornado grande (78 escondia a plaquinha).
		BuffBadge = table.freeze({
			Range = 700,
			Width = 86,
			Height = 40,
			MultHeight = 0.62,
			FullDist = 110,
			MinScale = 0.5,
			PaidColor = table.freeze({ 255, 205, 50 }), -- orb paga: borda e multiplicador dourados
			PaidStroke = 3,
			Price = table.freeze({ W = 0.62, H = 0.5 }), -- pílula do preço embaixo da plaquinha (frações dela)
		}),
		Float = 4, -- altura acima do chão
		AnimateDist = 160, -- até isso da câmera a orb tem anéis de vento e se mexe (as de buff: sempre). Mais longe só encara a câmera
		-- tamanho desenhado acompanha o SEU tornado: (raio / Ref) ^ Power, entre Min e Max
		TornadoScale = table.freeze({ Ref = 16, Power = 0.7, Min = 0.5, Max = 2.5 }),
		ShellScale = 1.5, -- diâmetro da esfera de vidro (multiplica o Size)
		-- 10/12 (usuário): sem feixe vertical. 22/12: modelos do Blender (4 a 8 MeshParts) + halo + partículas.
		-- Custo por gráfico (QualityConfig): Low = orb comum sem anel de vento (3 malhas), halo nem partículas.
		-- halo: brilho macio ATRÁS da orb (partícula parada; uma esfera em volta lavava as cores do modelo). No Low, só nas de buff
		Halo = table.freeze({
			Texture = "rbxasset://textures/particles/explosion01_implosion_main.dds",
			Scale = 2.1, -- 25/12: era 1.3
			Alpha = 0.05, -- transparência no auge
			Glow = 0.85, -- LightEmission
			Seconds = 2, -- vida de cada brilho: dois se cruzam, então o halo nunca apaga
		}),
		RingThickness = 0.15, -- espessura do anel do estouro (studs)
		FlashScale = 1.12, -- clarão do raio da Storm: a peça cresce até isto por um instante
		-- por gráfico: Halo e Ring = halo e anéis de vento das orbs comuns; Emitters = quantas orbs (as mais perto) têm partículas;
		-- Rate = partículas/s de cada; Burst = multiplica as partículas do estouro (0 = só o anel)
		Fx = table.freeze({
			Low = table.freeze({ Halo = false, Ring = false, Emitters = 0, Rate = 0, Burst = 0 }),
			Medium = table.freeze({ Halo = true, Ring = true, Emitters = 4, Rate = 4, Burst = 0.6 }),
			High = table.freeze({ Halo = true, Ring = true, Emitters = 8, Rate = 6, Burst = 1 }),
		}),
		BurstRing = 3.2, -- o anel do estouro cresce até Size x isso
		BurstSeconds = 0.4,
		-- 10/12 (usuário): o círculo na tela de todas as orbs chamava atenção demais (as de longe ficavam enormes).
		-- Agora só as mais perto ganham contorno (Highlight, visível através dos prédios). Máx. 31 Highlights no Roblox.
		Highlight = table.freeze({
			Count = 8, -- as N orbs mais perto
			Range = 90, -- só até tantos studs da borda do tornado
			Fill = 0.88, -- transparência do preenchimento (mais forte tampa o desenho dentro da esfera)
			Outline = 0, -- transparência do contorno (branco)
			Every = 0.25, -- segundos entre as trocas de quem está mais perto
		}),
		PopSeconds = 0.18, -- a orb voa para o tornado e encolhe
	}),

	-- som da coleta: sopro curto + estalo agudo; o tom sobe em sequência (até StreakCap) e varia um pouco
	Sound = table.freeze({
		Pop = "rbxassetid://137273815815490", -- bolha estourando (o mesmo do prêmio, Creator Store)
		PopVolume = 0.49,
		PopPitch = 1.5,
		Whoosh = "rbxasset://sounds/swoosh.wav", -- vem no cliente do Roblox
		WhooshVolume = 0.24,
		WhooshPitch = 1.6,
		Jitter = 0.05,
		StreakWindow = 1.2, -- segundos entre coletas para a sequência continuar
		StreakStep = 0.04, -- +4% de tom por orb seguida
		StreakCap = 14,
		MinGap = 0.03, -- sons mais perto que isso viram um só
		Stagger = 0.07, -- várias pegas no mesmo tick tocam em sequência, uma a cada tantos segundos
	}),
})

--!strict
-- Orbs de vento: bolinhas de vento espalhadas em volta de cada jogador. O tornado encosta e pega na hora
-- (qualquer nível), cada uma dá um pouco de XP. Cada jogador tem as próprias orbs (só ele vê): sempre há
-- várias por perto, sem disputa. Servidor: Match/OrbService. Cliente: City/OrbClient. Regras: Logic/Orbs.

export type Tier = {
	Name: string,
	Weight: number, -- chance de nascer (peso: Comum 80 de 100 = 80%)
	Share: number, -- XP = esta fração da barra do nível atual...
	MinXp: number, -- ...e nunca menos que isto (nível 1: barra de 40 daria quase 0)
	Size: number, -- diâmetro da bolinha (studs)
	Color: { number },
	Aura: number, -- tamanho da aura que pulsa (multiplica o Size)
	AuraAlpha: number, -- transparência média da aura (menor = mais forte)
	Ring: number, -- diâmetro do anel girando (multiplica o Size)
	Wisps: number, -- fiapos de vento orbitando (só gráfico High)
	Burst: number, -- partículas do estouro na coleta (x multiplicador do gráfico)
	Pitch: number, -- multiplica o tom do som (a rara/épica soa diferente)
	-- Orbs de BUFF (índices 4+ de Tiers; Weight 0 = nunca saem no sorteio comum, ver Buff abaixo). Sem Kind = orb comum.
	Kind: string?, -- "Xp" (multiplica o XP) ou "Build" (multiplica o dano em construções; PvP não)
	Mult: number?, -- força do buff (2 = dobro)
	Seconds: number?, -- duração (soma, até Buff.MaxSeconds)
	Label: string?, -- texto do HUD/aviso: "2x XP"
	Storm: boolean?, -- a ORB DA TEMPESTADE (nasce por relógio, com aviso e seta; não sai em grupinho)
}

local function tier(t: Tier): Tier
	return table.freeze(t)
end

return table.freeze({
	-- 10/12 (teste do usuário): antes 22 orbs até 110 studs, só apareciam já perto. Agora carregam bem mais longe.
	Count = 64, -- orbs em volta de cada jogador (10/12: 40 -> 64 a pedido do usuário, XP por orb caiu ~25%)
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
			Color = { 40, 200, 255 },
			Aura = 2,
			AuraAlpha = 0.8,
			Ring = 2.2,
			Wisps = 0,
			Burst = 8,
			Pitch = 1,
		}),
		tier({
			Name = "Rare",
			Weight = 17,
			Share = 0.006,
			MinXp = 1.5,
			Size = 5.5,
			Color = { 190, 80, 255 },
			Aura = 2.4,
			AuraAlpha = 0.7,
			Ring = 2.6,
			Wisps = 2,
			Burst = 16,
			Pitch = 0.85,
		}),
		tier({
			Name = "Epic",
			Weight = 3,
			Share = 0.0175,
			MinXp = 4,
			Size = 7,
			Color = { 255, 200, 40 },
			Aura = 2.9,
			AuraAlpha = 0.6,
			Ring = 3,
			Wisps = 4,
			Burst = 30,
			Pitch = 0.7,
		}),
		-- ---- orbs de buff (índice 4 a 7) + Storm Orb (8). Share/MinXp: XP pequeno junto (a barra anda).
		tier({
			Name = "BuffXp15",
			Weight = 0,
			Share = 0.002,
			MinXp = 0.5,
			Size = 5.5,
			Color = { 80, 255, 120 },
			Aura = 2.4,
			AuraAlpha = 0.65,
			Ring = 2.6,
			Wisps = 2,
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
			Color = { 255, 140, 60 },
			Aura = 2.4,
			AuraAlpha = 0.65,
			Ring = 2.6,
			Wisps = 2,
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
			Color = { 255, 80, 180 },
			Aura = 2.6,
			AuraAlpha = 0.6,
			Ring = 2.8,
			Wisps = 3,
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
			AuraAlpha = 0.6,
			Ring = 2.8,
			Wisps = 3,
			Burst = 22,
			Pitch = 0.9,
			Kind = "Build",
			Mult = 2,
			Seconds = 30,
			Label = "2x BUILDING DAMAGE",
		}),
		tier({
			Name = "Storm",
			Weight = 0,
			Share = 0.025, -- 2,5% da barra do nível
			MinXp = 10,
			Size = 12,
			Color = { 255, 205, 40 },
			Aura = 3.2,
			AuraAlpha = 0.5,
			Ring = 3.4,
			Wisps = 6,
			Burst = 50,
			Pitch = 0.6,
			Kind = "Xp",
			Mult = 2,
			Seconds = 60,
			Label = "2x XP",
			Storm = true,
		}),
	}),

	-- BUFFS (orbs do chão e Storm Orb). Mesmo tipo (Kind): vale o MAIS FORTE e o tempo SOMA até MaxSeconds.
	-- O multiplicador entra no servidor, POR CIMA do Forever/rebirth (TornadoService.pay / damageBonus).
	Buff = table.freeze({
		MaxSeconds = 90,
		RewardMaxSeconds = 1800, -- teto da soma dos buffs de prêmio (Daily e Free Gifts)
		Chance = 0.04, -- chance de cada orb de um grupinho novo ser de buff (raras), sorteada entre os BuffTiers
		BuffTiers = table.freeze({ 4, 5, 6, 7 }), -- índices em Tiers, com peso (mesma ordem)
		BuffWeights = table.freeze({ 40, 30, 20, 10 }),
		MaxOnField = 2, -- no máximo tantas orbs de buff ao mesmo tempo em volta do jogador
		-- Storm Orb: nasce sozinha a esta distância do jogador, de tempos em tempos
		StormTier = 8,
		StormEvery = 180, -- segundos entre uma e outra (por jogador, só com o jogador em partida)
		StormFirst = 60, -- a 1ª da sessão sai antes (gancho cedo: o jogador conhece a Storm logo)
		StormTries = 24, -- tentativas de achar chão livre no anel (cidade densa: 6 não bastavam)
		StormRetry = 5, -- sem lugar livre agora: tenta de novo em tantos segundos (não espera o ciclo inteiro)
		StormMin = 80,
		StormMax = 120,
		StormLife = 120, -- some se ninguém pegar em tantos segundos
		-- MONETIZAÇÃO: a 1ª orb de buff e a 1ª Storm Orb de cada sessão são GRÁTIS (amostra). Depois, pegar uma
		-- só dá o XP pequeno e OFERECE a compra (remote OrbOffer), no máximo 1 oferta por OfferCooldown s.
		-- Produto de cada tipo: Config/ProductConfig, Key = nome do tipo (uma fonte só para o Id). ProductId 0 = ainda
		-- não criado: sem oferta e, depois da amostra, as orbs daquele tipo deixam de nascer (não ficam orbs inúteis).
		-- VIP (atributos do PerkService): PerkOrbReach soma no alcance de coleta (ímã); PerkBuffTime multiplica a
		-- duração dos buffs e o teto MaxSeconds.
		OfferCooldown = 120,
	}),

	-- visual (cliente)
	Visual = table.freeze({
		Float = 4, -- altura acima do chão
		Bob = 0.8, -- sobe e desce isso
		BobSpeed = 2.2,
		Spin = 3, -- giro da casca de vento (radianos/s)
		AnimateDist = 160, -- só sobe/desce e gira quem está até isso da câmera e na frente dela (longe não se nota)
		ShellScale = 1.5, -- casca ForceField em volta do núcleo
		-- 10/12 (usuário): sem feixe vertical; "sem efeito nenhum". Agora: núcleo neon, aura que pulsa, anel girando,
		-- partículas de vento (poucas) e estouro na coleta. Custo por gráfico (QualityConfig): Low = só núcleo, casca e
		-- aura (sem anel nem partículas); Medium = + anel e partículas nas mais perto; High = + fiapos orbitando.
		PulseSpeed = 3, -- batidas da aura (radianos/s)
		PulseAmount = 0.12, -- a aura oscila isso em torno de AuraAlpha
		PulseDist = 110, -- só pulsa (mexe em propriedade por quadro) quem está até isso da câmera
		RingSpin = 2.2, -- giro do anel (radianos/s)
		RingThickness = 0.15, -- espessura do anel (studs)
		RingAlpha = 0.35,
		WispSpin = 3.5, -- órbita dos fiapos (radianos/s)
		WispSize = 0.7, -- bolinha do fiapo (fração do Size da orb)
		-- por gráfico: Ring = anel liga; Emitters = quantas orbs (as mais perto) têm partículas; Rate = partículas/s
		-- de cada; Wisps = fiapos orbitando ligados; Burst = multiplica as partículas do estouro (0 = só o anel)
		Fx = table.freeze({
			Low = table.freeze({ Ring = false, Emitters = 0, Rate = 0, Wisps = false, Burst = 0 }),
			Medium = table.freeze({ Ring = true, Emitters = 4, Rate = 4, Wisps = false, Burst = 0.6 }),
			High = table.freeze({ Ring = true, Emitters = 8, Rate = 6, Wisps = true, Burst = 1 }),
		}),
		BurstRing = 3.2, -- o anel do estouro cresce até Size x isso
		BurstSeconds = 0.4,
		-- 10/12 (usuário): o círculo na tela de todas as orbs chamava atenção demais (as de longe ficavam enormes).
		-- Agora só as mais perto ganham contorno (Highlight, visível através dos prédios). Máx. 31 Highlights no Roblox.
		Highlight = table.freeze({
			Count = 8, -- as N orbs mais perto
			Range = 90, -- só até tantos studs da borda do tornado
			Fill = 0.55, -- transparência do preenchimento
			Outline = 0, -- transparência do contorno (branco)
			Every = 0.25, -- segundos entre as trocas de quem está mais perto
		}),
		PopSeconds = 0.18, -- a orb voa para o tornado e encolhe
	}),

	-- som da coleta: sopro curto + estalo agudo; o tom sobe em sequência (até StreakCap) e varia um pouco
	Sound = table.freeze({
		Pop = "rbxassetid://137273815815490", -- bolha estourando (o mesmo do prêmio, Creator Store)
		PopVolume = 0.45,
		PopPitch = 1.5,
		Whoosh = "rbxasset://sounds/swoosh.wav", -- vem no cliente do Roblox
		WhooshVolume = 0.18,
		WhooshPitch = 1.6,
		Jitter = 0.05,
		StreakWindow = 1.2, -- segundos entre coletas para a sequência continuar
		StreakStep = 0.04, -- +4% de tom por orb seguida
		StreakCap = 14,
		MinGap = 0.03, -- sons mais perto que isso viram um só
		Stagger = 0.07, -- várias pegas no mesmo tick tocam em sequência, uma a cada tantos segundos
	}),
})

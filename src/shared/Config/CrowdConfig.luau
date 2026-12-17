--!strict
-- Pessoas da cidade (NPCs cosméticos, só no cliente). Distâncias em studs, tempos em segundos.
return table.freeze({
	-- quantas pessoas existem por qualidade (QualityTier: Low = celular)
	Count = table.freeze({ Low = 11, Medium = 22, High = 34 }), -- antes 18/35/55 (-38%)
	-- só existem pessoas até esta distância da câmera; quem passa disso reaparece mais perto
	ActiveRadius = 260,
	-- quem ficou longe reaparece numa calçada a esta distância da câmera (não "brota" na cara)
	SpawnMinDist = 60,
	SpawnTries = 20,
	RetryDelay = 0.3, -- não achou calçada: espera isso antes de tentar de novo
	-- pessoa calma longe (ou atrás da câmera) anda só 1 a cada FarEvery frames (mesma distância no total)
	FarDist = 90,
	FarEvery = 4,
	-- dentro da tela só pode aparecer a partir desta distância (perto: só fora do campo de visão)
	SpawnVisibleDist = 220,
	-- avatares diferentes (amigos do jogador); sem amigos = Bacon Hair
	MaxFriendAvatars = 8,
	-- células onde dá pra andar (CityGen grid.Kind)
	WalkKinds = table.freeze({ Walk = true, Plaza = true, Road = true }),
	StraightChance = 0.75, -- no cruzamento: chance de seguir reto
	WalkSpeed = 6,
	RunSpeed = 16,
	-- as zonas das skills (Q) engolem pessoas? false (16/12): nenhuma skill afeta as pessoas; o tornado e o PULL continuam
	SkillsTakePeople = false,
	-- pânico: tornado mais perto que isso = corre gritando com os braços pra cima
	PanicRadius = 70,
	PanicHold = 3, -- continua correndo um pouco depois que o tornado se afasta
	RespawnDelay = 2, -- pego pelo tornado: some e volta em outro lugar
	-- engolida: puxada em espiral em volta do eixo do tornado, sobe, encolhe e some dentro
	Swallow = table.freeze({
		Duration = 0.9,
		Turns = 1.5, -- voltas em volta do eixo durante a animação
		Rise = 6, -- quanto sobe (studs)
		EndScale = 0.15, -- tamanho no fim (1 = normal)
		Spin = 3, -- voltas do corpo em volta de si
		-- animações ao mesmo tempo por qualidade (Low = celular); passou disso a pessoa só some
		MaxAtOnce = table.freeze({ Low = 4, Medium = 8, High = 14 }),
		ScaleStep = 0.1, -- encolhe em degraus (ScaleTo por frame no R15 era caro)
	}),
	-- braços pra cima (rotação do ombro, radianos)
	ArmsUpAngle = 2.9,
	ArmsSpread = 0.25,
	-- animações padrão do Roblox, por tipo de corpo
	Animations = table.freeze({
		R15 = table.freeze({ Walk = "rbxassetid://913402848", Run = "rbxassetid://913376220" }),
		R6 = table.freeze({ Walk = "rbxassetid://180426354", Run = "rbxassetid://180426354" }),
	}),
	-- quanto o cliente espera os avatares do servidor antes de usar o Bacon Hair R6 local
	AvatarWait = 25,
	-- Bacon Hair (itens do Roblox): cabelo, camisa e calça padrão. Servidor monta R15 pelos ids;
	-- o cliente monta R6 sem chamada Async (malha e texturas abaixo) se o servidor não entregar nada.
	Bacon = table.freeze({
		Hair = "62234425",
		Shirt = 144076358,
		Pants = 144076760,
		Skin = table.freeze({ 234, 184, 146 }),
		R6HairMesh = "rbxassetid://81504052",
		R6HairTexture = "rbxassetid://81504106",
		R6HairOffset = table.freeze({ 0, 0.55, 0.15 }), -- do centro da cabeça
		R6ShirtTemplate = "rbxassetid://144076357",
		R6PantsTemplate = "rbxassetid://144076759",
	}),
	-- balão de fala
	Bubble = table.freeze({
		Radius = 90, -- só fala quem está perto da câmera
		GapMin = 6, -- cada pessoa espera entre GapMin e GapMax para falar de novo
		GapMax = 16,
		GlobalGap = 1.2, -- no máximo um balão novo a cada X s (todas juntas)
		Calm = table.freeze({
			"Nice weather today!",
			"I love this city.",
			"Where did I park?",
			"Hi!",
			"Is that wind getting stronger?",
			"Coffee time.",
			"What a day!",
		}),
		Panic = table.freeze({
			"AAAAH!",
			"TORNADO!",
			"RUN!",
			"HELP!",
			"NOT MY HOUSE!",
		}),
	}),
	-- grito: som 2D "no fone"; volume pela distância câmera -> pessoa gritando mais perta
	Scream = table.freeze({
		Asset = "rbxassetid://9114012583", -- Crowd Panic 2 (Pro Sound Effects, licenciado pelo Roblox)
		NearDist = 20, -- até aqui: volume máximo
		FarDist = 180, -- daqui pra frente: silêncio
		MinVolume = 0.2, -- volume na beira de FarDist
		MaxVolume = 0.9,
		PerExtra = 0.08, -- cada pessoa a mais gritando perto soma isso (limitado a MaxVolume)
		ExtraCap = 4,
		-- fundo de multidão: câmera longe (níveis altos) não deixa mais o grito sumir. Além de FarDist o volume
		-- desce de MinVolume até Floor em FloorDist e fica em Floor (fixo) enquanto alguém corre gritando.
		Floor = 0.12,
		FloorDist = 380,
		-- tom do loop varia devagar (nada de agudo repetitivo): PlaybackSpeed = Base + Wobble * seno
		Pitch = table.freeze({ Base = 0.95, Wobble = 0.07, Rate = 0.35 }),
		Smooth = 6, -- quão rápido o volume acompanha (por segundo)
	}),
})

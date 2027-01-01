--!strict
-- Pessoas da cidade (NPCs cosméticos, só no cliente). Distâncias em studs, tempos em segundos.
return table.freeze({
	-- XP por pessoa engolida ou derrubada pelo SEU tornado. Fixo: pesa nas barras baixas e some nas altas.
	-- O cliente conta (pessoas são só dele); o servidor limita o ritmo (PerSecond, com folga de Burst).
	Xp = table.freeze({ Per = 1, PerSecond = 4, Burst = 20 }),
	-- quantas pessoas existem por qualidade (QualityTier: Low = celular)
	Count = table.freeze({ Low = 20, Medium = 36, High = 55 }), -- 24/12: voltou a 20/36/55 (cidade vazia; jogador quer comer gente)
	-- só existem pessoas até esta distância do tornado; quem passa disso reaparece mais perto
	ActiveRadius = 260,
	-- quem ficou longe reaparece numa calçada a esta distância do tornado (não "brota" na cara)
	SpawnMinDist = 60,
	Apart = 35, -- 30/12: aparece a pelo menos tantos studs das outras (sem lugar assim: o mais isolado que achou)
	ApartMargin = 10, -- andando: só muda de lado se lá houver tantos studs a mais de espaço
	RingStep = 12, -- o tornado andou tantos studs: refaz a lista de calçadas em volta
	SpawnTries = 24,
	RetryDelay = 0.3, -- não achou calçada: espera isso antes de tentar de novo
	-- pessoa calma longe (ou atrás da câmera) anda só 1 a cada FarEvery frames (mesma distância no total)
	FarDist = 90,
	FarEvery = 4,
	-- pessoa além disto (x WorldScale) fica sem mãos e enfeites pequenos: de longe não dá para ver e são 1/3 dos triângulos
	DetailDist = table.freeze({ Low = 70, Medium = 100, High = 120 }),
	KeepAccessories = table.freeze({ Hair = true, Hat = true }), -- estes ficam de longe (roupa 3D também)
	-- dentro da tela só pode aparecer a partir desta distância (perto: só fora do campo de visão)
	SpawnVisibleDist = 110, -- 24/12: era 220 (quase todo respawn era recusado e a cidade ficava vazia)
	-- amigos do jogador com avatar próprio: no máximo metade das pessoas (Crowd.template); o resto usa os visuais de Looks
	MaxFriendAvatars = 16,
	-- células onde dá pra andar (CityGen grid.Kind)
	WalkKinds = table.freeze({ Walk = true, Plaza = true, Road = true }),
	StraightChance = 0.75, -- no cruzamento: chance de seguir reto
	WalkSpeed = 4, -- 24/12: era 6
	RunSpeed = 10, -- 24/12: era 16 (mais lentas: dá para alcançar e ver sugar)
	Size = 1.35, -- 24/12: pessoas maiores que o avatar normal (fantasia de sugar gente, como nas thumbs)
	-- pessoa atingida por uma zona de skill (Q): tomba para longe do centro, fica imóvel e some (o tornado e o PULL
	-- continuam engolindo). Seconds = tempo da queda, Lie = tempo deitada, Fade = sumindo (total ~3 s)
	Fall = table.freeze({
		Health = 1, -- vida das pessoas: cada acerto de skill (zona, golpe final, raio) tira 1; 1 = cai no primeiro contato
		Seconds = 0.45,
		Lie = 1.7,
		Fade = 0.8,
		LieHeight = 0.7, -- altura do centro do corpo deitado (studs)
		-- tombo: bate no chão e quica de volta (amplitude em rad, some em Damp, Freq rad/s)
		Bounce = table.freeze({ Amount = 0.4, Damp = 6, Freq = 13 }),
		-- membros moles (Motor6D, só High/Medium): balançam (Swing rad), amortecem (Damp) e acomodam em Rest (x, y, z rad;
		-- z é espelhado por lado). Os eixos dos Motor6D variam entre R6 e R15: ajuste olhando no Play
		Limp = table.freeze({
			Damp = 2.6,
			Freq = 11,
			Swing = 0.9,
			Joints = table.freeze({
				Neck = "Head",
				["Left Shoulder"] = "Arm",
				["Right Shoulder"] = "Arm",
				LeftShoulder = "Arm",
				RightShoulder = "Arm",
				["Left Hip"] = "Leg",
				["Right Hip"] = "Leg",
				LeftHip = "Leg",
				RightHip = "Leg",
			}),
			Rest = table.freeze({
				Head = table.freeze({ 0.2, 0.3, 0 }),
				Arm = table.freeze({ 0.4, 0, 0.5 }),
				Leg = table.freeze({ 0.1, 0, 0.3 }),
			}),
		}),
		-- zonas de skill: de quanto em quanto tempo o trajeto é amostrado (zona rápida, frame longo ou evento atrasado
		-- não pulam ninguém), no máximo MaxSamples pontos por frame; BurstSeconds = quanto tempo a explosão final vale
		SampleStep = 0.05,
		MaxSamples = 8,
		BurstSeconds = 0.4,
		-- quedas ao mesmo tempo por qualidade (Low = celular); passou disso a pessoa só some
		MaxAtOnce = table.freeze({ Low = 6, Medium = 12, High = 20 }),
	}),
	-- pânico: tornado mais perto que isso = corre gritando com os braços pra cima
	PanicRadius = 70,
	PanicHold = 3, -- continua correndo um pouco depois que o tornado se afasta
	RespawnDelay = 2, -- pego pelo tornado: some e volta em outro lugar
	-- engolida: resiste, deita com os pés para o tornado, se debate e é puxada em espiral até o meio do funil
	Swallow = table.freeze({
		Duration = 2, -- 25/12: era 1.6 (dá para ver o desespero)
		Turns = 2, -- voltas em volta do eixo durante a animação
		Rise = 14, -- unidade da curva de subida (a altura real vem de RiseHeight)
		RiseHeight = 0.35, -- altura no fim = altura do funil x isto (dentro dele, abaixo do topo)
		EndScale = 0.3, -- tamanho no fim (1 = normal)
		Tilt = 1.75, -- quanto o corpo deita (rad): cabeça para fora, pés puxados
		-- animações ao mesmo tempo por qualidade (Low = celular); passou disso a pessoa só some
		MaxAtOnce = table.freeze({ Low = 4, Medium = 8, High = 14 }),
		ScaleStep = 0.1, -- encolhe em degraus (ScaleTo por frame no R15 era caro)
	}),
	-- PULL: arrastada deitada pelo chão até a borda do tornado; só depois sobe na espiral do Swallow
	Drag = table.freeze({ Speed = 45, MaxSeconds = 0.8, Tilt = 1.4 }),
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
	-- visuais genéricos (itens do Roblox: cabelo, camisa, calça, cor da pele). Servidor monta R15 pelos ids
	Looks = table.freeze({
		table.freeze({
			Hair = "62234425",
			Shirt = 144076358,
			Pants = 144076760,
			Skin = table.freeze({ 234, 184, 146 }),
		}), -- Bacon
		table.freeze({ Hair = "63690008", Shirt = 382538059, Pants = 382537569, Skin = table.freeze({ 124, 92, 70 }) }),
		table.freeze({
			Hair = "376524487",
			Shirt = 398635081,
			Pants = 398633812,
			Skin = table.freeze({ 255, 204, 153 }),
		}),
		table.freeze({
			Hair = "376527350",
			Shirt = 382537702,
			Pants = 144076512,
			Skin = table.freeze({ 204, 142, 105 }),
		}),
		table.freeze({
			Hair = "376526888",
			Shirt = 382537085,
			Pants = 382537806,
			Skin = table.freeze({ 234, 184, 146 }),
		}),
		table.freeze({ Hair = "451221329", Shirt = 398633584, Pants = 398635338, Skin = table.freeze({ 86, 66, 54 }) }),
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
		MinVolume = 0.06, -- volume na beira de FarDist
		MaxVolume = 0.2,
		PerExtra = 0.02, -- cada pessoa a mais gritando perto soma isso (limitado a MaxVolume)
		ExtraCap = 4,
		-- fundo de multidão: câmera longe (níveis altos) não deixa mais o grito sumir. Além de FarDist o volume
		-- desce de MinVolume até Floor em FloorDist e fica em Floor (fixo) enquanto alguém está sendo engolido.
		Floor = 0.035,
		FloorDist = 380,
		-- tom do loop varia devagar (nada de agudo repetitivo): PlaybackSpeed = Base + Wobble * seno
		Pitch = table.freeze({ Base = 0.95, Wobble = 0.07, Rate = 0.35 }),
		Smooth = 6, -- quão rápido o volume acompanha (por segundo)
	}),
})

--!strict
-- Único lugar onde os nomes de RemoteEvents/RemoteFunctions existem.

return table.freeze({
	Events = table.freeze({
		-- partida nova (AUDITORIA §8.2): só ids e buffers, nunca Instance
		CityDelta = "CityDelta", -- servidor -> todos: (buffer Protocol.Delta) vida/destruição em lote
		-- servidor -> todos: ({ Seq, Groups = { { Owner, Start, Ids } } }) quem derrubou as construções do lote Seq quando foi um
		-- Black Hole (dono + hora de início do Q). Um por lote, sai ANTES do CityDelta do mesmo Seq; nada por fragmento.
		CityCause = "CityCause",
		Loaded = "Loaded", -- cliente -> servidor: (aparelho) cidade montada, controle liberado: começa o escudo da 1ª entrada
		TutorialHint = "TutorialHint", -- cliente -> servidor: () a dica de "parado" apareceu (só métrica, 1 vez)
		Track = "Track", -- cliente -> servidor: (evento, detalhe) só métrica (Menu/Offer/Prompt)
		RewardGranted = "RewardGranted", -- servidor -> cliente: (text, icon, comprou?, chave do produto?, "buy" | "sent" | "gift"?)
		SocialBuy = "SocialBuy", -- servidor -> outros: (userId, nome, chave) banner "fulano comprou"
		Notice = "Notice", -- servidor -> cliente: (texto) aviso na tela
		Burst = "Burst", -- cliente -> servidor: (dirX, dirZ) solta o PULL (clique); recarga, carga e alvo no servidor
		PullCharge = "PullCharge", -- cliente -> servidor: () apertou o PULL; o servidor marca a hora e puxa enquanto segura
		Died = "Died", -- servidor -> vítima: (nome de quem matou, nível, XP que tinha na barra, nível de quem matou, UserId dele) tela de morte
		Killed = "Killed", -- servidor -> quem matou: (nome da vítima, segundos do bônus de XP de destruição; 0 = sem recompensa)
		KillFeed = "KillFeed", -- servidor -> todos: (nome de quem matou, nome da vítima, id de quem matou, id da vítima) aviso no topo (City/KillFeed) e o tornado engolido (City/KillFx)
		SaveSettings = "SaveSettings", -- cliente -> servidor: (tabela) opções do menu Settings (Logic/Settings limpa)
		Sprint = "Sprint", -- cliente -> servidor: (ligado) liga/desliga o SPRINT; só vale para quem tem o passe
		AutoCrateOpened = "AutoCrateOpened", -- servidor -> cliente: (caixa, { {Id, Result, Scrap} }) o AUTO OPEN abriu uma caixa
		GroupJoined = "GroupJoined", -- cliente -> servidor: () aceitou o JOIN GROUP; o servidor confere no Roblox (GroupBoost)
		AdminFx = "AdminFx", -- servidor -> todos: (tipo "Cow"/"Meteor"/"SharkJump", x, z, y, s que a vaca fica, segundos) show de evento ADMIN
		AdminReward = "AdminReward", -- servidor -> cliente: (texto) prêmio da vaca/tubarão flutuando na tela
		-- cliente -> servidor: () pronto para desenhar; servidor -> cliente: (novas {id,x,y,z,...}, pegas {id}, sumidas {id})
		PeopleEaten = "PeopleEaten", -- cliente -> servidor: (quantas) pessoas que o tornado pegou; ritmo limitado no servidor
		Orbs = "Orbs",
		OrbAlert = "OrbAlert", -- servidor -> cliente: (x, z) Storm Orb nasceu (aviso + setas); () sem posição = acabou
		OrbDecline = "OrbDecline", -- cliente -> servidor: fechou a janela da orb rara sem comprar (ela volta ao chão)
		OrbOffer = "OrbOffer", -- servidor -> cliente: (nome do tipo, texto, productId) oferta de compra do buff (UI mostra)
		Knock = "Knock", -- servidor -> vítima: (vx, vz, segundos) empurrão (sucção); o cliente move o próprio tornado
	}),
	-- UnreliableRemoteEvent: só cosmético (perder um não muda o estado da cidade)
	Unreliable = table.freeze({
		BurstFx = "BurstFx", -- servidor -> todos: (userId, dirX, dirZ, carga 0..1) animação do PULL do atacante
		-- servidor -> todos: (skill, userId, início, ox, oy, oz, dirX, dirZ, raio) Q começou; o cliente calcula as zonas
		SkillFx = "SkillFx",
		SkillEndFx = "SkillEndFx", -- servidor -> todos: (userId, x, z, raio, força) explosão final do Q
		ObjectHit = "ObjectHit", -- servidor -> dono: ({construções}, {dano}) golpe de um objeto: número e barra de vida
		WindFx = "WindFx", -- servidor -> todos: (userId, objeto, x, z, raio) efeito de um Objeto no Vento
	}),
	Functions = table.freeze({
		CitySnapshot = "CitySnapshot", -- cliente -> servidor: () -> buffer Protocol.Snapshot (entrada/seq perdido)
		BeginBundlePassPurchase = "BeginBundlePassPurchase", -- (bundle) -> (prompt aberto, motivo?): slot reservado no servidor
		BundleStock = "BundleStock", -- () -> { [chave do bundle] = quantas cópias ainda restam }
		Rebirth = "Rebirth", -- () -> sucesso (o servidor confere nível máximo, barra cheia e rebirths)
		Evolve = "Evolve", -- () -> sucesso (sobe todos os níveis pagos; o servidor confere)
		Special = "Special", -- (dirX, dirZ, pontoX?, pontoZ?) -> nome da skill ou nil (Q; o servidor confere vida, forma, recarga e alcance)
		WindCrate = "WindCrate", -- (caixa, 1 ou 3) -> (sucesso, { {Id, Result} } ou motivo) comprar caixa de Objetos com Scrap
		AutoCrate = "AutoCrate", -- (caixa, ou false = desligar) -> (sucesso, motivo) AUTO OPEN; só com o passe. Estado no atributo AutoCrate
		WindStar = "WindStar", -- (objeto) -> (sucesso, motivo) gastar Gears para subir 1★ direto
		-- (ação, arg) -> (sucesso, info): "gift" i · "goal" i · "bonus" · "stay" · "save" · "state". Servidor confere tudo (RetentionService)
		Retention = "Retention",
		ClaimTornadoSkinReward = "ClaimTornadoSkinReward", -- (skin) -> (sucesso, motivo); relogio e posse no servidor
		ClaimSprintTrial = "ClaimSprintTrial", -- () -> sucesso; SPRINT grátis: o servidor confere o tempo de jogo e se já pegou
		GiftPass = "GiftPass", -- (passe, userId) -> (compra aberta, motivo?) presente; o servidor confere e abre a compra (GiftService)
		EquipSkin = "EquipSkin", -- (skin) -> (sucesso, motivo?): seleção cosmética; servidor confere o bundle
		WindSkill = "WindSkill", -- (dirX, dirZ) -> (sucesso, recarga ou motivo) skill do objeto equipado (G); servidor confere tudo
		WindEquip = "WindEquip", -- (objeto) -> (sucesso, motivo) equipar/tirar (o servidor confere os slots)
	}),
})

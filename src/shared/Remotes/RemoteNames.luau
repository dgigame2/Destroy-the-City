--!strict
-- Único lugar onde os nomes de RemoteEvents/RemoteFunctions existem.

return table.freeze({
	Events = table.freeze({
		-- partida nova (AUDITORIA §8.2): só ids e buffers, nunca Instance
		CityDelta = "CityDelta", -- servidor -> todos: (buffer Protocol.Delta) vida/destruição em lote
		Milestone = "Milestone", -- servidor -> todos: (índice, fração) marco 25/50/75/100% alcançado
		RewardGranted = "RewardGranted", -- servidor -> cliente: (text, icon)
		LeaveMatch = "LeaveMatch", -- cliente -> servidor: () sair da run e voltar ao lobby
		PartyPrompt = "PartyPrompt", -- servidor -> dono do quadrado: (padIndex) abrir CREATE PARTY
		PartyClosed = "PartyClosed", -- servidor -> dono: () fechar CREATE PARTY (saiu do quadrado / tempo)
		Notice = "Notice", -- servidor -> cliente: (texto) aviso na tela
		Burst = "Burst", -- cliente -> servidor: (dirX, dirZ) rajada do tornado; recarga e alvo conferidos no servidor
		Died = "Died", -- servidor -> vítima: (nome de quem matou, nível, XP perdido, nível de quem matou) tela de morte
		Killed = "Killed", -- servidor -> quem matou: (nome da vítima, XP ganho) comemoração
		SaveSettings = "SaveSettings", -- cliente -> servidor: (tabela) opções do menu Settings (Logic/Settings limpa)
		Knock = "Knock", -- servidor -> vítima: (vx, vz, segundos) empurrão (sucção); o cliente move o próprio tornado
	}),
	-- UnreliableRemoteEvent: só cosmético (perder um não muda o estado da cidade)
	Unreliable = table.freeze({
		BurstFx = "BurstFx", -- servidor -> todos: (userId, dirX, dirZ) vento ao redor do tornado atacante
		-- servidor -> todos: (skill, userId, início, ox, oy, oz, dirX, dirZ, raio) Q começou; o cliente calcula as zonas
		SkillFx = "SkillFx",
		SkillEndFx = "SkillEndFx", -- servidor -> todos: (userId, x, z, raio, força) explosão final do Q
		WindFx = "WindFx", -- servidor -> todos: (userId, objeto, x, z, raio) efeito de um Objeto no Vento
	}),
	Functions = table.freeze({
		CitySnapshot = "CitySnapshot", -- cliente -> servidor: () -> buffer Protocol.Snapshot (entrada/seq perdido)
		BundleStock = "BundleStock", -- () -> { [chave do bundle] = quantas cópias ainda restam }
		BuyItem = "BuyItem", -- (itemId) -> (sucesso, motivo)
		EquipItem = "EquipItem", -- (itemId) -> sucesso
		ClaimDaily = "ClaimDaily", -- () -> sucesso
		ClaimWeekly = "ClaimWeekly", -- () -> sucesso
		Rebirth = "Rebirth", -- () -> sucesso (o servidor confere nível máximo, barra cheia e rebirths)
		Evolve = "Evolve", -- () -> sucesso (sobe todos os níveis pagos; o servidor confere)
		Special = "Special", -- (dirX, dirZ) -> nome da skill ou nil (Q; o servidor confere vida, forma e recarga)
		CreateParty = "CreateParty", -- (padIndex, {Map, Difficulty, Size}) -> (sucesso, motivo)
		CancelParty = "CancelParty", -- (padIndex) -> () botão BACK
		WindBuy = "WindBuy", -- (objeto) -> (sucesso, motivo) comprar Objeto no Vento com Scrap
		WindStar = "WindStar", -- (objeto) -> (sucesso, motivo) gastar Gears para subir 1★ direto
		WindEquip = "WindEquip", -- (objeto) -> (sucesso, motivo) equipar/tirar (o servidor confere os slots)
	}),
})

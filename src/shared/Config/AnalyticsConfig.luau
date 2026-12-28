--!strict
-- Métricas (AnalyticsService): eventos soltos e economia de Scrap/Gears. Sem funis (removidos em 27/12/2026 para reestruturar).
-- Só o servidor envia, e só em jogo publicado (no Studio some sem erro). Limite do Roblox: 120 + 20 x CCU eventos/min.
local minutes = table.freeze({ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 12, 15, 20, 25, 30, 40, 50, 60, 90, 120 })

return table.freeze({
	-- "First": a 1ª vez de CADA ação na sessão (botão, menu, tipo de construção, nível...), com os segundos desde a
	-- entrada. Fora as ações contadas, vale a 1ª mudança destes atributos do jogador:
	Firsts = table.freeze({
		"TutorialDone",
		"TutorialSkillContact",
		"WindEquipped",
		"Settings",
		"NameTag",
		"AutoCrate",
		"Scrap",
		"Gears",
	}),
	FirstPerMinute = 60, -- fila do "First" (+ FirstPerPlayer por jogador): segura o limite de 120 + 20 x CCU
	FirstPerPlayer = 8,
	PlayMinutes = minutes, -- marcas do "First Minute"
	-- contadores soltos (menu aberto, oferta, compra, skill...): saem juntos; o teto segura o limite de eventos
	CountSeconds = 60,
	CountMax = 8, -- eventos diferentes por jogador a cada envio
	ClientEvents = table.freeze({ Menu = true, Offer = true, Prompt = true, Click = true }), -- o que o cliente pode pedir
	ClientRate = 5, -- pedidos do cliente por segundo
	ClientBurst = 20,
	MoveStuds = 4, -- andar isto desde que ganhou o controle = FirstMove
	-- Economia: atributo do jogador = moeda. Ganhos/gastos somam e saem juntos a cada FlushSeconds (e ao sair).
	Currencies = table.freeze({ Scrap = "Scrap", Gears = "Gears" }),
	FlushSeconds = 30,
})

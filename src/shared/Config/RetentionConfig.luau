--!strict
-- Retenção ("relógios"): presentes por tempo de jogo, metas do dia, ficar no jogo. TODOS os números aqui; A CALIBRAR.
-- Prêmio em XpBar = fração da barra do nível ATUAL na hora de pegar. Scrap = inteiro.

local RetentionConfig = {
	-- Presentes por tempo de jogo NA SESSÃO (conta só com o tornado na partida; não salva, zera ao entrar de novo).
	Gifts = table.freeze({
		table.freeze({ Minutes = 1, XpBar = 0.03, Scrap = 50 }),
		table.freeze({ Minutes = 3, XpBar = 0.05, Scrap = 100 }),
		table.freeze({ Minutes = 6, XpBar = 0.08, Scrap = 150 }),
		table.freeze({ Minutes = 10, XpBar = 0.10, Scrap = 250 }),
		table.freeze({ Minutes = 15, XpBar = 0.15, Scrap = 400 }),
		table.freeze({ Minutes = 20, XpBar = 0.20, Scrap = 600 }),
	}),

	-- Metas do dia: sorteia GoalCount da lista (dia UTC, mesmo sorteio para o mesmo jogador no mesmo dia).
	-- Kind: "Destroy" = construções que caem (classe 1+), "Props" = objetos pequenos (classe 0), "Orbs" = orbs de vento
	-- pegas, "Skills" = usos do Q. O progresso só sobe e é salvo; muda de dia = metas novas.
	GoalCount = 3,
	-- Metas a mais pelo VIP (atributo PerkGoals, posto pelo PerkService). Teto do que o save aceita a mais.
	ExtraGoalsMax = 1,
	Goals = table.freeze({
		table.freeze({ Id = "Destroy30", Kind = "Destroy", Target = 30, XpBar = 0.10, Scrap = 100 }),
		table.freeze({ Id = "Destroy80", Kind = "Destroy", Target = 80, XpBar = 0.20, Scrap = 200 }),
		table.freeze({ Id = "Props60", Kind = "Props", Target = 60, XpBar = 0.08, Scrap = 80 }),
		table.freeze({ Id = "Props150", Kind = "Props", Target = 150, XpBar = 0.15, Scrap = 160 }),
		table.freeze({ Id = "Orbs10", Kind = "Orbs", Target = 10, XpBar = 0.08, Scrap = 80 }),
		table.freeze({ Id = "Orbs30", Kind = "Orbs", Target = 30, XpBar = 0.16, Scrap = 160 }),
		table.freeze({ Id = "Skills5", Kind = "Skills", Target = 5, XpBar = 0.08, Scrap = 80 }),
		table.freeze({ Id = "Skills15", Kind = "Skills", Target = 15, XpBar = 0.15, Scrap = 150 }),
	}),
	-- Bônus por pegar as 3 metas do dia (opcional: 0 desliga).
	AllGoalsXpBar = 0.15,
	AllGoalsScrap = 150,

	-- "Fique no jogo" (ESC/sair): bônus pequeno, no máximo 1 vez a cada StayCooldown segundos (por jogador, por sessão).
	-- O 1º só vale depois de StayMinPlayed segundos jogados (não dá para abrir o ESC ao entrar e pegar).
	Stay = table.freeze({ XpBar = 0.03, Cooldown = 600, MinPlayed = 60 }),

	-- "Salvar agora": no mínimo SaveEvery segundos entre dois saves pedidos por um jogador.
	SaveEvery = 20,

	-- Pedidos ao remote: no máximo RemoteRate por segundo (rajada RemoteBurst) por jogador.
	RemoteRate = 2,
	RemoteBurst = 6,
}

return table.freeze(RetentionConfig)

--!strict
-- Bots de tornado (server/Match/BotService). Regras em Logic/Bots. Distâncias em studs, tempos em segundos.
return table.freeze({
	Rivals = 3, -- tornados além do 1º jogador: cada jogador a mais tira um bot (4 jogadores = nenhum)
	-- ordem de quem fica quando entram jogadores: o forte sai primeiro
	Roles = table.freeze({ "Weak", "Equal", "Strong" }),
	Names = table.freeze({ "BOT Breezy", "BOT Gusty", "BOT Stormy" }),
	Offset = table.freeze({ Weak = -2, Equal = 0, Strong = 2 }), -- níveis em relação ao jogador
	Spread = table.freeze({ Weak = -1, Equal = 0, Strong = 1 }), -- somado metade das vezes (2 ou 3 níveis)
	-- velocidade em relação à do jogador perseguido (sem os bônus dele); Wander = indo de uma construção a outra
	Speed = table.freeze({ Weak = 0.8, Equal = 0.92, Strong = 0.85, Wander = 0.9 }),
	Attack = table.freeze({ Weak = 0, Equal = 2.2, Strong = 2.4 }), -- segundos entre PULLs: uma perseguição inteira não mata quem está com a vida cheia
	Grace = 8, -- depois que um bot larga o jogador, nenhum outro começa por tanto
	MinTargetLevel = 5, -- abaixo disto nenhum bot ataca
	IdleSeconds = 5, -- jogador sem andar nem usar PULL há tanto tempo não é atacado
	IdleStuds = 3,
	Sight = table.freeze({ Base = 45, PerRadius = 3 }), -- distância que enxerga = Base + raio do bot x PerRadius
	Lose = 1.5, -- perde o alvo de vista além de tantas vezes a distância que enxerga
	Chase = table.freeze({ Weak = 0, Equal = 14, Strong = 8 }), -- persegue no máximo tanto
	Rest = table.freeze({ Weak = 0, Equal = 10, Strong = 20 }), -- e depois deixa em paz por tanto
	Spawn = table.freeze({ Min = 90, Max = 170, Tries = 24 }), -- distância do jogador ao nascer e ao passear
	Leash = 380, -- mais longe que isto do jogador: volta para perto
	Respawn = 15,
	Shield = 3, -- escudo ao nascer
	RewardShare = 0.5, -- bônus de XP por derrubar um bot, em relação ao de um jogador (metade do tempo)
	-- farm (28/12): o bot procura a construção mais perto que o nível dele quebra, derruba, ganha XP e sobe de nível
	Farm = table.freeze({
		Rate = 1, -- dano nas construções em relação ao de um jogador igual
		Look = 150, -- studs em volta do bot onde ele procura
		Max = 60, -- construções olhadas por busca
		Avoid = 70, -- não escolhe construção a menos disto de um jogador: não rouba o alvo de ninguém
		Orbit = 0.45, -- velocidade rodando em volta da construção, em relação à do jogador
		GiveUp = 12, -- segundos na mesma construção até trocar
		Pull = 5, -- segundos entre os PULLs que ele usa farmando, sem jogador à vista
	}),
	Tick = 0.1,
})

--!strict
-- Bots de tornado (server/Match/BotService). Regras em Logic/Bots. Distâncias em studs, tempos em segundos.
return table.freeze({
	Rivals = 3, -- tornados além do 1º jogador: cada jogador a mais tira um bot (4 jogadores = nenhum)
	-- ordem de quem fica quando entram jogadores (30/12): sai primeiro o parecido, depois o fraco; o forte é o último
	Roles = table.freeze({ "Strong", "Weak", "Equal" }),
	-- nome sorteado para cada bot; aparece na tela de derrota e no feed, como o de um jogador
	Names = table.freeze({
		"Leo",
		"Mia_07",
		"Jayden",
		"Nico",
		"Lunaa",
		"Theo22",
		"Kai",
		"Sofi",
		"Zeke",
		"Bella_x",
		"Davi",
		"Rubyy",
	}),
	Offset = table.freeze({ Weak = -3, Equal = -1 }), -- níveis em relação ao jogador
	StrongFrom = 21, -- o forte é o nível dos sonhos: fica no 21
	StrongAhead = 2, -- e, do 20 em diante, sempre este tanto acima do jogador
	-- velocidade em relação à do jogador perseguido (sem os bônus dele); Wander = indo de uma construção a outra
	Speed = table.freeze({ Weak = 0.8, Equal = 0.92, Strong = 0.85, Wander = 0.9 }),
	Attack = table.freeze({ Weak = 0, Equal = 2.2, Strong = 2.4 }), -- segundos entre PULLs: uma perseguição inteira não mata quem está com a vida cheia
	Sight = table.freeze({ Base = 45, PerRadius = 3 }), -- distância que enxerga = Base + raio do bot x PerRadius
	Lose = 1.5, -- perde o alvo de vista além de tantas vezes a distância que enxerga
	Chase = table.freeze({ Weak = 0, Equal = 14, Strong = 8 }), -- persegue no máximo por tanto
	Rest = table.freeze({ Weak = 0, Equal = 10, Strong = 20 }), -- e depois deixa em paz por tanto
	Spawn = table.freeze({ Min = 220, Tries = 400 }), -- distância mínima dos jogadores ao nascer; construções sorteadas
	Apart = 500, -- espalhados: não farma a menos disto de outro bot (o mapa tem uns 2500 x 2200)
	-- anda pela cidade como um jogador: sem casa fixa, quase sem parar
	Travel = 40, -- segundos no máximo indo até outra parte do mapa
	Pause = table.freeze({ Min = 0, Max = 0.4 }), -- respiro depois de cada construção
	Turn = 0.35, -- quanto da nova direção entra a cada Tick (1 = vira de uma vez)
	-- caça: de vez em quando um bot (Equal ou Strong) vai andando até um jogador que pode ser atacado
	Hunt = table.freeze({
		Every = table.freeze({ Min = 60, Max = 120 }), -- segundos entre uma caça e outra do mesmo bot; no resto, farma
		Range = 900, -- até tanto de distância
		MinLevel = 5, -- jogador abaixo disto só é atacado se bater primeiro
		IdleSeconds = 5, -- nem quem está sem andar nem usar PULL há tanto tempo
		IdleStuds = 3,
		Grace = 8, -- depois que um bot larga o jogador, nenhum outro começa por tanto
	}),
	-- o jogador mudou de nível: um bot de cada vez acompanha, com esta espera antes de cada um (dividida pelo atraso)
	Grow = table.freeze({ Min = 6, Max = 14 }),
	Respawn = 15,
	BodySeconds = 1, -- o corpo do derrotado fica mais isso no servidor (client/City/KillFx copia dele)
	Shield = 3, -- escudo ao nascer
	RewardShare = 0.5, -- bônus de XP por derrubar um bot, em relação ao de um jogador (metade do tempo)
	-- farm: procura a construção mais perto que o nível dele quebra e derruba. Não dá XP: o nível só acompanha o do jogador
	Farm = table.freeze({
		Rate = 1.35, -- dano nas construções em relação ao de um jogador sem bônus
		Look = 150, -- studs em volta do bot onde ele procura
		Max = 250, -- objetos olhados por busca (cerca e planta contam)
		Avoid = 70, -- não escolhe construção a menos disto de um jogador: não rouba o alvo de ninguém
		Orbit = 0.8, -- velocidade rodando em volta da construção, em relação à do jogador
		GiveUp = 12, -- segundos na mesma construção até trocar
		Pull = 2.5, -- segundos entre os PULLs que ele usa farmando, sem jogador no alcance
	}),
	Tick = 0.1,
})

--!strict
-- PvP entre tornados. Fórmulas em Logic/Pvp (testadas no Lune); servidor em server/Match/PvpService.
-- Vida = Hp.Base * Hp.Growth^(nível-1): nível 1 = 100, nível 16 = ~1.540.

return table.freeze({
	Hp = table.freeze({ Base = 100, Growth = 1.2 }),

	-- PULL (clique / botão no celular; antes BLAST): puxa o que está no cone da frente e solta uma micro explosão.
	-- Burst = o golpe base (toque rápido); Pull = puxão e carga ao segurar.
	Burst = table.freeze({
		Cooldown = 0.6, -- segundos (conferido no servidor)
		Reach = 1.5, -- alcance = raio do tornado x isto + ReachExtra
		ReachExtra = 6,
		MinDot = 0.5, -- cone de ~120°
		HpShare = 0.12, -- dano em tornados = 12% da vida máxima de QUEM ataca (igual contra igual: ~9 rajadas)
		CitySeconds = 0.6, -- dano em construções = este tanto de segundos do dano passivo
	}),
	-- Segurar carrega (hora do servidor): até TapSeconds conta como toque; carga cheia em MaxHold.
	-- Carga cheia: alcance x HoldReach e explosão x HoldDamage. Segurar NÃO pode render mais dano por segundo que
	-- tocar sem parar (1 s segurando + recarga = 18% em 1,6 s; tocar = 12% a cada 0,6 s): a vantagem é o alcance.
	-- Puxão em tornado (PvP): só iguais ou menores, no máximo PlayerStuds por uso, e quem foi puxado fica
	-- ImmuneSeconds sem poder ser puxado de novo (ainda leva dano). Explosão sai PullSeconds depois do puxão.
	Pull = table.freeze({
		TapSeconds = 0.15,
		MaxHold = 1.0,
		HoldReach = 1.5,
		HoldDamage = 1.5,
		HoldSpeed = 0.6, -- velocidade de andar enquanto segura
		PullSeconds = 0.2,
		PlayerStuds = 4,
		ImmuneSeconds = 1.5,
		MaxCharging = 4, -- segurando há mais que isto sem soltar (cliente travado/exploit): o servidor solta a carga
	}),
	-- Animação do PULL (client/City/PullFx): fios de vento espiralando PARA DENTRO durante Pull.PullSeconds e um pop.
	-- Streaks x QualityTier.Particles x Effects/100 (mínimo MinStreaks). Spin = radianos girados no puxão.
	-- Pop: bola+anel que crescem até PopSize x raio (x alcance da carga) em PopSeconds. Charge = anel no chão ao segurar.
	PullFx = table.freeze({
		Streaks = 10,
		MinStreaks = 3,
		Spin = 2.2,
		Thickness = 0.12, -- x raio do tornado
		Length = 0.9, -- x raio do tornado
		PopSize = 1.6,
		PopSeconds = 0.18,
		ChargeAlpha = 0.65,
		Color = table.freeze({ 223, 247, 255 }),
		PopColor = table.freeze({ 140, 220, 255 }),
	}),

	-- Skills (Q) de cada forma: Config/SkillConfig.

	-- Escudo ao nascer (atacar tira). O do EVOLVE dura a animação (TornadoConfig.Evolve) e não deixa atacar jogadores.
	Shield = table.freeze({ Spawn = 5 }),

	-- Regenera fora de combate: Share da vida máxima por segundo, depois de Delay segundos sem levar dano
	Regen = table.freeze({ Delay = 4, Share = 0.05 }),

	-- Só luta quem tem até LevelGap níveis de diferença. Quem já está brigando continua podendo por FightSeconds
	-- depois do último golpe (evoluir não serve para fugir). NoticeEvery = intervalo do aviso na tela.
	LevelGap = 3,
	FightSeconds = 10,
	NoticeEvery = 3,

	-- Quem mata ganha este tanto da barra de XP do nível da vítima
	KillXpShare = 0.25,
})

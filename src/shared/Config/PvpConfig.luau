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
		SlowAfter = 0.3, -- só fica lento depois de segurar este tanto (segundos); toque/clique rápido não desacelera
		PullSeconds = 0.2,
		PlayerStuds = 4,
		ImmuneSeconds = 1.5,
		MaxCharging = 4, -- segurando há mais que isto sem soltar (cliente travado/exploit): o servidor solta a carga
	}),
	-- Celular: tocar na tela (fora de botões/analógico) = PULL. Toque que se mexe mais que SlopPx ou dura mais que
	-- TapSeconds sem soltar não é tap: se ficou parado vira segurar (carga), se mexeu é câmera e é ignorado.
	TouchTap = table.freeze({ SlopPx = 12, TapSeconds = 0.25 }),

	-- Animação do PULL (client/City/PullFx). Sem disco no chão (Neon grande no chão vira mancha branca): só fios de vento
	-- (Parts finas) acima do chão. Streaks x QualityTier.Particles x Effects/100 (mínimo MinStreaks).
	--   Toque: fios entram em espiral pelo cone da frente (Spin = radianos girados) durante Pull.PullSeconds + pop.
	--   Segurando (só o jogador local): Swirl fios giram no pé do tornado, no MESMO sentido dele (SpinDir), puxando
	--   para dentro: raio vai de SwirlOut para SwirlIn (x raio do tornado) a cada SwirlLoop segundos.
	--   Soltar com carga: ReleaseStreaks fios em volta do tornado INTEIRO entrando em espiral (ReleaseSpin).
	--   Pop: bola translúcida na frente do tornado, acima do chão.
	PullFx = table.freeze({
		Streaks = 10,
		MinStreaks = 3,
		Spin = 2.2,
		Thickness = 0.12, -- x raio do tornado
		Length = 0.9, -- x raio do tornado
		MinHeight = 0.6, -- studs acima do chão (nunca encosta nele)
		PopSize = 1.6,
		PopSeconds = 0.18,
		Swirl = 8,
		SwirlSpeed = 5, -- rad/s
		SwirlLoop = 0.5,
		SwirlOut = 1.7,
		SwirlIn = 0.9,
		SpinDir = -1, -- o corpo gira com CFrame.Angles(0, +a, 0): no plano X/Z isso é ângulo diminuindo
		ReleaseStreaks = 14,
		ReleaseSpin = 3.2,
		ReleaseMinCharge = 0.1, -- carga mínima para a animação em volta do tornado todo
		Color = table.freeze({ 223, 247, 255 }),
		PopColor = table.freeze({ 140, 220, 255 }),
	}),

	-- Skills (Q) de cada forma: Config/SkillConfig.

	-- Proteção ao recompor (derrota em PvP) ou nascer: Spawn segundos a partir do controle de volta.
	-- Quem está protegido NÃO ataca jogadores (nem puxa/empurra), mas pode destruir a cidade. O do EVOLVE dura a
	-- animação (TornadoConfig.Evolve) e também não deixa atacar jogadores.
	Shield = table.freeze({ Spawn = 15 }),
	-- Derrota em PvP: perde DeathXpLoss (fração) do XP já acumulado na barra do nível atual. Nunca cai de nível,
	-- forma nem rebirth; moedas e coleção ficam. O jogador pode reviver (Revive Here / Revive & Evolve).
	DeathXpLoss = 0.25,

	-- Regenera fora de combate: Share da vida máxima por segundo, depois de Delay segundos sem levar dano
	Regen = table.freeze({ Delay = 4, Share = 0.05 }),

	-- Só luta quem tem até LevelGap níveis de diferença. Quem já está brigando continua podendo por FightSeconds
	-- depois do último golpe (evoluir não serve para fugir). NoticeEvery = intervalo do aviso na tela.
	LevelGap = 3, -- inclusive, nos dois sentidos
	RebirthGap = 2, -- diferença máxima de rebirths (proposta; mesmo nível com muito mais rebirth rende mais dano de cidade)
	FightSeconds = 10,
	NoticeEvery = 3,

	-- Recompensa de derrubar outro tornado (experimento): +Share de XP de DESTRUIÇÃO por Seconds. Não tira XP de
	-- ninguém, não acumula nem renova enquanto ativo, não vale Scrap/Gears/outras fontes. PairCooldown = segundos
	-- até a MESMA dupla (nos dois sentidos) render recompensa (bônus e placar) de novo.
	DestroyBoost = table.freeze({ Share = 0.15, Seconds = 30 }),
	PairCooldown = 120,
})

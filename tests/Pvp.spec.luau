-- PvP entre tornados: vida, morte, rajada, equilíbrio, entrada do cliente.
local Pvp = require("../src/shared/Logic/Pvp")
local Tornado = require("../src/shared/Logic/Tornado")
local cfg = require("../src/shared/Config/PvpConfig")
local tcfg = require("../src/shared/Config/TornadoConfig")

return function(t)
	t.test("escudo de quem abate dura até a vida voltar a subir", function()
		t.truthy(cfg.Shield.Kill > cfg.Regen.Delay)
	end)

	t.test("objeto fere menos que o PULL, por golpe e por segundo", function()
		t.truthy(cfg.ObjectHit.HpShare < cfg.Burst.HpShare)
		t.truthy(cfg.ObjectHit.HpShare / cfg.ObjectHit.Every <= cfg.Burst.HpShare / cfg.Burst.Cooldown)
	end)

	t.test("vida cresce com o nível", function()
		t.near(Pvp.maxHp(cfg, 1), cfg.Hp.Base)
		for level = 2, tcfg.MaxLevels[#tcfg.MaxLevels] do
			t.truthy(Pvp.maxHp(cfg, level) > Pvp.maxHp(cfg, level - 1))
		end
	end)

	t.test("tutorial não terminado: não apanha nem ataca; feito ou sem save não bloqueia", function()
		t.equal(Pvp.learning(true, false), "victim")
		t.equal(Pvp.learning(false, true), "attacker")
		t.equal(Pvp.learning(false, false), "attacker")
		t.equal(Pvp.learning(true, true), nil)
		t.equal(Pvp.learning(nil, nil), nil)
	end)

	t.test(
		"só luta até 3 níveis de diferença (inclusive, nos dois sentidos); briga em andamento continua",
		function()
			t.equal(cfg.LevelGap, 3)
			t.truthy(Pvp.canFight(cfg, 5, 8, 0))
			t.truthy(Pvp.canFight(cfg, 8, 5, 0))
			t.equal(Pvp.canFight(cfg, 5, 9, 0), false)
			t.equal(Pvp.canFight(cfg, 9, 5, -1), false)
			t.truthy(Pvp.canFight(cfg, 5, 9, 0.1))
		end
	)

	t.test("mesmo nível mas rebirths muito distantes não luta (nos dois sentidos)", function()
		-- os dois com 20+: a diferença de nível não importa (a de rebirth continua)
		t.truthy(Pvp.canFight(cfg, 20, 60, 0))
		t.truthy(Pvp.canFight(cfg, 60, 20, 0))
		t.equal(Pvp.canFight(cfg, 19, 23, 0), false)
		t.equal(Pvp.canFight(cfg, 20, 60, 0, 6, 10), false)
		t.truthy(Pvp.canFight(cfg, 5, 5, 0, 3, 3 + cfg.RebirthGap))
		t.truthy(Pvp.canFight(cfg, 5, 5, 0, 3 + cfg.RebirthGap, 3))
		t.equal(Pvp.canFight(cfg, 5, 5, 0, 0, cfg.RebirthGap + 1), false)
		t.equal(Pvp.canFight(cfg, 5, 5, 0, cfg.RebirthGap + 1, 0), false)
		t.truthy(Pvp.canFight(cfg, 5, 5, 0)) -- sem rebirths informados = 0
	end)

	t.test("derrota em PvP: regras de config", function()
		t.equal(require("../src/shared/Config/MovementConfig").RespawnSeconds, 3)
		t.equal(cfg.Shield.Spawn, 15)
		t.equal(cfg.Shield.Evolve, 2)
		t.truthy(cfg.Shield.Evolve >= require("../src/shared/Config/TornadoConfig").Evolve.FormSeconds) -- cobre a animação
		t.equal(cfg.DeathXpLoss, 0.25)
		t.equal(cfg.DestroyBoost.Share, 0.15)
		t.equal(cfg.DestroyBoost.Seconds, 30)
		t.equal(cfg.PairCooldown, 120)
	end)

	t.test(
		"morte SEM jogador (/kill, reset): barra vazia perde exatamente um nível e nunca cai abaixo de 1",
		function()
			t.equal(Pvp.levelAfterDeath(8, 0), 7)
			t.equal(Pvp.levelAfterDeath(1, 0), 1)
			t.equal(Pvp.levelAfterDeath(tcfg.MaxLevels[#tcfg.MaxLevels], 0), tcfg.MaxLevels[#tcfg.MaxLevels] - 1)
		end
	)

	t.test("morte com qualquer XP acumulado mantém o nível", function()
		t.equal(Pvp.levelAfterDeath(8, 2), 8)
		t.equal(Pvp.levelAfterDeath(8, Tornado.xpToNext(tcfg, 8)), 8)
	end)

	t.test("derrota por jogador: perde 25% do XP da barra, arredondado, nunca negativo", function()
		local after, lost = Pvp.xpAfterDeath(cfg, 100)
		t.equal(after, 75)
		t.equal(lost, 25)
		after, lost = Pvp.xpAfterDeath(cfg, 0) -- XP 0 não vira negativo e não custa nível
		t.equal(after, 0)
		t.equal(lost, 0)
		after, lost = Pvp.xpAfterDeath(cfg, 10) -- 2,5 arredonda para 3
		t.equal(lost, 3)
		t.equal(after, 7)
		after, lost = Pvp.xpAfterDeath(cfg, 1) -- 0,25 arredonda para 0
		t.equal(after, 1)
		t.equal(lost, 0)
		after, lost = Pvp.xpAfterDeath(cfg, -5) -- lixo vira 0
		t.equal(after, 0)
		for xp = 0, 500 do
			local a, l = Pvp.xpAfterDeath(cfg, xp)
			t.truthy(a >= 0 and l >= 0 and a + l == xp)
		end
	end)

	t.test("regenera só depois do atraso, sem passar do máximo, e morto não regenera", function()
		t.equal(Pvp.regen(cfg, 50, 100, cfg.Regen.Delay - 0.1, 1), 50)
		t.near(Pvp.regen(cfg, 50, 100, cfg.Regen.Delay, 1), 50 + 100 * cfg.Regen.Share)
		t.equal(Pvp.regen(cfg, 99.9, 100, 99, 10), 100)
		t.equal(Pvp.regen(cfg, 0, 100, 99, 1), 0)
	end)

	t.test("vida mantém a porcentagem ao mudar o máximo", function()
		t.near(Pvp.rescale(50, 100, 200), 100)
		t.near(Pvp.rescale(10, 0, 200), 200)
	end)

	t.test("direção do cliente: lixo é recusado, válida é normalizada", function()
		t.equal(Pvp.direction(nil, 1), nil)
		t.equal(Pvp.direction("1", 1), nil)
		t.equal(Pvp.direction(0, 0), nil)
		t.equal(Pvp.direction(0 / 0, 1), nil)
		t.equal(Pvp.direction(math.huge, 1), nil)
		local x, z = Pvp.direction(3, 4)
		t.near(x :: number, 0.6)
		t.near(z :: number, 0.8)
	end)

	t.test("cone da rajada: na frente e perto acerta; atrás ou longe não", function()
		t.truthy(Pvp.inFront(0, 0, 1, 0, 5, 1, 10, 0.5))
		t.equal(Pvp.inFront(0, 0, 1, 0, -5, 0, 10, 0.5), false)
		t.equal(Pvp.inFront(0, 0, 1, 0, 11, 0, 10, 0.5), false)
		t.truthy(Pvp.inFront(0, 0, 1, 0, 0, 0, 10, 0.5)) -- em cima
	end)

	t.test("PULL: o alcance cresce com a carga", function()
		local near = Pvp.pullReach(cfg, 10, 0)
		t.near(near, 10 * cfg.Burst.Reach + cfg.Burst.ReachExtra)
		t.near(Pvp.pullReach(cfg, 10, 1), near * cfg.Pull.HoldReach)
	end)

	t.test("cone (skill de objeto): construção atingida é a que o cone toca", function()
		local dot = 0.5
		t.truthy(Pvp.coneBox(0, 0, 1, 0, 30, dot, { 20, -5, 40, 5 })) -- em frente, só a borda no alcance
		t.truthy(Pvp.coneBox(0, 0, 1, 0, 30, dot, { -2, -2, 2, 2 })) -- em cima
		t.truthy(Pvp.coneBox(0, 0, 1, 0, 30, dot, { 5, 10, 15, 40 })) -- comprida, tocada pelo lado do cone
		t.equal(Pvp.coneBox(0, 0, 1, 0, 30, dot, { 31, -5, 40, 5 }), false) -- longe
		t.equal(Pvp.coneBox(0, 0, 1, 0, 30, dot, { -20, -5, -5, 5 }), false) -- atrás
		t.equal(Pvp.coneBox(0, 0, 1, 0, 30, dot, { -5, 15, 2, 25 }), false) -- ao lado
	end)

	t.test("rajada: tornados do mesmo nível encostados se acertam em qualquer nível", function()
		for level = 1, tcfg.MaxLevels[#tcfg.MaxLevels] do
			local r = Tornado.radius(tcfg, level)
			-- vítima na frente, borda com borda (centros a 2 raios)
			t.truthy(Pvp.burstHits(cfg, 0, 0, 2 * r, 0, r, r, 0), `nível {level}`)
		end
	end)

	t.test("PULL: círculo inteiro, acerta igual de qualquer lado até o alcance", function()
		local r = 10
		local reach = Pvp.pullReach(cfg, r, 0) + r
		for angle = 0, 330, 30 do
			local x, z = math.cos(math.rad(angle)), math.sin(math.rad(angle))
			t.truthy(Pvp.burstHits(cfg, 0, 0, x * (reach - 0.1), z * (reach - 0.1), r, r, 0))
			t.equal(Pvp.burstHits(cfg, 0, 0, x * (reach + 0.1), z * (reach + 0.1), r, r, 0), false)
		end
	end)

	t.test(
		"PvP equilibrado: mesmo nível = mesma vida e mesmo dano; 1 nível de diferença não decide sozinho",
		function()
			for level = 1, tcfg.MaxLevels[#tcfg.MaxLevels] do
				local hp = Pvp.maxHp(cfg, level)
				local hit = cfg.Burst.HpShare * Pvp.maxHp(cfg, level)
				t.equal(math.ceil(hp / hit), math.ceil(1 / cfg.Burst.HpShare)) -- igual contra igual: mesmas rajadas
			end
			for level = 1, tcfg.MaxLevels[#tcfg.MaxLevels] - 1 do
				local small = math.ceil(Pvp.maxHp(cfg, level + 1) / (cfg.Burst.HpShare * Pvp.maxHp(cfg, level)))
				local big = math.ceil(Pvp.maxHp(cfg, level) / (cfg.Burst.HpShare * Pvp.maxHp(cfg, level + 1)))
				t.truthy(small - big <= 4) -- o menor precisa de no máximo 4 rajadas a mais
			end
		end
	)

	t.test("PULL: carga pelo tempo segurado (toque = 0, cheia no máximo, lixo = 0)", function()
		local p = cfg.Pull
		t.equal(Pvp.pullCharge(cfg, 0), 0)
		t.equal(Pvp.pullCharge(cfg, p.TapSeconds), 0)
		t.equal(Pvp.pullCharge(cfg, p.MaxHold), 1)
		t.equal(Pvp.pullCharge(cfg, 999), 1) -- cliente não ganha nada segurando além do máximo
		t.equal(Pvp.pullCharge(cfg, -5), 0)
		t.equal(Pvp.pullCharge(cfg, 0 / 0), 0)
		t.equal(Pvp.pullCharge(cfg, "1"), 0)
		local half = Pvp.pullCharge(cfg, (p.TapSeconds + p.MaxHold) / 2)
		t.near(half, 0.5)
	end)

	t.test("PULL: segurar não dá mais dano por segundo que tocar sem parar", function()
		local p = cfg.Pull
		for held = p.TapSeconds, p.Hold.Seconds, 0.05 do
			local cycle = held + cfg.Burst.Cooldown
			t.truthy((held * p.Hold.HpShare + cfg.Burst.HpShare) / cycle <= cfg.Burst.HpShare / cfg.Burst.Cooldown)
			t.truthy((held * p.Hold.City + cfg.Burst.CitySeconds) / cycle <= cfg.Burst.CitySeconds / cfg.Burst.Cooldown)
		end
		t.truthy(p.PullSeconds < cfg.Burst.Cooldown) -- puxão + explosão cabem na recarga
	end)

	t.test("PULL segurado: puxa depois do tempo de toque e até o servidor soltar", function()
		local p = cfg.Pull
		t.equal(Pvp.pullHolding(cfg, 0), false)
		t.equal(Pvp.pullHolding(cfg, -0.3), false) -- apertou na recarga
		t.equal(Pvp.pullHolding(cfg, p.TapSeconds), false)
		t.truthy(Pvp.pullHolding(cfg, p.TapSeconds + 0.01))
		t.truthy(Pvp.pullHolding(cfg, p.Hold.Seconds)) -- o cliente solta antes do limite do servidor
		t.equal(Pvp.pullHolding(cfg, p.MaxCharging + 0.01), false)
	end)

	t.test("PULL: alcance maior segurando acerta mais longe", function()
		local r = Tornado.radius(tcfg, 5)
		local reach = r * cfg.Burst.Reach + cfg.Burst.ReachExtra + r
		t.equal(Pvp.burstHits(cfg, 0, 0, reach + 1, 0, r, r, 0), false)
		t.truthy(Pvp.burstHits(cfg, 0, 0, reach + 1, 0, r, r, 1))
	end)

	t.test("PULL em tornado: só iguais ou menores, com imunidade, no máximo PlayerStuds", function()
		t.truthy(Pvp.canPullPlayer(5, 5, 0))
		t.truthy(Pvp.canPullPlayer(5, 3, 0))
		t.equal(Pvp.canPullPlayer(5, 6, 0), false) -- maior leva dano, mas não se mexe
		t.equal(Pvp.canPullPlayer(5, 3, 0.5), false) -- imune
		t.equal(Pvp.pullStuds(cfg, 100, 10), cfg.Pull.PlayerStuds)
		t.near(Pvp.pullStuds(cfg, 12, 10), 2) -- não passa da borda do funil
		t.equal(Pvp.pullStuds(cfg, 5, 10), 0)
	end)

	t.test("tela de morte: % da barra (inteiro, até 100) e se já dava para evoluir", function()
		local need = Tornado.xpToNext(tcfg, 5)
		local pct, could = Pvp.deathProgress(tcfg, 5, need * 0.826)
		t.equal(pct, 82)
		t.equal(could, false)
		pct, could = Pvp.deathProgress(tcfg, 5, need * 3)
		t.equal(pct, 100)
		t.equal(could, true)
		t.equal((Pvp.deathProgress(tcfg, 5, 0)), 0)
	end)

	t.test("lentidão do PULL só depois de SlowAfter segurando; toque não desacelera", function()
		local p = cfg.Pull
		t.truthy(p.SlowAfter > 0 and p.SlowAfter < p.MaxHold)
		t.equal(Pvp.pullSpeed(cfg, 0), 1)
		t.equal(Pvp.pullSpeed(cfg, p.SlowAfter), 1)
		t.equal(Pvp.pullSpeed(cfg, p.SlowAfter + 0.01), p.HoldSpeed)
		t.equal(Pvp.pullSpeed(cfg, p.MaxHold), p.HoldSpeed)
		t.equal(Pvp.pullSpeed(cfg, -1), 1)
		t.equal(Pvp.pullSpeed(cfg, 0 / 0), 1)
		t.equal(Pvp.pullSpeed(cfg, "x"), 1)
	end)

	t.test("tap na tela: pouco movimento e rápido; arrasto ou toque longo não é tap", function()
		local c = cfg.TouchTap
		t.truthy(Pvp.isTap(cfg, 0, 0.1))
		t.truthy(Pvp.isTap(cfg, c.SlopPx, c.TapSeconds))
		t.equal(Pvp.isTap(cfg, c.SlopPx + 1, 0.1), false)
		t.equal(Pvp.isTap(cfg, 0, c.TapSeconds + 0.01), false)
	end)

	t.test("a recarga só zera em forma nova (maior que a já usada) ou rebirth; ir e voltar não zera", function()
		local reset, best = Pvp.formReset(4, 5, false) -- evoluiu para a forma 5
		t.truthy(reset)
		t.equal(best, 5)
		reset, best = Pvp.formReset(5, 5, false) -- subiu de nível na mesma forma
		t.equal(reset, false)
		reset, best = Pvp.formReset(5, 4, false) -- morreu e caiu de forma
		t.equal(reset, false)
		t.equal(best, 5) -- a maior continua 5: voltar à 5 não zera
		reset, best = Pvp.formReset(best, 5, false)
		t.equal(reset, false)
		reset, best = Pvp.formReset(24, 1, true) -- rebirth: forma volta a 1
		t.truthy(reset)
		t.equal(best, 1)
		reset, best = Pvp.formReset(best, 2, false) -- e cada forma nova depois dele zera de novo
		t.truthy(reset)
		t.equal(best, 2)
	end)
end

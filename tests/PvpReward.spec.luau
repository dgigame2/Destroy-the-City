-- Recompensa de PvP: intervalo por dupla (120 s, nos dois sentidos), id por derrota, bônus de XP de destruição.
local Reward = require("../src/shared/Logic/PvpReward")
local Tornado = require("../src/shared/Logic/Tornado")
local cfg = require("../src/shared/Config/PvpConfig")
local tcfg = require("../src/shared/Config/TornadoConfig")

return function(t)
	t.test("dupla: mesma chave nos dois sentidos", function()
		t.equal(Reward.pairKey(5, 9), Reward.pairKey(9, 5))
		t.truthy(Reward.pairKey(5, 9) ~= Reward.pairKey(5, 10))
	end)

	t.test("primeira derrota rende; a mesma dupla nos dois sentidos espera PairCooldown", function()
		local l = Reward.newLedger()
		t.truthy(Reward.claim(l, cfg, 1, 2, "2#1", 100))
		t.equal(Reward.claim(l, cfg, 1, 2, "2#2", 101), false) -- mesma direção
		t.equal(Reward.claim(l, cfg, 2, 1, "1#1", 102), false) -- trocar de lado não ajuda
		t.equal(Reward.claim(l, cfg, 2, 1, "1#2", 100 + cfg.PairCooldown - 0.01), false)
		t.truthy(Reward.claim(l, cfg, 2, 1, "1#3", 100 + cfg.PairCooldown))
	end)

	t.test("outra dupla não é afetada (terceiro jogador interferindo)", function()
		local l = Reward.newLedger()
		t.truthy(Reward.claim(l, cfg, 1, 2, "2#1", 100))
		t.truthy(Reward.claim(l, cfg, 3, 2, "2#2", 101))
		t.truthy(Reward.claim(l, cfg, 1, 3, "3#1", 102))
	end)

	t.test("mesma derrota (id) chamada de novo nunca paga duas vezes, nem depois do intervalo", function()
		local l = Reward.newLedger()
		t.truthy(Reward.claim(l, cfg, 1, 2, "2#1", 100))
		t.equal(Reward.claim(l, cfg, 1, 2, "2#1", 100 + cfg.PairCooldown + 5), false)
	end)

	t.test("ninguém ganha de si mesmo", function()
		t.equal(Reward.claim(Reward.newLedger(), cfg, 4, 4, "4#1", 0), false)
	end)

	t.test("prune apaga só o expirado", function()
		local l = Reward.newLedger()
		Reward.claim(l, cfg, 1, 2, "2#1", 0)
		Reward.claim(l, cfg, 3, 4, "4#1", 100)
		Reward.prune(l, cfg.PairCooldown) -- só a primeira expirou
		t.equal(l.Pairs[Reward.pairKey(1, 2)], nil)
		t.equal(l.Defeats["2#1"], nil)
		t.truthy(l.Pairs[Reward.pairKey(3, 4)] ~= nil)
		t.truthy(l.Defeats["4#1"] ~= nil)
	end)

	t.test("bônus: +15% por 30 s, sem renovar nem acumular enquanto ativo", function()
		local untilAt = Reward.boostUntil(cfg, 0, 1000, false)
		t.equal(untilAt, 1030)
		t.equal(Reward.boostUntil(cfg, 1030, 1010, false), nil) -- ativo: nada muda
		t.equal(Reward.boostUntil(cfg, 1030, 1029.9, false), nil)
		t.equal(Reward.boostUntil(cfg, 1030, 1030, false), 1060) -- acabou: novo
		t.near(Reward.multiplier(cfg, 1030, 1010), 1.15)
		t.equal(Reward.multiplier(cfg, 1030, 1030), 1)
	end)

	t.test("no teto absoluto não promete bônus", function()
		local maxRebirths = Tornado.maxRebirths(tcfg)
		local maxLevel = Tornado.maxLevel(tcfg, maxRebirths)
		local full = Tornado.xpToNext(tcfg, maxLevel)
		t.truthy(Reward.capped(tcfg, maxLevel, full, maxRebirths))
		t.equal(Reward.capped(tcfg, maxLevel, full - 1, maxRebirths), false)
		t.equal(Reward.capped(tcfg, maxLevel - 1, full, maxRebirths), false)
		t.equal(Reward.capped(tcfg, maxLevel, full, maxRebirths - 1), false) -- ainda dá rebirth: XP conta
		t.equal(Reward.boostUntil(cfg, 0, 5, true), nil)
	end)

	t.test("rota de XP: trocar eliminações rende no máximo um bônus por 120 s por dupla", function()
		-- dupla alternando vitórias a cada 5 s por 10 minutos: quantas recompensas?
		local l = Reward.newLedger()
		local paid, winner, loser = 0, 1, 2
		for i = 0, 119 do
			if Reward.claim(l, cfg, winner, loser, `{loser}#{i}`, i * 5) then
				paid += 1
			end
			winner, loser = loser, winner
		end
		t.equal(paid, 5) -- 600 s / 120 s
		-- bônus: no máximo 30 s de +15% a cada 120 s = +3,75% de XP médio de destruição (teto de ganho do abuso)
		local avg = cfg.DestroyBoost.Share * cfg.DestroyBoost.Seconds / cfg.PairCooldown
		t.near(avg, 0.0375)
	end)
end

-- Bots de tornado: quantidade, nível, quem é atacado, fuga e perseguição.
local Bots = require("../src/shared/Logic/Bots")
local Pvp = require("../src/shared/Logic/Pvp")
local cfg = require("../src/shared/Config/BotConfig")
local pvp = require("../src/shared/Config/PvpConfig")

return function(t)
	t.test("completa 3 rivais e cada jogador a mais tira um", function()
		for players, want in { [0] = 0, [1] = 3, [2] = 2, [3] = 1, [4] = 0, [9] = 0 } do
			t.equal(Bots.count(cfg, players), want)
		end
	end)
	t.test("níveis: forte 21 para cima, fraco 3 abaixo, parecido 1 abaixo; os dois de baixo dá para bater", function()
		t.equal(Bots.level(cfg, "Weak", 10, 100), 7)
		t.equal(Bots.level(cfg, "Equal", 10, 100), 9)
		t.equal(Bots.level(cfg, "Weak", 2, 100), 1)
		t.equal(Bots.level(cfg, "Equal", 1, 100), 1)
		for level = 1, 100 do
			local strong = Bots.level(cfg, "Strong", level, 100)
			t.truthy(strong >= 21 and strong <= 100)
		end
		t.equal(Bots.level(cfg, "Strong", 6, 100), Bots.level(cfg, "Strong", 5, 100) + 1) -- sobe junto
		t.truthy(-cfg.Offset.Weak <= pvp.LevelGap)
	end)
	t.test("entra jogador: sai o parecido, depois o fraco, e o forte por último", function()
		t.equal(cfg.Roles[Bots.count(cfg, 1)], "Equal")
		t.equal(cfg.Roles[Bots.count(cfg, 2)], "Weak")
		t.equal(cfg.Roles[Bots.count(cfg, 3)], "Strong")
	end)
	t.test("sobem um de cada vez, com espera; muito atraso espera menos", function()
		t.equal(Bots.growWait(cfg, 1, 0), cfg.Grow.Min)
		t.equal(Bots.growWait(cfg, 1, 1), cfg.Grow.Max)
		t.equal(Bots.growWait(cfg, 4, 1), cfg.Grow.Max / 4)
	end)
	t.test("espalhados: longe dos outros vale mais que perto de quem anda", function()
		t.truthy(Bots.spread(cfg, cfg.Apart, 2000) > Bots.spread(cfg, cfg.Apart / 2, 100))
		t.truthy(Bots.spread(cfg, cfg.Apart * 2, 100) > Bots.spread(cfg, cfg.Apart * 3, 900))
	end)
	t.test("acompanha o jogador no lugar: sobe um nível por vez, desce de uma vez", function()
		t.equal(Bots.follow(8, 8), 8)
		t.equal(Bots.follow(8, 9), 9)
		t.equal(Bots.follow(8, 14), 9)
		t.equal(Bots.follow(14, 1), 1)
	end)
	t.test("nasce longe do jogador e com nome sem a palavra BOT", function()
		t.truthy(cfg.Spawn.Min >= 200)
		t.truthy(#cfg.Names >= #cfg.Roles)
		for _, name in cfg.Names do
			t.falsy(name:lower():find("bot"))
		end
	end)
	t.test("caça só quem já joga e não está parado", function()
		t.truthy(Bots.canHunt(cfg, cfg.Hunt.MinLevel, 0))
		t.falsy(Bots.canHunt(cfg, cfg.Hunt.MinLevel - 1, 0))
		t.falsy(Bots.canHunt(cfg, 20, cfg.Hunt.IdleSeconds))
	end)
	t.test("anda como jogador: perto da velocidade dele e quase sem parar", function()
		t.truthy(cfg.Speed.Wander >= 0.85 and cfg.Speed.Wander < 1)
		t.truthy(cfg.Pause.Max <= 2)
	end)
	t.test("fraco foge e nunca persegue", function()
		local mind = { Mode = "Wander", Since = 0, RestUntil = 0 }
		t.equal(Bots.think(cfg, "Weak", mind, 1, 50, 60), "Flee")
		t.equal(Bots.think(cfg, "Weak", mind, 2, 80, 60), "Flee") -- ainda não abriu distância
		t.equal(Bots.think(cfg, "Weak", mind, 3, 100, 60), "Wander")
	end)
	t.test("forte desiste depois do tempo e descansa antes de voltar", function()
		local mind = { Mode = "Wander", Since = 0, RestUntil = 0 }
		t.equal(Bots.think(cfg, "Strong", mind, 10, 50, 60), "Chase")
		t.equal(Bots.think(cfg, "Strong", mind, 10 + cfg.Chase.Strong - 0.1, 50, 60), "Chase")
		local stop = 10 + cfg.Chase.Strong
		t.equal(Bots.think(cfg, "Strong", mind, stop, 50, 60), "Wander")
		t.equal(Bots.think(cfg, "Strong", mind, stop + cfg.Rest.Strong - 0.1, 50, 60), "Wander")
		t.equal(Bots.think(cfg, "Strong", mind, stop + cfg.Rest.Strong, 50, 60), "Chase")
	end)
	t.test("alvo sumiu (parou, escudo, longe): larga na hora", function()
		local mind = { Mode = "Chase", Since = 0, RestUntil = 0 }
		t.equal(Bots.think(cfg, "Equal", mind, 1, nil, 60), "Wander")
	end)
	t.test("uma perseguição inteira não mata um jogador com a vida cheia", function()
		-- só o parecido caça; o forte só revida
		local hits = cfg.Chase.Equal // cfg.Attack.Equal + 1
		local botHp = Pvp.maxHp(pvp, Bots.level(cfg, "Equal", 10, 100))
		t.truthy(hits * pvp.Burst.HpShare * botHp < Pvp.maxHp(pvp, 10))
	end)
	t.test("perseguindo é sempre mais lento que o jogador", function()
		for _, role in cfg.Roles do
			t.truthy(cfg.Speed[role] < 1)
		end
	end)
end

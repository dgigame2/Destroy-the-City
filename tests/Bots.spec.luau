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
	t.test("níveis: fraco 2-3 abaixo, igual, forte 2-3 acima, sempre dentro do LevelGap", function()
		t.equal(Bots.level(cfg, "Weak", 10, 0), 8)
		t.equal(Bots.level(cfg, "Weak", 10, 1), 7)
		t.equal(Bots.level(cfg, "Weak", 1, 1), 1)
		t.equal(Bots.level(cfg, "Equal", 10, 1), 10)
		t.equal(Bots.level(cfg, "Strong", 10, 0), 12)
		t.equal(Bots.level(cfg, "Strong", 10, 1), 13)
		t.truthy(Bots.level(cfg, "Strong", 10, 1) - 10 <= pvp.LevelGap)
	end)
	t.test("farm: sobe com o XP, guarda o que sobra e para no teto do papel", function()
		local function need(level: number): number
			return level * 10
		end
		local level, xp = Bots.grow(3, 75, 9, need)
		t.equal(level, 5)
		t.equal(xp, 5)
		level, xp = Bots.grow(3, 1e6, 5, need)
		t.equal(level, 5)
		t.equal(xp, 0)
		t.equal(Bots.cap(cfg, "Weak", 10), 8)
		t.equal(Bots.cap(cfg, "Equal", 10), 10)
		t.equal(Bots.cap(cfg, "Strong", 10), 13)
		t.equal(Bots.cap(cfg, "Weak", 1), 1)
	end)
	t.test("não ataca abaixo do nível 5, com escudo ou parado", function()
		t.truthy(Bots.canTarget(cfg, 5, false, 0))
		t.falsy(Bots.canTarget(cfg, 4, false, 0))
		t.falsy(Bots.canTarget(cfg, 9, true, 0))
		t.falsy(Bots.canTarget(cfg, 9, false, cfg.IdleSeconds))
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
		for _, role in { "Equal", "Strong" } do
			local hits = cfg.Chase[role] // cfg.Attack[role] + 1
			local botHp = Pvp.maxHp(pvp, Bots.level(cfg, role, 10, 1))
			t.truthy(hits * pvp.Burst.HpShare * botHp < Pvp.maxHp(pvp, 10))
		end
	end)
	t.test("perseguindo é sempre mais lento que o jogador", function()
		for _, role in cfg.Roles do
			t.truthy(cfg.Speed[role] < 1)
		end
	end)
end

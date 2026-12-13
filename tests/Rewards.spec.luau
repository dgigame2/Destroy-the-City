-- Recompensas grátis: relógio, estado dos presentes, bolinha vermelha e lugar do botão.
local Rewards = require("../src/shared/Logic/Rewards")
local Settings = require("../src/shared/Logic/Settings")

return function(t)
	t.test("quest de tempo: exibe minutos completos, resgate so aos cinco", function()
		for _, pair in
			{
				{ 0, "0 min" },
				{ 0.9, "0 min" },
				{ 1, "1 min" },
				{ 1.9, "1 min" },
				{ 2, "2 min" },
				{ 4.9, "4 min" },
				{
					5,
					"5 min",
				},
			}
		do
			t.equal(Rewards.goalProgress("Minutes", pair[1], 5), pair[2])
			t.equal(Rewards.goalDone({ Progress = pair[1], Target = 5, Claimed = false }), pair[1] >= 5)
		end
	end)
	t.test("quest de orbs usa contagem, XP usa porcentagem", function()
		t.equal(Rewards.goalProgress("Orbs", 7, 10), "7 / 10")
		t.equal(Rewards.goalProgress("XpBar", 0.7, 1), "70%")
		t.equal(Rewards.goalProgress("Pull", 18, 15), "15 / 15")
	end)

	t.test("clock: m:ss e nunca negativo", function()
		t.equal(Rewards.clock(134), "2:14")
		t.equal(Rewards.clock(600), "10:00")
		t.equal(Rewards.clock(59.2), "1:00")
		t.equal(Rewards.clock(-5), "0:00")
	end)

	t.test("gifts: pronto, travado e já pego", function()
		local list = Rewards.gifts({ 120, 300, 600 }, 310, { [1] = true })
		t.equal(list[1].State, "claimed")
		t.equal(list[2].State, "ready")
		t.equal(list[3].State, "locked")
		t.equal(list[3].Left, 290)
		t.equal(list[2].Left, 0)
	end)

	t.test("nextGift: o travado mais perto; nil quando não sobra nenhum", function()
		local list = Rewards.gifts({ 120, 300, 600 }, 100, {})
		local next = Rewards.nextGift(list)
		t.equal(next and next.Index, 1)
		t.equal(next and next.Left, 20)
		t.equal(Rewards.nextGift(Rewards.gifts({ 120 }, 500, {})), nil)
	end)

	t.test("hasPrize: login, presente pronto ou meta cumprida e não coletada", function()
		local none = {
			LoginClaimable = false,
			Gifts = Rewards.gifts({ 120 }, 10, {}),
			Goals = { { Progress = 1, Target = 5, Claimed = false } },
		}
		t.equal(Rewards.hasPrize(none), false)
		t.equal(Rewards.hasPrize({ LoginClaimable = true, Gifts = none.Gifts, Goals = none.Goals }), true)
		t.equal(
			Rewards.hasPrize({ LoginClaimable = false, Gifts = Rewards.gifts({ 120 }, 200, {}), Goals = none.Goals }),
			true
		)
		t.equal(
			Rewards.hasPrize({
				LoginClaimable = false,
				Gifts = none.Gifts,
				Goals = { { Progress = 5, Target = 5, Claimed = false } },
			}),
			true
		)
		t.equal(
			Rewards.hasPrize({
				LoginClaimable = false,
				Gifts = none.Gifts,
				Goals = { { Progress = 5, Target = 5, Claimed = true } },
			}),
			false
		)
	end)

	t.test("hudPlace: ao lado do painel; sem lugar, embaixo dele na direita (nunca por cima)", function()
		local x, y = Rewards.hudPlace(564, 10, 80, 68, 666, 12)
		t.equal(x, 576)
		t.equal(y, 10)
		local x2, y2 = Rewards.hudPlace(640, 10, 80, 68, 666, 12)
		t.equal(x2, 666 - 68 - 12)
		t.equal(y2, 92)
		t.equal((Rewards.hudPlace(900, 0, 80, 68, 50, 12)), 12)
	end)

	t.test("played: soma o tempo desde o envio só enquanto conta", function()
		t.equal(Rewards.played(100, 50, true, 80), 130)
		t.equal(Rewards.played(100, 50, false, 80), 100)
		t.equal(Rewards.played(100, 90, true, 80), 100)
	end)

	t.test("prizeText: XP em % da barra e scrap; partes zeradas somem", function()
		t.equal(Rewards.prizeText(0.05, 100), "+5% XP +100 SCRAP")
		t.equal(Rewards.prizeText(0.03, 0), "+3% XP")
		t.equal(Rewards.prizeText(0, 50), "+50 SCRAP")
		t.equal(Rewards.prizeText(0, 0, { Mult = 1.5, Seconds = 180 }), "1.5x XP 3 MIN")
		t.equal(Rewards.prizeText(0, 2000, nil, "Airport"), "CRATE +2000 SCRAP")
	end)

	t.test("hasPrize: bônus das metas pronto acende a bolinha", function()
		t.equal(Rewards.hasPrize({ LoginClaimable = false, Gifts = {}, Goals = {}, BonusReady = true }), true)
	end)

	t.test("Settings.RewardsDay: padrão 0, guarda o dia e recusa lixo (abre sozinha 1x por dia)", function()
		t.equal(Settings.default().RewardsDay, 0)
		t.equal(Settings.sanitize({ RewardsDay = 20433 }).RewardsDay, 20433)
		t.equal(Settings.sanitize({ RewardsDay = "x" }).RewardsDay, 0)
		t.equal(Settings.sanitize({ RewardsDay = -5 }).RewardsDay, 0)
		t.equal(Settings.sanitize({ RewardsDay = 0 / 0 }).RewardsDay, 0)
	end)
end

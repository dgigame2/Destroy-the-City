-- Objetos no Vento: drop, garantia, estrelas, loja, slots, bônus e missão diária.
local Wind = require("../src/shared/Logic/Wind")
local WindConfig = require("../src/shared/Config/WindConfig")

local cfg = WindConfig :: any

return function(t)
	t.test("caixa: a raridade vem do peso e o objeto é da cidade", function()
		local odds = { { Rarity = "Common", Weight = 1 }, { Rarity = "Rare", Weight = 1 } }
		local common = Wind.rollCrate(cfg, odds, 0.1, 0)
		local rare = Wind.rollCrate(cfg, odds, 0.9, 0.99)
		t.truthy(common ~= nil and Wind.find(cfg, common).Rarity == "Common")
		t.truthy(rare ~= nil and Wind.find(cfg, rare).Rarity == "Rare")
		t.equal(Wind.rollCrate(cfg, { { Rarity = "Nope", Weight = 1 } }, 0.5, 0.5), nil)
	end)

	t.test("abertura: toda caixa tem um gesto próprio (bandeira, rajadas ou faixa de vento)", function()
		local known = { Flag = true, Puffs = true, Wind = true }
		for _, crate in cfg.Crates do
			t.truthy(known[cfg.Opening.Gestures[crate.Id]])
		end
	end)

	t.test("só abre depois do rebirth 1", function()
		t.falsy(Wind.unlocked(cfg, 0))
		t.truthy(Wind.unlocked(cfg, 1))
		t.truthy(Wind.unlocked(cfg, 4))
	end)

	t.test("1★ dá From e 5★ dá To", function()
		t.near(Wind.value(0.06, 0.14, 1, 5), 0.06)
		t.near(Wind.value(0.06, 0.14, 5, 5), 0.14)
		t.near(Wind.value(0.06, 0.14, 3, 5), 0.10)
	end)

	t.test("1ª cópia garantida na 10ª destruição, sem sorte", function()
		local data = Wind.new(cfg)
		for _ = 1, cfg.GuaranteeAt - 1 do
			t.equal(Wind.onKill(cfg, data, "Car", 0.99), nil)
		end
		t.equal(Wind.onKill(cfg, data, "Car", 0.99), "new")
		t.equal(data.Owned.Car.Stars, 1)
		t.equal(data.Kills.Car, nil)
	end)

	t.test("repetidas viram peças e sobem estrela (2/3/4/6 = 15 até 5★)", function()
		local data = Wind.new(cfg)
		Wind.addCopy(cfg, data, "Cone")
		local stars = 0
		for _ = 1, 15 do
			if Wind.addCopy(cfg, data, "Cone") == "star" then
				stars += 1
			end
		end
		t.equal(data.Owned.Cone.Stars, 5)
		t.equal(stars, 4)
		t.equal(data.Owned.Cone.Pieces, 0)
	end)

	t.test("item de evento/Robux nunca cai da cidade", function()
		local data = Wind.new(cfg)
		for _ = 1, 50 do
			t.equal(Wind.onKill(cfg, data, "Shark", 0), nil)
		end
	end)

	t.test("Vaca e Tubarão são só de evento (Source Event); todo objeto de Robux tem produto", function()
		local products = require("../src/shared/Config/ProductConfig")
		local sold = {}
		for _, product in products do
			if product.Grant.Kind == "WindObject" then
				sold[product.Grant.Id] = true
			end
		end
		for _, id in { "Cow", "Shark" } do
			t.equal((Wind.find(cfg, id) :: any).Source, "Event")
		end
		t.equal(Wind.find(cfg, "UFO"), nil) -- UFO foi removido do jogo
		t.equal((Wind.find(cfg, "BabyDragon") :: any).Source, "Bundle")
		for _, object in cfg.Objects do
			if object.Source == "Robux" then
				t.truthy(sold[object.Id], object.Id)
			end
		end
	end)

	t.test("sorteio do evento: respeita a chance e quem já tem não rola", function()
		local function fake(v: number)
			return {
				NextNumber = function()
					return v
				end,
			}
		end
		t.equal(Wind.eventRoll(fake(0.1), 0.25, false), true)
		t.equal(Wind.eventRoll(fake(0.25), 0.25, false), false) -- [0,1): igual à chance perde
		t.equal(Wind.eventRoll(fake(0.9), 0.25, false), false)
		t.equal(Wind.eventRoll(fake(0), 0.25, true), false) -- já tem
		t.equal(Wind.eventRoll(fake(0), 0, false), false) -- chance 0 nunca ganha
	end)

	t.test("todo objeto tem um buff que o jogo aplica", function()
		local known = {
			Speed = true,
			Xp = true,
			Hp = true,
			Blast = true,
			Heal = true,
			Scrap = true,
			Burst = true,
			Auto = true,
			Skill = true,
		}
		for _, object in cfg.Objects do
			t.truthy(#object.Buffs > 0, object.Id)
			for _, buff in object.Buffs do
				t.truthy(known[buff.Kind], `{object.Id} {buff.Kind}`)
			end
		end
	end)

	t.test("caixa: cobra Scrap, sorteia pelo peso (20/30/50) e só aceita comprar 1 ou 3", function()
		local data = Wind.new(cfg)
		local ok = Wind.openCrates(cfg, data, "Neighborhood", 1, { 0 })
		t.equal(ok, false) -- sem Scrap
		data.Scrap = 600
		local bought, results = Wind.openCrates(cfg, data, "Neighborhood", 1, { 0.1 })
		t.equal(bought, true)
		t.near(data.Scrap, 100)
		t.equal(results[1].Id, "Car") -- 0.1 cai nos 20% do 1º
		t.equal(results[1].Result, "new")
		t.equal((Wind.openCrates(cfg, data, "Neighborhood", 2, { 0, 0 })), false) -- só 1 ou 3
		t.equal((Wind.openCrates(cfg, data, "Nada", 1, { 0 })), false)
		data.Scrap = 1500
		local _, three = Wind.openCrates(cfg, data, "Neighborhood", 3, { 0.25, 0.6, 0.99 })
		t.equal(data.Scrap, 0)
		t.equal(three[1].Id, "Cone") -- 0.25 = 25% do total: passa dos 20% e cai nos 30% do 2º
		t.equal(three[2].Id, "Mailbox")
		t.equal(three[3].Id, "Mailbox")
	end)

	t.test("caixa: cópia repetida vira peça e a caixa do Avião existe", function()
		local data = Wind.new(cfg)
		data.Scrap = 1e6
		Wind.openCrates(cfg, data, "Airport", 1, { 0.9 })
		t.equal(data.Owned.Plane ~= nil, true)
		local _, again = Wind.openCrates(cfg, data, "Airport", 1, { 0.9 })
		t.equal(again[1].Result, "piece")
		t.equal(data.Owned.Plane.Pieces, 1)
	end)

	t.test("slots: 1 grátis; equipar de novo tira", function()
		local data = Wind.new(cfg)
		Wind.addCopy(cfg, data, "Car")
		Wind.addCopy(cfg, data, "Cone")
		t.equal((Wind.equip(data, "Car")), true)
		t.equal((Wind.equip(data, "Cone")), true) -- slot cheio: troca Car por Cone
		t.equal(data.Equipped[1], "Cone")
		t.equal(#data.Equipped, 1)
		data.Slots = 2
		t.equal((Wind.equip(data, "Car")), true)
		t.equal((Wind.equip(data, "Car")), true) -- equipar de novo tira
		t.equal(#data.Equipped, 1)
	end)

	t.test("bônus soma os equipados e o XP tem teto de 2x", function()
		local data = Wind.new(cfg)
		data.Slots = 3
		for _, id in { "Cone", "Shark", "Cow" } do
			Wind.addCopy(cfg, data, id)
			data.Owned[id].Stars = 5
			Wind.equip(data, id)
		end
		t.near(Wind.bonus(cfg, data).Xp, cfg.XpCap)
		local car = Wind.new(cfg)
		Wind.addCopy(cfg, car, "Car")
		Wind.equip(car, "Car")
		t.near(Wind.bonus(cfg, car).Speed, 0.06)
	end)

	t.test("save estragado não quebra e não passa dos limites", function()
		local data = Wind.sanitize(cfg, {
			Owned = { Car = { Stars = 99, Pieces = -3 }, Fake = { Stars = 1 } },
			Equipped = { "Car", "Car", "Fake" },
			Slots = 10,
			Scrap = "x",
		})
		t.equal(data.Owned.Car.Stars, cfg.MaxStars)
		t.equal(data.Owned.Car.Pieces, 0)
		t.equal(data.Owned.Fake, nil)
		t.equal(#data.Equipped, 1)
		t.equal(data.Slots, cfg.MaxSlots)
		t.equal(data.Scrap, 0)
	end)

	t.test("missão diária: 1 peça por dia para item que não cai", function()
		local data = Wind.new(cfg)
		Wind.addCopy(cfg, data, "Shark")
		Wind.addCopy(cfg, data, "Car")
		local got = {}
		for _ = 1, cfg.DailyKills + 10 do
			for _, id in Wind.daily(cfg, data, 7) do
				table.insert(got, id)
			end
		end
		t.equal(#got, 1)
		t.equal(got[1], "Shark")
		t.equal(data.Owned.Shark.Pieces, 1)
		Wind.daily(cfg, data, 8)
		t.equal(data.DayKills, 1)
	end)

	t.test("recompensa de entrada: 1x por dia, sequência sobe e quebra se pular um dia", function()
		local data = Wind.new(cfg)
		t.equal(Wind.login(data, 100, 7), 1)
		t.equal(Wind.login(data, 100, 7), nil)
		t.equal(Wind.login(data, 101, 7), 2)
		t.equal(Wind.login(data, 102, 7), 3)
		t.equal(Wind.login(data, 105, 7), 1)
		for day = 106, 120 do
			Wind.login(data, day, 7)
		end
		t.equal(data.Streak, 7)
		local saved = Wind.sanitize(cfg, { LoginDay = "x", Streak = -5 })
		t.equal(saved.LoginDay, -1)
		t.equal(saved.Streak, 0)
	end)

	t.test("login: prêmio por dia; VIP dobra só o Scrap; caixa grátis não cobra", function()
		t.equal(Wind.loginPrize(cfg, 1).Buff.Mult, 1.5)
		t.equal(Wind.loginPrize(cfg, 3, 2).Buff.Seconds, 600) -- VIP não estende buff
		t.equal(Wind.loginPrize(cfg, 5, 2).Count, 1)
		t.equal(Wind.loginPrize(cfg, 7, 2).Scrap, 4000)
		t.equal(Wind.loginPrize(cfg, 7, 2).Count, 2)
		t.equal(Wind.loginPrize(cfg, 99).Scrap, 2000)
		t.equal(#cfg.Login, cfg.LoginMaxStreak)
		local data = Wind.new(cfg)
		local got = Wind.freeCrate(cfg, data, "Airport", 0)
		t.truthy(got ~= nil and got.Id == "IceCreamStand" and got.Result == "new")
		t.equal(data.Scrap, 0)
		t.equal(Wind.freeCrate(cfg, data, "Nope", 0), nil)
	end)

	t.test("Gears: só do rebirth 2, sobe 1★ direto e mantém as peças", function()
		t.equal(Wind.gearsForRebirth(cfg, 1), 0)
		t.equal(Wind.gearsForRebirth(cfg, 2), cfg.GearsPerRebirth)
		t.equal(Wind.gearsForRebirth(cfg, 2, 3), cfg.GearsPerRebirth * 3) -- 3 barras de XP = 3x Gears
		t.equal(Wind.gearsForRebirth(cfg, 2, 0.5), cfg.GearsPerRebirth) -- nunca menos que a barra cheia
		t.equal(Wind.gearsForRebirth(cfg, 3), 15) -- base cresce por rebirth
		t.equal(Wind.gearsForRebirth(cfg, 4), 25)
		t.equal(Wind.gearsForRebirth(cfg, 4, 2), 50) -- XP extra multiplica a base
		t.equal(Wind.gearsForRebirth(cfg, 1, 10), 0)
		local data = Wind.new(cfg)
		t.equal((Wind.forceStar(cfg, data, "Car")), false)
		Wind.addCopy(cfg, data, "Car")
		Wind.addCopy(cfg, data, "Car") -- 1 peça guardada
		t.equal((Wind.forceStar(cfg, data, "Car")), false) -- sem Gears
		data.Gears = cfg.GearCost[1]
		t.equal((Wind.forceStar(cfg, data, "Car")), true)
		t.equal(data.Owned.Car.Stars, 2)
		t.equal(data.Owned.Car.Pieces, 1)
		t.equal(data.Gears, 0)
		data.Owned.Car.Stars = cfg.MaxStars
		data.Gears = 999
		t.equal((Wind.forceStar(cfg, data, "Car")), false)
		t.equal(data.Gears, 999)
		t.equal(Wind.sanitize(cfg, { Gears = -5 }).Gears, 0)
	end)

	t.test("caixa de Scrap: as chances mostradas vêm da mesma tabela do sorteio e somam 100%", function()
		for _, crate in cfg.Crates do
			local odds = Wind.crateOdds(crate)
			t.equal(#odds, #crate.Items)
			local sum = 0
			for i, row in odds do
				sum += row.Percent
				t.equal(row.Id, crate.Items[i].Id)
			end
			t.near(sum, 100)
		end
		t.near(Wind.crateOdds(cfg.Crates[1])[1].Percent, 20) -- Neighborhood: Car 20/30/50
		local rarity = Wind.rarityOdds({ { Rarity = "Common", Weight = 3 }, { Rarity = "Rare", Weight = 1 } })
		t.near(rarity[1].Percent, 75)
		t.near(rarity[2].Percent, 25)
	end)

	t.test("Lucky Drops: chance antes e depois (x1.5), nunca passa de 100%", function()
		local list = Wind.dropChances(cfg, 1.5)
		t.truthy(#list > 0)
		for _, row in list do
			t.near(row.After, math.min(100, row.Before * 1.5))
			t.truthy(row.After >= row.Before)
		end
	end)

	t.test("slotGrant: sobe até o máximo e o que sobra é devolvido (vira Scrap)", function()
		local slots, extra = Wind.slotGrant(1, 3, 1)
		t.equal(slots, 2)
		t.equal(extra, 0)
		slots, extra = Wind.slotGrant(1, 3, 2)
		t.equal(slots, 3)
		t.equal(extra, 0)
		slots, extra = Wind.slotGrant(2, 3, 2) -- pacote com 1 slot já comprado
		t.equal(slots, 3)
		t.equal(extra, 1)
		slots, extra = Wind.slotGrant(3, 3, 1) -- já no máximo
		t.equal(slots, 3)
		t.equal(extra, 1)
	end)
end

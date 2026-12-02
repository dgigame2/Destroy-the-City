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

	t.test("Vaca e OVNI são pagos; todo objeto de Robux tem produto", function()
		local products = require("../src/shared/Config/ProductConfig")
		local sold = {}
		for _, product in products do
			if product.Grant.Kind == "WindObject" then
				sold[product.Grant.Id] = true
			end
		end
		for _, id in { "Cow", "UFO" } do
			t.equal((Wind.find(cfg, id) :: any).Source, "Robux")
		end
		for _, object in cfg.Objects do
			if object.Source == "Robux" then
				t.truthy(sold[object.Id], object.Id)
			end
		end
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

	t.test("loja: precisa de Scrap, não vende o que já tem nem o Avião", function()
		local data = Wind.new(cfg)
		t.equal((Wind.buy(cfg, data, "Car")), false)
		data.Scrap = 600
		t.equal((Wind.buy(cfg, data, "Car")), true)
		t.near(data.Scrap, 100)
		t.equal((Wind.buy(cfg, data, "Car")), false)
		data.Scrap = 1e6
		t.equal((Wind.buy(cfg, data, "Plane")), false)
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
end

-- Objetos no Vento: drop, garantia, estrelas, loja, slots, bônus e missão diária.
local Wind = require("../src/shared/Logic/Wind")
local WindConfig = require("../src/shared/Config/WindConfig")

local cfg = WindConfig :: any

return function(t)
	t.test("OP CRATE: pickItem segue os pesos mostrados e nunca devolve nil", function()
		t.equal(Wind.pickItem(cfg.OpCrate, 0), "Shark")
		t.equal(Wind.pickItem(cfg.OpCrate, 0.07), "Cow")
		t.equal(Wind.pickItem(cfg.OpCrate, 0.5), "MiniBlackHole")
		t.equal(Wind.pickItem(cfg.OpCrate, 1), "MiniBlackHole")
	end)

	t.test("crate spotlight opens on the best unlocked crate within budget", function()
		local data = Wind.new(cfg)
		data.Scrap = 8464
		t.equal(Wind.crateSpotlight(cfg, data, 10).Id, "Harbor")
		data.Scrap = 10179
		t.equal(Wind.crateSpotlight(cfg, data, 10).Id, "Ocean")
		data.Scrap = cfg.Crates[10].Price
		t.equal(Wind.crateSpotlight(cfg, data, 10).Id, "Ultimate")
		t.equal(Wind.crateSpotlight(cfg, data, 1).Id, "Neighborhood")
		t.equal(Wind.crateSpotlight(cfg, data, 0), nil)
		data.Scrap = 0
		t.equal(Wind.crateSpotlight(cfg, data, 10).Id, "Neighborhood")
	end)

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
			t.equal(Wind.onKill(cfg, data, "Car", 0.99, 10), nil)
		end
		t.equal(Wind.onKill(cfg, data, "Car", 0.99, 10), "new")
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
			t.equal(Wind.onKill(cfg, data, "Shark", 0, 10), nil)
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
			ScrapPerKill = true,
			ScrapIncome = true,
			Active = true,
			ClutchHeal = true,
		}
		for _, object in cfg.Objects do
			t.truthy(#object.Buffs > 0, object.Id)
			for _, buff in object.Buffs do
				t.truthy(known[buff.Kind], `{object.Id} {buff.Kind}`)
			end
		end
	end)

	t.test("caixa: cobra Scrap, sorteia pelo peso (50/30/20) e só aceita comprar 1 ou 3", function()
		local data = Wind.new(cfg)
		local ok = Wind.openCrates(cfg, data, "Neighborhood", 1, { 0 }, 10)
		t.equal(ok, false) -- sem Scrap
		data.Scrap = 600
		local bought, results = Wind.openCrates(cfg, data, "Neighborhood", 1, { 0.1 }, 10)
		t.equal(bought, true)
		t.near(data.Scrap, 100)
		t.equal(results[1].Id, "Car") -- 0.1 cai nos 50% do 1º
		t.equal(results[1].Result, "new")
		t.equal((Wind.openCrates(cfg, data, "Neighborhood", 2, { 0, 0 }, 10)), false) -- só 1 ou 3
		t.equal((Wind.openCrates(cfg, data, "Nada", 1, { 0 }, 10)), false)
		data.Scrap = 1500
		local _, three = Wind.openCrates(cfg, data, "Neighborhood", 3, { 0.6, 0.85, 0.99 }, 10)
		t.equal(data.Scrap, 125) -- o 2º Mailbox é repetido
		t.equal(three[1].Id, "Cone") -- 0.6 = passa dos 50% e cai nos 30% do 2º
		t.equal(three[2].Id, "Mailbox")
		t.equal(three[3].Id, "Mailbox")
	end)

	t.test("caixa: cópia repetida vira peça e a caixa do Avião existe", function()
		local data = Wind.new(cfg)
		data.Scrap = 1e6
		Wind.openCrates(cfg, data, "Airport", 1, { 0.9 }, 10)
		t.equal(data.Owned.Plane ~= nil, true)
		local _, again = Wind.openCrates(cfg, data, "Airport", 1, { 0.9 }, 10)
		t.equal(again[1].Result, "piece")
		t.equal(data.Owned.Plane.Pieces, 1)
	end)

	t.test("AUTO OPEN: abre com Scrap (até toda no máximo), espera sem Scrap, para com a caixa fechada", function()
		local data = Wind.new(cfg)
		local crate = cfg.Crates[1]
		data.Scrap = crate.Price - 1
		t.equal(Wind.autoCrateState(cfg, data, crate.Id, 10), "wait")
		data.Scrap = crate.Price
		t.equal(Wind.autoCrateState(cfg, data, crate.Id, 10), "open")
		t.equal(Wind.autoCrateState(cfg, data, crate.Id, 0), "stop")
		t.equal(Wind.autoCrateState(cfg, data, "Nada", 10), "stop")
		for i, item in crate.Items do
			data.Owned[item.Id] = { Stars = if i == 1 then cfg.MaxStars - 1 else cfg.MaxStars, Pieces = 0 }
		end
		t.equal(Wind.autoCrateState(cfg, data, crate.Id, 10), "open") -- falta um
		data.Owned[crate.Items[1].Id].Stars = cfg.MaxStars
		t.equal(Wind.autoCrateState(cfg, data, crate.Id, 10), "open") -- toda no máximo: continua abrindo, a cópia volta em Scrap
	end)

	t.test("slots: 1 grátis; equipar de novo tira", function()
		local data = Wind.new(cfg)
		Wind.addCopy(cfg, data, "Car")
		Wind.addCopy(cfg, data, "Cone")
		t.equal((Wind.equip(cfg, data, "Car")), true)
		t.equal((Wind.equip(cfg, data, "Cone")), true) -- slot cheio: troca Car por Cone
		t.equal(data.Equipped[1], "Cone")
		t.equal(#data.Equipped, 1)
		data.Slots = 2
		t.equal((Wind.equip(cfg, data, "Car")), true)
		t.equal((Wind.equip(cfg, data, "Car")), true) -- equipar de novo tira
		t.equal(#data.Equipped, 1)
	end)

	t.test("skill de objeto (G): uma por caixa e só um equipado por vez", function()
		for _, crate in cfg.Crates do
			local n = 0
			for _, item in crate.Items do
				local buff = Wind.activeBuff(cfg, item.Id)
				if buff then
					n += 1
					t.truthy(Wind.find(cfg, item.Id).Skill, item.Id)
					t.truthy(buff.PeriodTo <= buff.PeriodFrom and buff.TargetsTo >= buff.TargetsFrom, item.Id)
				end
			end
			t.equal(n, 1)
		end
		local data = Wind.new(cfg)
		data.Slots = 3
		for _, id in { "Cone", "Car", "Plane" } do
			Wind.addCopy(cfg, data, id)
		end
		Wind.equip(cfg, data, "Car")
		Wind.equip(cfg, data, "Cone")
		local ok, _, out = Wind.equip(cfg, data, "Plane") -- há slot livre, mas o Car sai
		t.truthy(ok)
		t.equal(out, "Car")
		t.equal(table.concat(data.Equipped, ","), "Plane,Cone")
		t.equal(Wind.skillObject(cfg, data), "Plane")
		-- save antigo com dois: fica o primeiro, a posse continua
		data.Equipped = { "Car", "Cone", "Plane" }
		local loaded = Wind.sanitize(cfg, data)
		t.equal(table.concat(loaded.Equipped, ","), "Car,Cone")
		t.truthy(loaded.Owned.Plane)
	end)

	t.test("skill de objeto: alvos na mira, limite pelas estrelas e Radius em volta do primeiro", function()
		local function at(id, x, z)
			return { Id = id, Box = { x - 1, z - 1, x + 1, z + 1 } }
		end
		local items = { at(1, 0, -10), at(2, 13, 0), at(3, 20, 0), at(4, 22, 2), at(5, 200, 0) }
		local buff = { Kind = "Active", Range = 4, MinDot = 0.6, TargetsFrom = 2, TargetsTo = 3 }
		t.equal(table.concat(Wind.skillTargets(cfg, buff, 1, items, 0, 0, 1, 0, 10), ","), "2,3")
		t.equal(table.concat(Wind.skillTargets(cfg, buff, 5, items, 0, 0, 1, 0, 10), ","), "2,3,4")
		t.equal(#Wind.skillTargets(cfg, buff, 5, items, 0, 0, -1, 0, 10), 0)
		local area = { Kind = "Active", Range = 30, MinDot = 0.6, Radius = 1, TargetsFrom = 5, TargetsTo = 5 }
		t.equal(table.concat(Wind.skillTargets(cfg, area, 1, items, 0, 0, 1, 0, 10), ","), "2,3,4") -- o 5 está longe do 1º
	end)

	t.test("golpe de objeto sai do funil e vai para a frente; sem nada fora, pega o que houver", function()
		local function at(id, x, z)
			return { Id = id, Box = { x - 1, z - 1, x + 1, z + 1 } }
		end
		local function pick(items, dx, dz)
			local got = Wind.autoTarget(cfg, items, 0, 0, dx, dz, 30, 10)
			return got and got.Id
		end
		local items = { at(1, 3, 0), at(2, -14, 0), at(3, 20, 0), at(4, 28, 0) }
		t.equal(pick(items, 1, 0), 3) -- o 1 está debaixo do tornado, o 2 atrás
		t.equal(pick(items, -1, 0), 2)
		t.equal(pick(items, 0, 1), 2) -- nada na frente: o mais perto fora do funil
		t.equal(pick({ at(1, 3, 0) }, 0, 1), 1)
		t.equal(pick({}, 0, 1), nil)
		local buff = { Kind = "Active", Range = 3, MinDot = 0.5, TargetsFrom = 1, TargetsTo = 1 }
		t.equal(Wind.skillTargets(cfg, buff, 1, items, 0, 0, 1, 0, 10)[1], 3)
		for _, object in cfg.Objects do
			for _, b in object.Buffs do
				t.truthy(b.Kind ~= "Auto" or b.Range > cfg.Aim.Clear, object.Id)
			end
		end
	end)

	t.test("OBJECTS abre no nível 5 (ou com rebirth), uma vez, e não fecha ao perder nível", function()
		local data = Wind.new(cfg)
		local level = cfg.Gift.Level
		t.falsy(Wind.open(cfg, data, level - 1, 0))
		t.equal(Wind.rank(cfg, data, 0), 0)
		t.truthy(Wind.open(cfg, data, level, 0))
		t.truthy(data.FreeCrates.Neighborhood)
		t.falsy(Wind.open(cfg, data, level, 0))
		data = Wind.sanitize(cfg, data) -- salva e entra de novo
		t.truthy(data.FreeCrates.Neighborhood)
		t.truthy(Wind.unlocked(cfg, Wind.rank(cfg, data, 0)))
		t.falsy(Wind.canBuy(cfg, data, cfg.Crates[2], Wind.rank(cfg, data, 0)))
		t.equal(Wind.rank(cfg, data, 3), 3)
		local old = Wind.new(cfg) -- já tinha rebirth: recebeu os 500 Scrap na época
		t.truthy(Wind.open(cfg, old, 1, 2))
		t.equal(next(old.FreeCrates), nil)
	end)

	t.test("1ª caixa de graça: uma só, sem Scrap, e só na NEIGHBORHOOD", function()
		local data = Wind.new(cfg)
		Wind.open(cfg, data, cfg.Gift.Level, 0)
		local id = cfg.Crates[1].Id
		t.falsy(Wind.openCrates(cfg, data, id, cfg.BuyMany, { 0, 0, 0 }, 1))
		t.falsy(Wind.isFreeCrate(data, cfg.Crates[2].Id, 1))
		t.truthy(data.FreeCrates[id])
		local ok, results = Wind.openCrates(cfg, data, id, 1, { 0 }, 1)
		t.truthy(ok)
		t.equal(#results, 1)
		t.equal(data.Scrap, 0)
		data = Wind.sanitize(cfg, data)
		t.falsy(data.FreeCrates[id])
		t.falsy(Wind.open(cfg, data, cfg.Gift.Level, 0))
		t.falsy(Wind.openCrates(cfg, data, id, 1, { 0 }, 1))
	end)

	t.test("caixa de graça do rebirth: a que ele abre, uma vez, sem gastar a do nível 5", function()
		t.equal(Wind.rebirthCrate(cfg, 1), nil)
		t.equal(Wind.rebirthCrate(cfg, 3), nil)
		local data = Wind.new(cfg)
		Wind.open(cfg, data, cfg.Gift.Level, 0)
		for _, rebirths in cfg.RebirthCrates do
			local crate = Wind.rebirthCrate(cfg, rebirths) :: any
			t.equal(crate.Rebirth, rebirths)
			data.FreeCrates[crate.Id] = true
		end
		local free = Wind.rebirthCrate(cfg, 2) :: any
		t.falsy(Wind.openCrates(cfg, data, free.Id, 1, { 0 }, 1)) -- ainda não abriu esta caixa
		t.truthy(Wind.openCrates(cfg, data, free.Id, 1, { 0 }, 2))
		t.falsy(Wind.openCrates(cfg, data, free.Id, 1, { 0 }, 2))
		t.truthy(data.FreeCrates[cfg.Crates[1].Id])
		data.FreeCrates.Fake = true
		t.equal(Wind.sanitize(cfg, data).FreeCrates.Fake, nil)
	end)

	t.test("objeto de presente: só no nível, antes do rebirth e uma vez", function()
		local data = Wind.new(cfg)
		local gift = cfg.Gift
		t.falsy(Wind.giftDue(cfg, data, gift.Level - 1, 0))
		t.truthy(Wind.giftDue(cfg, data, gift.Level, 0))
		t.falsy(Wind.giftDue(cfg, data, gift.Level, 1))
		Wind.addCopy(cfg, data, gift.Id)
		t.falsy(Wind.giftDue(cfg, data, gift.Level + 1, 0))
		t.truthy(Wind.usable(cfg, gift.Id, 0))
		t.falsy(Wind.usable(cfg, "Cone", 0))
		t.truthy(Wind.usable(cfg, "Cone", 1))
		t.truthy(Wind.activeBuff(cfg, gift.Id))
	end)

	t.test("bônus soma os equipados e o XP tem teto de 2x", function()
		local data = Wind.new(cfg)
		data.Slots = 3
		for _, id in { "Cone", "Shark", "Cow" } do
			Wind.addCopy(cfg, data, id)
			data.Owned[id].Stars = 5
			Wind.equip(cfg, data, id)
		end
		t.near(Wind.bonus(cfg, data).Xp, cfg.XpCap)
		local car = Wind.new(cfg)
		Wind.addCopy(cfg, car, "Car")
		Wind.equip(cfg, car, "Car")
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
		for day = 106, 109 do
			Wind.login(data, day, 7)
		end
		t.equal(data.Streak, 5) -- 105 = dia 1 ... 109 = dia 5
		t.equal(Wind.login(data, 110, 7), 6)
		t.equal(Wind.login(data, 111, 7), 7)
		t.equal(Wind.login(data, 112, 7), 1) -- ciclo de 7: volta ao dia 1, sem dia 8
		t.equal(Wind.login(data, 113, 7), 2)
		-- 14 dias seguidos: nunca passa de 7 e o prêmio do dia 7 só vem 1x por ciclo
		local d2, sevens = Wind.new(cfg), 0
		for day = 1, 14 do
			local s = Wind.login(d2, day, cfg.LoginMaxStreak)
			t.truthy(s ~= nil and s >= 1 and s <= 7)
			if s == 7 then
				sevens += 1
			end
		end
		t.equal(sevens, 2)
		t.equal(d2.Streak, 7)
		local saved = Wind.sanitize(cfg, { LoginDay = "x", Streak = -5 })
		t.equal(saved.LoginDay, -1)
		t.equal(saved.Streak, 0)
	end)

	t.test("login: prêmio por dia; VIP dobra só o Scrap; caixa grátis não cobra", function()
		t.equal(Wind.loginPrize(cfg, 1).Buff.Mult, 1.5)
		t.equal(Wind.loginPrize(cfg, 3, 2).Buff.Seconds, 600) -- VIP não estende buff
		t.equal(Wind.loginPrize(cfg, 6, 2).Count, 1)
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
		t.equal(Wind.gearsForRebirth(cfg, 0), 0)
		t.equal(Wind.gearsForRebirth(cfg, 1), cfg.GearsPerRebirth)
		t.equal(Wind.gearsForRebirth(cfg, 1, 1.5), math.floor(cfg.GearsPerRebirth * 1.5)) -- 1,5 barra = 1,5x
		t.equal(Wind.gearsForRebirth(cfg, 1, 3), cfg.GearsPerRebirth * cfg.GearsBarsCap) -- teto: 3 barras pagam como 2
		t.equal(Wind.gearsForRebirth(cfg, 3, 99), 25 * cfg.GearsBarsCap)
		t.equal(Wind.gearsForRebirth(cfg, 1, 0.5), cfg.GearsPerRebirth) -- nunca menos que a barra cheia
		t.equal(Wind.gearsForRebirth(cfg, 2), 15) -- base cresce por rebirth
		t.equal(Wind.gearsForRebirth(cfg, 3), 25)
		t.equal(Wind.gearsForRebirth(cfg, 3, 2), 50) -- XP extra multiplica a base
		t.equal(Wind.gearsForRebirth(cfg, 0, 10), 0)
		local data = Wind.new(cfg)
		t.equal((Wind.forceStar(cfg, data, "Car")), false)
		Wind.addCopy(cfg, data, "Car")
		Wind.addCopy(cfg, data, "Car") -- 1 peça guardada
		t.equal((Wind.forceStar(cfg, data, "Car")), false) -- sem Gears
		data.Gears = Wind.gearCost(cfg, "Car", 1) - 1
		t.equal((Wind.forceStar(cfg, data, "Car")), false) -- 1 Gear a menos que o preço da raridade
		data.Gears += 1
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

	t.test("Gears por raridade: total 1★->5★ bate com a tabela e sobe com a raridade", function()
		local order = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }
		local totals = { Common = 90, Uncommon = 100, Rare = 110, Epic = 125, Legendary = 185, Mythic = 250 }
		local prev: { number }? = nil
		for _, rarity in order do
			local costs = cfg.GearCostByRarity[rarity]
			t.equal(#costs, cfg.MaxStars - 1)
			local sum = 0
			for star = 1, cfg.MaxStars - 1 do
				sum += costs[star]
				if prev then
					t.truthy(costs[star] >= prev[star]) -- cada degrau nunca fica mais barato que o da raridade abaixo
				end
			end
			t.equal(sum, totals[rarity])
			prev = costs
		end
		for _, object in cfg.Objects do
			local costs = cfg.GearCostByRarity[object.Rarity] or cfg.GearCost -- Event/Exclusive: tabela única
			for star = 1, cfg.MaxStars - 1 do
				t.equal(Wind.gearCost(cfg, object.Id, star), costs[star])
			end
			t.equal(Wind.gearCost(cfg, object.Id, cfg.MaxStars), math.huge)
		end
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
		t.near(Wind.crateOdds(cfg.Crates[1])[1].Percent, 50) -- Neighborhood: Car 50/30/20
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

	t.test("slot 3 comprado antes do 2: o 2 segue fechado e ainda sai de graça no rebirth", function()
		local data = Wind.sanitize(cfg, { Ver = cfg.SaveVersion, Slots = 2, Third = true })
		t.equal(data.Third, true)
		t.equal(Wind.slotIndex(1, 2, true), 1)
		t.equal(Wind.slotIndex(2, 2, true), nil)
		t.equal(Wind.slotIndex(3, 2, true), 2)
		t.equal(Wind.slotIndex(2, 2, false), 2)
		t.equal(Wind.slotIndex(3, 2, false), nil)
		t.equal(Wind.slotIndex(2, 3, true), 2)
		t.equal(Wind.rebirthSlots(cfg, 2, cfg.SecondSlotRebirth - 1, true), 2)
		t.equal(Wind.rebirthSlots(cfg, 2, cfg.SecondSlotRebirth, true), 3)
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
	t.test("catálogo: 10 caixas, 30 objetos de caixa, ids únicos e cada trio na ordem da tabela", function()
		local order = {
			{ "Neighborhood", 1, 500, { "Car", "Cone", "Mailbox" } },
			{ "PublicWorks", 2, 1500, { "Barrel", "Hydrant", "Truck" } },
			{ "Airport", 3, 4000, { "IceCreamStand", "FoodCart", "Plane" } },
			{ "Industrial", 4, 5000, { "OilTank", "Excavator", "CoolingTower" } },
			{ "Financial", 5, 6000, { "ATM", "ArmoredTruck", "BankVault" } },
			{ "Harbor", 6, 7500, { "Container", "Crane", "CargoShip" } },
			{ "Ocean", 7, 9000, { "Buoy", "Submarine", "CruiseShip" } },
			{ "Metropolitan", 8, 11000, { "Bus", "Train", "Skyscraper" } },
			{ "Aerospace", 9, 13000, { "Helicopter", "Jet", "Rocket" } },
			{ "Ultimate", 10, 16000, { "Satellite", "Meteor", "MiniBlackHole" } },
		}
		t.equal(#cfg.Crates, 10)
		local seen = {}
		for i, want in order do
			local crate = cfg.Crates[i]
			t.equal(crate.Id, want[1])
			t.equal(crate.Rebirth, want[2])
			t.equal(crate.Price, want[3])
			for j, id in want[4] do
				t.equal(crate.Items[j].Id, id)
				t.truthy(Wind.find(cfg, id) ~= nil)
				t.falsy(seen[id])
				seen[id] = true
			end
		end
		local n = 0
		for _ in seen do
			n += 1
		end
		t.equal(n, 30)
	end)

	t.test("caixas novas: 55/30/15; as 3 antigas 50/30/20; chances somam 100", function()
		for i, crate in cfg.Crates do
			local odds = Wind.crateOdds(crate)
			local sum = 0
			for _, o in odds do
				sum += o.Percent
			end
			t.near(sum, 100)
			if i <= 3 then
				t.near(odds[1].Percent, 50)
				t.near(odds[2].Percent, 30)
				t.near(odds[3].Percent, 20)
			else
				t.near(odds[1].Percent, 55)
				t.near(odds[2].Percent, 30)
				t.near(odds[3].Percent, 15)
			end
		end
	end)

	t.test("raridade por trio dentro da faixa sugerida e Mythic tem cor e ordem", function()
		local band = {
			Industrial = { 2, 4 },
			Financial = { 2, 4 },
			Harbor = { 3, 5 },
			Ocean = { 3, 5 },
			Metropolitan = { 4, 6 },
			Aerospace = { 4, 6 },
			Ultimate = { 5, 6 },
		}
		for _, crate in cfg.Crates do
			local b = band[crate.Id]
			if b then
				for _, item in crate.Items do
					local rank = cfg.RarityRank[Wind.find(cfg, item.Id).Rarity]
					t.truthy(rank >= b[1] and rank <= b[2])
				end
			end
		end
		for _, object in cfg.Objects do
			t.truthy(cfg.RarityRank[object.Rarity] ~= nil)
			t.truthy(cfg.RarityColor[object.Rarity] ~= nil)
		end
	end)

	t.test(
		"origem: os 7 novos de cidade têm modelo no mapa; os 14 outros são só de caixa; Container usa ContainerStack",
		function()
			local city, crate = 0, 0
			for _, object in cfg.Objects do
				if object.Unlock ~= nil then
					if object.Source == "City" then
						city += 1
						t.truthy(object.Drop ~= nil)
					else
						crate += 1
						t.equal(object.Source, "Crate")
						t.equal(object.Drop, nil)
					end
				end
			end
			t.equal(city, 7) -- Buoy saiu da cidade: não há boia no Garden Village
			t.equal(crate, 14)
			t.equal(Wind.findByTemplate(cfg, "ContainerStack").Id, "Container")
			t.equal(Wind.findByTemplate(cfg, "Car").Id, "Car")
		end
	)

	t.test("compra por rebirth: R0 trava tudo, conta nova só abre a caixa do seu R, saldo exato", function()
		local data = Wind.new(cfg)
		data.Scrap = 1e9
		t.equal((Wind.openCrates(cfg, data, "Neighborhood", 1, { 0 }, 0)), false)
		t.equal((Wind.openCrates(cfg, data, "PublicWorks", 1, { 0 }, 1)), false) -- R1 não abre a de R2
		local ok, why = Wind.openCrates(cfg, data, "Industrial", 1, { 0 }, 3)
		t.equal(ok, false)
		t.equal(why, "Unlocks at Rebirth 4")
		t.equal(data.Scrap, 1e9) -- recusa não cobra
		t.equal((Wind.openCrates(cfg, data, "Industrial", 1, { 0 }, 4)), true)
		t.equal((Wind.openCrates(cfg, data, "Ultimate", 3, { 0, 0, 0 }, 10)), true)
		for r = 0, 10 do
			local newest = Wind.newestCrate(cfg, data, r)
			t.equal(newest and newest.Rebirth, if r == 0 then nil else r)
		end
		local exact = Wind.new(cfg)
		exact.Scrap = 5000
		t.equal((Wind.openCrates(cfg, exact, "Industrial", 1, { 0 }, 4)), true)
		t.equal(exact.Scrap, 0)
		exact.Scrap = 4999
		t.equal((Wind.openCrates(cfg, exact, "Industrial", 1, { 0 }, 4)), false)
		t.equal(exact.Scrap, 4999)
	end)

	t.test(
		"migração: save antigo (sem Ver) mantém as 3 caixas antigas no R1; conta nova não; roda de novo = igual",
		function()
			local old = Wind.sanitize(cfg, { Scrap = 10, Owned = { Car = { Stars = 2, Pieces = 1 } } })
			t.truthy(old.Legacy)
			t.equal(old.Ver, cfg.SaveVersion)
			t.truthy((Wind.canBuy(cfg, old, cfg.Crates[3], 1)))
			t.falsy((Wind.canBuy(cfg, old, cfg.Crates[4], 1))) -- nova: só pelo rebirth
			t.falsy((Wind.canBuy(cfg, old, cfg.Crates[1], 0))) -- ainda trava antes do R1
			local again = Wind.sanitize(cfg, old)
			t.truthy(again.Legacy)
			t.equal(again.Owned.Car.Stars, 2)
			local fresh = Wind.sanitize(cfg, nil)
			t.falsy(fresh.Legacy)
			t.falsy((Wind.canBuy(cfg, fresh, cfg.Crates[3], 1)))
			t.falsy(Wind.sanitize(cfg, fresh).Legacy) -- não vira Legacy ao salvar e carregar
			t.falsy(Wind.sanitize(cfg, { Ver = 1, Scrap = 5 }).Legacy)
		end
	)

	t.test("posse antiga continua equipável com a caixa bloqueada e o Scrap não some", function()
		local data = Wind.new(cfg)
		Wind.addCopy(cfg, data, "Plane")
		data.Scrap = 700
		t.equal((Wind.openCrates(cfg, data, "Airport", 1, { 0.9 }, 1)), false)
		t.equal(data.Scrap, 700)
		t.equal((Wind.equip(cfg, data, "Plane")), true)
		t.equal(data.Owned.Plane.Stars, 1)
	end)

	t.test("drop da cidade: objeto novo só cai a partir do rebirth da caixa; original sempre; garantia 25", function()
		local data = Wind.new(cfg)
		for _ = 1, 100 do
			t.equal(Wind.onKill(cfg, data, "OilTank", 0, 3), nil) -- R3 < R4: nem conta
		end
		t.equal(data.Kills.OilTank, nil)
		for _ = 1, cfg.GuaranteeAt - 1 do
			t.equal(Wind.onKill(cfg, data, "OilTank", 0.99, 4), nil)
		end
		t.equal(data.Kills.OilTank, cfg.GuaranteeAt - 1)
		local res, id = Wind.onKill(cfg, data, "OilTank", 0.99, 4)
		t.equal(res, "new")
		t.equal(id, "OilTank")
		-- Container cai do template ContainerStack
		local res2, id2 = Wind.onKill(cfg, data, "ContainerStack", 0, 6)
		t.equal(res2, "new")
		t.equal(id2, "Container")
		t.equal(Wind.onKill(cfg, data, "Car", 0, 1), "new") -- original, sem trava
		t.equal(Wind.onKill(cfg, data, "Excavator", 0, 10), nil) -- só de caixa
	end)

	t.test("mérito: só objeto de caixa liberado, um por vez, classe mínima, sem compra e sem sorte", function()
		local data = Wind.new(cfg)
		t.equal(Wind.merit(cfg, data, 5, 3), nil) -- nenhum objeto de caixa liberado no R3 além dos de cidade
		for _ = 1, 50 do
			t.equal(Wind.merit(cfg, data, cfg.Merit.MinClass - 1, 4), nil)
		end
		for _ = 1, cfg.Merit.Kills - 1 do
			t.equal(Wind.merit(cfg, data, cfg.Merit.MinClass, 4), nil)
		end
		t.equal(data.Kills.Excavator, cfg.Merit.Kills - 1)
		local id, res = Wind.merit(cfg, data, cfg.Merit.MinClass, 4)
		t.equal(id, "Excavator")
		t.equal(res, "new")
		t.equal(Wind.progress(cfg, data, "Excavator"), nil) -- já tem
		t.equal(Wind.progress(cfg, data, "ATM").Need, cfg.Merit.Kills)
		t.equal(Wind.progress(cfg, data, "Car").Need, cfg.GuaranteeAt)
		t.equal(Wind.progress(cfg, data, "Shark"), nil)
		-- o próximo (R5) só começa depois
		t.equal(Wind.merit(cfg, data, 5, 4), nil)
		t.equal(data.Kills.ATM, nil)
	end)

	t.test("caixa Robux (rollCrate) continua só com os 9 originais", function()
		local odds = require("../src/shared/Config/MonetizationConfig").Crate.Odds
		for a = 0, 9 do
			for b = 0, 9 do
				local id = Wind.rollCrate(cfg, odds, a / 10, b / 10)
				if id then
					t.equal(Wind.find(cfg, id).Unlock, nil)
				end
			end
		end
	end)

	t.test("missão diária não dá peça a objeto de caixa (ele sai por caixa ou mérito)", function()
		local data = Wind.new(cfg)
		Wind.addCopy(cfg, data, "Excavator")
		for _ = 1, cfg.DailyKills + 5 do
			Wind.daily(cfg, data, 7)
		end
		t.equal(data.Owned.Excavator.Pieces, 0)
	end)

	-- ===== Etapa 05: estrelas por raridade, cópia no máximo, migração v2 =====
	local function maxed(data: any, id: string)
		data.Owned[id] = { Stars = cfg.MaxStars, Pieces = 0 }
	end

	t.test("custo por raridade: 15/18/22/28/34/44 peças até 5★; Event/Exclusive seguem a régua antiga", function()
		local total = { Common = 15, Uncommon = 18, Rare = 22, Epic = 28, Legendary = 34, Mythic = 44 }
		for _, object in cfg.Objects do
			local sum = 0
			for stars = 1, cfg.MaxStars - 1 do
				sum += Wind.starCost(cfg, object.Id, stars)
			end
			if total[object.Rarity] then
				t.equal(sum, total[object.Rarity], object.Id)
			else
				t.equal(sum, 15, object.Id)
			end
		end
	end)

	t.test("cada raridade sobe 5★ com exatamente o total de peças (a 1ª cópia só desbloqueia)", function()
		for id, copies in { Cone = 15, Barrel = 18, Truck = 22, FoodCart = 28, Plane = 34, Skyscraper = 44 } do
			local data = Wind.new(cfg)
			Wind.addCopy(cfg, data, id)
			for i = 1, copies - 1 do
				Wind.addCopy(cfg, data, id)
				t.equal(data.Owned[id].Stars < cfg.MaxStars, true, `{id} {i}`)
			end
			t.equal((Wind.addCopy(cfg, data, id)), "star")
			t.equal(data.Owned[id].Stars, cfg.MaxStars, id)
			t.equal(data.Owned[id].Pieces, 0, id)
		end
	end)

	t.test("cópia repetida de caixa devolve 35/50/75% de um terço do preço, do comum ao raro (piso)", function()
		local first = cfg.Crates[1] -- 500 de Scrap
		t.equal(Wind.copyScrap(cfg, first, "Car"), 58)
		t.equal(Wind.copyScrap(cfg, first, "Cone"), 83)
		t.equal(Wind.copyScrap(cfg, first, "Mailbox"), 125)
		t.equal(Wind.copyScrap(cfg, first, "Plane"), 0)
		for _, crate in cfg.Crates do -- a ordem dos Items é a da raridade
			t.equal(#crate.Items, #cfg.CopyScrapShares, crate.Id)
			t.truthy(crate.Items[1].Weight > crate.Items[2].Weight and crate.Items[2].Weight > crate.Items[3].Weight)
		end
		local bag = Wind.new(cfg)
		bag.Scrap = 1000
		local _, new = Wind.openCrates(cfg, bag, first.Id, 1, { 0.99 }, 10)
		t.equal(new[1].Scrap, 0) -- novo não devolve
		local _, again = Wind.openCrates(cfg, bag, first.Id, 1, { 0.99 }, 10)
		t.equal(again[1].Result, "piece")
		t.equal(again[1].Scrap, 125)
		t.equal(bag.Scrap, 125)
		local data = Wind.new(cfg)
		maxed(data, "Car")
		local kind, back = Wind.addCopy(cfg, data, "Car", 25)
		t.equal(kind, "scrap")
		t.equal(back, 25)
		t.equal(data.Scrap, 25)
		kind, back = Wind.addCopy(cfg, data, "Car") -- fonte grátis: sem crédito, e diz isso
		t.equal(kind, "max")
		t.equal(back, 0)
		t.equal(data.Scrap, 25)
		t.equal(data.Owned.Car.Pieces, 0) -- nada fica guardado sem uso
	end)

	t.test("BUY 3: resolve na ordem, e a 1ª cópia que fecha o 5★ faz as seguintes pagarem em Scrap", function()
		local data = Wind.new(cfg)
		data.Scrap = 3 * 500
		data.Owned.Car = { Stars = 4, Pieces = 5 } -- falta 1 peça (6) para o 5★
		local crate = cfg.Crates[1] -- Neighborhood, só Car/Cone/Mailbox
		local ok, results = Wind.openCrates(cfg, data, crate.Id, 3, { 0, 0, 0 }, 10) -- roll 0 = 1º item (Car)
		t.equal(ok, true)
		t.equal(results[1].Id, "Car")
		t.equal(results[1].Result, "star")
		t.equal(data.Owned.Car.Stars, cfg.MaxStars)
		t.equal(results[2].Result, "scrap")
		t.equal(results[2].Scrap, 58)
		t.equal(results[3].Result, "scrap")
		t.equal(data.Scrap, 3 * 58) -- gastou 1500, recebeu 3 x 58 (a que virou estrela também é repetida)
	end)

	t.test("ciclo: comprar e receber Scrap de volta nunca dá lucro (o crédito é menor que a caixa)", function()
		for _, crate in cfg.Crates do
			for _, item in crate.Items do
				t.truthy(Wind.copyScrap(cfg, crate, item.Id) < crate.Price, crate.Id)
			end
		end
	end)

	t.test("caixa grátis (login) não devolve Scrap no 5★", function()
		local data = Wind.new(cfg)
		maxed(data, "Plane")
		maxed(data, "FoodCart")
		maxed(data, "IceCreamStand")
		local got = Wind.freeCrate(cfg, data, "Airport", 0.9)
		t.truthy(got ~= nil and got.Result == "max" and got.Scrap == 0)
		t.equal(data.Scrap, 0)
	end)

	t.test("drop da cidade de objeto no 5★ não rola nem avisa", function()
		local data = Wind.new(cfg)
		maxed(data, "Cone")
		t.equal(Wind.onKill(cfg, data, "Cone", 0, 10), nil)
		t.equal(data.Owned.Cone.Pieces, 0)
	end)

	t.test("Gears: promoção direta mantém as peças e reavalia se já bastam para outra estrela", function()
		local data = Wind.new(cfg)
		data.Owned.Plane = { Stars = 1, Pieces = 2 } -- Legendary: 3 peças p/ 2★, 6 p/ 3★
		data.Gears = Wind.gearCost(cfg, "Plane", 1)
		t.equal((Wind.forceStar(cfg, data, "Plane")), true)
		t.equal(data.Owned.Plane.Stars, 2)
		t.equal(data.Owned.Plane.Pieces, 2) -- peças guardadas continuam
		local rich = Wind.new(cfg)
		rich.Owned.Plane = { Stars = 1, Pieces = 8 } -- sobra de saldo: Gears 2★, depois 6 peças pagam o 3★
		rich.Gears = Wind.gearCost(cfg, "Plane", 1)
		Wind.forceStar(cfg, rich, "Plane")
		t.equal(rich.Owned.Plane.Stars, 3)
		t.equal(rich.Owned.Plane.Pieces, 2)
	end)

	t.test("migração v2: nunca reduz estrela/peça e converte a fração pela régua nova", function()
		local function load(id: string, stars: number, pieces: number, ver: number?)
			return Wind.sanitize(cfg, { Ver = ver, Owned = { [id] = { Stars = stars, Pieces = pieces } } })
		end
		local mythic = load("Skyscraper", 2, 1, 1).Owned.Skyscraper -- 1/3 do 2★->3★ (antes 3) -> ceil(1*8/3) = 3
		t.equal(mythic.Stars, 2)
		t.equal(mythic.Pieces, 3)
		local rare = load("Truck", 3, 3, 1).Owned.Truck -- antes 4 p/ 4★, agora 6: ceil(3*6/4) = 5
		t.equal(rare.Pieces, 5)
		t.equal(load("Cone", 3, 3, 1).Owned.Cone.Pieces, 3) -- Common: régua igual
		local legacy = load("Plane", 1, 1, nil).Owned.Plane -- save sem Ver (perfil antigo) também migra
		t.equal(legacy.Pieces, 2) -- ceil(1*3/2)
		for _, object in cfg.Objects do
			for stars = 1, cfg.MaxStars - 1 do
				local old = cfg.StarCost[stars]
				for pieces = 0, old - 1 do
					local got = load(object.Id, stars, pieces, 1).Owned[object.Id]
					t.equal(got.Stars, stars, object.Id) -- sem excedente nada promove
					t.equal(got.Pieces >= pieces and got.Pieces < Wind.starCost(cfg, object.Id, stars), true, object.Id)
				end
			end
		end
	end)

	t.test("migração v2: excedente da régua antiga promove uma vez; já no 5★ não mexe nas peças", function()
		local over = Wind.sanitize(cfg, { Ver = 1, Owned = { Truck = { Stars = 1, Pieces = 5 } } }).Owned.Truck
		t.equal(over.Stars, 3) -- régua antiga: 5 peças pagam 2★ (2) e 3★ (3), sobra 0
		t.equal(over.Pieces, 0)
		local top = Wind.sanitize(cfg, { Ver = 1, Owned = { Car = { Stars = 5, Pieces = 4 } } }).Owned.Car
		t.equal(top.Stars, 5)
		t.equal(top.Pieces, 4)
	end)

	t.test(
		"migração v2: idempotente, com saldo ausente e com reconexão (carregar duas vezes dá o mesmo)",
		function()
			local saved =
				{ Ver = 1, Owned = { Skyscraper = { Stars = 2, Pieces = 2 }, Truck = { Stars = 1 }, Car = {} } }
			local first = Wind.sanitize(cfg, saved)
			local again = Wind.sanitize(cfg, saved) -- reconexão antes de salvar: mesmo save antigo
			t.equal(first.Owned.Skyscraper.Pieces, again.Owned.Skyscraper.Pieces)
			t.equal(first.Owned.Truck.Pieces, 0) -- valor ausente = 0
			t.equal(first.Owned.Car.Stars, 1)
			t.equal(first.Ver, cfg.SaveVersion)
			local saved2 = {
				Ver = cfg.SaveVersion,
				Owned = { Skyscraper = { Stars = 2, Pieces = first.Owned.Skyscraper.Pieces } },
			}
			t.equal(Wind.sanitize(cfg, saved2).Owned.Skyscraper.Pieces, first.Owned.Skyscraper.Pieces) -- não converte de novo
			t.equal(Wind.sanitize(cfg, { Ver = "x", Owned = {} }).Ver, cfg.SaveVersion)
			t.equal(Wind.sanitize(cfg, { Ver = 0 / 0 }).Slots, cfg.FreeSlots) -- NaN não quebra
			t.equal(Wind.rebirthSlots(cfg, 1, cfg.SecondSlotRebirth - 1), 1)
			t.equal(Wind.rebirthSlots(cfg, 1, cfg.SecondSlotRebirth), 2)
			t.equal(Wind.rebirthSlots(cfg, 3, cfg.SecondSlotRebirth), 3)
		end
	)
end

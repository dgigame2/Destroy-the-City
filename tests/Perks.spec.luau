-- Vantagens compradas e opções do jogador.
local Perks = require("../src/shared/Logic/Perks")
local Settings = require("../src/shared/Logic/Settings")
local cfg = require("../src/shared/Config/MonetizationConfig")
local WindConfig = require("../src/shared/Config/WindConfig")
local ProductConfig = require("../src/shared/Config/ProductConfig")

return function(t)
	t.test("sem compra nada muda", function()
		local r = Perks.compute(cfg, Perks.new(), {}, 0)
		t.near(r.Xp, 1)
		t.near(r.Damage, 1)
		t.near(r.Scrap, 1)
		t.near(r.Cooldown, 1)
		t.equal(r.Tag, "")
	end)

	t.test("Starter Pack: 0 rebirths vira 1; quem já tem 1+ não muda (nunca reduz)", function()
		t.equal(Perks.starterRebirth(0), 1)
		t.equal(Perks.starterRebirth(1), 1)
		t.equal(Perks.starterRebirth(7), 7)
		t.equal(Perks.starterRebirth(Perks.starterRebirth(0)), 1) -- idempotente
	end)

	t.test("XP: degrau x boost x soma dos fixos; boost acaba quando o tempo de jogo zera", function()
		local data = Perks.new()
		data.Forever = 2 -- 3x
		data.Bundles.BundleCandy = true -- +25%
		data.BoostLeft = 50
		t.near(Perks.compute(cfg, data, { VIP = true }).Xp, 3 * 2 * 1.35)
		data.BoostLeft = Perks.tickBoost(data.BoostLeft, 50)
		t.equal(data.BoostLeft, 0)
		t.near(Perks.compute(cfg, data, { VIP = true }).Xp, 3 * 1.35)
	end)

	t.test("boost do starter conta tempo de jogo: tickBoost nunca fica negativo e limita engasgo", function()
		t.equal(Perks.tickBoost(10, 3), 7)
		t.equal(Perks.tickBoost(10, 999), 0)
		t.equal(Perks.tickBoost(3600, 999), 3540) -- engasgo de 999 s só gasta 60
		t.equal(Perks.tickBoost(5, -4), 5)
	end)

	t.test("save antigo com BoostUntil (relógio) vira tempo de jogo restante", function()
		local data = Perks.sanitize(cfg, { BoostUntil = os.time() + 600 })
		t.truthy(data.BoostLeft > 590 and data.BoostLeft <= 600)
		t.equal(Perks.sanitize(cfg, { BoostUntil = os.time() - 600 }).BoostLeft, 0)
		t.equal(Perks.sanitize(cfg, { BoostLeft = 1200 }).BoostLeft, 1200)
		t.equal(Perks.sanitize(cfg, { BoostLeft = 1e12 }).BoostLeft, cfg.Starter.BoostSeconds * 10)
	end)

	t.test("Scrap de Robux: a marca fica no save, Starter antigo conta e a troca por 2x XP não dá menos", function()
		t.equal(Perks.sanitize(cfg, {}).PaidScrap, false)
		t.equal(Perks.sanitize(cfg, { PaidScrap = true }).PaidScrap, true)
		t.equal(Perks.sanitize(cfg, { Starter = true }).PaidScrap, true) -- save de antes do campo
		t.equal(Perks.sanitize(cfg, { Starter = true, PaidScrap = false }).PaidScrap, false) -- recebeu em 2x XP
		t.equal(Perks.scrapAsBoost(cfg, cfg.XpBoost.Scrap), cfg.XpBoost.Seconds)
		t.equal(Perks.scrapAsBoost(cfg, 1), 1)
	end)

	t.test("3x XP do Starter sem Scrap vale no lugar do 2x, fica no save e não passa de um pacote", function()
		local data = Perks.new()
		data.BoostLeft, data.TripleLeft = 10, 10
		t.near(Perks.compute(cfg, data, {}).Xp, 3)
		data.TripleLeft = 0
		t.near(Perks.compute(cfg, data, {}).Xp, 2)
		t.equal(Perks.sanitize(cfg, {}).TripleLeft, 0)
		t.equal(Perks.sanitize(cfg, { TripleLeft = 700 }).TripleLeft, 700)
		t.equal(Perks.sanitize(cfg, { TripleLeft = 1e12 }).TripleLeft, cfg.Starter.NoScrapBoost.Seconds)
	end)

	t.test("Boost x2 XP pago multiplica por cima de tudo e soma tempo até o teto", function()
		local data = Perks.new()
		data.Forever = 2 -- 3x
		data.BoostLeft = 10 -- starter 2x
		data.XpBoostLeft = 10
		t.near(Perks.compute(cfg, data, { VIP = true }).Xp, 3 * 2 * cfg.XpBoost.Mult * (1 + cfg.VipXp))
		data.XpBoostLeft = 0
		t.near(Perks.compute(cfg, data, {}).Xp, 3 * 2)
		local left, extra = Perks.addXpBoost(cfg, 100, cfg.XpBoost.Seconds)
		t.equal(left, 100 + cfg.XpBoost.Seconds)
		t.equal(extra, 0)
		left, extra = Perks.addXpBoost(cfg, cfg.XpBoost.MaxSeconds - 100, cfg.XpBoost.Seconds)
		t.equal(left, cfg.XpBoost.MaxSeconds)
		t.equal(extra, cfg.XpBoost.Seconds - 100)
		t.equal(Perks.sanitize(cfg, { XpBoostLeft = 1e12 }).XpBoostLeft, cfg.XpBoost.MaxSeconds)
		t.equal(Perks.sanitize(cfg, { XpBoostLeft = 0 / 0 }).XpBoostLeft, 0)
		t.equal(Perks.sanitize(cfg, {}).XpBoostLeft, 0)
	end)

	t.test("VIP ampliado: ímã, buffs +50%, 4ª meta, login 2x; sem VIP nada", function()
		local vip = Perks.compute(cfg, Perks.new(), { VIP = true })
		t.equal(vip.OrbReach, cfg.Vip.OrbReach)
		t.near(vip.BuffTime, 1.5)
		t.equal(vip.Goals, 1)
		t.equal(vip.Login, 2)
		local none = Perks.compute(cfg, Perks.new(), {})
		t.equal(none.OrbReach, 0)
		t.equal(none.BuffTime, 1)
		t.equal(none.Goals, 0)
		t.equal(none.Login, 1)
	end)

	t.test("Turbo Wind dobra velocidade, Lucky Drops dobra chance, Quick Skill corta recarga pela metade", function()
		local data = Perks.new()
		local none = Perks.compute(cfg, data, {})
		local speed = Perks.compute(cfg, data, { TurboWind = true })
		local drops = Perks.compute(cfg, data, { LuckyDrops = true })
		local quick = Perks.compute(cfg, data, { QuickSkill = true })
		t.near((1 + speed.Speed) / (1 + none.Speed), 2)
		t.near(drops.Drop / none.Drop, 2)
		t.near(quick.Cooldown / none.Cooldown, 0.5)
		t.near(speed.Cooldown, 1)
		t.near(drops.Speed, 0)
		t.near(quick.Drop, 1)
	end)

	t.test("passes AutoRebirth e AllSlots foram removidos", function()
		for _, pass in cfg.Passes do
			t.truthy(pass.Key ~= "AutoRebirth" and pass.Key ~= "AllSlots", pass.Key)
		end
		local r: any = Perks.compute(cfg, Perks.new(), { AutoRebirth = true, AllSlots = true })
		t.equal(r.AutoRebirth, nil)
		t.equal(r.AllSlots, nil)
	end)

	t.test("slots de objeto são vendidos por 2 dev products (slot 1 e slot 2, o 2º mais caro)", function()
		local one, pack
		for _, product in ProductConfig do
			if product.Key == "WindSlot" then
				one = product
			elseif product.Key == "WindSlotPack" then
				pack = product
			end
		end
		t.equal((one :: any).Grant.Kind, "WindSlot")
		t.equal((one :: any).Grant.Amount, 1)
		t.equal((pack :: any).Grant.Kind, "WindSlot")
		t.equal((pack :: any).Grant.Amount, 1)
		t.truthy(tonumber((pack :: any).PriceLabel) :: number > tonumber((one :: any).PriceLabel) :: number)
	end)

	t.test("bundles somam e liberam SWEET DRAGON juntos", function()
		local data = Perks.new()
		data.Starter = true
		t.equal(Perks.compute(cfg, data, {}, 0).Tag, "ROOKIE")
		data.Bundles.BundleCandy = true
		t.equal(Perks.compute(cfg, data, {}, 0).Tag, "SWEET")
		data.Bundles.BundleCandy = nil
		data.Bundles.BundleDragon = true
		t.equal(Perks.compute(cfg, data, {}, 0).Tag, "DRAGON")
		data.Bundles.BundleCandy = true
		local r = Perks.compute(cfg, data, { DoubleScrap = true, VIP = true }, 0)
		t.equal(r.Tag, "SWEET DRAGON")
		t.near(r.Damage, 1.35)
		t.near(r.Scrap, 2.25 * 2)
	end)

	t.test("save estragado vira padrão", function()
		local data =
			Perks.sanitize(cfg, { Bundles = { Fake = true, BundleCandy = true }, Forever = 99, BoostLeft = 0 / 0 })
		t.equal(data.Bundles.Fake, nil)
		t.truthy(data.Bundles.BundleCandy)
		t.equal(data.Forever, #cfg.Forever)
		t.equal(data.BoostLeft, 0)
	end)

	t.test("toda oferta por produto tem produto e todo objeto de bundle existe", function()
		local keys = {}
		for _, product in ProductConfig do
			keys[product.Key] = product
		end
		for _, bundle in cfg.Bundles do
			t.truthy(keys[bundle.Key], bundle.Key)
			if bundle.Object then
				local found = false
				for _, object in WindConfig.Objects do
					found = found or object.Id == bundle.Object
				end
				t.truthy(found, bundle.Object)
			end
		end
		t.truthy(keys.Starter)
		for index, step in cfg.Forever do
			t.equal((keys[step.Key] :: any).Grant.Amount, index)
		end
	end)

	t.test("settings: lixo vira padrão, números presos em 0..100", function()
		local s =
			Settings.sanitize({ Master = 500, Sfx = "x", Quality = "Ultra", Shake = false, Keys = { Skill = "W" } })
		t.equal(s.Master, 100)
		t.equal(s.Sfx, 90)
		t.equal(s.Quality, "Auto")
		t.equal(s.Shake, false)
		t.equal(s.Keys.Skill, "Q")
	end)

	t.test("settings: save com tecla repetida nunca deixa duas ações iguais", function()
		local s = Settings.sanitize({ Keys = { Skill = "R", Rebirth = "Escape" } })
		local used = {}
		for _, key in s.Keys do
			t.falsy(used[key])
			used[key] = true
		end
	end)

	t.test("SPRINT grátis: só de 1:30 a 10 min, uma vez por conta, nunca para quem tem o passe", function()
		local trial = cfg.SprintTrial
		local data = Perks.new()
		t.falsy(Perks.sprintOffered(cfg, data, trial.MinPlayed - 1, false))
		t.truthy(Perks.sprintOffered(cfg, data, trial.MinPlayed, false))
		t.truthy(Perks.sprintOffered(cfg, data, trial.MaxPlayed, false))
		t.falsy(Perks.sprintOffered(cfg, data, trial.MaxPlayed + 1, false))
		t.falsy(Perks.claimSprint(cfg, data, trial.MinPlayed, true))
		t.falsy(Perks.claimSprint(cfg, data, trial.MaxPlayed + trial.Grace + 1, false))
		t.near(Perks.compute(cfg, data, {}).Speed, Perks.compute(cfg, Perks.new(), {}).Speed)
		t.truthy(Perks.claimSprint(cfg, data, trial.MaxPlayed + 1, false)) -- folga do clique
		t.equal(data.SprintLeft, trial.Seconds)
		t.near(Perks.compute(cfg, data, {}).Speed, Perks.compute(cfg, Perks.new(), { TurboWind = true }).Speed)
		t.falsy(Perks.claimSprint(cfg, data, trial.MinPlayed, false))
		data.SprintLeft = 42.7
		local again = Perks.sanitize(cfg, data)
		t.truthy(again.SprintTrial)
		t.equal(again.SprintLeft, 42)
		t.equal(Perks.sanitize(cfg, { SprintLeft = 500 }).SprintLeft, 0) -- sem o CLAIM não vale
	end)

	t.test("keybind: repetir tecla troca as duas", function()
		local s = Settings.default()
		t.truthy(Settings.bind(s, "Skill", "R"))
		t.equal(s.Keys.Skill, "R")
		t.equal(s.Keys.Rebirth, "Q")
		t.falsy(Settings.bind(s, "Skill", "Escape"))
		local again = Settings.sanitize(s)
		t.equal(again.Keys.Skill, "R")
		t.equal(again.Keys.Rebirth, "Q")
	end)
end

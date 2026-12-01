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

	t.test("XP: degrau x boost x soma dos fixos; boost acaba na hora marcada", function()
		local data = Perks.new()
		data.Forever = 2 -- 3x
		data.Bundles.BundleCandy = true -- +25%
		data.BoostUntil = 100
		t.near(Perks.compute(cfg, data, { VIP = true }, 50).Xp, 3 * 2 * 1.35)
		t.near(Perks.compute(cfg, data, { VIP = true }, 100).Xp, 3 * 1.35)
	end)

	t.test("bundles somam e a tag melhor vence", function()
		local data = Perks.new()
		data.Starter = true
		t.equal(Perks.compute(cfg, data, {}, 0).Tag, "ROOKIE")
		data.Bundles.BundleCandy = true
		data.Bundles.BundleDragon = true
		local r = Perks.compute(cfg, data, { DoubleScrap = true, VIP = true }, 0)
		t.equal(r.Tag, "DRAGON")
		t.near(r.Damage, 1.35)
		t.near(r.Scrap, 2.25 * 2)
	end)

	t.test("save estragado vira padrão", function()
		local data =
			Perks.sanitize(cfg, { Bundles = { Fake = true, BundleCandy = true }, Forever = 99, BoostUntil = 0 / 0 })
		t.equal(data.Bundles.Fake, nil)
		t.truthy(data.Bundles.BundleCandy)
		t.equal(data.Forever, #cfg.Forever)
		t.equal(data.BoostUntil, 0)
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

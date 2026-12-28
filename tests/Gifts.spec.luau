-- Presente de game pass: quando recusa, registro que não entrega duas vezes e produto de cada passe.
local Gifts = require("../src/shared/Logic/Gifts")
local cfg = require("../src/shared/Config/MonetizationConfig")
local ProductConfig = require("../src/shared/Config/ProductConfig")

return function(t)
	t.test("GIFT: todo passe tem produto de presente com o mesmo preço", function()
		local products = {}
		for _, product in ProductConfig do
			products[product.Key] = product
		end
		for _, pass in cfg.Passes do
			local product = products[Gifts.productKey(pass.Key)]
			t.truthy(product)
			t.equal(product.PriceLabel, pass.Price)
			t.equal(product.Grant.Kind, "GiftPass")
			t.equal(product.Grant.Id, pass.Key)
		end
	end)

	t.test("GIFT: tudo da SHOP, menos ADMIN, tem produto criado e com o mesmo preço", function()
		local products = {}
		for _, product in ProductConfig do
			products[product.Key] = product
		end
		local sold = { Starter = true, Bundle = true, Forever = true, Scrap = true, Gears = true }
		for _, product in ProductConfig do
			if sold[product.Grant.Kind] then
				local gift = products[Gifts.productKey(product.Key)]
				t.truthy(gift and gift.ProductId ~= 0)
				t.equal(gift.PriceLabel, product.PriceLabel)
			end
		end
		for _, pass in cfg.Passes do
			-- passe ainda não criado no site (PassId 0): o presente também espera
			t.truthy(pass.PassId == 0 or products[Gifts.productKey(pass.Key)].ProductId ~= 0)
		end
	end)

	t.test("GIFT: só abre a compra quando dá para entregar", function()
		local ok = {
			Known = true,
			ProductId = 5,
			Self = false,
			Here = true,
			Ready = true,
			Owned = false,
			Restricted = false,
		}
		t.equal(Gifts.refuse(ok), nil)
		for field, value in
			{
				Known = false,
				ProductId = 0,
				Self = true,
				Here = false,
				Ready = false,
				Owned = true,
				Restricted = true,
			}
		do
			local bad: any = table.clone(ok)
			bad[field] = value
			t.truthy(Gifts.refuse(bad))
		end
	end)

	t.test("GIFT: mesmo recibo não muda nada, outro recibo do mesmo passe avisa que já tinha", function()
		local first = { From = 1, Id = "a", At = 10 }
		local record, status = Gifts.add(nil, "VIP", first)
		t.equal(status, "given")
		local again, repeated = Gifts.add(record, "VIP", { From = 1, Id = "a", At = 99 })
		t.equal(repeated, "given")
		t.equal(again.VIP.At, 10)
		local other, taken = Gifts.add(record, "VIP", { From = 2, Id = "b", At = 20 })
		t.equal(taken, "taken")
		t.equal(other.VIP.From, 1)
		local both = Gifts.add({ VIP = first, Antigo = first }, "DoubleGears", first)
		t.truthy(both.VIP and both.Antigo and both.DoubleGears)
	end)

	t.test("GIFT: save estragado vira vazio e passe desconhecido não conta", function()
		t.equal(next(Gifts.sanitize(cfg.Passes, "x")), nil)
		t.equal(next(Gifts.sanitize(cfg.Passes, { VIP = true, Fake = { Id = "a" } })), nil)
		t.equal(Gifts.sanitize(cfg.Passes, { VIP = { Id = "a" } }).VIP.Id, "a")
		local targets = Gifts.targets(cfg.Passes, { VIP = 123, DoubleGears = 0 / 0, QuickSkill = "1", Fake = 9 })
		t.equal(targets.VIP, 123)
		t.equal(targets.DoubleGears, nil)
		t.equal(targets.QuickSkill, nil)
		t.equal(targets.Fake, nil)
	end)

	t.test("GIFT: a loja toda dá para presentear, menos ADMIN, pelo mesmo preço", function()
		local products = {}
		for _, product in ProductConfig do
			products[product.Key] = product
		end
		local shop = { "Starter" }
		for _, bundle in cfg.Bundles do
			table.insert(shop, bundle.Key)
		end
		for _, step in cfg.Forever do
			table.insert(shop, step.Key)
		end
		for _, product in ProductConfig do
			if product.Grant.Kind == "Scrap" or product.Grant.Kind == "Gears" then
				table.insert(shop, product.Key)
			end
			t.truthy(not string.find(product.Key, "Gift_Admin", 1, true))
		end
		for _, key in shop do
			local gift = products[Gifts.productKey(key)]
			t.truthy(gift)
			t.equal(gift.PriceLabel, products[key].PriceLabel)
			t.equal(gift.Grant.Kind, "Gift")
			t.equal(gift.Grant.Id, key)
		end
		t.equal(#Gifts.list(ProductConfig), #shop + #cfg.Passes)
	end)

	t.test("GIFT: carta entra uma vez, sai só a entregue e o passe do mesmo registro fica", function()
		local a = { Id = "a", Key = "Starter", From = 1, At = 1, Robux = 79 }
		local b = { Id = "b", Key = "Scrap3000", From = 2, At = 2 }
		local pass = Gifts.add(nil, "VIP", { From = 1, Id = "v", At = 1 })
		local record = Gifts.post(Gifts.post(Gifts.post(pass, a), b), a)
		t.equal(#Gifts.mail(record), 2)
		t.equal(Gifts.mail(record)[1].Robux, 79)
		local left = Gifts.clear(record, { "a" })
		t.equal(#Gifts.mail(left), 1)
		t.equal(Gifts.mail(left)[1].Id, "b")
		t.truthy(left.VIP)
		t.equal(Gifts.clear(left, { "b" }).Mail, nil)
		t.equal(#Gifts.mail({ Mail = { "x", { Id = 1 }, { Id = "c" } } }), 0)
		t.equal(#Gifts.mail(nil), 0)
	end)

	t.test("GIFT: já tem = starter, bundle ou degrau igual/maior; moeda nunca", function()
		local perks = { Starter = true, Bundles = { BundleCandy = true }, Forever = 3 }
		t.equal(Gifts.owned(perks, "Starter", nil, 1), true)
		t.equal(Gifts.owned(perks, "Bundle", "BundleCandy", 1), true)
		t.equal(Gifts.owned(perks, "Bundle", "BundleDragon", 1), false)
		t.equal(Gifts.owned(perks, "Forever", nil, 3), true)
		t.equal(Gifts.owned(perks, "Forever", nil, 4), false)
		t.equal(Gifts.owned(perks, "Scrap", nil, 3000), false)
	end)
end

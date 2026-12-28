local motion = require("../src/shared/Logic/UiMotion")
local config = require("../src/shared/Config/UiConfig")
local c = config.Motion
local fx = require("../src/shared/Config/ShopFxConfig")
local store = require("../src/shared/Config/MonetizationConfig")

return function(t)
	local shop = config.ShopMotion
	t.test("loja: ativa o pacote visivel e para fora da rolagem", function()
		t.equal(motion.inView(335, 322, 376, shop.InView), false)
		t.equal(motion.inView(180, 322, 376, shop.InView), true)
		t.equal(motion.inView(-275, 322, 376, shop.OutOfView), true)
		t.equal(motion.inView(-322, 322, 376, shop.OutOfView), false)
		t.equal(motion.inView(-40, 372, 200, shop.InView), true)
		t.equal(motion.inView(0, 0, 0, shop.InView), false)
	end)
	t.test("loja: cascata das seis vantagens e das formas respeita o limite", function()
		for _, n in { 1, 6, 14 } do
			local previous = -1
			for i = 1, n do
				local delay = motion.delay(i, n, shop.Stagger, shop.Cascade)
				t.truthy(delay > previous and delay <= shop.Cascade + 0.0001)
				if i == 1 then
					t.equal(delay, 0)
				end
				previous = delay
			end
		end
	end)
	t.test("ganho visual ignora carregamento, gasto e saldo igual", function()
		t.equal(motion.gained(nil, 20), false)
		t.equal(motion.gained(20, nil), false)
		t.equal(motion.gained(20, 20), false)
		t.equal(motion.gained(20, 1), false)
		t.equal(motion.gained(0, 1), true)
	end)
	t.test("rebirth espalha pares abaixo do XP sem sair da largura do HUD", function()
		local b = c.Burst
		local last = -math.huge
		for i = 1, b.Count do
			local x, y, turn = motion.arrow(b, i)
			local rx, ry, rt = motion.arrow(b, b.Count + 1 - i)
			t.truthy(x > last and y > b.Size / 2)
			t.truthy(math.abs(x) + b.Size / 2 < config.Hud.W / 2)
			t.truthy(math.abs(x + rx) < 0.001 and math.abs(y - ry) < 0.001 and turn == -rt)
			last = x
		end
	end)
	t.test("loja: a rolagem parada só alinha a página quase inteira na tela", function()
		local even = { 0, 1, 2, 3, 4 }
		t.equal(motion.snap(1.05, even, 0.1), 1)
		t.equal(motion.snap(1.95, even, 0.1), 2)
		t.equal(motion.snap(1.3, even, 0.1), nil)
		t.equal(motion.snap(1.7, even, 0.1), nil)
		t.equal(motion.snap(3, even, 0.1), 3)
		t.equal(motion.snap(-0.05, even, 0.1), 0)
		t.equal(motion.snap(5.02, even, 0.1), 4)
		t.equal(motion.snap(1, {}, 0.1), nil)
		-- GIFTS: a página do 7º passe tem meia altura
		local short = { 0, 1, 2, 2.5, 3.5 }
		t.equal(motion.page(2.2, short), 3)
		t.equal(motion.page(2.3, short), 4)
		t.equal(motion.snap(2.55, short, 0.1), 2.5)
		t.equal(motion.page(1, {}), 0)
	end)
	t.test("barra de progresso: nunca vaza, some no zero e não deforma no mínimo", function()
		t.equal(motion.fill(-1, 200, 20), 0)
		t.equal(motion.fill(0, 200, 20), 0)
		t.equal(motion.fill(0 / 0, 200, 20), 0)
		t.equal(motion.fill(0.01, 200, 20), 20)
		t.equal(motion.fill(0.5, 200, 20), 100)
		t.equal(motion.fill(3, 200, 20), 200)
	end)
	t.test("compra: fechar o prompt nao e sucesso e pago so sai com a entrega ou o prazo", function()
		t.equal(motion.purchase("idle", "prompt"), "prompt")
		t.equal(motion.purchase("prompt", "cancel"), "idle")
		t.equal(motion.purchase("prompt", "paid"), "paid")
		t.equal(motion.purchase("paid", "prompt"), "paid")
		t.equal(motion.purchase("paid", "cancel"), "paid")
		t.equal(motion.purchase("paid", "confirm"), "idle")
		t.equal(motion.purchase("paid", "expire"), "idle")
		t.equal(motion.purchase("idle", "paid"), "idle") -- a entrega chegou antes do aviso do Roblox
	end)
	t.test("loja: toda oferta tem movimento e partículas configurados", function()
		local list = { "Starter", "Forever" }
		for _, group in { store.Passes, store.Bundles, store.Admin } :: { any } do
			for _, offer in group do
				table.insert(list, offer.Key)
			end
		end
		for _, key in list do
			local look = (fx.Cards :: any)[key]
			t.truthy(look ~= nil and (fx.Motions :: any)[look.Motion] ~= nil and #look.Tint > 0)
		end
	end)
end

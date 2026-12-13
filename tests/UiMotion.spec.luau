local motion = require("../src/shared/Logic/UiMotion")
local config = require("../src/shared/Config/UiConfig")
local c = config.Motion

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
end

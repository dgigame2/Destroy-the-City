-- Objeto engolido: espiral até o eixo, subindo e encolhendo.
local Swallow = require("../src/shared/Logic/Swallow")
local WreckConfig = require("../src/shared/Config/WreckConfig")

local cfg = table.clone(WreckConfig.Swallow) :: any
cfg.Rise = 1.6

return function(t)
	t.test("começa parado no lugar e termina no eixo, alto e pequeno", function()
		local d0, a0, h0, s0, spin0 = Swallow.at(0, 20, 1, 10, cfg)
		t.near(d0, 20)
		t.near(a0, 1)
		t.near(h0, 0)
		t.near(s0, 1)
		t.near(spin0, 0)
		local d1, a1, h1, s1 = Swallow.at(1, 20, 1, 10, cfg)
		t.near(d1, 0)
		t.near(a1, 1 + cfg.Direction * cfg.Turns * 2 * math.pi)
		t.near(h1, cfg.Rise * 10)
		t.near(s1, cfg.EndScale)
	end)

	t.test("a distância só diminui e a altura só sobe", function()
		local lastD, lastH = math.huge, -1
		for i = 0, 10 do
			local d, _, h = Swallow.at(i / 10, 20, 0, 10, cfg)
			t.truthy(d <= lastD and h >= lastH)
			lastD, lastH = d, h
		end
	end)

	t.test("some dentro do funil: telhado alto desce, base baixa sobe, sem passar do ponto", function()
		t.near(Swallow.inside(0, 60, 15), 60)
		t.near(Swallow.inside(1, 60, 15), 15)
		t.near(Swallow.inside(1, 2, 15), 15)
		for i = 0, 10 do
			local y = Swallow.inside(i / 10, 60, 15)
			t.truthy(y >= 15 and y <= 60)
		end
		t.truthy(Swallow.inside(0.3, 235, 64) < 142) -- prédio de 235 com tornado de 142: em 30% do tempo já está abaixo do topo
		t.truthy(Swallow.inside(0.3, 0, 64) < 20)
		t.truthy(WreckConfig.Swallow.Inside > 0 and WreckConfig.Swallow.Inside < 1)
	end)

	t.test("peça grande cabe no funil em um quarto do caminho", function()
		local torn = WreckConfig.Torn
		t.near(Swallow.shardScale(0, torn, 0.3), 1)
		t.truthy(Swallow.shardScale(0.25, torn, 0.3) <= 0.3 + 1e-6)
	end)

	t.test("t fora de 0..1 fica preso nas pontas", function()
		t.near((Swallow.at(2, 20, 0, 10, cfg)), 0)
		t.near((Swallow.at(-1, 20, 0, 10, cfg)), 20)
	end)

	t.test("destroçado: telhado larga antes da base e toda peça termina junto", function()
		local torn = WreckConfig.Torn
		t.truthy(Swallow.delay(1, 0.5, torn) < Swallow.delay(0, 0.5, torn))
		local last = Swallow.delay(0, 1, torn)
		t.truthy(last < 0.8)
		t.near(Swallow.progress(last, last), 0)
		t.near(Swallow.progress(1, last), 1)
		t.near(Swallow.progress(1, 0), 1)
		t.near(Swallow.shardScale(torn.ShrinkFrom, torn), 1)
		t.near(Swallow.shardScale(1, torn), torn.EndScale)
	end)

	t.test("objeto alto engole mais rápido", function()
		t.equal(Swallow.seconds(cfg.BigHeight, cfg), cfg.BigSeconds)
		t.equal(Swallow.seconds(5, cfg), cfg.Seconds)
	end)
	t.test("tremor: começa parado, nunca passa do limite e dura pouco", function()
		local shake = WreckConfig.Torn.Shake
		local x0, z0, tilt0 = Swallow.shake(0, 80, shake)
		t.near(x0, 0)
		t.near(z0, 0)
		t.near(tilt0, 0)
		for i = 0, 30 do
			local x, z, tilt = Swallow.shake(shake.Seconds * i / 30, 500, shake)
			t.truthy(math.abs(x) <= shake.Max and math.abs(z) <= shake.Max and math.abs(tilt) <= shake.Tilt)
		end
		t.truthy(shake.Seconds <= 0.4)
	end)
	t.test("levanta: começa no chão, sobe até o teto e nunca anda mais que Reach", function()
		local lift = WreckConfig.Torn.Lift
		local y0, reach0, lean0 = Swallow.lift(-0.1, 20, lift)
		t.equal(y0 + reach0 + lean0, 0)
		local y, reach, lean = Swallow.lift(lift.Seconds * 2, 500, lift)
		t.equal(y, lift.Max)
		t.equal(reach, lift.Reach)
		t.equal(lean, lift.Lean)
	end)
end

local BlackHole = require("../src/shared/Logic/BlackHole")

return function(t)
	local function near(a: number, b: number)
		t.truthy(math.abs(a - b) < 1e-6)
	end

	t.test("buraco negro: nasce pequeno, chega ao cheio e implode até sumir", function()
		near(BlackHole.scale(0, 5, 0.6, 0.5, 0.15), 0.15)
		near(BlackHole.scale(0.6, 5, 0.6, 0.5, 0.15), 1)
		near(BlackHole.scale(3, 5, 0.6, 0.5, 0.15), 1)
		near(BlackHole.scale(5, 5, 0.6, 0.5, 0.15), 0)
	end)

	t.test("buraco negro: implosão começa devagar e fecha cada vez mais rápido", function()
		local a = 1 - BlackHole.scale(4.625, 5, 0.6, 0.5, 0.15) -- 1º quarto do fim
		local b = BlackHole.scale(4.875, 5, 0.6, 0.5, 0.15) -- último quarto
		t.truthy(a < 0.1)
		t.truthy(b < 0.5)
		local last = 2
		for i = 450, 500 do
			local s = BlackHole.scale(i / 100, 5, 0.6, 0.5, 0.15)
			t.truthy(s <= last and s >= 0)
			last = s
		end
	end)

	t.test("buraco negro: movimento reduzido (start 1) já nasce cheio", function()
		near(BlackHole.scale(0, 5, 0.6, 0.5, 1), 1)
	end)

	t.test("buraco negro: giro normal antes do fim e acelera até 1 + extra", function()
		near(BlackHole.boost(2, 5, 0.5, 3), 1)
		near(BlackHole.boost(5, 5, 0.5, 3), 4)
		t.truthy(BlackHole.boost(4.8, 5, 0.5, 3) > 1)
	end)

	t.test("buraco negro: fit dá a largura pedida", function()
		near(BlackHole.fit(10, 2, 20, 1) * 20, 20)
		near(BlackHole.fit(10, 2, 20, 0.5) * 20, 10)
	end)
end

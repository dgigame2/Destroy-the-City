local TidalWave = require("../src/shared/Logic/TidalWave")

return function(t)
	local function near(a: number, b: number)
		t.truthy(math.abs(a - b) < 1e-6)
	end

	t.test("onda: nasce pequena, chega ao cheio e some no fim", function()
		near(TidalWave.scale(0, 1.75, 0.25, 0.3, 0.2, 0.1), 0.2)
		near(TidalWave.scale(0.25, 1.75, 0.25, 0.3, 0.2, 0.1), 1)
		near(TidalWave.scale(1, 1.75, 0.25, 0.3, 0.2, 0.1), 1)
		near(TidalWave.scale(1.75, 1.75, 0.25, 0.3, 0.2, 0.1), 0.1)
	end)

	t.test("onda: cresce sem voltar atrás e fica sempre entre o fim e 1", function()
		local last = 0
		for i = 0, 25 do
			local s = TidalWave.scale(i / 100, 1.75, 0.25, 0.3, 0.2, 0.1)
			t.truthy(s >= last and s <= 1)
			last = s
		end
		for i = 0, 175 do
			local s = TidalWave.scale(i / 100, 1.75, 0.25, 0.3, 0.2, 0.1)
			t.truthy(s >= 0.1 and s <= 1)
		end
	end)

	t.test("onda: movimento reduzido (start 1) já nasce do tamanho cheio", function()
		near(TidalWave.scale(0, 1.75, 0.25, 0.3, 1, 1), 1)
	end)

	t.test("onda: yaw põe +Z (frente da malha no Studio) na direção pedida", function()
		for _, d in { { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 }, { 0.6, -0.8 } } do
			local yaw = TidalWave.yaw(d[1], d[2])
			-- Rotação em Y: +Z vira (sin, cos)
			near(math.sin(yaw), d[1])
			near(math.cos(yaw), d[2])
		end
	end)
end

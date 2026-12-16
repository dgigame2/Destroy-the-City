local RainCloud = require("../src/shared/Logic/RainCloud")
local skills = require("../src/shared/Config/SkillConfig")

return function(t)
	local function near(a: number, b: number)
		t.truthy(math.abs(a - b) < 1e-6)
	end

	t.test("chuva: a nuvem anda atrás do alvo sem passar dele", function()
		near(RainCloud.follow(0, 10, 0, 4), 0)
		local x = 0
		for _ = 1, 60 do
			local nx = RainCloud.follow(x, 10, 1 / 60, 4)
			t.truthy(nx >= x and nx <= 10)
			x = nx
		end
		t.truthy(x > 5 and x < 10)
	end)

	t.test("chuva: dois passos de meio tempo = um passo inteiro (não depende do FPS)", function()
		local one = RainCloud.follow(0, 10, 0.2, 3)
		local half = RainCloud.follow(RainCloud.follow(0, 10, 0.1, 3), 10, 0.1, 3)
		near(one, half)
	end)

	t.test("chuva: gotas por segundo seguem a área e param no teto", function()
		near(RainCloud.dropRate(10, 0.01, 1e9), 0.01 * math.pi * 100)
		near(RainCloud.dropRate(100, 1, 500), 500)
		near(RainCloud.dropRate(10, -1, 500), 0)
	end)

	t.test("chuva: largura da nuvem fica entre os limites", function()
		near(RainCloud.width(10, 1, 40, 90), 40)
		near(RainCloud.width(60, 1, 40, 90), 60)
		near(RainCloud.width(500, 1, 40, 90), 90)
	end)

	t.test("forma 15: Eye of the Storm é chuva que segue o tornado, com dano contínuo e sem explosão", function()
		local s = skills[5]
		t.equal(s.Fx, "Rain")
		t.equal(s.Move, "Self")
		t.truthy(s.CityRate > 0)
		t.truthy(s.Burst == nil and s.Pull == nil)
	end)
end

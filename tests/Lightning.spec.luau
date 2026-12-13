-- Raio do Supertornado: desenho do zigue-zague e a skill (área e dano).
local Lightning = require("../src/shared/Logic/Lightning")
local Skills = require("../src/shared/Logic/Skills")
local skills = require("../src/shared/Config/SkillConfig")

return function(t)
	t.test("zigue-zague vai do céu ao ponto de impacto, sem passar do desvio", function()
		local value = 0
		local points = Lightning.bolt(100, 10, 5, function()
			value = (value + 0.37) % 1
			return value
		end)
		t.equal(#points, 11)
		t.near(points[1].Y, 100)
		t.near(points[1].X, 0)
		t.near(points[11].Y, 0)
		t.near(points[11].Z, 0)
		for i = 2, #points do
			t.truthy(points[i].Y < points[i - 1].Y)
			t.truthy(math.abs(points[i].X) <= 5 and math.abs(points[i].Z) <= 5)
		end
	end)

	t.test("forma 4: um golpe no fim, área 2x a do antigo mini tornado, cai no ponto ou à frente", function()
		local s = skills[4]
		t.equal(s.Fx, "Lightning")
		t.equal(s.CityRate, 0)
		t.near(s.Burst.Size, 2 * 0.8)
		t.near(s.Size, s.Burst.Size)
		t.near(Skills.burstMult(s, 100), 1)
		local x = Skills.burstAt(s, 50, 50, 10, 0, 1, 0, 2)
		t.near(x, 10 + s.Ahead * 2)
		t.near(Skills.burstAt(Skills.aimed(s), 50, 50, 7, 8, 1, 0, 2), 7)
	end)
end

-- Fora da tela = fora do cone da câmera.
local ViewCone = require("../src/shared/Logic/ViewCone")

return function(t)
	local cos = ViewCone.cos(70, 1920, 1080, 10)
	t.test("canto da tela fica dentro; de lado e atrás, fora", function()
		-- canto: tan(35°) na vertical e x 16/9 na horizontal, a 100 de profundidade
		local y = math.tan(math.rad(35)) * 100
		local x = y * 1920 / 1080
		t.equal(ViewCone.outside(cos, 100, math.sqrt(100 ^ 2 + x ^ 2 + y ^ 2), 0), false)
		t.equal(ViewCone.outside(cos, 0, 100, 5), true)
		t.equal(ViewCone.outside(cos, -100, 100, 5), true)
	end)
	t.test("colado na câmera nunca conta como fora", function()
		t.equal(ViewCone.outside(cos, -3, 3, 5), false)
	end)
	t.test("tela muito larga não abre mais que 180 graus", function()
		t.truthy(ViewCone.cos(120, 4000, 500, 30) >= -0.0001)
	end)
end

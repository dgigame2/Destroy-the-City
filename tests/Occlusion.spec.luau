local Occlusion = require("../src/shared/Logic/Occlusion")

return function(t)
	-- caixa 10 x 20 x 10
	local function hits(ax, ay, az, bx, by, bz)
		return Occlusion.segmentHitsBox(ax, ay, az, bx, by, bz, 5, 10, 5)
	end

	t.test("prédio no meio do caminho tapa; ao lado ou por cima não", function()
		t.truthy(hits(-20, 0, 0, 20, 0, 0))
		t.equal(hits(-20, 0, 8, 20, 0, 8), false)
		t.equal(hits(-20, 15, 0, 20, 15, 0), false)
	end)

	t.test("câmera dentro do prédio conta", function()
		t.truthy(hits(0, 0, 0, 40, 0, 0))
	end)

	t.test("prédio atrás do alvo ou atrás da câmera não conta", function()
		t.equal(hits(-30, 0, 0, -10, 0, 0), false)
		t.equal(hits(10, 0, 0, 30, 0, 0), false)
	end)

	t.test("some só se atrapalha: câmera colada ou funil coberto; nunca por estar sob o tornado", function()
		t.truthy(Occlusion.shouldFade(true, true, 0, 2))
		t.truthy(Occlusion.shouldFade(false, false, 2, 2))
		t.equal(Occlusion.shouldFade(false, false, 1, 2), false)
		t.equal(Occlusion.shouldFade(false, true, 4, 2), false)
	end)
end

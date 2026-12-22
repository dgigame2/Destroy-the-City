local SkinSizing = require("../src/shared/Logic/SkinSizing")

return function(t)
	t.test("funil igual ao normal dá a mesma escala do modelo sem skin", function()
		t.near(SkinSizing.perHeight(1, 6, 6, 10), 0.1)
	end)
	t.test("skin feita em outra unidade ainda termina com o funil do tamanho do normal", function()
		local scale = SkinSizing.perHeight(1, 12, 6, 10) * 50
		t.near(12 * scale, 6 * (50 / 10))
	end)
	t.test("escala nativa já aplicada é respeitada", function()
		t.near(SkinSizing.perHeight(2, 12, 6, 10), 0.1)
	end)
	t.test("enfeite largo encolhe até a largura normal, sem passar do mínimo nem crescer", function()
		t.near(SkinSizing.ornamentFit(10, 8, 0.7), 0.8)
		t.near(SkinSizing.ornamentFit(20, 8, 0.7), 0.7)
		t.near(SkinSizing.ornamentFit(4, 8, 0.7), 1)
	end)
	t.test("preview mostra a mesma altura em qualquer FOV", function()
		for _, fov in { 34, 38 } do
			local distance = SkinSizing.previewDistance(6, 1.3, fov)
			t.near(2 * distance * math.tan(math.rad(fov / 2)), 7.8)
		end
	end)
end

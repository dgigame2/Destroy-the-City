local SfxMix = require("../src/shared/Logic/SfxMix")

return function(t)
	t.test("há vaga: toca sem cortar", function()
		t.equal(SfxMix.slot({ 1 }, 0, 2), 0)
	end)

	t.test("cheio: importante corta o menos importante mais antigo", function()
		t.equal(SfxMix.slot({ 1, 0, 0 }, 2, 3), 2)
	end)

	t.test("cheio: som igual ou menos importante é descartado", function()
		t.equal(SfxMix.slot({ 1, 1 }, 1, 2), nil)
		t.equal(SfxMix.slot({ 2, 2 }, 0, 2), nil)
	end)
end

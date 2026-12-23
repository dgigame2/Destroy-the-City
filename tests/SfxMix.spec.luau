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

	t.test("variação: cobre todas e nunca repete a anterior", function()
		t.equal(SfxMix.variant(1, 1, 0.9), 1)
		t.equal(SfxMix.variant(3, nil, 0.99), 3)
		t.equal(SfxMix.variant(3, 1, 0), 2)
		t.equal(SfxMix.variant(3, 2, 0), 1)
		t.equal(SfxMix.variant(3, 3, 0.99), 2)
	end)
end

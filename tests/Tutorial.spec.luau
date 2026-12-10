-- Tutorial do core loop: passos, liberação das UIs, dica de parado, seta de borda e lugar do banner.
local Tutorial = require("../src/shared/Logic/Tutorial")
local UiLayout = require("../src/shared/Logic/UiLayout")
local TutorialConfig = require("../src/shared/Config/TutorialConfig")

local function state(over: any)
	local s =
		{ Done = false, Evolved = false, RecapElapsed = 0, Destroyed = false, CanEvolve = false, Level = 1, Xp = 0 }
	for k, v in over do
		s[k] = v
	end
	return s
end

return function(t)
	t.test("stage: destroy -> fill -> evolve", function()
		t.equal(Tutorial.stage(state({}), 3.5), "destroy")
		t.equal(Tutorial.stage(state({ Destroyed = true }), 3.5), "fill")
		t.equal(Tutorial.stage(state({ Xp = 5 }), 3.5), "fill") -- orb também conta
		t.equal(Tutorial.stage(state({ Destroyed = true, CanEvolve = true }), 3.5), "evolve")
	end)

	t.test("stage: quem já fez nunca vê de novo; resumo uma vez depois do EVOLVE", function()
		t.equal(Tutorial.stage(state({ Done = true }), 3.5), "off")
		t.equal(Tutorial.stage(state({ Done = true, CanEvolve = true }), 3.5), "off")
		t.equal(Tutorial.stage(state({ Done = true, Evolved = true, RecapElapsed = 1 }), 3.5), "recap")
		t.equal(Tutorial.stage(state({ Done = true, Evolved = true, RecapElapsed = 3.5 }), 3.5), "off")
	end)

	t.test("unlocked: libera uma a uma, na ordem do Config", function()
		local sch = TutorialConfig.Reveal
		t.equal(#Tutorial.unlocked(sch, -1), 0)
		t.equal(#Tutorial.unlocked(sch, 0), 1)
		t.equal(Tutorial.unlocked(sch, 1.3)[2], "Shop")
		t.equal(#Tutorial.unlocked(sch, 99), #sch)
		for i = 2, #sch do
			t.truthy(sch[i].At > sch[i - 1].At)
		end
	end)

	t.test("shouldHint: só parado, nos primeiros níveis, sem menu; no tutorial só no fill", function()
		local c = TutorialConfig
		t.truthy(Tutorial.shouldHint(8, c.StillSeconds, 2, c.HintMaxLevel, false, "off"))
		t.falsy(Tutorial.shouldHint(7.9, c.StillSeconds, 2, c.HintMaxLevel, false, "off"))
		t.falsy(Tutorial.shouldHint(20, c.StillSeconds, c.HintMaxLevel + 1, c.HintMaxLevel, false, "off"))
		t.falsy(Tutorial.shouldHint(20, c.StillSeconds, 1, c.HintMaxLevel, true, "off"))
		t.falsy(Tutorial.shouldHint(20, c.StillSeconds, 1, c.HintMaxLevel, false, "destroy"))
		t.falsy(Tutorial.shouldHint(20, c.StillSeconds, 1, c.HintMaxLevel, false, "evolve"))
		t.truthy(Tutorial.shouldHint(20, c.StillSeconds, 1, c.HintMaxLevel, false, "fill"))
	end)

	t.test("moved: ruído pequeno não conta", function()
		t.falsy(Tutorial.moved(0.2, 0.2, 1.5))
		t.truthy(Tutorial.moved(1.5, 0, 1.5))
		t.truthy(Tutorial.moved(-1, -1.2, 1.5))
	end)

	t.test("hintKind: orb perto ganha; senão construção; nada = none", function()
		t.equal(Tutorial.hintKind(30, 40, 0.6), "orb")
		t.equal(Tutorial.hintKind(100, 40, 0.6), "building")
		t.equal(Tutorial.hintKind(nil, 40, 0.6), "building")
		t.equal(Tutorial.hintKind(30, nil, 0.6), "orb")
		t.equal(Tutorial.hintKind(nil, nil, 0.6), "none")
	end)

	t.test("edgeArrow: fica dentro da área e o ângulo aponta para o alvo", function()
		-- alvo à direita, no meio: seta na borda direita, ângulo 90
		local x, y, a = Tutorial.edgeArrow(800, 400, 2000, 200, 30, 180)
		t.equal(x, 770)
		t.truthy(y >= 30 and y <= 180)
		t.truthy(math.abs(a - 90) < 1)
		-- alvo atrás/embaixo: nunca abaixo de maxY
		local _, y2 = Tutorial.edgeArrow(800, 400, 400, 5000, 30, 180)
		t.truthy(y2 <= 180)
		-- alvo dentro da área: seta no próprio ponto
		local x3, y3 = Tutorial.edgeArrow(800, 400, 400, 100, 30, 180)
		t.equal(x3, 400)
		t.equal(y3, 100)
	end)

	t.test("place: banner não cobre analógico nem pulo em 667x375 e 1920x1080", function()
		local b = TutorialConfig.Banner
		for _, v in { { 667, 375, 150 }, { 844, 390, 150 }, { 1920, 1080, 300 } } do
			local cx, y, k = Tutorial.place(v[1], v[2], v[3], b.W, b.H, b.MaxScale, b.MinScale, b.Gap, b.Pad)
			t.truthy(cx ~= nil)
			local bw, bh = b.W * k, b.H * k
			local r = UiLayout.rect((cx :: number) - bw / 2, y, bw, bh)
			for _, z in UiLayout.touchZones(v[1], v[2], b.Pad) do
				t.falsy(UiLayout.intersects(r, z, 0))
			end
			t.truthy(r.X0 >= 0 and r.X1 <= v[1])
			t.truthy(b.TextSize * k >= 12)
		end
	end)

	t.test("place: sem lugar = nil", function()
		local cx = Tutorial.place(200, 100, 0, 540, 64, 1, 0.9, 8, 8)
		t.equal(cx, nil)
	end)
end

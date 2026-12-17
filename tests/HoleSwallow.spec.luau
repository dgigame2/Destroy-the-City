local HoleSwallow = require("../src/shared/Logic/HoleSwallow")

local cfg = {
	MinSeconds = 0.65,
	MaxSeconds = 1.05,
	NearSeconds = 0.4,
	NearRadii = 2.5,
	SecondsPerStud = 0.004,
	PerHeight = 0.004,
	LateSeconds = 0.4,
	TiltMin = 6,
	TiltMax = 12,
	Turns = 0.38,
	Lift = 0.35,
	LiftMax = 18,
	ShrinkFrom = 0.85,
	EndScale = 0.2,
}

return function(t)
	local function near(a: number, b: number)
		t.truthy(math.abs(a - b) < 1e-6)
	end

	t.test("sucção do buraco: duração entre 0,65 e 1,05 s, curta perto do núcleo e curtíssima no fim", function()
		for _, d in { 5, 40, 100, 400 } do
			local s = HoleSwallow.seconds(30, d, 2, false, cfg)
			t.truthy(s >= 0.65 and s <= 1.05)
		end
		near(HoleSwallow.seconds(30, 3, 2, false, cfg), 0.4) -- já perto do núcleo
		near(HoleSwallow.seconds(30, 200, 2, true, cfg), 0.4) -- buraco já acabou (confirmação atrasada)
		t.truthy(HoleSwallow.seconds(10, 200, 2, false, cfg) <= HoleSwallow.seconds(60, 200, 2, false, cfg))
	end)

	t.test("sucção do buraco: começa no lote sem salto e termina no centro do núcleo", function()
		local d, a, h, tilt, scale = HoleSwallow.pose(0, 40, 1, -6, 1, 9, cfg)
		near(d, 40)
		near(a, 1)
		near(h, -6)
		near(tilt, 0)
		near(scale, 1)
		local d1, _, h1, _, s1 = HoleSwallow.pose(1, 40, 1, -6, 1, 9, cfg)
		near(d1, 0)
		near(h1, 0)
		near(s1, 0.2)
	end)

	t.test("sucção do buraco: a distância ao núcleo só diminui e o arco fecha cada vez mais rápido", function()
		local last = 1e9
		local firstStep, lastStep = 0, 0
		local prevD = 40
		for i = 0, 100 do
			local d = HoleSwallow.pose(i / 100, 40, 0, -6, 1, 9, cfg)
			t.truthy(d <= last + 1e-9)
			last = d
			if i == 10 then
				firstStep = prevD - d
			end
			if i == 100 then
				lastStep = prevD - d
			end
			prevD = d
		end
		t.truthy(lastStep > firstStep) -- acelera ao chegar
	end)

	t.test("sucção do buraco: mantém a silhueta quase até o fim e inclina 6 a 12 graus", function()
		local _, _, _, tilt, scale = HoleSwallow.pose(0.5, 40, 0, -6, 1, 9, cfg)
		near(scale, 1)
		t.truthy(tilt >= 6)
		near(HoleSwallow.tilt(0, cfg), 6)
		near(HoleSwallow.tilt(1, cfg), 12)
		for i = 0, 100 do
			local _, _, h = HoleSwallow.pose(i / 100, 40, 0, -6, 1, 9, cfg)
			t.truthy(h < 18) -- sobe em arco, sem passar de LiftMax
		end
	end)

	t.test("sucção do buraco: telhado chega antes da parede, contínuo na quebra", function()
		near(HoleSwallow.progress(0.3, 0.5, 1.2), 0.3)
		near(HoleSwallow.progress(0.5, 0.5, 1.2), 0.5)
		t.truthy(HoleSwallow.progress(0.8, 0.5, 1.2) > HoleSwallow.progress(0.8, 0.5, 1))
		near(HoleSwallow.progress(1, 0.5, 1.2), 1)
		t.truthy(HoleSwallow.progress(0.95, 0.5, 1.2) <= 1)
	end)

	t.test("sucção do buraco: atraso curto por construção e caco limitado pelo objeto e pelo teto", function()
		near(HoleSwallow.delay(0, 0.06), 0)
		near(HoleSwallow.delay(1, 0.06), 0.06)
		near(HoleSwallow.pieceCap(30, 0.35, 3.2), 3.2)
		near(HoleSwallow.pieceCap(4, 0.35, 3.2), 1.4)
		near(HoleSwallow.pieceCap(0.5, 0.35, 3.2), 0.4)
	end)
end

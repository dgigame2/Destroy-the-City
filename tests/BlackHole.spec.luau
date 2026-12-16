local BlackHole = require("../src/shared/Logic/BlackHole")

return function(t)
	local function near(a: number, b: number)
		t.truthy(math.abs(a - b) < 1e-6)
	end

	t.test("buraco negro: nasce pequeno, chega ao cheio e implode até sumir", function()
		near(BlackHole.scale(0, 5, 0.6, 0.5, 0.15), 0.15)
		near(BlackHole.scale(0.6, 5, 0.6, 0.5, 0.15), 1)
		near(BlackHole.scale(3, 5, 0.6, 0.5, 0.15), 1)
		near(BlackHole.scale(5, 5, 0.6, 0.5, 0.15), 0)
	end)

	t.test("buraco negro: implosão começa devagar e fecha cada vez mais rápido", function()
		local a = 1 - BlackHole.scale(4.625, 5, 0.6, 0.5, 0.15) -- 1º quarto do fim
		local b = BlackHole.scale(4.875, 5, 0.6, 0.5, 0.15) -- último quarto
		t.truthy(a < 0.1)
		t.truthy(b < 0.5)
		local last = 2
		for i = 450, 500 do
			local s = BlackHole.scale(i / 100, 5, 0.6, 0.5, 0.15)
			t.truthy(s <= last and s >= 0)
			last = s
		end
	end)

	t.test("buraco negro: movimento reduzido (start 1) já nasce cheio", function()
		near(BlackHole.scale(0, 5, 0.6, 0.5, 1), 1)
	end)

	t.test("buraco negro: giro normal antes do fim e acelera até 1 + extra", function()
		near(BlackHole.boost(2, 5, 0.5, 3), 1)
		near(BlackHole.boost(5, 5, 0.5, 3), 4)
		t.truthy(BlackHole.boost(4.8, 5, 0.5, 3) > 1)
	end)

	t.test("buraco negro: fit dá a largura pedida", function()
		near(BlackHole.fit(10, 2, 20, 1) * 20, 20)
		near(BlackHole.fit(10, 2, 20, 0.5) * 20, 10)
	end)
	t.test("buraco negro: fases 0-0.6 forma, sucção, 1 s de sobrecarga, 0.5 s de implosão", function()
		t.truthy(select(1, BlackHole.phase(0.3, 5, 0.6, 1, 0.5)) == "Form")
		t.truthy(select(1, BlackHole.phase(2, 5, 0.6, 1, 0.5)) == "Suck")
		t.truthy(select(1, BlackHole.phase(4.2, 5, 0.6, 1, 0.5)) == "Charge")
		t.truthy(select(1, BlackHole.phase(4.7, 5, 0.6, 1, 0.5)) == "Implode")
		local _, p = BlackHole.phase(4.75, 5, 0.6, 1, 0.5)
		near(p, 0.5)
	end)

	t.test("buraco negro: energia sobe até a sobrecarga e cai a 0 no fim, sempre em 0..1", function()
		local last = 0
		for i = 0, 450 do
			local e = BlackHole.energy(i / 100, 5, 0.6, 1, 0.5)
			t.truthy(e >= 0 and e <= 1)
			if i / 100 < 4.5 then
				t.truthy(e >= last - 1e-9)
				last = e
			end
		end
		near(BlackHole.energy(5, 5, 0.6, 1, 0.5), 0)
	end)

	t.test("buraco negro: flash 0 fora da implosão, 1 no pico, 0 no fim", function()
		near(BlackHole.flash(3, 5, 0.5, 0.3), 0)
		near(BlackHole.flash(4.65, 5, 0.5, 0.3), 1)
		near(BlackHole.flash(5, 5, 0.5, 0.3), 0)
	end)

	t.test("buraco negro: espiral fecha o raio e acelera o giro perto do centro", function()
		local r0, a0 = BlackHole.spiral(0, 10, 1, 2)
		near(r0, 10)
		near(a0, 1)
		local lastR, lastA = 11, 1
		local step0, stepN
		for i = 1, 90 do
			local r, a = BlackHole.spiral(i / 100, 10, 1, 2)
			t.truthy(r < lastR and a > lastA)
			if i == 1 then
				step0 = a - lastA
			elseif i == 90 then
				stepN = a - lastA
			end
			lastR, lastA = r, a
		end
		t.truthy(stepN > step0 * 3)
		t.truthy(BlackHole.spiral(1, 10, 0, 2) < 0.2)
	end)

	t.test("buraco negro: peso da câmera cai com a distância e vários buracos não passam de 1", function()
		near(BlackHole.cameraWeight(0, 10, 1.5, 9), 1)
		near(BlackHole.cameraWeight(150, 10, 1.5, 9), 0)
		t.truthy(BlackHole.cameraWeight(60, 10, 1.5, 9) < BlackHole.cameraWeight(30, 10, 1.5, 9))
		near(BlackHole.combine({ 0.5 }), 0.5)
		near(BlackHole.combine({ 0.5, 0.5 }), 0.75)
		t.truthy(BlackHole.combine({ 1, 1, 1 }) <= 1)
		near(BlackHole.combine({}), 0)
	end)

	t.test("buraco negro: centro 3D e raio da esfera seguem a mesma escala do desenho", function()
		local cfg = {
			GrowSeconds = 0.6,
			ImplodeSeconds = 0.5,
			StartScale = 0.15,
			SpanRadii = 2.2,
			BaseWidth = 26,
			Height = 4.5,
			CoreDiameter = 6,
		}
		local h, r, s = BlackHole.core(20, 3, 5, cfg, false)
		near(s, BlackHole.fit(20, 2.2, 26, BlackHole.scale(3, 5, 0.6, 0.5, 0.15)))
		near(h, 4.5 * s)
		near(r, 3 * s)
		local _, r0 = BlackHole.core(20, 4.99, 5, cfg, false)
		t.truthy(r0 < r * 0.05) -- fechando: raio quase zero no fim
		local _, rReduced = BlackHole.core(20, 0, 5, cfg, true)
		t.truthy(rReduced > 0) -- movimento reduzido já nasce cheio
	end)
end

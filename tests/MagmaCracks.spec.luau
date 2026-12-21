local MagmaCracks = require("../src/shared/Logic/MagmaCracks")
local Config = require("../src/shared/Config/MagmaCrackFxConfig")
local SkillConfig = require("../src/shared/Config/SkillConfig")

return function(t)
	local function near(a: number, b: number)
		t.truthy(math.abs(a - b) < 1e-6)
	end

	local function magmaDef(): any
		for _, def in SkillConfig do
			if def.Fx == "MagmaCracks" then
				return def
			end
		end
		return nil
	end

	t.test("rachaduras: escala = raio da zona x Span / raio do modelo (nível 24: 171 => ~1,71)", function()
		near(MagmaCracks.fit(171, 100, 1), 1.71)
		near(MagmaCracks.fit(100, 100, 1), 1)
	end)

	t.test("rachaduras: peças High e Low separadas; Low sem Brasa_1/2; nome -> anel e tipo", function()
		local high = MagmaCracks.pieces(Config.Offsets, Config.High)
		local low = MagmaCracks.pieces(Config.Offsets, Config.Low)
		t.equal(#high, 18)
		t.equal(#low, 16)
		for _, name in low do
			t.truthy(string.sub(name, 1, #Config.Low) == Config.Low)
		end
		t.equal(MagmaCracks.ring("Magma2_Lava_3"), 3)
		t.equal(MagmaCracks.kind("Magma2Low_Brasa_4"), "Brasa")
		t.equal(MagmaCracks.kind("Magma2_Rocha_6"), "Rocha")
		for _, name in high do
			t.truthy(Config.Kinds[MagmaCracks.kind(name)] ~= nil)
			local r = MagmaCracks.ring(name)
			t.truthy(r >= 1 and r <= #Config.Rings)
		end
	end)

	t.test("rachaduras: abrem do centro para fora e terminam antes do fim da skill", function()
		local o = Config.Open
		local last = -1
		for k = 1, #Config.Rings do
			local s = MagmaCracks.ringStart(Config.Rings, k, Config.ModelRadius, o.Delay, o.Seconds)
			t.truthy(s > last)
			last = s
		end
		near(MagmaCracks.reveal(0, 0.2, 0.3), 0)
		near(MagmaCracks.reveal(0.5, 0.2, 0.3), 1)
		t.truthy(MagmaCracks.reveal(0.35, 0.2, 0.3) > 0.5) -- sai rápido
		local def = magmaDef()
		t.truthy(def ~= nil)
		t.truthy(MagmaCracks.openEnd(Config.Rings, Config.ModelRadius, o) < def.Duration)
	end)

	t.test("rachaduras: sumiço espera o hold e chega em 1", function()
		near(MagmaCracks.fadeOut(0.2, 0.35, 1.1), 0)
		near(MagmaCracks.fadeOut(0.35 + 0.55, 0.35, 1.1), 0.5)
		near(MagmaCracks.fadeOut(5, 0.35, 1.1), 1)
	end)

	t.test("rachaduras: yaw leva -Z para a direção do Q e rotate bate com CFrame.Angles", function()
		near(MagmaCracks.yaw(0, 0), 0)
		near(MagmaCracks.yaw(0, -1), 0) -- já olha para -Z
		local yaw = MagmaCracks.yaw(1, 0)
		-- LookVector de CFrame.Angles(0, yaw, 0) = (-sin, 0, -cos)
		near(-math.sin(yaw), 1)
		near(-math.cos(yaw), 0)
		-- o ponto (0, -1) do modelo (frente) vai para a direção do Q
		local x, z = MagmaCracks.rotate(0, -1, yaw, 2)
		near(x, 2)
		near(z, 0)
	end)

	t.test("rachaduras: jatos dentro do disco, atraso cresce com a distância", function()
		t.equal(#Config.Jets, 16)
		for _, j in Config.Jets do
			t.truthy(math.sqrt(j[1] * j[1] + j[3] * j[3]) <= Config.ModelRadius)
		end
		near(MagmaCracks.jetDelay(0, 0, 100, 0.35), 0)
		near(MagmaCracks.jetDelay(100, 0, 100, 0.35), 0.35)
		t.truthy(MagmaCracks.jetDelay(30, 0, 100, 0.35) < MagmaCracks.jetDelay(60, 0, 100, 0.35))
	end)

	t.test("rachaduras: raio da zona vem do raio da explosão (Burst.Size x Size)", function()
		local def = magmaDef()
		local tornadoR = 42.75
		near(MagmaCracks.zoneRadius(def.Burst.Size * tornadoR, def.Size, def.Burst.Size), def.Size * tornadoR)
		near(MagmaCracks.zoneRadius(50, 4, nil), 50)
	end)

	t.test("rachaduras: contagem pela qualidade e tremida pela distância", function()
		t.equal(MagmaCracks.count(8, 1, 2), 8)
		t.equal(MagmaCracks.count(8, 0.5, 2), 4)
		t.equal(MagmaCracks.count(8, 0, 2), 2)
		near(MagmaCracks.falloff(0, 400), 1)
		near(MagmaCracks.falloff(200, 400), 0.5)
		near(MagmaCracks.falloff(900, 400), 0)
	end)

	t.test("rachaduras: fumaça da erupção nunca passa do teto (não tampa a tela)", function()
		local e = Config.Erupt
		t.truthy(e.SmokeMax <= 18)
		t.truthy(e.SmokeDelay >= 0.08 and e.SmokeDelay <= 0.12)
		t.truthy(e.Crust.Span < e.Crust.ChipSpread and e.Crust.ChipSpread < 1)
		t.truthy(e.Crust.GlowTime > e.SmokeDelay)
		t.truthy(e.LavaSize * 3 < e.SmokeMax)
	end)
end

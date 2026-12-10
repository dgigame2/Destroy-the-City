local Horizon = require("../src/shared/Logic/Horizon")
local AtmosphereConfig = require("../src/shared/Config/AtmosphereConfig")

return function(t)
	local function gen(border: string, tier: string, seed: number)
		return Horizon.generate(seed, 1400, 1200, border, AtmosphereConfig, AtmosphereConfig.Counts[tier])
	end

	t.test("horizonte: mesmo seed = mesmas peças; seed outra = outras", function()
		local a, b, c = gen("Valley", "Low", 7), gen("Valley", "Low", 7), gen("Valley", "Low", 8)
		t.equal(#a, #b)
		for i = 1, #a do
			t.equal(a[i].X, b[i].X)
			t.equal(a[i].SY, b[i].SY)
		end
		t.truthy(a[1].X ~= c[1].X)
	end)

	t.test("horizonte: tudo fora da grade (borda escondida) e dentro da faixa", function()
		local half = math.sqrt(1400 ^ 2 + 1200 ^ 2) / 2
		for border, band in AtmosphereConfig.Ring do
			for _, p in gen(border, "High", 3) do
				local d = math.sqrt(p.X ^ 2 + p.Z ^ 2)
				t.truthy(d >= half + band.Inner - 1 and d <= half + band.Outer + 1)
				t.truthy(p.Tone >= 0 and p.Tone <= 1)
				t.truthy(p.SY > 0 and p.Y - p.SY / 2 >= -0.01) -- base apoiada em y = 0 (ou acima, no degrau do morro)
			end
		end
	end)

	t.test("horizonte: Low tem menos peças que Medium e High (custo baixo)", function()
		local low, mid, high = #gen("Beach", "Low", 5), #gen("Beach", "Medium", 5), #gen("Beach", "High", 5)
		t.truthy(low < mid and mid < high)
		t.truthy(low <= 70)
	end)

	t.test("horizonte: bioma desconhecido usa a faixa padrão", function()
		t.truthy(#gen("Nada", "Low", 1) > 0)
	end)

	t.test("neblina: mais densa no Low que no High, com teto", function()
		local dl, hl = Horizon.fog(0.17, 0.9, AtmosphereConfig.Fog.Low)
		local dh, hh = Horizon.fog(0.17, 0.9, AtmosphereConfig.Fog.High)
		t.truthy(dl > dh and hl > hh)
		t.equal(Horizon.fog(0.9, 9.9, AtmosphereConfig.Fog.Low), 1)
		local _, haze = Horizon.fog(0.9, 9.9, AtmosphereConfig.Fog.Low)
		t.equal(haze, 10)
	end)
end

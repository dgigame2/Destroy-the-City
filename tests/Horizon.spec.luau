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

	t.test("cidade de fora: só no Valley, fora da grade, determinística e barata no Low", function()
		local function city(border: string, tier: string, seed: number)
			return Horizon.outerCity(seed, 1400, 1200, border, AtmosphereConfig, AtmosphereConfig.Counts[tier])
		end
		t.equal(#city("Beach", "High", 1), 0)
		local a, b = city("Valley", "Medium", 9), city("Valley", "Medium", 9)
		t.equal(#a, #b)
		t.truthy(#a > 0)
		local blocks = 0
		for i, p in a do
			t.equal(p.X, b[i].X)
			t.truthy(p.Tone >= 0 and p.Tone <= 1 and p.SY > 0)
			if p.Kind == "Tower" or p.Kind == "Mid" or p.Kind == "House" then
				blocks += 1
				-- nenhum prédio em cima da grade da cidade
				t.truthy(math.abs(p.X) > 700 or math.abs(p.Z) > 600)
			end
		end
		t.truthy(blocks > 0 and blocks <= AtmosphereConfig.Counts.Medium.Blocks)
		t.truthy(#city("Valley", "Low", 9) < #a and #city("Valley", "Low", 9) <= 400)
	end)

	-- grade 60 x 60 células de 3 studs (180 x 180): uma rua em x = 5..6 (largura 2 células) saindo do norte (z mínimo),
	-- começando a 4 células da borda e indo 6 células para dentro (longe demais do sul para contar como ponta de lá)
	local function gridWithNorthStreet()
		local kind = {}
		for i = 1, 3600 do
			kind[i] = "Lot"
		end
		for z = 4, 9 do
			for x = 5, 6 do
				kind[z * 60 + x + 1] = "Road"
			end
		end
		return { Width = 60, Depth = 60, Kind = kind }
	end

	t.test("pontas de rua: acha a rua que sai pelo norte, com posição, início e largura", function()
		local ends = Horizon.streetEnds(gridWithNorthStreet(), 3, AtmosphereConfig.OuterCity.Ends)
		t.equal(#ends, 1)
		t.equal(ends[1].Side, "N")
		t.equal(ends[1].Pos, (6 - 30) * 3) -- centro das colunas 5 e 6
		t.equal(ends[1].From, (4 - 30) * 3)
		t.equal(ends[1].Width, 6)
	end)

	t.test("cidade de fora: a rua da ilha continua para fora e nenhum terreno fica em cima dela", function()
		local ends = Horizon.streetEnds(gridWithNorthStreet(), 3, AtmosphereConfig.OuterCity.Ends)
		local pieces = Horizon.outerCity(5, 180, 180, "Valley", AtmosphereConfig, AtmosphereConfig.Counts.Medium, ends)
		local found = false
		for _, p in pieces do
			if p.Kind == "Road" and math.abs(p.X - ends[1].Pos) < 0.01 and p.SX == 6 and p.Z < ends[1].From then
				found = true
			end
			if p.Template and p.Kind ~= "Giant" and p.Z < ends[1].From and p.Z >= -120 then
				t.truthy(math.abs(p.X - ends[1].Pos) >= 3 + AtmosphereConfig.OuterCity.WalkWidth + 1)
			end
		end
		t.truthy(found)
	end)

	t.test("rua visual encontra a primeira transversal fora da grade sem reta ate o horizonte", function()
		local ends = Horizon.streetEnds(gridWithNorthStreet(), 3, AtmosphereConfig.OuterCity.Ends)
		local pieces = Horizon.outerCity(5, 180, 180, "Valley", AtmosphereConfig, AtmosphereConfig.Counts.Medium, ends)
		local matched = false
		for _, p in pieces do
			if p.Kind == "Road" and p.SX == 6 and p.X == ends[1].Pos and p.Z < ends[1].From then
				t.near(p.Z - p.SZ / 2, -120) -- primeira transversal externa, pitch 60 a partir da borda z=-90
				t.near(p.Z + p.SZ / 2, ends[1].From)
				matched = true
			end
		end
		t.truthy(matched)
	end)

	t.test("fachada de fundo: so dois blocos no volume, sem alterar base, altura ou rotacao", function()
		local piece: Horizon.Piece = {
			Kind = "Giant",
			X = 400,
			Y = 0.3,
			Z = -1000,
			SX = 1,
			SY = 1,
			SZ = 1,
			Rotation = 90,
			Tone = 0,
			Scale = 4,
		}
		local wall, roof = Horizon.simpleFacade(piece, { 18, 12 }, 23)
		t.near(wall.Y - wall.SY / 2, piece.Y)
		t.near(roof.Y - roof.SY / 2, wall.Y + wall.SY / 2)
		t.near(roof.Y + roof.SY / 2, piece.Y + 23 * 4)
		t.equal(wall.SX, 72)
		t.equal(wall.SZ, 48)
		t.equal(roof.Rotation, 90)
		t.equal(wall.Template, nil)
		t.equal(roof.Template, nil)
		t.truthy(roof.SX < wall.SX and roof.SZ < wall.SZ)
	end)

	t.test("bairro dos gigantes: só torres grandes na faixa de fora, contadas por tier, sem sobrepor", function()
		local gc = AtmosphereConfig.OuterCity.Giants
		local function giants(tier: string)
			local out, ground = {}, 0
			for _, p in Horizon.outerCity(5, 1400, 1200, "Valley", AtmosphereConfig, AtmosphereConfig.Counts[tier]) do
				if p.Kind == "Giant" then
					table.insert(out, p)
				elseif p.Kind == "GiantGround" then
					ground += 1
				end
			end
			return out, ground
		end
		local low, lowGround = giants("Low")
		local high, highGround = giants("High")
		t.truthy(#low > 0 and #low <= AtmosphereConfig.Counts.Low.Giants)
		t.truthy(#high >= #low and #high <= AtmosphereConfig.Counts.High.Giants)
		t.equal(lowGround, 4)
		t.equal(highGround, 4)
		for i, p in high do
			t.truthy(p.Scale >= gc.Scale[1] and p.Scale <= gc.Scale[2] and p.Template ~= nil)
			t.truthy(math.max(math.abs(p.X) - 700, math.abs(p.Z) - 600) <= gc.MaxFromEdge)
			for j = i + 1, #high do
				local q = high[j]
				local minDist = (p.Scale + q.Scale) * gc.Footprint / 2 * gc.Spacing
				t.truthy((p.X - q.X) ^ 2 + (p.Z - q.Z) ^ 2 >= minDist ^ 2 - 1e-6)
			end
		end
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

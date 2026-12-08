--!strict
local GroundFx = require("../src/shared/Logic/GroundFx")
local GroundFxConfig = require("../src/shared/Config/GroundFxConfig")
local SpinModelConfig = require("../src/shared/Config/SpinModelConfig")
local TornadoConfig = require("../src/shared/Config/TornadoConfig")

return function(t: any)
	local def = { Count = 20, Holes = 3, BiasX = 0, BiasZ = 0 }

	t.test("chão: toda forma do jogo tem efeito de chão e todo modelo em peças tem forma", function()
		for _, form in TornadoConfig.Forms do
			local key = form.Name:gsub(" ", "_")
			t.truthy(GroundFxConfig.Forms[key] ~= nil, "sem chão: " .. form.Name)
			t.truthy(SpinModelConfig.Models[key] ~= nil, "sem modelo em peças: " .. form.Name)
		end
		for key in GroundFxConfig.Forms do
			t.truthy(SpinModelConfig.Models[key] ~= nil, "chão de modelo que não existe: " .. key)
		end
	end)

	t.test("chão: a área é a mesma em qualquer cliente e respeita os buracos", function()
		local a = GroundFx.layout(def, 7)
		local b = GroundFx.layout(def, 7)
		t.equal(#a, def.Count)
		for i, p in a do
			t.equal(p.X, b[i].X)
			t.equal(p.Z, b[i].Z)
			t.truthy(math.sqrt(p.X * p.X + p.Z * p.Z) < 1.3, "peça longe demais da ponta")
		end
		-- semente diferente = mancha diferente
		local c = GroundFx.layout(def, 8)
		t.truthy(c[1].X ~= a[1].X or c[1].Z ~= a[1].Z)
	end)

	t.test("chão: com menos peças a mancha continua cobrindo (perto e longe da ponta)", function()
		local few = GroundFx.layout({ Count = 8, Holes = 3, BiasX = 0, BiasZ = 0 }, 7)
		local near, far = false, false
		for _, p in few do
			local d = math.sqrt(p.X * p.X + p.Z * p.Z)
			near = near or d < 0.45
			far = far or d > 0.6
		end
		t.truthy(near and far, "poucas peças perderam o centro ou a borda")
	end)

	t.test("chão: o lado de acúmulo (Bias) puxa o centro da mancha", function()
		local sum = 0
		for _, p in GroundFx.layout({ Count = 30, Holes = 0, BiasX = -1, BiasZ = 0 }, 3) do
			sum += p.X
		end
		local base = 0
		for _, p in GroundFx.layout({ Count = 30, Holes = 0, BiasX = 0, BiasZ = 0 }, 3) do
			base += p.X
		end
		t.truthy(sum < base)
	end)

	t.test("chão: rajada nasce e some transparente, e enrola no sentido do giro", function()
		local path = { A0 = 0, Sweep = 1.5, R0 = 1, R1 = 0.4 }
		local _, _, a0 = GroundFx.streak(path, 0)
		local _, _, a1 = GroundFx.streak(path, 1)
		local _, _, mid = GroundFx.streak(path, 0.3)
		t.near(a0, 0)
		t.near(a1, 0)
		t.truthy(mid > 0.9, "a rajada nunca aparece")
		-- sentido anti-horário visto de cima: o ângulo (atan2(-z, x)) cresce
		local x1, z1 = GroundFx.streak(path, 0.2)
		local x2, z2 = GroundFx.streak(path, 0.4)
		t.truthy(math.atan2(-z2, x2) > math.atan2(-z1, x1))
		t.truthy(select(4, GroundFx.streak(path, 1)) > select(4, GroundFx.streak(path, 0.2)), "o fim não levanta")
	end)

	t.test("chão: o material sai do chão e entra na volta do funil, subindo", function()
		local p = { A0 = 0.5, Turn = 2, R0 = 0.9, R1 = 0.35, Height = 0.8 }
		local x0, y0, z0, _, al0 = GroundFx.rise(p, 0)
		local x1, y1, z1 = GroundFx.rise(p, 1)
		t.near(math.sqrt(x0 * x0 + z0 * z0), p.R0)
		t.near(math.sqrt(x1 * x1 + z1 * z1), p.R1)
		t.near(y0, 0)
		t.near(y1, p.Height)
		t.near(al0, 0)
		local _, _, _, _, mid = GroundFx.rise(p, 0.3)
		t.truthy(mid > 0.9)
		local last = -1
		for i = 0, 10 do
			local _, y = GroundFx.rise(p, i / 10)
			t.truthy(y >= last)
			last = y
		end
	end)

	t.test("chão: a área segue a largura do corpo (alto e fino < baixo e largo)", function()
		local thin = { { 0, 0.02 }, { 0.5, 0.2 }, { 1, 0.5 } }
		local wide = { { 0, 0.05 }, { 0.5, 0.8 }, { 1, 1.6 } }
		local at = GroundFxConfig.Common.ProfileAt
		t.truthy(GroundFx.contactRadius(thin, 2, at, 1.4) < GroundFx.contactRadius(wide, 2, at, 1.4))
		t.near(GroundFx.contactRadius(wide, 4, at, 1), 2 * GroundFx.contactRadius(wide, 2, at, 1))
	end)
end

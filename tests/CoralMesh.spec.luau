local CoralMesh = require("../src/shared/Logic/CoralMesh")
local Config = require("../src/shared/Config/CoralMeshFxConfig")
local FloorConfig = require("../src/shared/Config/ReefCoralFxConfig").Floor
local SkillConfig = require("../src/shared/Config/SkillConfig")

return function(t)
	local function near(a: number, b: number)
		t.truthy(math.abs(a - b) < 1e-6)
	end

	t.test("coral malha: peça nasce em 0, passa um pouco (back) e assenta em 1", function()
		near(CoralMesh.grow(0, 0.1, 0.3, 1.2), 0)
		near(CoralMesh.grow(0.1, 0.1, 0.3, 1.2), 0)
		near(CoralMesh.grow(0.4, 0.1, 0.3, 1.2), 1)
		near(CoralMesh.grow(5, 0.1, 0.3, 1.2), 1)
		local peak = 0
		for i = 10, 40 do
			peak = math.max(peak, CoralMesh.grow(i / 100, 0.1, 0.3, 1.2))
		end
		t.truthy(peak > 1 and peak < 1.2)
		-- sem overshoot nunca passa de 1
		for i = 0, 40 do
			t.truthy(CoralMesh.grow(i / 100, 0.1, 0.3, 0) <= 1 + 1e-9)
		end
	end)

	t.test("coral malha: escala = raio da zona / raio do modelo (nível 21 ~x4,2)", function()
		near(CoralMesh.fit(84, 20), 4.2)
		near(CoralMesh.fit(20, 20), 1)
	end)

	t.test("coral malha: no fim encolhe até 1 - shrink, começando devagar", function()
		local phase = { Delay = 0, Time = 0.3 }
		near(CoralMesh.scale(1, 1.5, phase, 1.2, 0.4, 0.7, false), 1)
		near(CoralMesh.scale(1.5, 1.5, phase, 1.2, 0.4, 0.7, false), 0.3)
		near(CoralMesh.closing(1.1, 1.5, 0.4), 0)
		near(CoralMesh.closing(1.5, 1.5, 0.4), 1)
		t.truthy(CoralMesh.closing(1.3, 1.5, 0.4) < 0.5)
	end)

	t.test("coral malha: movimento reduzido já nasce cheio", function()
		near(CoralMesh.scale(0, 1.5, { Delay = 0.5, Time = 0.3 }, 1.2, 0.4, 0.7, true), 1)
	end)

	t.test("coral malha: fases em ordem e o coral fica completo antes de afundar", function()
		local p = Config.Pieces
		t.truthy(p.Rochas.Delay < p.Detalhes.Delay)
		t.truthy(p.Detalhes.Delay < p.Discos.Delay)
		t.truthy(p.Discos.Delay < p.Galhos_Lados.Delay)
		t.truthy(p.Galhos_Lados.Delay < p.Galhos_Central.Delay)
		local duration = 0
		for _, def in SkillConfig do
			if def.Fx == "ReefCoral" then
				duration = def.Duration
			end
		end
		t.truthy(duration > 0)
		t.truthy(FloorConfig.Delay > 0)
		t.truthy(FloorConfig.Delay + CoralMesh.total(p) <= duration - Config.SinkSeconds)
	end)

	t.test("coral malha: ramo principal ainda aparece no ultimo quadro", function()
		local duration = 1.5
		local p = Config.Pieces.Galhos_Central
		local f =
			CoralMesh.scale(duration, duration, p, Config.Overshoot, Config.SinkSeconds, Config.LastBranchShrink, false)
		near(f, 0.4)
		t.truthy(p.Offset[2] * f > Config.LastBranchSink)
		t.falsy(p.Optional)
	end)
end

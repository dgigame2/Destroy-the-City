local FangMesh = require("../src/shared/Logic/FangMesh")
local Config = require("../src/shared/Config/FangMeshFxConfig")

return function(t)
	local function near(a: number, b: number)
		t.truthy(math.abs(a - b) < 1e-6)
	end

	t.test("presa malha: escala = comprimento da presa / comprimento do modelo", function()
		near(FangMesh.scale(10.9, 10.9), 1)
		near(FangMesh.scale(21.8, 10.9), 2)
		near(FangMesh.scale(-5, 10.9), 0)
		near(FangMesh.scale(10, 0), 0)
	end)

	t.test("presa malha: estilhaços balançam dentro da amplitude e param com movimento reduzido", function()
		for i = 0, 50 do
			t.truthy(math.abs(FangMesh.bob(i / 10, 2, 0.35, 3, false)) <= 0.35 + 1e-9)
		end
		near(FangMesh.bob(1.3, 4, 0.35, 3, true), 0)
		near(FangMesh.spin(1.3, 4, 1.5, true), 0)
		t.truthy(FangMesh.spin(1, 0, 1.5, false) > FangMesh.spin(0, 0, 1.5, false))
	end)

	t.test("presa malha: Corpo e Arestas obrigatórios, resto opcional; config coerente", function()
		local p = Config.Pieces
		t.truthy(p.Corpo.Optional == false)
		t.truthy(p.Arestas.Optional == false)
		t.truthy(p.Rachaduras.Optional == true)
		t.truthy(p.Estilhacos.Optional == true)
		t.truthy(p.Arestas.Material == "Neon" and p.Arestas.Textured == false)
		t.truthy(Config.ModelLength > 0)
		t.truthy(Config.LowFx > 0.5) -- qualidade Low (0,5) corta as peças opcionais
		for _, cfg in p do
			t.truthy(#cfg.Offset == 3 and #cfg.Color == 3)
		end
	end)

	t.test("presa malha: escala por eixo positiva", function()
		local sx, sy, sz = FangMesh.axisScale(2, Config.Squash)
		near(sx, 2 * Config.Squash[1])
		t.truthy(sy > 0 and sz > 0)
	end)

	t.test("presa malha: Roll deita a lâmina (espessura na vertical, curva horizontal)", function()
		local curve, thick = FangMesh.rollAxes(Config.Roll)
		near(math.abs(thick[2]), 1)
		near(curve[2], 0)
		local c0, t0 = FangMesh.rollAxes(0) -- sem Roll: de pé (curva vertical)
		near(c0[2], 1)
		near(t0[2], 0)
	end)
	t.test("presa malha: matéria antes da aresta e dissolução uma a uma", function()
		local function alpha(p: number, i: number, lag: number): number
			return FangMesh.alpha(p, i, 0.05, 0.01, 0.09, 0.014, lag)
		end
		t.truthy(alpha(0.03, 1, 0) > alpha(0.03, 1, 0.017))
		t.truthy(alpha(0.035, 1, 0) > alpha(0.035, 5, 0))
		near(alpha(0.4, 5, 0.017), 1)
		t.truthy(alpha(0.94, 1, 0) > alpha(0.94, 5, 0))
		near(alpha(1, 1, 0), 0)
		near(alpha(1, 5, 0.017), 0)
	end)
end

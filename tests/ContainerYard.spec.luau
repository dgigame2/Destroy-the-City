local ContainerYard = require("../src/shared/Logic/ContainerYard")
local Config = require("../src/shared/Config/ContainerYardConfig")
local Templates = require("../src/shared/Buildings/Templates")

return function(t)
	t.test("pátio: só Warehouse e OilTank podem virar contêineres; mesmo ponto = mesma resposta", function()
		t.equal(ContainerYard.shouldSwap(Config, "Hangar", 10, 10), false)
		t.equal(
			ContainerYard.shouldSwap(Config, "Warehouse", 12.5, 80),
			ContainerYard.shouldSwap(Config, "Warehouse", 12.5, 80)
		)
		local a = ContainerYard.layout(Config, 12.5, 80, 30, 22)
		local b = ContainerYard.layout(Config, 12.5, 80, 30, 22)
		t.equal(#a, #b)
		for i, slot in a do
			t.equal(slot.X, b[i].X)
			t.equal(slot.Role, b[i].Role)
		end
	end)

	t.test("pátio: proporção de troca perto de 55% (tanque) e 45% (galpão)", function()
		for name, want in Config.Chance do
			local hits, total = 0, 4000
			for i = 1, total do
				if ContainerYard.shouldSwap(Config, name, (i % 80) * 3.1, math.floor(i / 80) * 3.7) then
					hits += 1
				end
			end
			t.truthy(math.abs(hits / total - want) < 0.04, `{name}: {hits / total}`)
		end
	end)

	t.test("pátio: pilhas ficam dentro da pegada, sem se sobrepor, com até 3 de altura e poucas peças", function()
		local size = Config.Size
		for _, name in { "Warehouse", "OilTank" } do
			local fp = Templates[name].Footprint
			for seed = 1, 40 do
				local slots = ContainerYard.layout(Config, seed * 7.3, seed * 2.9, fp[1], fp[2])
				t.truthy(#slots > 0 and #slots <= 60, `{name} {#slots} peças`)
				for i, s in slots do
					t.truthy(math.abs(s.X) + size[1] / 2 <= fp[1] / 2 + 1e-6, `{name} X`)
					t.truthy(math.abs(s.Z) + size[3] / 2 <= fp[2] / 2 + 1e-6, `{name} Z`)
					t.truthy(s.Y < size[2] * Config.MaxLevels, `{name} altura`)
					for j = i + 1, #slots do
						local o = slots[j]
						local overlap = math.abs(s.X - o.X) < size[1] - 1e-6
							and math.abs(s.Z - o.Z) < size[3] - 1e-6
							and math.abs(s.Y - o.Y) < size[2] - 1e-6
						t.equal(overlap, false)
					end
				end
			end
		end
	end)

	t.test(
		"fileira de 4 galpões em linha: pontas pequenas, meio pátio; 3 seguidos ou separados não entram",
		function()
			local function row(n: number, step: number, axis: number)
				local items = {}
				for i = 1, n do
					table.insert(items, {
						Index = i,
						X = if axis == 1 then i * step else 5,
						Z = if axis == 1 then 5 else i * step,
						W = 30,
						D = 22,
					})
				end
				return items
			end
			local modes = ContainerYard.plan(Config, row(4, 34, 1))
			t.equal(modes[1], "Small")
			t.equal(modes[2], "Yard")
			t.equal(modes[3], "Yard")
			t.equal(modes[4], "Small")
			t.equal(next(ContainerYard.plan(Config, row(3, 34, 1))), nil)
			t.equal(next(ContainerYard.plan(Config, row(4, 60, 1))), nil) -- longe demais: não são vizinhos
			t.equal(ContainerYard.plan(Config, row(4, 26, 2))[1], "Small") -- também no eixo Z (D = 22)
			-- fileira longa: nunca 2 galpões desenhados seguidos
			local long = ContainerYard.plan(Config, row(9, 34, 1))
			local run, worst = 0, 0
			for i = 1, 9 do
				run = if long[i] == nil then run + 1 else 0
				worst = math.max(worst, run)
			end
			t.truthy(worst <= 1, `{worst} seguidos`)
			t.equal(#ContainerYard.small(Config, 1, 2), 2)
		end
	)

	t.test(
		"contêiner detalhado: liso = 1 peça; detalhado = corpo + porta + 2 barras + costelas só nas laterais à mostra",
		function()
			local slot = { X = 0, Y = 0, Z = 0, Role = "ToyRed", Left = true, Right = false }
			t.equal(#ContainerYard.parts(Config, slot, false), 1)
			t.equal(#ContainerYard.parts(Config, slot, true), 4 + #Config.Detail.RibZ)
			slot.Right = true
			t.equal(#ContainerYard.parts(Config, slot, true), 4 + 2 * #Config.Detail.RibZ)
			slot.Left, slot.Right = false, false
			t.equal(#ContainerYard.parts(Config, slot, true), 4)
		end
	)

	t.test("contêiner detalhado: porta, barras e costelas continuam dentro da pegada; peças por pátio", function()
		local size = Config.Size
		local most, total, yards = 0, 0, 0
		for _, name in { "Warehouse", "OilTank" } do
			local fp = Templates[name].Footprint
			for seed = 1, 40 do
				local count = 0
				for _, slot in ContainerYard.layout(Config, seed * 7.3, seed * 2.9, fp[1], fp[2]) do
					for _, p in ContainerYard.parts(Config, slot, true) do
						count += 1
						t.truthy(math.abs(p.Pos[1]) + p.Size[1] / 2 <= fp[1] / 2 + 1e-6, `{name} X`)
						t.truthy(math.abs(p.Pos[3]) + p.Size[3] / 2 <= fp[2] / 2 + 1e-6, `{name} Z`)
						t.truthy(
							p.Pos[2] - p.Size[2] / 2 >= -1e-6
								and p.Pos[2] + p.Size[2] / 2 <= size[2] * Config.MaxLevels + 1e-6
						)
					end
				end
				most, total, yards = math.max(most, count), total + count, yards + 1
			end
		end
		print(`pátio detalhado: média {math.floor(total / yards)} peças, máximo {most}`)
		t.truthy(most <= 400)
	end)
end

local CrateOpening = require("../src/shared/Logic/CrateOpening")
local cfg = require("../src/shared/Config/CrateOpenConfig") :: any
local wind = require("../src/shared/Config/WindConfig") :: any
local strip = require("../src/shared/Config/CrateStripConfig") :: any

return function(t)
	t.test("abertura 3D: tampa fechada até Open, aberta no fim, e o objeto só aparece depois dela", function()
		t.equal(CrateOpening.pose(cfg, cfg.Rattle - 0.01, 1).Lid, 0)
		t.falsy(CrateOpening.pose(cfg, cfg.Open, 1).Prizes[1].Shown)
		local done = CrateOpening.pose(cfg, cfg.End, 1)
		t.truthy(math.abs(done.Lid - cfg.LidAngle) < 3)
		t.truthy(done.Prizes[1].Shown and done.Prizes[1].Rise == 1 and done.Prizes[1].Size == 1)
		t.equal(done.Label, 1)
	end)
	t.test("abertura 3D: a tampa nunca atravessa o corpo e a escala nunca zera", function()
		for i = 0, 400 do
			local pose = CrateOpening.pose(cfg, i / 100, 3)
			t.truthy(pose.Lid >= 0 and pose.Lid < 150)
			t.truthy(pose.Scale > 0 and pose.Squash > 0.6 and pose.Squash < 1.4)
		end
	end)
	t.test("abertura 3D: BUY 3 termina os três objetos antes dos botões", function()
		for _, prize in CrateOpening.pose(cfg, cfg.End, 3).Prizes do
			t.equal(prize.Rise, 1)
		end
	end)
	t.test("abertura 3D: OP Crate morde fechando a tampa, abre só em Open e termina antes dos botões", function()
		local op = CrateOpening.config(cfg, "OP")
		t.equal(op.LidAngle, cfg.LidAngle) -- herda o que Special não muda
		t.equal(#CrateOpening.config(cfg, "Neighborhood").Bites, 0)
		for i, bite in op.Bites do
			t.truthy(CrateOpening.pose(op, bite[1] + op.BiteTime * 0.6, 1).Lid > bite[2] / 2)
			t.equal(CrateOpening.pose(op, bite[1] + op.BiteTime, 1).Lid, 0)
			t.truthy(bite[1] + op.BiteTime < (if op.Bites[i + 1] then op.Bites[i + 1][1] else op.Rattle))
		end
		t.falsy(CrateOpening.pose(op, op.Open, 3).Prizes[1].Shown)
		for i = 0, 500 do
			local pose = CrateOpening.pose(op, i / 100, 3)
			t.truthy(pose.Lid >= 0 and pose.Lid < 150 and pose.Scale > 0 and pose.Squash > 0.6 and pose.Squash < 1.4)
		end
		for _, prize in CrateOpening.pose(op, op.End, 3).Prizes do
			t.equal(prize.Rise, 1)
		end
	end)
	t.test(
		"abertura 3D: BUY 10 cabe na largura, sem encostar um no outro nem na caixa, e termina antes dos botões",
		function()
			for _, wide in { 14, 30, 48 } do
				local slots = CrateOpening.slots(cfg, 10, wide)
				t.equal(#slots, 10)
				for i, a in slots do
					t.truthy(math.abs(a.X) + a.Column / 2 <= wide / 2 + 0.001)
					if a.Y == cfg.Many.Side then
						t.truthy(math.abs(a.X) - a.Column / 2 >= a.Column - 0.001) -- as 2 colunas do meio ficam para a caixa
					end
					for j = i + 1, #slots do
						local b = slots[j]
						t.truthy(a.Y ~= b.Y or math.abs(a.X - b.X) >= a.Column - 0.001)
					end
				end
			end
			t.equal(CrateOpening.slots(cfg, 3, 10)[2].X, 0)
			local op = CrateOpening.config(cfg, "OP", 10)
			for _, prize in CrateOpening.pose(op, op.Labels, 10).Prizes do
				t.equal(prize.Rise, 1)
			end
		end
	)
	t.test("abertura 3D: no AUTO OPEN a cena e a espera cabem no intervalo entre caixas", function()
		t.truthy(cfg.End / cfg.AutoRate + strip.Auto.Hold <= wind.AutoCrateSeconds)
	end)
end

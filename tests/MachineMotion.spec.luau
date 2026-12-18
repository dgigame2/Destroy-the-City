-- Movimento da Máquina Climática da praça: pulsação, anéis dos canhões, flash da lente.
local MachineMotion = require("../src/shared/Logic/MachineMotion")
local cfg = require("../src/shared/Config/MachineFxConfig")

local cannon = cfg.Cannon :: MachineMotion.Cannon

return function(t)
	t.test("triângulo vai de 0 a 1 e volta, com período 1", function()
		t.near(MachineMotion.tri(0), 0)
		t.near(MachineMotion.tri(0.5), 1)
		t.near(MachineMotion.tri(0.25), 0.5)
		t.near(MachineMotion.tri(1.25), 0.5)
	end)

	t.test("anéis de um canhão saem defasados e o progresso dá a volta", function()
		t.near(MachineMotion.ringProgress(cannon, 0, 0), 0)
		t.near(MachineMotion.ringProgress(cannon, 0, 1), cannon.Stagger)
		t.near(MachineMotion.ringProgress(cannon, cannon.Cycle, 0), 0)
		for step = 0, 100 do
			local u = MachineMotion.ringProgress(cannon, step * 0.173, 2)
			t.truthy(u >= 0 and u < 1)
		end
	end)

	t.test("anel nasce e some pequeno, e cresce no meio do caminho", function()
		t.truthy(MachineMotion.ringScale(cannon, 0) < 0.01)
		t.truthy(MachineMotion.ringScale(cannon, 0.999) < 0.01)
		t.truthy(MachineMotion.ringScale(cannon, 0.5) > MachineMotion.ringScale(cannon, 0.1))
		for step = 0, 100 do
			t.truthy(MachineMotion.ringScale(cannon, step / 100) > 0)
		end
	end)

	t.test("anel anda do canhão para fora: começa antes do 1º anel e termina depois do último", function()
		t.near(MachineMotion.ringLerp(cannon, 0, 1, 0), -cannon.Before)
		t.near(MachineMotion.ringLerp(cannon, 0, 1, 1), 1 + cannon.After)
		t.truthy(MachineMotion.ringLerp(cannon, 2, 4, 0.5) > MachineMotion.ringLerp(cannon, 2, 4, 0.2))
	end)

	t.test("lente: pico no FlashAt, de volta a 1 na metade do ciclo", function()
		t.near(MachineMotion.lensScale(cannon, 0), 1)
		t.near(MachineMotion.lensScale(cannon, cannon.Cycle * cannon.FlashAt), 1 + cannon.Flash)
		t.near(MachineMotion.lensScale(cannon, cannon.Cycle * 0.5), 1)
		t.near(MachineMotion.lensScale(cannon, cannon.Cycle * 0.8), 1)
	end)
end

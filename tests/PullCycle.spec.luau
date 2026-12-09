--!strict
local PullCycle = require("../src/shared/Logic/PullCycle")

return function(t: any)
	t.test("puxão: some nas duas pontas do ciclo e aparece inteiro no meio", function()
		local along, seen = PullCycle.at(0, 1, 0, 0.2, 0.3)
		t.equal(along, 0)
		t.equal(seen, 0)
		local _, ending = PullCycle.at(0.999, 1, 0, 0.2, 0.3)
		t.truthy(ending < 0.01, "ainda visível na hora de recomeçar")
		local _, middle = PullCycle.at(0.5, 1, 0, 0.2, 0.3)
		t.equal(middle, 1)
	end)
end

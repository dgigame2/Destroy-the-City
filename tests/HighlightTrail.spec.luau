-- Trilha de brilho até o local recomendado.
local HighlightTrail = require("../src/shared/Logic/HighlightTrail")

local cfg = { Cone = 0.8, Near = 80, Sparse = 4 }

local function lit(ox, oz, id)
	return HighlightTrail.lit(cfg, 0, 0, ox, oz, 1000, 0, id)
end

return function(t)
	t.test("na frente acende longe; atrás e de lado, poucos e só perto", function()
		t.equal(lit(300, 50, 1), true)
		t.equal(lit(-50, 0, 1), false)
		t.equal(lit(-50, 0, 4), true)
		t.equal(lit(0, 200, 4), false)
	end)
end

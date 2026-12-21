local Fall = require("../src/shared/Logic/AshfallFall")

return function(t)
	t.test("draw pool lies wholly inside exact server range even with lean / arbitrary angle", function()
		for _, radius in { 0.1, 2, 34, 65, 103.5, 300 } do
			for k = 0, 100 do
				local seed = k / 100
				for _, rim in { true, false } do
					local diag = radius * 0.041
					local at = Fall.boundRadial(Fall.lane(seed, rim) + 0.028, diag, radius)
					t.truthy(diag + at <= radius)
					t.truthy(at >= 0)
				end
			end
		end
	end)
	t.test("ash action is visible immediately, not only after texture or delayed timing", function()
		t.truthy(Fall.opacity(0, 0, 0.42) > 0.75)
		t.near(Fall.opacity(0.2, 0.15, 0.42), 1)
		t.equal(Fall.opacity(3.9, 1, 0.42), 0)
		t.near(Fall.opacity(3.69, 1 - 0.21 / 3.9, 0.42), 0.5)
	end)
	t.test("rain-style fall starts staggered, moves down, wraps and fades both ends", function()
		t.near(Fall.phase(0.35, 0.50, 1), 0.85)
		t.near(Fall.phase(0.35, 0.80, 1), 0.15)
		t.equal(Fall.edge(0), 0)
		t.near(Fall.edge(0.45), 1)
		t.equal(Fall.edge(1), 0)
	end)
	t.test("both rim and interior ash lanes leave playable hollow center", function()
		t.truthy(Fall.lane(0, false) > 0.36)
		t.near(Fall.lane(0, true), 0.83)
		t.truthy(Fall.lane(1, true) < 0.96)
	end)
end

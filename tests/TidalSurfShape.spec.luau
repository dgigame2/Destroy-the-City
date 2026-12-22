local Surf = require("../src/shared/Logic/TidalSurfShape")

return function(t)
	t.test("surf: rounded shoulders extend symmetrically past the square mesh edge", function()
		for i = 0, 10 do
			local roll = i / 10
			local lx, _, _, lw = Surf.shoulder(-1, roll, 0)
			local rx, _, _, rw = Surf.shoulder(1, roll, 0)
			t.near(lx, -rx)
			t.near(lw, rw)
			t.truthy(rx + rw / 2 > 0.5 and rx + rw / 2 < 0.6)
		end
	end)

	t.test("surf: whitecaps follow the taller middle of the crest and fall forward", function()
		local _, high, start = Surf.whitecap(0, 0, 0)
		local _, endHeight, finish = Surf.whitecap(0, 1, 0)
		local _, flanks = Surf.whitecap(1, 0, 0)
		t.truthy(high > flanks and endHeight < high and finish > start)
	end)

	t.test("surf: motion profiles gracefully clamp outside the animation interval", function()
		t.near(Surf.smooth(-0.1), 0)
		t.near(Surf.smooth(0.5), 0.5)
		t.near(Surf.smooth(1.1), 1)
	end)
end

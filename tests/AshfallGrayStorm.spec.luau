local Flow = require("../src/shared/Logic/AshfallFlow")

return function(t)
	local function volume(r, h)
		return Flow.inside(r, h, 1, 0.47, 0.95, 0.2)
	end

	t.test("Ashfall: full deep amount and no exterior/far roof fog", function()
		t.near(volume(0.32, 0.30), 1)
		t.near(volume(1, 0.4), 0)
		t.near(volume(1.02, 0.4), 0)
		t.near(volume(0.3, 0.98), 0)
		t.near(volume(0.3, -0.21), 0)
	end)

	t.test("Ashfall: fades monotonically from deep to the edge", function()
		local last = 1
		for i = 0, 100 do
			local w = volume(i / 100, 0.4)
			t.truthy(w >= 0 and w <= 1 and w <= last)
			last = w
		end
		t.near(last, 0)
		t.truthy(volume(0.3, -0.10) > 0 and volume(0.3, -0.1) < 1)
		t.truthy(volume(0.3, 0.85) > 0 and volume(0.3, 0.85) < 1)
	end)

	t.test("Ashfall: zoomed third person reacts to a subject inside but not a remote view", function()
		local function mix(eye, subject, zoom)
			return Flow.viewWeight(eye, subject, zoom, 0.86, 1.55, 3.8)
		end
		t.near(mix(1, 0, 2), 1)
		t.truthy(mix(0, 1, 1.67) >= 0.8)
		t.truthy(mix(0, 1, 2.62) > 0.4)
		t.near(mix(0, 1, 5), 0)
		t.near(mix(0, 0, 1.67), 0)
	end)

	t.test("Ashfall: helical rise gives different phase and reduced motion slows it", function()
		local low, high = Flow.azimuth(0.2, 0.12, 0, false), Flow.azimuth(0.2, 0.65, 0, false)
		t.truthy(low > high + 1)
		local velocity = Flow.azimuth(0.2, 0.12, 1, false) - low
		local reduced = Flow.azimuth(0.2, 0.12, 1, true) - low
		t.truthy(velocity > reduced and reduced > 0)
	end)

	t.test("Ashfall: dust corridor suppresses front, keeps sides and expires at 3.9", function()
		t.near(Flow.cameraWeight(1, 1), 0)
		t.near(Flow.cameraWeight(-1, 1), 1)
		t.near(Flow.envelope(0), 0)
		t.near(Flow.envelope(3.9), 0)
		t.near(Flow.envelope(1.5), 1)
	end)

	t.test("Ashfall: flat stone orbit stays bounded across phases", function()
		for i = 1, 7 do
			for k = 0, 38 do
				local a, h = Flow.concrete(i, k / 10, 7, false)
				t.truthy(a == a and h >= 0 and h < 1)
			end
		end
	end)
end

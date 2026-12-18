local OrbitVisual = require("../src/shared/Logic/OrbitVisual")
local Config = require("../src/shared/Config/OrbitVisualConfig")

return function(t)
	t.test("the requested orbital models coexist with the excluded designs", function()
		t.equal(Config.Prefabs.Train, "DE_Orbit_Train")
		t.equal(Config.Prefabs.ArmoredTruck, "DE_Orbit_ArmoredTruck")
		t.equal(Config.Prefabs.Meteor, "DE_Orbit_Meteor")
		t.equal(Config.Prefabs.Cow, "DE_Orbit_Cow")
		t.equal(Config.Prefabs.Shark, "DE_Orbit_Shark")
		t.equal(Config.Prefabs.BabyDragon, "DE_Orbit_BabyDragon")
		t.falsy(Config.Prefabs.PartyCow)
		t.falsy(Config.Prefabs.SharkFin)
		t.equal(Config.Prefabs.MiniBlackHole, "DE_Orbit_MiniBlackHole")
		t.falsy(Config.Prefabs.MeteorStorm)
	end)

	t.test("three orbit bands stay below the crown and clear the Magma Titan funnel", function()
		local orbit = Config.Orbit
		t.equal(#orbit.HeightFractions, 3)
		t.truthy(orbit.HeightFractions[1] < orbit.HeightFractions[2])
		t.truthy(orbit.HeightFractions[2] < orbit.HeightFractions[3])
		local fraction = orbit.HeightFractions[3]
		t.truthy(fraction < 0.6)
		local funnel = 0.55 + (1.5 - 0.55) * fraction
		local smoke = 0.52 + 1.7 * 1.4 / 2
		local bend = 0.1 * fraction
		local dist = OrbitVisual.clearRadius(orbit.MinimumRadius, funnel, smoke, bend, orbit.ModelSize, orbit.Clearance)
		t.truthy(dist - orbit.ModelSize * math.sqrt(3) / 2 > funnel * smoke + bend)
		t.truthy(dist > 1.35)
		t.near(OrbitVisual.clearRadius(orbit.MinimumRadius, 0.18, 1, 0.03, orbit.ModelSize, orbit.Clearance), 1.35)
	end)

	t.test("meteor trail bridges ordinary movement but never large warps", function()
		local cfg = Config.MeteorTrail
		t.falsy(OrbitVisual.warped(10, 4, cfg.WarpMin, cfg.WarpRadius))
		t.truthy(OrbitVisual.warped(29, 4, cfg.WarpMin, cfg.WarpRadius))
		t.falsy(OrbitVisual.warped(50, 35, cfg.WarpMin, cfg.WarpRadius))
		t.truthy(OrbitVisual.warped(71, 35, cfg.WarpMin, cfg.WarpRadius))
	end)
end

local ReefCoral = require("../src/shared/Logic/ReefCoral")
local Config = require("../src/shared/Config/ReefCoralFxConfig")
local SkillConfig = require("../src/shared/Config/SkillConfig")

return function(t)
	local function near(a: number, b: number)
		t.truthy(math.abs(a - b) < 1e-6)
	end

	t.test("coral: pedaço nasce em 0, termina em 1 e passa um pouco no meio (back)", function()
		near(ReefCoral.grow(0, 0.1, 0.3, 1.3), 0)
		near(ReefCoral.grow(0.1, 0.1, 0.3, 1.3), 0)
		near(ReefCoral.grow(0.4, 0.1, 0.3, 1.3), 1)
		near(ReefCoral.grow(5, 0.1, 0.3, 1.3), 1)
		local peak = 0
		for i = 0, 100 do
			peak = math.max(peak, ReefCoral.grow(i / 100, 0, 1, 1.3))
		end
		t.truthy(peak > 1 and peak < 1.15)
	end)

	t.test("coral: galhos crescem do tronco para as pontas", function()
		local starts, depths = ReefCoral.schedule(Config.Tree, 0.1, 0.24, 0.75)
		near(starts[1], 0.1)
		t.truthy(depths[1] == 0)
		for i, node in Config.Tree do
			if node.Parent > 0 then
				t.truthy(node.Parent < i)
				t.truthy(starts[i] > starts[node.Parent])
				t.truthy(depths[i] == depths[node.Parent] + 1)
			end
		end
	end)

	t.test("coral: tudo cresce antes do fim da skill do Reefbreaker", function()
		local starts = ReefCoral.schedule(Config.Tree, Config.Trunk0, Config.SegmentTime, Config.ChildAt)
		local lastDelay = 0
		for _, c in Config.Corals do
			lastDelay = math.max(lastDelay, c.Delay)
		end
		local grown = ReefCoral.finish(starts, Config.SegmentTime) + lastDelay
		local details = Config.Details0 + Config.DetailTime + Config.DetailStagger * 12
		local duration = SkillConfig[11].Duration
		t.truthy(grown < duration)
		t.truthy(details < duration)
	end)
end

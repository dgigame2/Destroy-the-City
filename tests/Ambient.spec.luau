-- Ambientação (Config/AmbientConfig): ids válidos, tudo baixo, tetos por tier crescendo.
local AmbientConfig = require("../src/shared/Config/AmbientConfig")

local function validId(id)
	return string.match(id, "^rbxassetid://%d+$") ~= nil
end

return function(t)
	t.test("todo áudio de ambiente tem id rbxassetid e ids não se repetem", function()
		local seen = {}
		local function check(id)
			t.truthy(validId(id))
			t.truthy(seen[id] == nil)
			seen[id] = true
		end
		check(AmbientConfig.Wind.Asset)
		check(AmbientConfig.Roar.Asset)
		check(AmbientConfig.CityBed.Asset)
		for _, loop in AmbientConfig.RegionLoops do
			check(loop.Asset)
			t.truthy(loop.Volume > 0 and loop.Volume <= 0.3)
		end
	end)

	t.test("toda região com som é um Id da RegionConfig e aponta para um loop que existe", function()
		local RegionConfig = require("../src/shared/Config/RegionConfig")
		local ids = {}
		for _, map in RegionConfig.Maps do
			ids[map.Default.Id] = true
			for _, region in map.Regions do
				ids[region.Id] = true
			end
		end
		for id, loop in AmbientConfig.Regions do
			t.truthy(ids[id])
			t.truthy(AmbientConfig.RegionLoops[loop] ~= nil)
		end
	end)

	t.test("ambiente fica baixo (não cobre os sons de ação)", function()
		t.truthy(AmbientConfig.Wind.Volume.Max <= 0.5)
		t.truthy(AmbientConfig.Roar.Max <= 0.4)
		t.truthy(AmbientConfig.CityBed.Volume <= 0.3)
		t.truthy(AmbientConfig.Others.VolumeMax <= 0.6)
	end)

	t.test("Low tem menos camadas e menos tornados tocando que High", function()
		t.truthy(AmbientConfig.MaxLayers.Low < AmbientConfig.MaxLayers.High)
		t.truthy(AmbientConfig.Others.MaxPlaying.Low < AmbientConfig.Others.MaxPlaying.High)
		t.truthy(AmbientConfig.Roar.RoarFromLevel < AmbientConfig.Roar.RoarFullLevel)
	end)
end

local fs = require("@lune/fs")
local City = require("../src/shared/Config/CityVisualConfig")
local Orbit = require("../src/shared/Config/OrbitVisualConfig")
local Templates = require("../src/shared/Buildings/Templates")
local OrbitModels = require("../src/shared/Config/OrbitModels")
local WindConfig = require("../src/shared/Config/WindConfig")

return function(t)
	t.test("102 art prefabs correspond exactly to existing city templates", function()
		local count = 0
		for name, key in City do
			t.equal(key, "DE_City_" .. name)
			t.truthy(Templates[name])
			t.truthy(#Templates[name].Boxes > 0)
			count += 1
		end
		t.equal(count, 102)
		t.equal(City.Hydrant, "DE_City_Hydrant")
		t.equal(City.Lounger, "DE_City_Lounger")
		t.equal(City.Seesaw, "DE_City_Seesaw")
		for _, excluded in { "Bus", "Car", "Truck", "PartyCow", "SharkFin", "Ashfall_Cinders", "CoralCrush_Reef" } do
			t.falsy(City[excluded])
		end
	end)

	-- pivô fora da peça = árvore desenhada longe da caixa que leva dano (21/12: kit de natureza a 23-72 studs)
	t.test("city art pivots sit on the model, so the drawing matches the damage box", function()
		for name, key in City do
			local xml = fs.readFile("assets/skills/" .. key .. ".rbxmx")
			local foot = Templates[name].Footprint
			local reach = math.max(foot[1], foot[2]) / 2 + 3
			local px, pz =
				xml:match('name="WorldPivotData">%s*<CFrame>%s*<X>([^<]+)</X>%s*<Y>[^<]+</Y>%s*<Z>([^<]+)</Z>')
			assert(px, name .. " sem WorldPivotData")
			local parts = 0
			for x, z in xml:gmatch('name="CFrame">%s*<X>([^<]+)</X>%s*<Y>[^<]+</Y>%s*<Z>([^<]+)</Z>') do
				parts += 1
				local dx, dz =
					tonumber(x) :: number - tonumber(px) :: number, tonumber(z) :: number - tonumber(pz) :: number
				assert(math.abs(dx) <= reach and math.abs(dz) <= reach, name .. " longe do pivô")
			end
			assert(parts > 0, name .. " sem peças")
		end
	end)

	t.test("15 approved orbital prefabs match existing objects; box-only fallbacks remain available", function()
		local hasObject = {}
		for _, object in WindConfig.Objects do
			hasObject[object.Id] = true
		end
		local inlineFallback = { Cow = true, Shark = true, BabyDragon = true } -- WindEffects.MODELS
		local count = 0
		for name, key in Orbit.Prefabs do
			t.equal(key, "DE_Orbit_" .. name)
			t.truthy(hasObject[name])
			t.truthy(OrbitModels[name] or Templates[name] or inlineFallback[name])
			count += 1
		end
		t.equal(count, 15)
		for _, excluded in { "PartyCow", "SharkFin", "MeteorStorm", "MeteorStorm_DescentCore" } do
			t.falsy(Orbit.Prefabs[excluded])
		end
	end)
	t.test("the new carts are orbital-only and retain existing city templates as fallback", function()
		local count = 0
		for id, key in Orbit.OrbitOnlyPrefabs do
			t.equal(key, "DE_Orbit_" .. id)
			t.truthy(Templates[id])
			t.falsy((Orbit.Prefabs :: { [string]: string })[id])
			count += 1
		end
		t.equal(count, 2)
		t.equal(Orbit.OrbitOnlyPrefabs.FoodCart, "DE_Orbit_FoodCart")
		t.equal(Orbit.OrbitOnlyPrefabs.IceCreamStand, "DE_Orbit_IceCreamStand")
	end)
end

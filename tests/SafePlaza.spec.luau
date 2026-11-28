local SafePlaza = require("../src/shared/Logic/SafePlaza")
local CityConfig = require("../src/shared/Config/CityConfig")

local BOUNDS = { -66, -66, 66, 66 }

return function(t)
	local plaza = SafePlaza.layout(BOUNDS, CityConfig.SafePlaza)
	local function r(x: number, z: number): number
		local dx, dz = (x - plaza.Center[1]) / plaza.Radius[1], (z - plaza.Center[2]) / plaza.Radius[2]
		return math.sqrt(dx * dx + dz * dz)
	end

	t.test("praça segura: nascimentos em anel, dentro da proteção e afastados entre si", function()
		t.truthy(#plaza.Spawns == CityConfig.SafePlaza.Spawns)
		for i, a in plaza.Spawns do
			t.truthy(SafePlaza.inside(plaza, a.X, a.Z))
			t.truthy(r(a.X, a.Z) > 0.3) -- fora do monumento
			for j, b in plaza.Spawns do
				if i ~= j then
					t.truthy(math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) > 15)
				end
			end
		end
	end)

	t.test("praça segura: decoração só nas laterais (miolo e entradas livres)", function()
		t.truthy(#plaza.Decor > 8)
		for _, d in plaza.Decor do
			t.truthy(SafePlaza.inside(plaza, d.X, d.Z))
			t.truthy(r(d.X, d.Z) > 0.7)
			-- nada na frente das quatro entradas (caminhos em cruz)
			t.truthy(math.abs(d.X - plaza.Center[1]) > 10 and math.abs(d.Z - plaza.Center[2]) > 10)
		end
	end)

	t.test("praça segura: uma entrada em cada ponta da elipse", function()
		t.truthy(#plaza.Gates == 4)
		for _, g in plaza.Gates do
			t.near(r(g.X, g.Z), 1)
		end
	end)
end

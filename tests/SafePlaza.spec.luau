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

	t.test("praça segura: o layout não oferece decoração", function()
		t.equal(#plaza.Decor, 0)
	end)

	t.test("praça segura: rejeita pegadas que cruzam a borda, mesmo com o pivô fora", function()
		t.truthy(SafePlaza.overlaps(BOUNDS, 0, 0, 0, { 4, 4 }))
		t.truthy(SafePlaza.overlaps(BOUNDS, 68, 0, 0, { 6, 2 }))
		t.falsy(SafePlaza.overlaps(BOUNDS, 68, 0, 90, { 6, 2 }))
		t.falsy(SafePlaza.overlaps(BOUNDS, 60, 60, 0, { 4, 4 }))
		t.falsy(SafePlaza.overlaps(nil, 0, 0, 0, { 4, 4 }))
	end)

	t.test("praça segura: uma entrada em cada ponta da elipse", function()
		t.truthy(#plaza.Gates == 4)
		for _, g in plaza.Gates do
			t.near(r(g.X, g.Z), 1)
		end
	end)

	-- A regra do servidor (CityService.inSafeZone) olha só a posição do ATACANTE, não a do alvo.
	t.test("praça segura: atacante dentro bloqueia, mesmo com alvo logo fora da borda", function()
		local CityGen = require("../src/shared/Logic/CityGen")
		t.truthy(CityGen.inSafeZone(BOUNDS, 60, 0)) -- dentro, perto da borda
		t.truthy(not CityGen.inSafeZone(BOUNDS, 70, 0)) -- alvo colado fora
		t.truthy(not CityGen.inSafeZone(BOUNDS, 65, 65)) -- canto do retângulo fora da elipse
		t.truthy(not CityGen.inSafeZone(nil, 0, 0)) -- sem praça: nunca bloqueia
	end)
end

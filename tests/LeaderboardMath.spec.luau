local LeaderboardMath = require("../src/shared/Logic/LeaderboardMath")
local LeaderboardConfig = require("../src/shared/Config/LeaderboardConfig")
local CityConfig = require("../src/shared/Config/CityConfig")
local TornadoConfig = require("../src/shared/Config/TornadoConfig")
local CityGen = require("../src/shared/Logic/CityGen")
local SafePlaza = require("../src/shared/Logic/SafePlaza")
local Tornado = require("../src/shared/Logic/Tornado")

-- Praça do GardenVillage no Run (CityPlans: centro (-306, -235.5), raios 150 x 151.5).
local BOUNDS = { -456, -387, -156, -84 }
-- Máquina Climática medida no Studio (20/12): caixa 104 x 104 no centro -> canto a 73,6 studs.
local MACHINE = 52 * math.sqrt(2)

return function(t)
	t.test("placa: número curto com 3 algarismos", function()
		t.equal(LeaderboardMath.short(0), "0")
		t.equal(LeaderboardMath.short(999), "999")
		t.equal(LeaderboardMath.short(1200), "1.2K")
		t.equal(LeaderboardMath.short(1000), "1K")
		t.equal(LeaderboardMath.short(12500), "12.5K")
		t.equal(LeaderboardMath.short(558300), "558K")
		t.equal(LeaderboardMath.short(999999), "999K")
		t.equal(LeaderboardMath.short(1250000), "1.25M")
		t.equal(LeaderboardMath.short(3.4e9), "3.4B")
		t.equal(LeaderboardMath.short(-5), "0")
	end)

	t.test("placa: XP total soma níveis e ciclos e nunca cai ao evoluir ou no rebirth", function()
		local cfg = TornadoConfig :: any
		t.equal(LeaderboardMath.totalXp(cfg, 1, 0, 0), 0)
		t.equal(LeaderboardMath.totalXp(cfg, 3, 5, 0), cfg.Xp[1] + cfg.Xp[2] + 5)
		-- evoluir troca barra por nível: mesmo total
		local level, xp = Tornado.evolve(cfg, 1, cfg.Xp[1] + cfg.Xp[2] + 7, 0)
		t.equal(LeaderboardMath.totalXp(cfg, level :: number, xp :: number, 0), cfg.Xp[1] + cfg.Xp[2] + 7)
		-- rebirth com a barra cheia no máximo: o total antes == depois (volta ao nível 1, XP 0)
		local max = Tornado.maxLevel(cfg, 0)
		local before = LeaderboardMath.totalXp(cfg, max, Tornado.xpToNext(cfg, max), 0)
		t.equal(LeaderboardMath.totalXp(cfg, 1, 0, 1), before)
	end)

	t.test("placa: cada leaderboard dentro da SAFE ZONE, fora da Máquina, das entradas e dos nascimentos", function()
		local s = LeaderboardConfig.Scale
		local size = LeaderboardConfig.Layout.Size
		local half = math.sqrt((size[1] * s) ^ 2 + (size[3] * s) ^ 2) / 2 -- raio que cobre a pegada girada
		local cx, cz = (BOUNDS[1] + BOUNDS[3]) / 2, (BOUNDS[2] + BOUNDS[4]) / 2
		local plaza = SafePlaza.layout(BOUNDS, CityConfig.SafePlaza)
		local spots = {}
		for _, board in LeaderboardConfig.Boards do
			local x, z = LeaderboardMath.spot(BOUNDS, LeaderboardConfig.Ring, board.Angle)
			t.truthy(CityGen.inSafeZone(BOUNDS, x, z))
			for _, corner in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				t.truthy(CityGen.inSafeZone(BOUNDS, x + corner[1] * half, z + corner[2] * half))
			end
			t.truthy(math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2) - half > MACHINE)
			-- caminho de cada entrada: faixa de PathWidth do centro até a ponta da elipse
			for _, gate in plaza.Gates do
				local gx, gz = gate.X - cx, gate.Z - cz
				local len = math.sqrt(gx * gx + gz * gz)
				local side = math.abs((x - cx) * gz - (z - cz) * gx) / len
				t.truthy(side - half > CityConfig.SafeZoneArt.PathWidth / 2)
			end
			for _, spawn in plaza.Spawns do
				t.truthy(math.sqrt((x - spawn.X) ^ 2 + (z - spawn.Z) ^ 2) - half > 10)
			end
			for _, other in spots do
				t.truthy(math.sqrt((x - other[1]) ^ 2 + (z - other[2]) ^ 2) > 2 * half)
			end
			table.insert(spots, { x, z })
		end
		t.equal(#spots, 2)
	end)
end

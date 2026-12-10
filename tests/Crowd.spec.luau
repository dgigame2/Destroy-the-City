local Crowd = require("../src/shared/Logic/Crowd")

local KINDS = { Walk = true, Road = true }
local SCREAM = { NearDist = 20, FarDist = 180, MinVolume = 0.1, MaxVolume = 0.9, PerExtra = 0.1, ExtraCap = 2 }

-- grade 3x3 em cruz: só a linha e a coluna do meio andam
local function cross()
	local L, W = "Lot", "Walk"
	return { Width = 3, Depth = 3, Kind = { L, W, L, W, W, W, L, W, L } }
end

return function(t)
	t.test("passeio: segue reto quando dá e o roll deixa", function()
		local dx, dz = Crowd.wander(cross(), KINDS, 1, 1, 1, 0, 0.75, 0.1, 0)
		t.equal(dx, 1)
		t.equal(dz, 0)
	end)

	t.test("passeio: vira sem voltar; beco faz voltar", function()
		local dx, dz = Crowd.wander(cross(), KINDS, 1, 1, 1, 0, 0.75, 0.9, 0)
		t.truthy(dx == 0 and (dz == 1 or dz == -1))
		-- ponta (2,1) indo pra +x: só dá pra voltar
		dx, dz = Crowd.wander(cross(), KINDS, 2, 1, 1, 0, 0.75, 0.1, 0.5)
		t.equal(dx, -1)
		t.equal(dz, 0)
	end)

	t.test("fuga: escolhe o vizinho mais longe do tornado; nenhum melhor = nil", function()
		local dx, dz = Crowd.flee(cross(), KINDS, 1, 1, 0, 1)
		t.equal(dx, 1)
		t.equal(dz, 0)
		dx, dz = Crowd.flee(cross(), KINDS, 2, 1, 0, 1)
		t.equal(dx, nil)
	end)

	t.test("volume: perto = máximo, longe = mínimo, além = 0", function()
		t.equal(Crowd.screamVolume(SCREAM, 5), 0.9)
		t.near(Crowd.screamVolume(SCREAM, 180 - 1e-9), 0.1)
		t.equal(Crowd.screamVolume(SCREAM, 200), 0)
		t.truthy(Crowd.screamVolume(SCREAM, 60) > Crowd.screamVolume(SCREAM, 120))
	end)

	t.test("várias gritando: a mais perta manda, extras somam com teto", function()
		t.equal(Crowd.crowdVolume(SCREAM, {}), 0)
		t.equal(Crowd.crowdVolume(SCREAM, { 500, 900 }), 0)
		local one = Crowd.crowdVolume(SCREAM, { 100 })
		t.near(Crowd.crowdVolume(SCREAM, { 100, 170 }), one + 0.1)
		t.near(Crowd.crowdVolume(SCREAM, { 100, 170, 170, 170, 170 }), one + 0.2)
		t.equal(Crowd.crowdVolume(SCREAM, { 1, 1, 1 }), 0.9)
	end)

	t.test("engolida: começa onde foi pega, termina no eixo, em cima e pequena", function()
		local SW = { Turns = 1.5, Rise = 6, EndScale = 0.15, Spin = 3 }
		local a, r, h, sc = Crowd.swallow(SW, 0, 1, 10)
		t.equal(a, 1)
		t.equal(r, 10)
		t.equal(h, 0)
		t.equal(sc, 1)
		a, r, h, sc = Crowd.swallow(SW, 1, 1, 10)
		t.near(a, 1 + 3 * math.pi)
		t.equal(r, 0)
		t.equal(h, 6)
		t.near(sc, 0.15)
		local _, rMid, _, sMid = Crowd.swallow(SW, 0.5, 1, 10)
		t.truthy(rMid > 0 and rMid < 10 and sMid < 1 and sMid > 0.15)
		_, r = Crowd.swallow(SW, 2, 1, 10) -- t fora de [0,1] é cortado
		t.equal(r, 0)
	end)
end

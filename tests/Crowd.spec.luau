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
	t.test("zona: acha a primeira que contém o ponto", function()
		local zones = { { X = 0, Z = 0, R = 10 }, { X = 50, Z = 0, R = 10 } }
		local k, d = Crowd.inZone(zones, 48, 5)
		t.equal(k, 2)
		t.near(d :: number, math.sqrt(4 + 25))
		t.equal(Crowd.inZone(zones, 25, 0), nil)
		t.equal(Crowd.inZone({}, 0, 0), nil)
	end)

	t.test("pull: alcance e cone da frente", function()
		-- tornado em (0,0) olhando +x, alcance 30, cone de 60° (cos 0,5)
		t.near(Crowd.inPull(0, 0, 1, 0, 30, 0.5, 20, 0) :: number, 20)
		t.equal(Crowd.inPull(0, 0, 1, 0, 30, 0.5, 40, 0), nil) -- longe
		t.equal(Crowd.inPull(0, 0, 1, 0, 30, 0.5, -10, 0), nil) -- atrás
		t.equal(Crowd.inPull(0, 0, 1, 0, 30, 0.5, 10, 20), nil) -- fora do cone (63°)
		t.truthy(Crowd.inPull(0, 0, 1, 0, 30, 0.5, 20, 10) ~= nil) -- dentro (26°)
		t.equal(Crowd.inPull(5, 5, 1, 0, 30, 0.5, 5, 5), 0) -- em cima do tornado
	end)

	t.test("grito de fundo: piso fixo em vez de silêncio", function()
		local floored = {
			NearDist = 20,
			FarDist = 180,
			MinVolume = 0.2,
			MaxVolume = 0.9,
			PerExtra = 0.1,
			ExtraCap = 2,
			Floor = 0.1,
			FloorDist = 380,
		}
		t.near(Crowd.screamVolume(floored, 180), 0.2)
		t.near(Crowd.screamVolume(floored, 280), 0.15)
		t.near(Crowd.screamVolume(floored, 380), 0.1)
		t.near(Crowd.screamVolume(floored, 5000), 0.1)
		t.truthy(Crowd.screamVolume(floored, 150) > Crowd.screamVolume(floored, 300))
		t.near(Crowd.crowdVolume(floored, { 900 }), 0.1)
		t.equal(Crowd.crowdVolume(floored, {}), 0) -- ninguém gritando: sem fundo
		t.equal(Crowd.screamVolume(SCREAM, 5000), 0) -- sem Floor: igual a antes
	end)
end

local Crowd = require("../src/shared/Logic/Crowd")

local KINDS = { Walk = true, Road = true }
local SCREAM = { NearDist = 20, FarDist = 180, MinVolume = 0.1, MaxVolume = 0.9, PerExtra = 0.1, ExtraCap = 2 }

-- grade 3x3 em cruz: só a linha e a coluna do meio andam
local function cross()
	local L, W = "Lot", "Walk"
	return { Width = 3, Depth = 3, Kind = { L, W, L, W, W, W, L, W, L } }
end

return function(t)
	t.test("visuais: amigos no máximo metade, genéricos variados, sem amigos só genéricos", function()
		local looks, friends = { "a", "b", "c" }, { "F1", "F2" }
		local count, seen = 0, {}
		for i = 0, 19 do
			local who = Crowd.template(looks, friends, i)
			seen[who] = true
			count += if table.find(friends, who) then 1 else 0
			t.truthy(count <= (i + 1) / 2)
		end
		for _, who in { "a", "b", "c", "F1", "F2" } do
			t.truthy(seen[who])
		end
		t.equal(Crowd.template(looks, {}, 1), "b")
	end)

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

	t.test("fuga em grupo: segue reto ou se divide entre os lados que afastam; nunca volta para o tornado", function()
		local open = { Width = 9, Depth = 9, Kind = table.create(81, "Walk") }
		local dx, dz = Crowd.flee(open, KINDS, 4, 4, 1, 1, { 0, 1 }, 0.75, 0.5, 0)
		t.equal(dx, 0)
		t.equal(dz, 1) -- já ia para um lado bom: continua
		local seen = {}
		for pick = 0, 9 do
			dx, dz = Crowd.flee(open, KINDS, 4, 4, 1, 1, { -1, 0 }, 0.75, 0.5, pick / 10)
			t.truthy((dx :: number) >= 0 and (dz :: number) >= 0)
			seen[`{dx},{dz}`] = true
		end
		t.truthy(seen["1,0"] and seen["0,1"])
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
		local SW = { Turns = 1.5, Rise = 6, EndScale = 0.15, Tilt = 1.7 }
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
		local _, _, hEarly, _, tiltEarly = Crowd.swallow(SW, 0.1, 1, 10)
		t.equal(hEarly, 0) -- resiste no chão, ainda em pé
		t.equal(tiltEarly, 0)
		local _, _, _, _, tiltEnd = Crowd.swallow(SW, 1, 1, 10)
		t.near(tiltEnd, 1.7)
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

	t.test("queda por skill: cai, fica deitada, some e acaba", function()
		local fall = { Seconds = 0.4, Lie = 1.6, Fade = 0.8, Bounce = { Amount = 0, Damp = 6, Freq = 13 } }
		local pitch, alpha, done = Crowd.fall(fall, 0, false)
		t.near(pitch, 0)
		t.near(alpha, 0)
		t.equal(done, false)
		pitch = Crowd.fall(fall, 0.2, false)
		t.near(pitch, math.pi / 2 * 0.25) -- t²: a queda acelera
		pitch, alpha, done = Crowd.fall(fall, 1.5, false) -- deitada e ainda visível
		t.near(pitch, math.pi / 2)
		t.near(alpha, 0)
		t.equal(done, false)
		_, alpha, done = Crowd.fall(fall, 2.4, false) -- metade do sumiço
		t.near(alpha, 0.5)
		t.equal(done, false)
		_, alpha, done = Crowd.fall(fall, 2.8, false)
		t.near(alpha, 1)
		t.truthy(done)
		t.near(Crowd.fall(fall, 0, true), math.pi / 2) -- movimento reduzido: já deitada
	end)

	t.test("tombo quica no chão, amortece e deita; movimento reduzido não quica", function()
		local fall = { Seconds = 0.4, Lie = 1.6, Fade = 0.8, Bounce = { Amount = 0.4, Damp = 6, Freq = 13 } }
		local pitch = Crowd.fall(fall, 0.4 + (math.pi / 2) / 13, false) -- pico do quique
		t.truthy(pitch < math.pi / 2 - 0.1) -- levantou do chão
		t.truthy(pitch <= math.pi / 2)
		pitch = Crowd.fall(fall, 1.9, false) -- já amorteceu
		t.truthy(math.abs(pitch - math.pi / 2) < 0.01)
		t.near(Crowd.fall(fall, 0.6, true), math.pi / 2)
	end)

	t.test("membro mole: balança, amortece e acomoda no repouso; reduzido já nasce no repouso", function()
		local limp = { Damp = 2.6, Freq = 11, Swing = 0.9, Rest = { 0.4, 0, 0.5 } }
		local x0, _, z0 = Crowd.limp(limp, 0, 0, 1, false)
		t.near(x0, 0)
		t.near(z0, 0)
		local x, y, z = Crowd.limp(limp, 30, 0.5, 1, false) -- muito depois: parado no repouso
		t.truthy(math.abs(x - 0.4) < 0.001)
		t.truthy(math.abs(y) < 0.001)
		t.truthy(math.abs(z - 0.5) < 0.001)
		local _, _, zl = Crowd.limp(limp, 30, 0.5, -1, false) -- o outro lado espelha o z
		t.truthy(math.abs(zl + 0.5) < 0.001)
		local mid = 0
		for i = 1, 20 do -- no meio do caminho ele se mexe de verdade
			local a = Crowd.limp(limp, i * 0.05, 0.3, 1, false)
			mid = math.max(mid, math.abs(a - 0.4 * (1 - math.exp(-2.6 * i * 0.05))))
		end
		t.truthy(mid > 0.05)
		local xr, yr, zr = Crowd.limp(limp, 0, 0.3, 1, true) -- reduzido: sem balanço, já no repouso
		t.near(xr, 0.4)
		t.near(yr, 0)
		t.near(zr, 0.5)
	end)

	t.test("amostragem do trajeto: passos curtos, limite, sem pular o fim", function()
		local s = Crowd.sampleTimes(0, 0.5, 0.05, 8)
		t.equal(#s, 8) -- limitado a 8 pontos
		t.near(s[1], 0)
		t.near(s[#s], 0.5) -- o fim sempre entra
		s = Crowd.sampleTimes(0, 0.1, 0.05, 8)
		t.equal(#s, 3)
		t.near(s[2], 0.05)
		s = Crowd.sampleTimes(1, 1, 0.05, 8) -- nada novo: só o ponto atual
		t.equal(#s, 1)
		t.equal(#Crowd.sampleTimes(2, 1, 0.05, 8), 0) -- tempo voltou: nada
		t.equal(#Crowd.sampleTimes(0, 0.01, 0.05, 8), 2) -- passo maior que o intervalo: início e fim
	end)

	t.test("tomba para longe do centro da zona; no centro, no sorteio", function()
		local dx, dz = Crowd.fallDirection(13, 4, 10, 0, 0.3)
		t.near(dx, 0.6)
		t.near(dz, 0.8)
		dx, dz = Crowd.fallDirection(5, 5, 5, 5, 0.25)
		t.near(dx * dx + dz * dz, 1)
		t.near(dx, 0) -- 0,25 volta = 90 graus
		t.near(dz, 1)
	end)

	t.test("XP das pessoas: ritmo limitado e valor ruim não paga", function()
		local cfg = { PerSecond = 4, Burst = 20 }
		local n, left = Crowd.eatGrant(cfg, 20, 0, 1000)
		t.equal(n, 20)
		t.equal(left, 0)
		t.equal(Crowd.eatGrant(cfg, 0, 1, 1000), 4)
		t.equal(Crowd.eatGrant(cfg, 20, 0, 0 / 0), 0)
		t.equal(Crowd.eatGrant(cfg, 20, 0, -5), 0)
		t.equal(Crowd.eatGrant(cfg, 20, 0, "9"), 0)
	end)

	t.test("part: alguém perto na frente = lado mais vazio; livre ou empatado = segue", function()
		local kind = {}
		for i = 1, 81 do
			kind[i] = "Walk"
		end
		local open = { Width = 9, Depth = 9, Kind = kind }
		local walk = { Walk = true }
		t.equal(Crowd.part(open, walk, 4, 4, 1, 0, {}, 10, 3), nil)
		t.equal(Crowd.part(open, walk, 4, 4, 1, 0, { { 0, 4 } }, 10, 3), nil) -- está atrás
		local dx, dz = Crowd.part(open, walk, 4, 4, 1, 0, { { 6, 4 }, { 4, 7 }, { 4, 0 } }, 10, 3)
		t.equal(dx, -1)
		t.equal(dz, 0)
		t.equal(Crowd.part(open, walk, 4, 4, 1, 0, { { 7, 4 }, { 1, 4 }, { 4, 7 }, { 4, 1 } }, 10, 3), nil) -- cercada: não vai e volta
		-- fugindo de um tornado à esquerda: não volta para ele
		dx, dz = Crowd.part(open, walk, 4, 4, 1, 0, { { 6, 4 } }, 10, 3, 0, 4)
		t.equal(dx, 0)
	end)
end

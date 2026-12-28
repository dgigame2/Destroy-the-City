-- Skills (Q) dos tornados: uma por forma, zonas determinísticas, explosão que cresce com o destruído.
local Skills = require("../src/shared/Logic/Skills")
local skills = require("../src/shared/Config/SkillConfig")
local tcfg = require("../src/shared/Config/TornadoConfig")

local function find(name: string): any
	for _, s in skills do
		if s.Name == name then
			return s
		end
	end
	error("skill não existe: " .. name)
end

return function(t)
	t.test("balanceamento: o poder estimado por segundo de recarga sobe com a forma (09/12)", function()
		-- estimativa: (CityRate x duração x área + burst) / recarga; o burst usa até 10 itens (aproximação)
		local previous = 0
		-- nerf/ajuste pedido pelo Carlos 16/12: fora da regra (nem checam nem entram no "maior até aqui"):
		-- forma 4 (raio, recarga 4,5 s, dano 15x), forma 6 (onda -40% de distância) e forma 9 (cinzas -35% de duração)
		-- e formas 12 (Crosswind Collapse) e 13 (Fang Storm): recargas menores nas formas 10, 11, 14, pedido do Carlos 17/12
		-- (dano e recarga delas não mudaram; ficaram abaixo do poder das formas 10/11 sem a exceção)
		-- forma 10: Black Hole (forma 8) com recarga 18 -> 11 s passou o poder dela (pedido 24/12)
		local exempt = { [4] = true, [6] = true, [9] = true, [10] = true, [12] = true, [13] = true }
		for index, s in skills do
			if exempt[index] then
				continue
			end
			local duration = Skills.duration(s)
			local hitSize = if s.Hit then s.Hit.Size else s.Size -- o que dá dano é a hitbox, não o desenho
			local area = hitSize * hitSize * (if s.Move == "Orbit" then s.Count or 1 else 1)
			local burst = 0
			if s.Burst then
				burst = s.Burst.Size * s.Burst.Size * s.Burst.City * (1 + math.min(10, s.Burst.Cap) * s.Burst.PerItem)
			end
			local power = (s.CityRate * duration * area + burst) / s.Cooldown
			t.truthy(power >= previous * 0.85) -- tolerância: formas vizinhas podem empatar
			previous = math.max(previous, power)
			t.truthy(index > 0)
		end
	end)

	t.test("uma skill por forma, todas com nome, cor, recarga e movimento válido", function()
		t.equal(#skills, #tcfg.Forms)
		for _, s in skills do
			t.truthy(type(s.Name) == "string" and #s.Color == 3 and s.Cooldown > 0)
			t.truthy(s.Move == "Line" or s.Move == "Self" or s.Move == "Fixed" or s.Move == "Orbit")
			t.truthy(Skills.duration(s) > 0)
			t.truthy(s.CityRate > 0 or s.Burst.City > 0)
		end
		local index, def = Skills.forForm(skills, 99)
		t.equal(index, #skills)
		t.equal(def, skills[#skills])
	end)

	t.test("Line anda na direção e para no fim do caminho", function()
		local s = Skills.drawn(find("Wind Burst")) -- o desenho (sem Hit)
		local z0 = Skills.zones(s, 0, 0, 0, 10, 0, 1, 0, 2)[1]
		t.near(z0.X, 10)
		local z1 = Skills.zones(s, 999, 0, 0, 10, 0, 1, 0, 2)[1]
		t.near(z1.X, 10 + s.Travel * 2)
		t.near(z1.Z, 0)
	end)

	t.test("Hit: a hitbox cobre o desenho todo (adiantada e maior), o desenho não muda", function()
		local def = find("Wind Burst")
		t.truthy(def.Hit ~= nil)
		t.equal(Skills.drawn(def).Hit, nil)
		t.near(Skills.drawn(def).Size, def.Size)
		local first = Skills.zones(def, 0, 0, 0, 10, 0, 1, 0, 2)[1]
		t.near(first.X, 10 + def.Hit.From * 2)
		t.near(first.R, def.Hit.Size * 2)
		local last = Skills.zones(def, Skills.duration(def), 0, 0, 10, 0, 1, 0, 2)[1]
		t.near(last.X, 10 + (def.Travel + def.Hit.To) * 2) -- fim: caminho todo + adiantamento
		local bx, bz = Skills.burstAt(def, 0, 0, 10, 0, 1, 0, 2)
		t.near(bx, last.X) -- a explosão final sai onde a hitbox termina
		t.near(bz, last.Z)
	end)

	t.test("Self segue o tornado; Fixed fica onde foi usada", function()
		local follow = Skills.zones(find("Vortex Slam"), 1, 50, 60, 0, 0, 1, 0, 2)[1]
		t.near(follow.X, 50)
		t.near(follow.Z, 60)
		local hole = find("Black Hole")
		local fixed = Skills.zones(hole, 1, 50, 60, 0, 0, 1, 0, 2)[1]
		t.near(fixed.X, hole.Ahead * 2)
	end)

	t.test("Volcanic Cataclysm nunca nasce embaixo do dono", function()
		local s = find("Volcanic Cataclysm")
		local x, z = Skills.aimFront(s, 0, 0, 2, nil, nil, 1, 0)
		t.near(x, s.Aim.Min * 2)
		t.near(z, 0)
		local nearX = Skills.aimFront(s, 0, 0, 2, 1, 0, 0, 1)
		t.near(nearX, 0)
		t.near(Skills.aimFront(s, 0, 0, 2, 40, 0, 1, 0), 40)
	end)

	t.test("mira: ponto limitado ao alcance, lixo ignorado, skill fica parada no ponto", function()
		local s = find("Volcanic Cataclysm")
		local x, z = Skills.aimPoint(s, 10, 0, 2, 13, 4)
		t.near(x, 13)
		t.near(z, 4)
		t.near(Skills.aimPoint(s, 10, 0, 2, 1000, 0), 10 + s.Aim.Range * 2)
		for _, bad in { 0 / 0, math.huge, "5", false } do
			t.equal(Skills.aimPoint(s, 0, 0, 2, bad, 0), nil)
		end
		t.equal(Skills.aimPoint(find("Wind Burst"), 0, 0, 2, 1, 1), nil) -- skill sem Aim
		t.equal(find("Black Hole").Aim.Range, s.Aim.Range) -- Black Hole mira igual ao Magma Titan
		local zone = Skills.zones(Skills.aimed(s), 1, 50, 60, 7, 8, 1, 0, 2)[1]
		t.near(zone.X, 7)
		t.near(zone.Z, 8)
		t.near(zone.R, s.Size * 2)
	end)

	t.test("mira: Coral Crush (Reefbreaker) mira como as outras e sem ponto fica à frente", function()
		local s = find("Coral Crush")
		t.truthy(s.Aim ~= nil)
		local x, z = Skills.aimPoint(s, 10, 0, 2, 13, 4)
		t.near(x, 13)
		t.near(z, 4)
		local _, farZ = Skills.aimPoint(s, 0, 0, 2, 0, 1000)
		t.near(farZ, s.Aim.Range * 2)
		for _, bad in { 0 / 0, -math.huge, "5", true } do
			t.equal(Skills.aimPoint(s, 0, 0, 2, bad, 0), nil)
		end
		t.equal(Skills.aimPoint(s, 0, 0, 2, nil, nil), nil) -- sem mira (celular): comportamento antigo
		local old = Skills.zones(s, 1, 50, 60, 0, 0, 1, 0, 2)[1]
		t.near(old.X, s.Ahead * 2)
		local zone = Skills.zones(Skills.aimed(s), 1, 50, 60, 7, 8, 1, 0, 2)[1]
		t.near(zone.X, 7)
		t.near(zone.Z, 8)
	end)

	t.test("mira: Maelstrom mira como as outras e sem ponto fica à frente", function()
		local s = find("Spiral Devastation")
		t.truthy(s.Aim ~= nil)
		local x, z = Skills.aimPoint(s, 10, 0, 2, 13, 4)
		t.near(x, 13)
		t.near(z, 4)
		local _, farZ = Skills.aimPoint(s, 0, 0, 2, 0, 1000)
		t.near(farZ, s.Aim.Range * 2)
		for _, bad in { 0 / 0, -math.huge, "5", true } do
			t.equal(Skills.aimPoint(s, 0, 0, 2, bad, 0), nil)
		end
		t.equal(Skills.aimPoint(s, 0, 0, 2, nil, nil), nil)
		local old = Skills.zones(s, 1, 50, 60, 0, 0, 1, 0, 2)[1]
		t.near(old.X, s.Ahead * 2)
		local zone = Skills.zones(Skills.aimed(s), 1, 50, 60, 7, 8, 1, 0, 2)[1]
		t.near(zone.X, 7)
		t.near(zone.Z, 8)
		t.near(zone.R, s.Size * 2)
	end)

	t.test("Orbit: Count zonas em volta, voltando ao centro no fim", function()
		local s = find("Crosswind Collapse")
		local zones = Skills.zones(s, 0.5, 0, 0, 0, 0, 1, 0, 2)
		t.equal(#zones, s.Count)
		t.near(math.sqrt(zones[1].X ^ 2 + zones[1].Z ^ 2), s.Orbit * 2)
		local back = Skills.zones(s, Skills.duration(s), 0, 0, 0, 0, 1, 0, 2)
		t.near(math.sqrt(back[1].X ^ 2 + back[1].Z ^ 2), 0)
		t.near(Skills.burstAt(s, 7, 8, 0, 0, 1, 0, 2), 7)
	end)

	t.test("area: faixa da Line vai até a ponta do que ela atinge; Self é um círculo no tornado", function()
		local wind = Skills.area(find("Wind Burst"), 10, 20, 1, 0, 6)
		t.near(wind.X0, 10 + 0.3 * 6)
		t.near(wind.X1, 10 + (7 + 4) * 6)
		t.near(wind.Z1, 20)
		t.near(wind.R, 1.15 * 6)
		local slam = Skills.area(find("Vortex Slam"), 10, 20, 1, 0, 6)
		t.equal(slam.X0, slam.X1)
		t.near(slam.X0, 10)
		t.near(slam.R, 2.2 * 6)
	end)

	t.test("damage: contínuo + explosão; na Line só o tempo em que a zona cobre o ponto", function()
		t.near(Skills.damage(find("Thunder Strike"), 10), 150)
		t.near(Skills.damage(find("Eye of the Storm"), 10), 7 * 1.3 * 10)
		t.near(Skills.damage(find("Wind Burst"), 10), 4.2 * (2 * 1.15 / 5) * 10)
	end)

	t.test("buraco negro cresce até Size * (1 + Grow)", function()
		local s = find("Black Hole")
		local start = Skills.zones(s, 0, 0, 0, 0, 0, 1, 0, 2)[1].R
		local finish = Skills.zones(s, Skills.duration(s), 0, 0, 0, 0, 1, 0, 2)[1].R
		t.near(start, s.Size * 2)
		t.near(finish, s.Size * 2 * (1 + s.Grow))
	end)

	t.test("explosão final cresce com o destruído, até o limite", function()
		local s = find("Vortex Slam")
		t.near(Skills.burstMult(s, 0), 1)
		t.near(Skills.burstMult(s, 10), 1 + 10 * s.Burst.PerItem)
		t.near(Skills.burstMult(s, 1e6), 1 + s.Burst.Cap * s.Burst.PerItem)
		t.near(Skills.burstMult(find("Wind Burst"), 50), 0) -- Wind Burst: sem explosão no fim

		t.test("cada forma tem skill própria (nomes diferentes, zonas e duração válidas)", function()
			local seen = {}
			for index, def in skills do
				t.truthy(not seen[def.Name], `nome repetido na forma {index}: {def.Name}`)
				seen[def.Name] = true
				t.truthy(Skills.duration(def) > 0, `duração da forma {index}`)
				t.truthy(#Skills.zones(def, 0.5, 0, 0, 0, 0, 1, 0, 2) >= 1, `zonas da forma {index}`)
			end
		end)
	end)
end

-- O jogador-tornado: níveis, XP, tamanho, dano, forma e rebirth.
local Tornado = require("../src/shared/Logic/Tornado")
local cfg = require("../src/shared/Config/TornadoConfig")
local BASE, TOP = cfg.MaxLevels[1], cfg.MaxLevels[#cfg.MaxLevels]

return function(t)
	t.test("rebirth: volta em 4, 4, 8, 8, 12, 12 e depois 15, sempre abaixo do teto novo", function()
		local want = { 4, 4, 8, 8, 12, 12, 15, 15, 15, 15 }
		for rebirths, level in want do
			t.equal(Tornado.returnLevel(cfg, rebirths), level)
			t.truthy(level < Tornado.tierLevel(cfg, rebirths))
		end
	end)

	t.test("tamanho de pessoas/orbs: cresce de leve com o raio e muda aos poucos", function()
		local w = cfg.WorldScale
		t.near(Tornado.worldScale(cfg, cfg.Radius.Base), w.Min)
		t.near(Tornado.worldScale(cfg, cfg.Infinite.Radius.Max), w.Max)
		t.truthy(Tornado.worldScale(cfg, 20) < Tornado.worldScale(cfg, 56))
		t.near(Tornado.approach(1.3, 0.85, 0.04), 1.26)
		t.near(Tornado.approach(1, 1.01, 0.04), 1.01)
	end)

	t.test("título em cima do tornado: topo do modelo, mais a borda de trás quando a câmera olha de cima", function()
		t.near(Tornado.tagHeight(17, 8, 17, 50), 17)
		t.near(Tornado.tagHeight(17, 8, 5, 50), 17) -- câmera mais baixa que o topo não abaixa
		t.near(Tornado.tagHeight(17, 8, 42, 50), 21)
		t.near(Tornado.tagHeight(17, 8, 90, 0), 25) -- câmera a pino: tem teto
	end)

	t.test("xpMult: compras, amigos e eventos multiplicam o bônus de rebirth e objetos", function()
		local base = Tornado.xpBonus(cfg, 2)
		t.near(Tornado.xpMult(cfg, 2, 0), base)
		t.near(Tornado.xpMult(cfg, 2, 0.5, 20, 5), base * 1.5 * 100)
	end)

	t.test("XP junta além da barra; o nível só sobe com EVOLVE (todos os pagos de uma vez)", function()
		local need = Tornado.xpToNext(cfg, 1)
		local xp = Tornado.addXp(0, need + Tornado.xpToNext(cfg, 2) + Tornado.xpToNext(cfg, 3) - 1)
		t.truthy(Tornado.canEvolve(cfg, 1, xp, 0))
		local level, rest = Tornado.evolve(cfg, 1, xp, 0)
		t.equal(level, 3) -- pagou o 1 e o 2; faltou 1 de XP para o 4
		t.near(rest :: number, Tornado.xpToNext(cfg, 3) - 1)
		local top, left = Tornado.evolve(cfg, 1, 1e9, 0)
		t.equal(top, BASE) -- para no máximo e guarda o resto
		t.truthy((left :: number) > 0)
		t.equal(Tornado.evolveSeconds(cfg, 1, 2), cfg.Evolve.Seconds)
		t.equal(Tornado.evolveSeconds(cfg, 2, 4), cfg.Evolve.FormSeconds)
		t.near(Tornado.evolveSeconds(cfg, 2, 4, true), cfg.Evolve.FormSeconds * cfg.Evolve.Fast.Scale)
		t.equal(Tornado.evolve(cfg, 1, need - 1, 0), nil) -- barra não cheia
	end)

	t.test("nível máximo: 14 + rebirths (até 24); toda barra tem XP e só cresce", function()
		t.equal(Tornado.maxLevel(cfg, 0), BASE)
		t.equal(Tornado.maxLevel(cfg, 1), 15)
		t.equal(Tornado.maxLevel(cfg, 999), cfg.Infinite.MaxLevel)
		t.equal(Tornado.tierLevel(cfg, 999), TOP)
		t.equal(Tornado.rebirthsFor(cfg, 1), 0)
		t.equal(Tornado.rebirthsFor(cfg, BASE), 0)
		t.equal(Tornado.rebirthsFor(cfg, BASE + 1), 1)
		t.equal(Tornado.rebirthsFor(cfg, 17), 3)
		t.equal(Tornado.rebirthsFor(cfg, 24), 10)
		t.equal(Tornado.maxRebirths(cfg), 10)
		t.equal(TOP, 24)
		t.equal(#cfg.Xp, TOP)
		for level = 2, TOP do
			-- regra da calibragem: cada barra >= 8% acima da anterior
			t.truthy(Tornado.xpToNext(cfg, level) >= Tornado.xpToNext(cfg, level - 1) * 1.08, `barra {level}`)
		end
		local full = Tornado.xpToNext(cfg, BASE) * 2
		t.equal(Tornado.canEvolve(cfg, BASE, full, 0), false) -- no máximo não evolui
		t.truthy(Tornado.canEvolve(cfg, BASE, full, 1)) -- com 1 rebirth vai ao 15
	end)

	t.test("cada rebirth sobe 1 nível; os 10 primeiros trazem forma nova e depois repete o Magma Titan", function()
		local last = #cfg.Forms
		for r = 1, Tornado.maxRebirths(cfg) do
			local level = Tornado.tierLevel(cfg, r)
			t.equal(level, BASE + r, `rebirth {r}: +1 nível`)
			local before = Tornado.form(cfg, level - 1)
			local now = Tornado.form(cfg, level)
			if cfg.Forms[now].From == level then
				t.equal(now, before + 1, `rebirth {r}: forma nova no nível {level}`)
			else
				t.equal(now, before, `rebirth {r}: mesma forma`)
				t.equal(now, last, `rebirth {r}: repete o Magma Titan`)
			end
		end
		t.equal(cfg.Forms[Tornado.form(cfg, BASE + 1)].Name, "Hurricane")
		t.equal(cfg.Forms[Tornado.form(cfg, BASE + 3)].Name, "Ash Twister")
		t.equal(cfg.Forms[Tornado.form(cfg, BASE + 4)].Name, "Firenado")
		t.equal(cfg.Forms[Tornado.form(cfg, BASE + 5)].Name, "Reefbreaker")
		t.equal(cfg.Forms[Tornado.form(cfg, BASE + 6)].Name, "Maelstrom")
		t.equal(cfg.Forms[Tornado.form(cfg, BASE + 7)].Name, "Twin Vortex")
		t.equal(cfg.Forms[Tornado.form(cfg, BASE + 8)].Name, "Void Storm")
		t.equal(cfg.Forms[Tornado.form(cfg, BASE + 8)].Shape, "Twin Vortex") -- porte do lugar, identidade da forma
		t.equal(cfg.Forms[Tornado.form(cfg, BASE + 9)].Name, "Obsidian Fang")
		t.equal(cfg.Forms[Tornado.form(cfg, BASE + 10)].Name, "Magma Titan")
	end)

	t.test("rebirth: só no máximo, com a barra cheia e com rebirth sobrando", function()
		local m = BASE
		local need = Tornado.xpToNext(cfg, m)
		t.truthy(Tornado.canRebirth(cfg, m, need, 0))
		t.equal(Tornado.canRebirth(cfg, m, need - 1, 0), false) -- barra não cheia
		t.equal(Tornado.canRebirth(cfg, m - 1, 1e12, 0), false) -- abaixo do máximo
		local last = Tornado.maxRebirths(cfg)
		t.equal(Tornado.canRebirth(cfg, TOP, 1e12, last), false) -- acabaram os rebirths
	end)

	t.test("forma final: XP acumula acima do limiar; no 24 dá EVOLVE, na trava não sobe mais", function()
		local last = Tornado.maxRebirths(cfg)
		local need = Tornado.xpToNext(cfg, TOP)
		local xp = Tornado.addXp(need - 10, 24)
		xp = Tornado.addXp(xp, 1000)
		t.equal(xp, need + 1014)
		t.truthy(Tornado.canEvolve(cfg, TOP, xp, last))
		t.equal(Tornado.canRebirth(cfg, TOP, xp, last), false)
		local level, savedXp, rebirths = Tornado.sanitize(cfg, TOP, xp, last)
		t.equal(level, TOP)
		t.equal(savedXp, xp)
		t.equal(rebirths, last)
		local top = cfg.Infinite.MaxLevel
		t.equal(Tornado.canEvolve(cfg, top, Tornado.xpToNext(cfg, top) * 2, last), false)
	end)

	t.test("XP ainda acumula no teto temporário; ganho inválido não corrompe o total", function()
		local need = Tornado.xpToNext(cfg, BASE)
		local xp = Tornado.addXp(need, 100)
		t.equal(xp, need + 100)
		t.equal(Tornado.canEvolve(cfg, BASE, xp, 0), false)
		t.truthy(Tornado.canRebirth(cfg, BASE, xp, 0))
		t.equal(Tornado.addXp(xp, 0 / 0), xp)
		t.equal(Tornado.addXp(xp, math.huge), xp)
		t.equal(Tornado.addXp(1e308, 1e308), 1e308)
		t.equal(Tornado.addXp(xp, -xp - 1), xp)
	end)

	t.test("revive & evolve: pula para o 1º nível da próxima forma, só se o rebirth já libera", function()
		local second = cfg.Forms[2].From
		-- SKIP REBIRTH: só no último nível e enquanto houver outro rebirth
		t.falsy(Tornado.canSkipRebirth(cfg, Tornado.maxLevel(cfg, 0) - 1, 0))
		t.truthy(Tornado.canSkipRebirth(cfg, Tornado.maxLevel(cfg, 0), 0))
		t.falsy(Tornado.canSkipRebirth(cfg, 9999, Tornado.maxRebirths(cfg)))
		t.equal(Tornado.skipTarget(cfg, 1, 0), second)
		t.equal(Tornado.skipTarget(cfg, second, 0), cfg.Forms[3].From)
		local last = cfg.Forms[#cfg.Forms].From
		t.equal(Tornado.skipTarget(cfg, last, Tornado.maxRebirths(cfg)), nil) -- já é a última forma
		-- forma que precisa de mais rebirths: não pula
		local locked = nil
		for _, form in cfg.Forms do
			if form.From > Tornado.maxLevel(cfg, 0) then
				locked = form
				break
			end
		end
		if locked then
			t.equal(Tornado.skipTarget(cfg, Tornado.maxLevel(cfg, 0), 0), nil)
		end
	end)

	t.test("bônus de amigo: +10% por amigo, teto em 5", function()
		t.near(Tornado.friendXp(cfg, 0), 1)
		t.near(Tornado.friendXp(cfg, 2), 1.2)
		t.near(Tornado.friendXp(cfg, 99), 1.5)
	end)

	t.test("o rebirth acelera o XP (1,6x cada) e o texto mostra números limpos", function()
		t.near(Tornado.xpFor(cfg, 10, 1), 16)
		t.near(Tornado.xpBonus(cfg, 4), 6.5536)
		t.near(Tornado.xpFor(cfg, 2, 0), 2)
		t.equal(Tornado.xpBonusText(cfg, 0), "1")
		t.equal(Tornado.xpBonusText(cfg, 1), "1.6")
		t.equal(Tornado.xpBonusText(cfg, 3), "4.1")
		t.equal(Tornado.xpBonusText(cfg, 5), "10")
		t.equal(Tornado.xpBonusText(cfg, 10), "110")
	end)

	t.test("perk de velocidade: +0,5 por rebirth, teto +2, só soma no nível (nunca tira)", function()
		local base = Tornado.walkSpeed(cfg, 1)
		t.equal(Tornado.walkSpeed(cfg, 1, 0), base)
		t.near(Tornado.walkSpeed(cfg, 1, 1), base + 0.5)
		t.near(Tornado.walkSpeed(cfg, 1, 4), base + 2)
		t.near(Tornado.walkSpeed(cfg, 1, 10), base + 2) -- teto
		t.near(Tornado.walkSpeed(cfg, 5, 3), Tornado.walkSpeed(cfg, 5) + 1.5)
	end)

	t.test("tamanho, dano e velocidade só crescem com o nível", function()
		for level = 2, TOP do
			t.truthy(Tornado.radius(cfg, level) > Tornado.radius(cfg, level - 1))
			t.truthy(Tornado.dps(cfg, level, 0) > Tornado.dps(cfg, level - 1, 0))
			t.truthy(Tornado.walkSpeed(cfg, level) > Tornado.walkSpeed(cfg, level - 1))
		end
	end)

	t.test("tamanho e velocidade crescem em % por nível (17/12): nível 24 ~56 studs e ~60,3 de velocidade", function()
		t.near(Tornado.radius(cfg, 1), 6)
		t.near(Tornado.walkSpeed(cfg, 1), 22.4)
		t.near(Tornado.radius(cfg, 2), 6 * 1.102)
		t.near(Tornado.walkSpeed(cfg, 2), 22.4 * 1.044)
		t.truthy(math.abs(Tornado.radius(cfg, TOP) - 56) < 0.5, "raio 24")
		t.truthy(math.abs(Tornado.walkSpeed(cfg, TOP) - 60.3) < 0.2, "velocidade 24")
	end)

	t.test("câmera: enquadra a altura e largura do funil em qualquer ângulo", function()
		local distance = Tornado.cameraDistance(18, 24, 60, 16 / 9)
		t.near(distance, 60) -- raio da esfera = 30; seno de 30 graus = 0,5
		t.near(Tornado.cameraDistance(36, 48, 60, 16 / 9), distance * 2)
	end)

	t.test("câmera: tela estreita ou FOV menor precisam de mais distância", function()
		local landscape = Tornado.cameraDistance(18, 24, 70, 16 / 9)
		t.truthy(Tornado.cameraDistance(18, 24, 70, 9 / 16) > landscape)
		t.truthy(Tornado.cameraDistance(18, 24, 55, 16 / 9) > landscape)
	end)

	t.test("formas: 1ª no nível 1, última no máximo, em ordem", function()
		t.equal(Tornado.form(cfg, 1), 1)
		t.equal(Tornado.form(cfg, TOP), #cfg.Forms)
		for i = 2, #cfg.Forms do
			t.truthy(cfg.Forms[i].From > cfg.Forms[i - 1].From)
			t.equal(Tornado.form(cfg, cfg.Forms[i].From), i)
			t.equal(Tornado.form(cfg, cfg.Forms[i].From - 1), i - 1)
		end
	end)

	t.test("save limpo: lixo, NaN e fora do limite viram valores válidos", function()
		local l, x, r = Tornado.sanitize(cfg, nil, nil, nil)
		t.equal(l, 1)
		t.equal(x, 0)
		t.equal(r, 0)
		l, x, r = Tornado.sanitize(cfg, 0 / 0, math.huge, -3)
		t.equal(l, 1)
		t.equal(x, 0)
		t.equal(r, 0)
		l, x, r = Tornado.sanitize(cfg, 999.7, 1e12, 2.9)
		t.equal(l, Tornado.maxLevel(cfg, 2)) -- o nível respeita o máximo dos rebirths
		t.near(x, 1e12) -- XP guardado além da barra continua
		t.equal(r, 2)
		l, _, r = Tornado.sanitize(cfg, 99, 0, 999)
		t.equal(r, Tornado.maxRebirths(cfg))
		t.equal(l, 99) -- teto final liberado: níveis infinitos
		l = Tornado.sanitize(cfg, 99, 0, Tornado.maxRebirths(cfg) - 1)
		t.equal(l, TOP - 1) -- sem o último rebirth corta no teto do rebirth
		l, x, r = Tornado.sanitize(cfg, "5", 3, 1)
		t.equal(l, 5)
		t.near(x, 3)
		t.equal(r, 1)
	end)

	t.test("forma: Breeze volta leve e estreito ao descer do Void Storm para o nível 1", function()
		local void = cfg.Forms[Tornado.form(cfg, TOP)]
		local breeze = cfg.Forms[Tornado.form(cfg, 1)]
		t.truthy(breeze.Height < void.Height and breeze.Bands < void.Bands)
		t.truthy(breeze.Crown == 0 and void.Crown > 0 and breeze.Density < void.Density)
		t.truthy(Tornado.visualRadius(breeze, 0.5) < Tornado.visualRadius(void, 0.5))
	end)

	t.test("forma: largura interpola entre a base e o topo em cada perfil", function()
		for _, form in cfg.Forms do
			t.near(Tornado.visualRadius(form, 0), form.Base)
			t.near(Tornado.visualRadius(form, 1), form.Top)
		end
	end)

	t.test("rebirth: dois rebirths selecionam o azul sem alterar a forma do nível 13", function()
		local palette = cfg.RebirthFx.Colors
		t.equal(Tornado.rebirthColor(palette, 0), nil)
		t.equal(Tornado.rebirthColor(palette, 1), palette[1].Color)
		t.equal(Tornado.rebirthColor(palette, 2), palette[2].Color)
		t.equal(Tornado.rebirthColor(palette, 3), palette[3].Color)
		t.equal(Tornado.rebirthColor(palette, Tornado.maxRebirths(cfg)), palette[#palette].Color)
		t.equal(Tornado.maxLevel(cfg, 3), 17)
		t.equal(cfg.Forms[Tornado.form(cfg, 13)].Name, "Supertornado")
	end)

	t.test("coroa: maior nível, desempate por rebirth, ninguém se empatar ou estiver sozinho", function()
		t.equal(Tornado.biggest({ { Id = 1, Level = 9, Rebirths = 0 } }), nil)
		t.equal(Tornado.biggest({ { Id = 1, Level = 1, Rebirths = 0 }, { Id = 2, Level = 1, Rebirths = 0 } }), nil)
		t.equal(Tornado.biggest({ { Id = 1, Level = 3, Rebirths = 0 }, { Id = 2, Level = 5, Rebirths = 0 } }), 2)
		t.equal(Tornado.biggest({ { Id = 1, Level = 5, Rebirths = 2 }, { Id = 2, Level = 5, Rebirths = 1 } }), 1)
		-- empate no topo depois de um maior aparecer antes
		t.equal(
			Tornado.biggest({
				{ Id = 1, Level = 2, Rebirths = 0 },
				{ Id = 2, Level = 6, Rebirths = 0 },
				{ Id = 3, Level = 6, Rebirths = 0 },
			}),
			nil
		)
	end)

	t.test("skipPlan: evolui, enche a barra ou avisa que não há o que entregar", function()
		local plan = Tornado.skipPlan(cfg, 1, 0, 0, true)
		t.equal(plan.Kind, "Evolve")
		t.equal(plan.Target, Tornado.skipTarget(cfg, 1, 0))
		-- última forma liberada pelos rebirths atuais: enche a barra; barra já cheia = nada (Scrap)
		local level = BASE
		local blocked = Tornado.skipTarget(cfg, level, 0) == nil
		if blocked then
			local fill = Tornado.skipPlan(cfg, level, 0, 0, true)
			t.equal(fill.Kind, "Fill")
			t.equal(fill.Xp, Tornado.xpToNext(cfg, level))
			t.equal(Tornado.skipPlan(cfg, level, Tornado.xpToNext(cfg, level), 0, true).Kind, "None")
		end
		local last = Tornado.maxLevel(cfg, Tornado.maxRebirths(cfg))
		local full = Tornado.xpToNext(cfg, last)
		t.equal(Tornado.skipPlan(cfg, last, full, Tornado.maxRebirths(cfg)).Kind, "None")
	end)

	t.test("skip lvl: aparece em todo nível e sobe 1; no máximo do rebirth enche a barra e some", function()
		local last = Tornado.maxRebirths(cfg)
		for rebirths = 0, last do
			local top = Tornado.maxLevel(cfg, rebirths)
			for level = 1, top - 1 do
				local plan = Tornado.skipPlan(cfg, level, 0, rebirths)
				t.equal(plan.Kind, "Evolve")
				t.equal(plan.Target, level + 1)
				t.truthy(Tornado.skipOffered(cfg, level, 0, rebirths))
			end
			t.equal(Tornado.skipPlan(cfg, top, 0, rebirths).Kind, "Fill")
			t.equal(Tornado.skipOffered(cfg, top, 0, rebirths), rebirths < last) -- no fim do jogo não há o que vender
			t.falsy(Tornado.skipOffered(cfg, top, Tornado.xpToNext(cfg, top), rebirths))
		end
	end)

	t.test("níveis infinitos: depois do 24 a barra dobra, raio e velocidade crescem devagar até o teto", function()
		local r = Tornado.maxRebirths(cfg)
		local top = cfg.Infinite.MaxLevel
		t.equal(Tornado.xpToNext(cfg, TOP + 1), cfg.Xp[TOP] * 2)
		t.equal(Tornado.xpToNext(cfg, TOP + 11), cfg.Xp[TOP] * 2 ^ 11)
		t.truthy(Tornado.canEvolve(cfg, TOP, cfg.Xp[TOP], r))
		local level, rest = Tornado.evolve(cfg, TOP, cfg.Xp[TOP] * 3, r)
		t.equal(level, TOP + 2)
		t.equal(rest, 0)
		t.equal(Tornado.canEvolve(cfg, TOP, cfg.Xp[TOP], r - 1), false) -- sem o 10º rebirth não passa do teto
		t.near(Tornado.radius(cfg, TOP + 1), Tornado.radius(cfg, TOP) * 1.03)
		t.equal(Tornado.radius(cfg, top), cfg.Infinite.Radius.Max)
		t.equal(Tornado.walkSpeed(cfg, top), cfg.Infinite.WalkSpeed.Max)
		t.equal(Tornado.form(cfg, top), Tornado.form(cfg, TOP))
		t.truthy(Tornado.xpToNext(cfg, top) < math.huge and Tornado.dps(cfg, top, r) < math.huge)
		t.equal(Tornado.rewardBar(cfg, top), cfg.Xp[TOP])
		t.equal(Tornado.orbBar(cfg, top), cfg.OrbBar[TOP])
		local saved = Tornado.sanitize(cfg, 35, 0, r)
		t.equal(saved, 35)
		t.equal((Tornado.sanitize(cfg, 1e9, 0, r)), top)
	end)

	t.test(
		"orbBar: barra de referência das orbs fica fixa (não acompanha a barra de XP) e cobre todos os níveis",
		function()
			t.equal(#cfg.OrbBar, #cfg.Xp)
			t.equal(Tornado.orbBar(cfg, 20), 9400000)
			t.equal(Tornado.orbBar({ Xp = { 5 } } :: any, 1), 5) -- sem OrbBar vale a barra de XP
			for level = 1, #cfg.Xp do
				t.truthy(Tornado.orbBar(cfg, level) <= Tornado.xpToNext(cfg, level))
			end
		end
	)
end

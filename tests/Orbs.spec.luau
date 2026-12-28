-- Orbs de vento: pegar, sumir de longe, nascer no anel, XP e sequência do som.
local Orbs = require("../src/shared/Logic/Orbs")
local OrbConfig = require("../src/shared/Config/OrbConfig")
local OrbMotionConfig = require("../src/shared/Config/OrbMotionConfig")
local fs = require("@lune/fs")
local TornadoConfig = require("../src/shared/Config/TornadoConfig")

return function(t)
	t.test("pega só as orbs dentro do alcance, uma vez só", function()
		local f = Orbs.new()
		local near = Orbs.add(f, 3, 0)
		Orbs.add(f, 20, 0)
		local got = Orbs.take(f, 0, 0, 5)
		t.equal(#got, 1)
		t.equal(got[1], near)
		t.equal(f.Count, 1)
		t.equal(#Orbs.take(f, 0, 0, 5), 0)
	end)

	t.test("takeUpTo: pega só as de dentro e no máximo o teto; o resto fica para o próximo tick", function()
		local f = Orbs.new()
		for i = 1, 5 do
			Orbs.add(f, i, 0)
		end
		Orbs.add(f, 50, 0) -- fora do alcance
		local got = Orbs.takeUpTo(f, 0, 0, 10, nil, 3)
		t.equal(#got, 3)
		t.equal(f.Count, 3)
		t.equal(#Orbs.takeUpTo(f, 0, 0, 10, nil, 3), 2)
		t.equal(f.Count, 1) -- só a de fora
		t.equal(#Orbs.takeUpTo(f, 0, 0, 10, nil, 0), 0)
	end)

	t.test("tira as que ficaram longe e mantém as perto", function()
		local f = Orbs.new()
		Orbs.add(f, 10, 0)
		local far = Orbs.add(f, 0, 300)
		local gone = Orbs.prune(f, 0, 0, 170)
		t.equal(#gone, 1)
		t.equal(gone[1], far)
		t.equal(f.Count, 1)
	end)

	t.test("clear tira todas, até a que está no centro", function()
		local f = Orbs.new()
		Orbs.add(f, 0, 0)
		Orbs.add(f, 50, 50)
		t.equal(#Orbs.clear(f), 2)
		t.equal(f.Count, 0)
	end)

	t.test("ids nunca se repetem depois de pegar", function()
		local f = Orbs.new()
		local a = Orbs.add(f, 0, 0)
		Orbs.take(f, 0, 0, 1)
		t.truthy(Orbs.add(f, 0, 0) ~= a)
	end)

	t.test("ponto do anel fica entre o raio de dentro e o de fora", function()
		for i = 0, 20 do
			local u, v = i / 21, (i * 7 % 21) / 21
			local x, z = Orbs.ringPoint(100, -50, 14, 110, u, v)
			local d = math.sqrt((x - 100) ^ 2 + (z + 50) ^ 2)
			t.truthy(d >= 14 - 1e-6 and d <= 110 + 1e-6)
		end
	end)

	t.test("XP: fração da barra com mínimo; a barra sempre anda e a orb nunca passa de 10% dela", function()
		for _, tier in OrbConfig.Tiers do
			t.truthy(tier.MinXp >= 0.5) -- a menor orb ainda aparece no HUD
			for _, bar in TornadoConfig.Xp do
				local xp = Orbs.xp(bar, tier.Share, tier.MinXp)
				t.truthy(xp >= tier.MinXp)
				t.truthy(xp >= bar * tier.Share)
			end
			t.truthy(tier.Share <= 0.1)
		end
		t.equal(Orbs.xp(40, 0.004, 1), 1)
		t.equal(Orbs.xp(1000, 0.004, 1), 4)
		local common = OrbConfig.Tiers[1]
		t.equal(Orbs.xp(40, common.Share, common.MinXp), 0.5)
		t.equal(Orbs.xp(125000000, common.Share, common.MinXp), 250000)
	end)

	t.test("tipos: mais rara dá mais XP, é maior e tem mais chance de ser a comum", function()
		local tiers = {} -- só as orbs comuns (sem Kind): as de buff têm regras próprias
		for _, tier in OrbConfig.Tiers do
			if tier.Kind == nil then
				table.insert(tiers, tier)
			end
		end
		t.truthy(#tiers >= 2)
		for i = 2, #tiers do
			t.truthy(tiers[i].Share > tiers[i - 1].Share)
			t.truthy(tiers[i].MinXp > tiers[i - 1].MinXp)
			t.truthy(tiers[i].Size > tiers[i - 1].Size)
			t.truthy(tiers[i].Weight < tiers[i - 1].Weight)
		end
	end)

	t.test("sorteio do tipo segue os pesos", function()
		local weights = { 80, 17, 3 }
		t.equal(Orbs.pickTier(weights, 0), 1)
		t.equal(Orbs.pickTier(weights, 0.79), 1)
		t.equal(Orbs.pickTier(weights, 0.801), 2)
		t.equal(Orbs.pickTier(weights, 0.969), 2)
		t.equal(Orbs.pickTier(weights, 0.971), 3)
		t.equal(Orbs.pickTier(weights, 0.9999), 3)
	end)

	t.test("pegar devolve o tipo; orb maior é pega de mais longe", function()
		local f = Orbs.new()
		local small = Orbs.add(f, 6, 0, 1)
		local big = Orbs.add(f, -6, 0, 3)
		local ids, tiers = Orbs.take(f, 0, 0, 5, { 0, 0, 2 })
		t.equal(#ids, 1)
		t.equal(ids[1], big)
		t.equal(tiers[1], 3)
		t.truthy(f.X[small] ~= nil)
	end)

	t.test("sequência do som sobe até o teto e recomeça depois da pausa", function()
		local s = OrbConfig.Sound
		local n = 0
		for i = 1, 20 do
			n = Orbs.streak(n, i * 0.5 - 0.5, i * 0.5, s.StreakWindow, s.StreakCap)
		end
		t.equal(n, s.StreakCap)
		t.equal(Orbs.streak(n, 0, s.StreakWindow + 1, s.StreakWindow, s.StreakCap), 1)
	end)

	t.test("grupinho: espalhado ao acaso, dentro do raio, sem encavalar e quase nunca em linha reta", function()
		local c = OrbConfig.Cluster
		local seed = 12345
		local function rand(): number -- sorteio fixo (o teste dá sempre o mesmo resultado)
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end
		local straight = 0
		for _ = 1, 50 do
			local pts = Orbs.cluster(10, 20, c.Max, c.Spread, c.MinDist, rand)
			t.truthy(#pts >= 1 and #pts <= c.Max)
			t.near(pts[1][1], 10)
			t.near(pts[1][2], 20)
			for i, a in pts do
				t.truthy(math.sqrt((a[1] - 10) ^ 2 + (a[2] - 20) ^ 2) <= c.Spread + 1e-6)
				for j = i + 1, #pts do
					local b = pts[j]
					t.truthy(math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) >= c.MinDist - 1e-6)
				end
			end
			-- três primeiros pontos quase em linha reta (área do triângulo ~0)?
			if #pts >= 3 then
				local p, q, r = pts[1], pts[2], pts[3]
				local area = math.abs((q[1] - p[1]) * (r[2] - p[2]) - (r[1] - p[1]) * (q[2] - p[2])) / 2
				if area < 3 then
					straight += 1
				end
			end
		end
		t.truthy(straight <= 5) -- grupinho solto, não fileira
		t.truthy(c.Min >= 2 and c.Max >= c.Min and c.Max <= OrbConfig.Count)
	end)

	t.test("som em sequência: cada orb toca separada (Stagger maior que MinGap)", function()
		t.truthy(OrbConfig.Sound.Stagger > OrbConfig.Sound.MinGap)
	end)

	t.test("destaque: cabe no limite de 31 Highlights do Roblox", function()
		t.truthy(OrbConfig.Visual.Highlight.Count <= 31)
	end)

	t.test("anel cabe dentro do raio de sumir (orb nova não some logo)", function()
		t.truthy(OrbConfig.SpawnMax < OrbConfig.Despawn)
		t.truthy(OrbConfig.SpawnMin < OrbConfig.SpawnMax)
	end)

	t.test("remove tira uma orb só e avisa se já tinha ido", function()
		local f = Orbs.new()
		local a = Orbs.add(f, 0, 0)
		Orbs.add(f, 9, 9)
		t.truthy(Orbs.remove(f, a))
		t.falsy(Orbs.remove(f, a))
		t.equal(f.Count, 1)
	end)

	t.test("buff: o mais forte corre primeiro, o mais fraco espera; mesma força soma até o teto", function()
		local b = {}
		Orbs.addBuff(b, "Xp", 1.5, 30, 100, 90)
		t.equal(Orbs.buffMult(b, "Xp", 110), 1.5)
		local n = Orbs.addBuff(b, "Xp", 2, 15, 110, 90) -- restam 20 de 1.5x: esperam, não viram 2x
		t.equal(n.Mult, 2)
		t.equal(n.Until, 125)
		local m = Orbs.addBuff(b, "Xp", 1.5, 30, 110, 90) -- mais fraco: não rebaixa nem estica o 2x
		t.equal(m.Mult, 2)
		t.equal(m.Until, 125)
		t.equal(Orbs.buffMult(b, "Xp", 124), 2)
		t.equal(Orbs.buffMult(b, "Xp", 126), 1.5)
		t.equal(Orbs.currentBuff(b, "Xp", 126).Until, 175) -- 20 + 30 depois do 2x
		t.equal(Orbs.buffMult(b, "Xp", 175), 1)
		t.equal(Orbs.addBuff(b, "Xp", 2, 60, 110, 90).Until, 185) -- 15 + 60
		t.equal(Orbs.addBuff(b, "Xp", 2, 60, 110, 90).Until, 200) -- teto 90 s a partir de agora
		Orbs.addBuff(b, "Build", 2, 600, 0, 1800)
		t.equal(Orbs.addBuff(b, "Build", 2, 15, 0, 90).Until, 600) -- teto menor não encurta
	end)

	t.test("buff: acabou volta a 1x e começa de novo sem herdar a força", function()
		local b = {}
		Orbs.addBuff(b, "Xp", 2, 10, 0, 90)
		t.equal(Orbs.buffMult(b, "Xp", 10), 1)
		t.equal(Orbs.buffMult(b, "Build", 5), 1)
		local n = Orbs.addBuff(b, "Xp", 1.5, 10, 50, 90)
		t.equal(n.Mult, 1.5)
		t.equal(n.Until, 60)
	end)

	t.test("buff: produto e oferta sem spam", function()
		t.truthy(Orbs.canSpawnBuff({}, "Buff", 0))
		t.falsy(Orbs.canSpawnBuff({ Buff = true }, "Buff", 0))
		t.truthy(Orbs.canSpawnBuff({ Buff = true }, "Buff", 123))
		t.falsy(Orbs.canOffer(100, 150, 120))
		t.truthy(Orbs.canOffer(100, 220, 120))
	end)

	t.test(
		"buff no chão: 3 de XP (15 s 2x, 30 s 1,5x, 30 s 2x), o de dano é orb rara e a Storm dá 2x por 60 s",
		function()
			local seen = {}
			for _, i in OrbConfig.Buff.BuffTiers do
				local tier = OrbConfig.Tiers[i]
				seen[`{tier.Kind}:{tier.Mult}:{tier.Seconds}`] = true
				t.equal(tier.Weight, 0) -- nunca sai no sorteio comum
			end
			t.truthy(seen["Xp:2:15"] and seen["Xp:1.5:30"] and seen["Xp:2:30"])
			local storm = OrbConfig.Tiers[OrbConfig.Buff.StormTier]
			t.truthy(storm.Storm == true and storm.Kind == "Xp" and storm.Mult == 2 and storm.Seconds == 60)
			t.equal(OrbConfig.Buff.MaxSeconds, 90)
		end
	)

	t.test("Storm: 1ª sai antes do ciclo, nova tentativa rápida quando não acha lugar", function()
		local B = OrbConfig.Buff
		t.truthy(B.StormFirst > 0 and B.StormFirst <= B.StormEvery)
		t.truthy(B.StormRetry > 0 and B.StormRetry < B.StormEvery)
		t.truthy(B.StormTries >= OrbConfig.Tries)
	end)

	t.test("orb paga: 3x XP por 60 s, fora do sorteio das outras, com produto que dá o próprio buff", function()
		local B = OrbConfig.Buff
		local paid = OrbConfig.Tiers[B.RareTiers[1]]
		t.truthy(paid.Paid and paid.Kind == "Xp" and paid.Mult == 3 and paid.Seconds == 60)
		t.equal(paid.Weight, 0)
		for _, i in B.RareTiers do -- raras: pagas e fora do sorteio dos grupinhos
			t.truthy(OrbConfig.Tiers[i].Paid)
			t.falsy(table.find(B.BuffTiers :: any, i))
		end
		-- paga: só nasce com produto
		t.falsy(Orbs.canSpawnBuff({ Paid = true }, "Paid", 0))
		t.truthy(Orbs.canSpawnBuff({ Paid = true }, "Paid", 123))
		local found = false
		for _, p in require("../src/shared/Config/ProductConfig") do
			if p.Key == paid.Name then
				found = p.Grant.Kind == "OrbBuff" and p.Grant.Id == paid.Name
			end
		end
		t.truthy(found)
		-- duas compras seguidas não perdem tempo; o 2x que já corria espera a vez
		local buffs = {}
		Orbs.addBuff(buffs, "Xp", 2, 30, 0, B.MaxSeconds)
		Orbs.addBuff(buffs, "Xp", 3, 60, 0, B.RewardMaxSeconds)
		local b = Orbs.addBuff(buffs, "Xp", 3, 60, 0, B.RewardMaxSeconds)
		t.equal(b.Mult, 3)
		t.equal(b.Until, 120)
		t.equal(Orbs.buffMult(buffs, "Xp", 121), 2)
	end)

	t.test("config: tipos de buff e Storm Orb coerentes", function()
		local B = OrbConfig.Buff
		t.equal(#B.BuffTiers, #B.BuffWeights)
		for _, i in B.BuffTiers do
			local tier = OrbConfig.Tiers[i]
			t.truthy(tier.Kind == "Xp" or tier.Kind == "Build")
			t.truthy(tier.Mult and tier.Mult > 1 and tier.Seconds and tier.Seconds <= B.MaxSeconds)
			t.equal(tier.Weight, 0)
		end
		local storm = OrbConfig.Tiers[B.StormTier]
		t.truthy(storm.Storm)
		t.equal(storm.Mult, 2)
		t.equal(storm.Seconds, 60)
	end)

	t.test("visual: cor diz o efeito e toda orb tem modelo com as mesmas peças do OrbMotionConfig", function()
		for _, tier in OrbConfig.Tiers do
			local r, g, b = tier.Color[1], tier.Color[2], tier.Color[3]
			if tier.Kind == "Build" then
				t.truthy(r > g and r > b)
			elseif not tier.Storm then
				t.truthy(g > r and g > b)
			end
			local motion = OrbMotionConfig[tier.Name]
			local xml = fs.readFile(`assets/skills/Orb_{tier.Name}.rbxmx`)
			local _, count = xml:gsub('class="MeshPart"', "")
			t.equal(count, #motion.Pieces)
			local glass = false
			for _, piece in motion.Pieces do
				t.truthy(xml:find(`<string name="Name">{piece.Name}</string>`, 1, true))
				if piece.Name == "GlassShell" then
					glass = piece.Face == true and piece.Size[1] == motion.Diameter
				end
			end
			t.truthy(glass)
		end
	end)

	t.test("PULL: pega só as de dentro, até o limite, e nunca as puladas", function()
		local f = Orbs.new()
		for i = 1, 6 do
			Orbs.add(f, i, 0)
		end
		Orbs.add(f, -3, 0)
		local function front(x: number): boolean
			return x > 0
		end
		local tier = f.Tier[1]
		t.equal(#Orbs.takeWhere(f, front, { [tier] = true }, 10), 0)
		local ids, tiers = Orbs.takeWhere(f, front, {}, 4)
		t.equal(#ids, 4)
		t.equal(#tiers, 4)
		t.equal(#Orbs.takeWhere(f, front, {}, 4), 2)
		t.equal(#Orbs.takeWhere(f, front, {}, 4), 0)
	end)

	t.test("tamanho desenhado acompanha o tornado, com limites", function()
		local cfg = { Ref = 16, Power = 0.7, Min = 0.5, Max = 2.5 }
		t.near(Orbs.visualScale(cfg, 16), 1)
		t.equal(Orbs.visualScale(cfg, 1), 0.5)
		t.equal(Orbs.visualScale(cfg, 500), 2.5)
	end)
end

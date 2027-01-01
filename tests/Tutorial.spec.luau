-- Tutorial do core loop: passos, liberação das UIs, dica de parado, seta de borda e lugar do banner.
local Tutorial = require("../src/shared/Logic/Tutorial")
local UiLayout = require("../src/shared/Logic/UiLayout")
local TutorialConfig = require("../src/shared/Config/TutorialConfig")
local OrbConfig = require("../src/shared/Config/OrbConfig")
local WindConfig = require("../src/shared/Config/WindConfig")
local Wind = require("../src/shared/Logic/Wind")

local function state(over: any)
	local s =
		{ Done = false, Evolved = false, RecapElapsed = 0, Destroyed = false, CanEvolve = false, Level = 1, Xp = 0 }
	for k, v in over do
		s[k] = v
	end
	return s
end

return function(t)
	t.test("world coaching: smaller radius on low quality and a slower-than-frame query", function()
		local cue = TutorialConfig.TargetCue
		t.truthy(cue.LowRadius < cue.Radius)
		t.truthy(cue.GuideRadius < cue.FarRadius)
		t.truthy(cue.Every >= 0.35)
	end)
	t.test("crate coaching: real unlocked price, exact boundary, restrictions, and new balance", function()
		local cfg = WindConfig :: any
		local crate = cfg.Crates[1]
		local r = cfg.UnlockRebirths
		t.equal(Tutorial.affordableCrate(cfg, r, crate.Price - 1, false, false), nil)
		t.equal(Tutorial.affordableCrate(cfg, r - 1, crate.Price, false, false), nil)
		t.equal(Tutorial.affordableCrate(cfg, r, crate.Price, false, true), nil)
		t.equal(Tutorial.affordableCrate(cfg, r, crate.Price, false, false), crate)
		local snapshot = { Scrap = crate.Price, Legacy = false }
		t.equal(Wind.cratePurchaseCost(cfg, snapshot :: any, crate, 1, r), crate.Price)
		t.equal(Wind.cratePurchaseCost(cfg, snapshot :: any, crate, cfg.BuyMany, r), nil)
		snapshot.Scrap -= 1
		t.equal(Wind.cratePurchaseCost(cfg, snapshot :: any, crate, 1, r), nil)
		t.equal(Tutorial.objectTip(true, false, false, false, false), "scrap")
	end)

	t.test("quests and gear intros require their own events, not opening an unrelated menu or claiming", function()
		t.falsy(Tutorial.introDone("Quests", true, false, false))
		t.falsy(Tutorial.introDone("Quests", false, false, true))
		t.truthy(Tutorial.introDone("Quests", false, true, false))
		t.falsy(Tutorial.introDone("Gears", true, true, false))
		t.truthy(Tutorial.introDone("Gears", false, false, true))
		t.truthy(Tutorial.introDone("Objects", true, false, false))
	end)

	t.test(
		"gear coaching shares the real gear costs and rejects locked, fake, maxed or unaffordable objects",
		function()
			local cfg = WindConfig :: any
			local id = cfg.Objects[1].Id
			local unlock = math.max(cfg.GearsUnlock, cfg.UnlockRebirths)
			local owned = { [id] = { Stars = 1, Pieces = 0 } }
			local cost = Wind.gearCost(cfg, id, 1)
			t.falsy(Tutorial.gearUpgradeReady(cfg, unlock - 1, cost, owned))
			t.falsy(Tutorial.gearUpgradeReady(cfg, unlock, cost, nil))
			t.falsy(Tutorial.gearUpgradeReady(cfg, unlock, cost, {}))
			t.falsy(Tutorial.gearUpgradeReady(cfg, unlock, cost * 10, { Invalid = { Stars = 1 } }))
			t.falsy(Tutorial.gearUpgradeReady(cfg, unlock, cost * 10, { [id] = { Stars = 0.5 } }))
			t.falsy(Tutorial.gearUpgradeReady(cfg, unlock, cost - 1, owned))
			t.truthy(Tutorial.gearUpgradeReady(cfg, unlock, cost, owned))
			local data = { Owned = owned, Gears = cost }
			t.truthy(Wind.forceStar(cfg, data :: any, id))
			t.equal(owned[id].Stars, 2)
			t.equal(data.Gears, 0)
			t.falsy(Tutorial.gearUpgradeReady(cfg, unlock, data.Gears, owned))
			owned[id].Stars = cfg.MaxStars
			t.falsy(Tutorial.gearUpgradeReady(cfg, unlock, cost * 100, owned))
		end
	)
	t.test("skillContact: requires one full second with the same building", function()
		local first, early = Tutorial.skillContact(nil, { 11 }, 100, 1)
		t.falsy(early)
		local overlap, before = Tutorial.skillContact(first, { 12, 11 }, 100.8, 1)
		t.falsy(before)
		local _, ready = Tutorial.skillContact(overlap, { 12, 11 }, 101, 1)
		t.truthy(ready)
		local _, switched = Tutorial.skillContact(overlap, { 12 }, 101, 1)
		t.falsy(switched)
	end)

	t.test("skillContact: leaving and returning resets the contact", function()
		local first = Tutorial.skillContact(nil, { 11 }, 100, 1)
		local cleared = Tutorial.skillContact(first, {}, 100.9, 1)
		local again, early = Tutorial.skillContact(cleared, { 11 }, 101, 1)
		t.falsy(early)
		local _, ready = Tutorial.skillContact(again, { 11 }, 102, 1)
		t.truthy(ready)
	end)

	t.test("stage: destroy -> fill -> evolve", function()
		t.equal(Tutorial.stage(state({}), 3.5), "destroy")
		t.equal(Tutorial.stage(state({ Destroyed = true }), 3.5), "fill")
		t.equal(Tutorial.stage(state({ Xp = 5 }), 3.5), "fill") -- orb também conta
		t.equal(Tutorial.stage(state({ Destroyed = true, CanEvolve = true }), 3.5), "evolve")
	end)

	t.test("stage: quem já fez nunca vê de novo; resumo depois de cada EVOLVE; depois joga em paz", function()
		t.equal(Tutorial.stage(state({ Done = true }), 3.5), "off")
		t.equal(Tutorial.stage(state({ Done = true, CanEvolve = true }), 3.5), "off")
		t.equal(Tutorial.stage(state({ Done = true, Evolved = true, RecapElapsed = 1 }), 3.5), "off")
		t.equal(Tutorial.stage(state({ Level = 2, Evolved = true, RecapElapsed = 1 }), 3.5), "recap")
		t.equal(Tutorial.stage(state({ Level = 2, Evolved = true, RecapElapsed = 3.5 }), 3.5), "play")
		t.equal(Tutorial.stage(state({ Level = 3 }), 3.5), "play") -- voltou no meio do tutorial
		t.equal(Tutorial.stage(state({ Level = 3, CanEvolve = true }), 3.5), "evolve")
	end)

	t.test("doneAtLoad: só acaba no RevealLevel ou rebirth; save antigo sem o campo passa", function()
		local r = TutorialConfig.RevealLevel
		t.falsy(Tutorial.doneAtLoad(false, 1, 0, r))
		t.falsy(Tutorial.doneAtLoad(false, r - 1, 0, r)) -- saiu no meio: continua o tutorial
		t.truthy(Tutorial.doneAtLoad(false, r, 0, r))
		t.truthy(Tutorial.doneAtLoad(false, 1, 1, r))
		t.truthy(Tutorial.doneAtLoad(true, 1, 0, r))
		t.truthy(Tutorial.doneAtLoad(nil, 2, 0, r))
		t.falsy(Tutorial.doneAtLoad(nil, 1, 0, r))
	end)

	t.test("orbTip: perto, 1 vez por tipo, primeiros níveis, fora do destroy/evolve", function()
		t.truthy(Tutorial.orbTip(1, 3, 40, 70, false, "fill"))
		t.truthy(Tutorial.orbTip(2, 3, 40, 70, false, "play"))
		t.falsy(Tutorial.orbTip(1, 3, 80, 70, false, "fill"))
		t.falsy(Tutorial.orbTip(1, 3, nil, 70, false, "fill"))
		t.falsy(Tutorial.orbTip(1, 3, 40, 70, true, "fill"))
		t.falsy(Tutorial.orbTip(4, 3, 40, 70, false, "off"))
		t.falsy(Tutorial.orbTip(1, 3, 40, 70, false, "destroy"))
		t.falsy(Tutorial.orbTip(1, 3, 40, 70, false, "evolve"))
	end)

	t.test("guides: a seta de construção fica na 1ª destruição e até o último nível de dica", function()
		t.truthy(Tutorial.guides("destroy", 1, 3))
		t.truthy(Tutorial.guides("fill", 1, 3))
		t.truthy(Tutorial.guides("play", 3, 3))
		t.falsy(Tutorial.guides("play", 4, 3))
		t.falsy(Tutorial.guides("evolve", 1, 3))
		t.falsy(Tutorial.guides("recap", 2, 3))
		t.falsy(Tutorial.guides("off", 2, 3))
	end)

	t.test("isHouse: casas sim; galpão, casinha de cachorro e farol não", function()
		local no = TutorialConfig.TargetCue.NotHouse
		for _, name in { "House", "BigHouse", "Townhouse", "BeachHouse" } do
			t.truthy(Tutorial.isHouse(name, no))
		end
		for _, name in { "Warehouse", "Doghouse", "Lighthouse", "Gazebo" } do
			t.falsy(Tutorial.isHouse(name, no))
		end
	end)

	t.test("guidePick: colado ganha; senão a 1ª casa; sem casa, o mais perto; vazio = nil", function()
		local function item(house: boolean, dist: number)
			return { House = house, Dist = dist }
		end
		t.equal(Tutorial.guidePick({}, 5), nil)
		t.equal(Tutorial.guidePick({ item(false, 5), item(true, 20) }, 5), 1)
		t.equal(Tutorial.guidePick({ item(false, 6), item(true, 20), item(true, 30) }, 5), 2)
		t.equal(Tutorial.guidePick({ item(false, 6), item(false, 20) }, 5), 1)
	end)

	t.test("orbText: cada tipo de orb diz o efeito com os números do Config", function()
		local want = {
			Common = "XP ORB: FILLS YOUR BAR",
			Rare = "RARE XP ORB: FILLS YOUR BAR",
			Epic = "EPIC XP ORB: FILLS YOUR BAR",
			BuffXp15 = "BOOST ORB: 2x XP FOR 15s",
			BuffXp30x15 = "BOOST ORB: 1.5x XP FOR 30s",
			BuffXp30 = "BOOST ORB: 2x XP FOR 30s",
			BuffBuild30 = "BOOST ORB: 2x BUILDING DAMAGE FOR 60s",
			Storm = "STORM ORB: 2x XP FOR 60s",
			BuffXp3x60 = "BOOST ORB: 3x XP FOR 60s",
		}
		for _, tier in OrbConfig.Tiers do
			t.equal(Tutorial.orbText(tier, 1), want[tier.Name])
		end
		t.equal(Tutorial.orbText(OrbConfig.Tiers[4], 2), "BOOST ORB: 2x XP FOR 30s") -- VIP: buff dura mais
	end)

	t.test(
		"textos do banner: até 32 letras (1 linha no celular); só o de REBIRTH, pós-tutorial, passa disso",
		function()
			for key, text in TutorialConfig.Text do
				t.truthy(#text <= (if key == "RebirthGoal" then 42 else 32))
			end
		end
	)

	t.test("intros: só as do rebirth que acabou de acontecer, na ordem", function()
		local list = { { Rebirth = 1 }, { Rebirth = 1 }, { Rebirth = 2 } }
		t.equal(#Tutorial.intros(list, 0, 0), 0)
		local r1 = Tutorial.intros(list, 0, 1)
		t.equal(#r1, 2)
		t.equal(r1[1], 1)
		t.equal(Tutorial.intros(list, 1, 2)[1], 3)
		t.equal(#Tutorial.intros(list, 2, 2), 0)
	end)

	t.test("focusHole: alvo com escala vira caixa em pixels inteiros, cortada na tela", function()
		local hole = Tutorial.focusHole(1463, 720, 577.25, 105.6, 292.8, 33.75, 10)
		t.equal(hole.X, 567)
		t.equal(hole.Y, 95)
		t.equal(hole.X + hole.W, 881)
		t.equal(hole.Y + hole.H, 150)
		local corner = Tutorial.focusHole(800, 600, -20, -20, 60, 60, 10)
		t.equal(corner.X, 0)
		t.equal(corner.Y, 0)
	end)

	t.test("focusArrow: seta e legenda dentro da tela e fora do buraco", function()
		local f = TutorialConfig.Focus
		local cases = {
			{ 1280, 720, 440, 120, 400, 80 }, -- EVOLVE embaixo da barra
			{ 667, 375, 560, 290, 80, 70 }, -- botão de skill no canto do celular
			{ 667, 375, 10, 20, 90, 330 }, -- painel alto na esquerda
		}
		for _, c in cases do
			local hole = Tutorial.focusHole(c[1], c[2], c[3], c[4], c[5], c[6], f.Pad)
			local ax, ay, _, cx, cy =
				Tutorial.focusArrow(c[1], c[2], hole, f.Arrow * 0.6, f.CaptionW * 0.6, f.CaptionH * 0.6, f.Gap)
			local hr = UiLayout.rect(hole.X, hole.Y, hole.W, hole.H)
			local s, w, h = f.Arrow * 0.6, f.CaptionW * 0.6, f.CaptionH * 0.6
			local arrow = UiLayout.rect(ax - s / 2, ay - s / 2, s, s)
			t.falsy(UiLayout.intersects(arrow, hr, -0.01))
			t.truthy(arrow.X0 >= 0 and arrow.X1 <= c[1] and arrow.Y0 >= 0 and arrow.Y1 <= c[2])
			local cap = UiLayout.rect(cx - w / 2, cy - h / 2, w, h)
			t.truthy(cap.X0 >= 0 and cap.X1 <= c[1] and cap.Y0 >= 0 and cap.Y1 <= c[2])
			t.falsy(UiLayout.intersects(cap, hr, -0.01))
		end
	end)

	t.test("focusArrow: cartão de caixa alinha legenda e seta no PC e no celular", function()
		local cases = {
			{ 1463, 764, 310, 210, 320, 390, 84, 420, 54 },
			{ 705, 338, 80, 115, 300, 145, 46, 231, 30 },
			{ 705, 338, 395, 115, 300, 145, 46, 231, 30 },
		}
		for _, c in cases do
			local hole = Tutorial.focusHole(c[1], c[2], c[3], c[4], c[5], c[6], 4)
			local ax, ay, rot, cx, cy = Tutorial.focusArrow(c[1], c[2], hole, c[7], c[8], c[9], 6, false, true)
			t.equal(ax, cx)
			t.truthy(ax >= hole.X and ax <= hole.X + hole.W)
			t.truthy(if rot == 0 then ay < hole.Y and cy < ay else rot == 180 and ay > hole.Y + hole.H and cy > ay)
			t.truthy(cx - c[8] / 2 >= 0 and cx + c[8] / 2 <= c[1])
		end
	end)

	t.test("focusScroll: centraliza caixa com escala e limita nas pontas", function()
		t.equal(Tutorial.focusScroll(0, 900, 300, 100, 600, 1200), 650)
		t.equal(Tutorial.focusScroll(650, 250, 300, 100, 600, 1200), 650)
		t.equal(Tutorial.focusScroll(0, 100, 300, 100, 600, 1200), 0)
		t.equal(Tutorial.focusScroll(900, 650, 300, 100, 600, 1000), 1000)
		t.equal(Tutorial.focusScroll(0, 200, 300, 100, 600, 0), 0)
	end)

	t.test("focusArrow: beside deixa a seta do lado do botão OK, dentro da tela", function()
		local f = TutorialConfig.Focus
		for _, c in { { 1463, 706, 566, 500, 330, 66 }, { 667, 375, 200, 300, 260, 50 } } do
			local s = f.Arrow * 0.6
			local hole = Tutorial.focusHole(c[1], c[2], c[3], c[4], c[5], c[6], f.Pad)
			local ax, ay = Tutorial.focusArrow(c[1], c[2], hole, s, 10, 10, f.Gap, true)
			t.truthy(ax - s / 2 >= hole.X + hole.W or ax + s / 2 <= hole.X)
			t.truthy(ax + s / 2 <= c[1] and ax - s / 2 >= 0 and ay + s / 2 <= c[2])
		end
	end)

	t.test("dica da skill: 2 linhas com o botão inteiro, dentro de 667x375, e acaba antes do foco expirar", function()
		local f = TutorialConfig.Focus
		local k = f.MinScale
		local w, h = f.CaptionW * k, f.CaptionH * k * (1 + f.CaptionLine)
		local hole = Tutorial.focusHole(667, 375, 560, 290, 80, 70, f.Pad)
		local _, _, _, cx, cy = Tutorial.focusArrow(667, 375, hole, f.Arrow * k, w, h, f.Gap)
		t.truthy(cx - w / 2 >= 0 and cx + w / 2 <= 667 and cy - h / 2 >= 0 and cy + h / 2 <= hole.Y)
		t.truthy(TutorialConfig.SkillHintSeconds < f.Timeout)
	end)

	t.test("spawnSpots: 8 pontos fora da caixa, o mais perto da praça primeiro", function()
		local spots = Tutorial.spawnSpots({ 100, 100, 120, 140 }, 18, 0, 0)
		t.equal(#spots, 8)
		for _, p in spots do
			t.truthy(p[1] <= 82 or p[1] >= 138 or p[2] <= 82 or p[2] >= 158)
		end
		t.equal(spots[1][1], 82)
		t.equal(spots[1][2], 82)
	end)

	t.test("objectTip: real R1 only; no crate hint before affordability or when restricted", function()
		t.equal(Tutorial.objectTip(false, false, false, false, true), nil)
		t.equal(Tutorial.objectTip(true, true, true, false, true), nil)
		t.equal(Tutorial.objectTip(true, false, true, true, false), "equip")
		t.equal(Tutorial.objectTip(true, false, false, true, true), nil)
		t.equal(Tutorial.objectTip(true, false, false, false, false), "scrap")
		t.equal(Tutorial.objectTip(true, false, false, false, true), "crate")
	end)

	t.test(
		"unlocked: nada antes do resumo; Dust Devil só o menu e o SPRINT; OBJECTS e INDEX no nível do presente; o resto no 1º rebirth",
		function()
			local sch = TutorialConfig.Reveal
			local r = TutorialConfig.RevealLevel
			t.equal(#Tutorial.unlocked(sch, -1, 99), 0)
			t.equal(#Tutorial.unlocked(sch, 99, r - 1), 0)
			for _, level in { r, r + 1, WindConfig.Gift.Level, 99 } do
				local open = Tutorial.unlocked(sch, 99, level)
				local gift = level >= WindConfig.Gift.Level
				t.equal(#open, if gift then 4 else 2)
				t.equal(open[3], if gift then "Objects" else nil)
				t.equal(open[4], if gift then "Index" else nil)
				t.equal(open[1], "Menu")
				t.equal(open[2], "Sprint")
			end
			t.equal(#Tutorial.unlocked(sch, 99, math.huge), #sch) -- rebirth: tudo
			t.truthy(TutorialConfig.SkillMaxLevel < WindConfig.Gift.Level) -- skill do tornado ensinada antes dos objetos
		end
	)

	t.test("forward: só o que aproxima do destino conta como caminho", function()
		t.truthy(Tutorial.forward(0, 0, 50, 0, 500, 0))
		t.falsy(Tutorial.forward(0, 0, -50, 0, 500, 0)) -- para trás
		t.falsy(Tutorial.forward(0, 0, 0, 50, 500, 0)) -- de lado
	end)

	t.test("dashes: dentro do retângulo, cantos fechados e sem passar do teto", function()
		local a = TutorialConfig.Area
		for _, rect in { { 0, 0, 20, 30 }, { -900, -800, 900, 800 } } do
			local out = Tutorial.dashes(rect, a.Dash, a.Space, a.Max)
			t.truthy(#out >= 8 and #out <= a.Max + 8)
			for _, d in out do
				local hx = if d.AlongX then d.Length / 2 else 0
				local hz = if d.AlongX then 0 else d.Length / 2
				t.truthy(d.X - hx >= rect[1] - 1e-6 and d.X + hx <= rect[3] + 1e-6)
				t.truthy(d.Z - hz >= rect[2] - 1e-6 and d.Z + hz <= rect[4] + 1e-6)
			end
			t.near(out[1].X - out[1].Length / 2, rect[1])
		end
	end)

	t.test("attackLesson: PULL primeiro, skill só depois dele", function()
		local function lesson(pull, pullStarted, pullDone, skill, skillStarted)
			return Tutorial.attackLesson({
				Pull = pull,
				PullStarted = pullStarted,
				PullDone = pullDone,
				Skill = skill,
				SkillStarted = skillStarted,
			})
		end
		t.equal(lesson(true, false, false, true, false), "pull") -- os dois prontos: PULL ganha
		t.equal(lesson(false, false, false, true, false), nil) -- skill espera o PULL
		t.equal(lesson(false, true, false, true, false), "pull") -- começou: não some se o alvo sair do alcance
		t.equal(lesson(true, true, true, true, false), "skill")
		t.equal(lesson(false, true, true, false, true), "skill")
		t.equal(lesson(false, true, true, false, false), nil)
	end)

	t.test("shouldHint: só parado, nos primeiros níveis, sem menu; no tutorial só no fill", function()
		local c = TutorialConfig
		t.truthy(Tutorial.shouldHint(c.StillSeconds, c.StillSeconds, 2, c.HintMaxLevel, false, "off"))
		t.falsy(Tutorial.shouldHint(c.StillSeconds - 0.1, c.StillSeconds, 2, c.HintMaxLevel, false, "off"))
		t.falsy(Tutorial.shouldHint(20, c.StillSeconds, c.HintMaxLevel + 1, c.HintMaxLevel, false, "off"))
		t.falsy(Tutorial.shouldHint(20, c.StillSeconds, 1, c.HintMaxLevel, true, "off"))
		t.falsy(Tutorial.shouldHint(20, c.StillSeconds, 1, c.HintMaxLevel, false, "destroy"))
		t.falsy(Tutorial.shouldHint(20, c.StillSeconds, 1, c.HintMaxLevel, false, "evolve"))
		t.truthy(Tutorial.shouldHint(20, c.StillSeconds, 2, c.HintMaxLevel, false, "play"))
		t.truthy(Tutorial.shouldHint(20, c.StillSeconds, 1, c.HintMaxLevel, false, "fill"))
	end)

	t.test("moved: ruído pequeno não conta", function()
		t.falsy(Tutorial.moved(0.2, 0.2, 1.5))
		t.truthy(Tutorial.moved(1.5, 0, 1.5))
		t.truthy(Tutorial.moved(-1, -1.2, 1.5))
	end)

	t.test("hintKind: orb perto ganha; senão construção; nada = none", function()
		t.equal(Tutorial.hintKind(30, 40, 0.6), "orb")
		t.equal(Tutorial.hintKind(100, 40, 0.6), "building")
		t.equal(Tutorial.hintKind(nil, 40, 0.6), "building")
		t.equal(Tutorial.hintKind(30, nil, 0.6), "orb")
		t.equal(Tutorial.hintKind(nil, nil, 0.6), "none")
	end)

	t.test("edgeArrow: fica dentro da área e o ângulo aponta para o alvo", function()
		-- alvo à direita, no meio: seta na borda direita, ângulo 90
		local x, y, a = Tutorial.edgeArrow(800, 400, 2000, 200, 30, 180)
		t.equal(x, 770)
		t.truthy(y >= 30 and y <= 180)
		t.truthy(math.abs(a - 90) < 1)
		-- alvo atrás/embaixo: nunca abaixo de maxY
		local _, y2 = Tutorial.edgeArrow(800, 400, 400, 5000, 30, 180)
		t.truthy(y2 <= 180)
		-- alvo dentro da área: seta no próprio ponto
		local x3, y3 = Tutorial.edgeArrow(800, 400, 400, 100, 30, 180)
		t.equal(x3, 400)
		t.equal(y3, 100)
	end)

	t.test("place: banner não cobre analógico nem pulo em 667x375 e 1920x1080", function()
		local b = TutorialConfig.Banner
		for _, v in { { 667, 375, 150 }, { 844, 390, 150 }, { 1920, 1080, 300 } } do
			local touch = v[1] < 1000
			local cx, y, k =
				Tutorial.place(v[1], v[2], v[3], b.W, b.H, b.MaxScale, b.MinScale, b.Gap, b.Pad, nil, touch)
			t.truthy(cx ~= nil)
			t.equal(cx, v[1] / 2)
			local bw, bh = b.W * k, b.H * k
			local r = UiLayout.rect((cx :: number) - bw / 2, y, bw, bh)
			for i, z in UiLayout.touchZones(v[1], v[2], b.Pad) do
				if not touch or i == 2 then -- no centro só o pulo importa (o texto não pega toque)
					t.falsy(UiLayout.intersects(r, z, 0))
				end
			end
			t.truthy(r.X0 >= 0 and r.X1 <= v[1])
			t.truthy(b.TextSize * k >= 12)
		end
	end)

	t.test("place: banner encolhe para não cobrir os botões do HUD em 667x375", function()
		local b = TutorialConfig.Banner
		-- SHOP, SKIP EVOLVE, FREE SKIN e STARTER medidos no emulador (px abaixo da barra do Roblox)
		local boxes = {
			UiLayout.rect(17, 68, 101, 44),
			UiLayout.rect(132, 44, 69, 70),
			UiLayout.rect(504, 6, 73, 73),
			UiLayout.rect(590, 6, 73, 86),
		}
		local cx, y, k = Tutorial.place(667, 317, 6, b.W, b.H, b.MaxScale, b.MinScale, b.Gap, b.Pad, boxes, true)
		t.truthy(cx ~= nil)
		local r = UiLayout.rect((cx :: number) - b.W * k / 2, y, b.W * k, b.H * k)
		for _, box in boxes do
			t.falsy(UiLayout.intersects(r, box, 0))
		end
		t.truthy(b.TextSize * k >= 12)
	end)

	t.test("place: no toque o banner fica no centro, encolhendo; sem lugar no centro = nil", function()
		local b = TutorialConfig.Banner
		local left = { UiLayout.rect(0, 0, 250, 300) } -- caixa que invade o centro
		local cx = Tutorial.place(667, 317, 6, b.W, b.H, b.MaxScale, b.MinScale, b.Gap, b.Pad, left, true)
		t.truthy(cx == nil or cx == 667 / 2)
		t.equal(Tutorial.place(667, 317, 6, b.W, b.H, b.MaxScale, b.MaxScale, b.Gap, b.Pad, left, true), nil)
	end)

	t.test("place: sem lugar = nil", function()
		local cx = Tutorial.place(200, 100, 0, 540, 64, 1, 0.9, 8, 8)
		t.equal(cx, nil)
	end)

	t.test("1º EVOLVE: só no nível 1, sem rebirth e com o tutorial em andamento", function()
		t.truthy(Tutorial.firstEvolve(1, 0, true))
		t.falsy(Tutorial.firstEvolve(2, 0, true))
		t.falsy(Tutorial.firstEvolve(1, 1, true))
		t.falsy(Tutorial.firstEvolve(1, 0, false)) -- pulou o tutorial
	end)
end

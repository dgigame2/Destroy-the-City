-- Resistência das construções: classes ligadas às formas, gigante quase impossível no nível 1, cura e XP.
local Resistance = require("../src/shared/Logic/Resistance")
local CityState = require("../src/shared/Logic/CityState")
local Tornado = require("../src/shared/Logic/Tornado")
local MatchConfig = require("../src/shared/Config/MatchConfig")
local tcfg = require("../src/shared/Config/TornadoConfig")

local cfg = MatchConfig.Resistance

return function(t)
	t.test("uma classe por forma; cada uma mais cara e mais valiosa", function()
		t.equal(#cfg.Classes, #tcfg.Forms)
		for i = 2, #cfg.Classes do
			local a, b = cfg.Classes[i - 1], cfg.Classes[i]
			t.truthy(b.Min > a.Min and b.Hp > a.Hp and b.Xp > a.Xp)
		end
	end)

	-- Classes 1-5: nível em que cada classe cai em ~5 s (fixo na calibragem antiga).
	local CLASS_LEVELS = { 1, 4, 8, 12, 15 }

	t.test("no nível em que a classe abre, a construção básica cai em 4 a 6 s (classes 1 a 5)", function()
		for i, level in CLASS_LEVELS do
			local seconds = cfg.Classes[i].Hp / Tornado.dps(tcfg, level, 0)
			t.truthy(seconds >= 4 and seconds <= 6, `classe {i}: {seconds} s`)
		end
	end)

	-- Classes 6-13 (17/12): contato contínuo na estreia da forma, com o rebirth que o nível exige (teto 14 + 1 por rebirth).
	-- O modelo de referência de cada classe tem o valor da cidade real (Ref); sem escala extra a vida é a da tabela.
	t.test("classes 6 a 13: 6,5 a 9 s de contato na estreia da forma", function()
		for class = 6, 13 do
			local from = tcfg.Forms[class].From
			local rebirths = math.max(from - 14, 0)
			local seconds = cfg.Classes[class].Hp * 1.0 / Tornado.dps(tcfg, from, rebirths)
			t.truthy(seconds >= 6.5 and seconds <= 9.1, `classe {class}: {seconds} s`)
		end
	end)

	t.test("escala por Ref é separada dos limites automáticos (Min crescente, Ref livre)", function()
		for i = 2, #cfg.Classes do
			t.truthy(cfg.Classes[i].Min > cfg.Classes[i - 1].Min)
		end
		-- Twin Towers (classe 10) tem Ref menor que a classe 9, mas o valor 59,3 não escala a vida acima da tabela
		local _, hp = Resistance.stats(cfg, "TwinTowers", "Building", 59.3)
		t.near(hp, cfg.Classes[10].Hp)
		local _, hpTower = Resistance.stats(cfg, "Tower", "Building", 66.2)
		t.truthy(math.abs(hpTower / cfg.Classes[8].Hp - 1) < 0.01)
	end)

	t.test("dano: inteiro até a própria classe, cai por classe acima", function()
		t.equal(Resistance.factor(cfg, 0, 1), 1)
		t.equal(Resistance.factor(cfg, 3, 3), 1)
		t.equal(Resistance.factor(cfg, 2, 8), 1)
		t.near(Resistance.factor(cfg, 4, 3), cfg.PerClass)
		t.near(Resistance.factor(cfg, 7, 1), cfg.PerClass ^ 6)
	end)

	t.test("nível mínimo: carro 2, árvore 3, casa 4; abaixo disso entra só PerClass do dano", function()
		t.equal(Resistance.minLevel(cfg, "Car", "Vehicle"), 2)
		t.equal(Resistance.minLevel(cfg, "Oak", "Tree"), 3)
		for _, house in { "House", "Cottage", "BigHouse", "CornerStore" } do
			t.equal(Resistance.minLevel(cfg, house, "Building"), 4)
		end
		t.equal(Resistance.minLevel(cfg, "Skyscraper", "Building"), 0)
		t.near(Resistance.factor(cfg, 0, 1, 1, 2), cfg.PerClass)
		t.equal(Resistance.factor(cfg, 0, 1, 2, 2), 1)
		t.near(Resistance.factor(cfg, 1, 1, 3, 4), cfg.PerClass)
		t.equal(Resistance.factor(cfg, 1, 1, 4, 4), 1)
	end)

	t.test(
		"nunca compensa: classe acima paga menos da metade por segundo que a sua, até com rajada e skill",
		function()
			for form = 1, #cfg.Classes - 1 do
				local dps = Tornado.dps(tcfg, tcfg.Forms[form].From, 0) * 2.5 -- passivo + rajada + Q
				local function perSecond(class: number): number
					local c = cfg.Classes[class]
					return c.Xp / (c.Hp / (dps * Resistance.factor(cfg, class, form)))
				end
				for class = form + 1, #cfg.Classes do
					t.truthy(perSecond(class) < perSecond(form) * 0.5, `forma {form}, classe {class}`)
					t.truthy(perSecond(class) > 0)
				end
			end
		end
	)

	t.test("arranha-céu no nível 1 leva mais de 10 horas; casa cai em menos de 8 s", function()
		local dps = Tornado.dps(tcfg, 1, 0)
		local class, hp = Resistance.stats(cfg, "Skyscraper", "Building", 239)
		t.equal(class, 12)
		t.truthy(hp / (dps * Resistance.factor(cfg, class, 1)) > 10 * 3600)
		local small, houseHp = Resistance.stats(cfg, "Cottage", "Building", 5.6)
		t.equal(small, 1)
		t.truthy(houseHp / dps < 8)
	end)

	t.test("objeto pequeno: classe 0, XP inteiro de 2 a 8 (nunca parece 0) e cai rápido no nível 1", function()
		for _, case in
			{ { "Bench", "Leisure", 2 }, { "Oak", "Tree", 3 }, { "Car", "Vehicle", 5 }, { "Truck", "Vehicle", 8 } }
		do
			local class, hp, xp = Resistance.stats(cfg, case[1], case[2], 0)
			t.equal(class, 0)
			t.equal(xp, case[3])
			t.truthy(hp / Tornado.dps(tcfg, 1, 0) < 2.5)
		end
	end)

	t.test("modelo com classe fixa e vida limitada dentro da classe", function()
		t.equal(Resistance.classOf(cfg, "TVTower", 19.5), 5)
		t.equal(Resistance.classOf(cfg, "GlassTower", 44.7), 6)
		t.equal(Resistance.classOf(cfg, "Stadium", 560), 13)
		local _, hp = Resistance.stats(cfg, "Mega", "Building", 1e9)
		t.near(hp, cfg.Classes[#cfg.Classes].Hp * cfg.MaxScale)
	end)

	t.test("cura: devolve vida aos poucos, para no máximo e não ressuscita", function()
		local s = CityState.new({ { MaxHp = 100, Value = 1 }, { MaxHp = 100, Value = 1 } })
		CityState.hit(s, 1, 30)
		CityState.takeDirty(s)
		t.falsy(CityState.heal(s, 1, 10))
		t.near(s.Hp[1], 80)
		t.equal(CityState.takeDirty(s)[1], 1) -- os clientes recebem
		t.truthy(CityState.heal(s, 1, 999))
		t.near(s.Hp[1], 100)
		CityState.hit(s, 2, 1000)
		t.truthy(CityState.heal(s, 2, 50))
		t.truthy(s.Dead[2])
	end)
end

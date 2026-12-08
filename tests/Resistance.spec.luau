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

	-- Nível em que cada classe cai em ~5 s. As formas 6-8 abrem mais cedo desde 04/12 (níveis 16-18, rebirths +1 nível),
	-- mas a vida das classes 6-8 segue calibrada para estes níveis: ficam mais lentas até o jogador crescer (bot: xprate).
	local CLASS_LEVELS = { 1, 4, 8, 12, 15, 19, 23, 27, 31, 36, 41, 46, 51, 56 } -- as 9 a 14 (reservadas) só fecham nos níveis 31, 36, 41, 46, 51 e 56, que não existem ainda

	t.test("no nível em que a classe abre, a construção básica cai em 4 a 6 s", function()
		for i, class in cfg.Classes do
			local seconds = class.Hp / Tornado.dps(tcfg, CLASS_LEVELS[i], 0)
			t.truthy(seconds >= 4 and seconds <= 6, `classe {i}: {seconds} s`)
		end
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
		t.equal(class, 7)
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

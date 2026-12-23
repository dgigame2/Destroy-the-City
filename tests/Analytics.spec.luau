-- Métricas: passo do funil só na 1ª vez e soma de ganhos/gastos de uma moeda.
local Analytics = require("../src/shared/Logic/Analytics")
local AnalyticsConfig = require("../src/shared/Config/AnalyticsConfig")

local cfg = AnalyticsConfig :: any

return function(t)
	t.test("funil: cada passo sai uma vez por jogador e nome desconhecido é ignorado", function()
		local done = {}
		local progress, crate = cfg.Funnels[1], cfg.Funnels[3]
		t.equal(Analytics.step(progress, done, "Joined"), 1)
		t.equal(Analytics.step(progress, done, "Joined"), nil)
		t.equal(Analytics.step(progress, done, "Rebirth10"), #progress.Steps)
		t.equal(Analytics.step(progress, done, "FirstCrate"), nil)
		t.equal(Analytics.step(crate, {}, "FirstCrate"), 2)
	end)

	t.test("economia: a 1ª leitura só marca o saldo; subida é ganho, queda é gasto, sempre positivos", function()
		local w = Analytics.wallet()
		Analytics.observe(w, 100)
		local earned0, spent0 = Analytics.take(w)
		t.equal(earned0, 0)
		t.equal(spent0, 0)
		Analytics.observe(w, 130)
		Analytics.observe(w, 80)
		Analytics.observe(w, 85)
		local earned, spent = Analytics.take(w)
		t.equal(earned, 35)
		t.equal(spent, 50)
		t.equal(w.Earned, 0)
		t.equal(w.Last, 85)
	end)

	t.test("newcomer: só save carregado e zerado; veterano, rejoin e save ausente ficam fora do funil", function()
		t.truthy(Analytics.newcomer(false, false, 1, 0, 0))
		t.falsy(Analytics.newcomer(nil, nil, nil, nil, nil))
		t.falsy(Analytics.newcomer(true, false, 1, 0, 0))
		t.falsy(Analytics.newcomer(false, true, 1, 0, 0))
		t.falsy(Analytics.newcomer(false, false, 2, 0, 0))
		t.falsy(Analytics.newcomer(false, false, 1, 5, 0))
		t.falsy(Analytics.newcomer(false, false, 1, 0, 1))
	end)

	t.test("funil de novato: segue a ordem do tutorial", function()
		local funnel, done = cfg.Funnels[2], {}
		t.truthy(funnel.Newcomer)
		for i, name in funnel.Steps do
			t.equal(Analytics.step(funnel, done, name), i)
		end
	end)

	t.test("config: todo passo de nível aponta para um passo do funil", function()
		for _, level in cfg.Levels do
			t.truthy(table.find(cfg.Funnels[1].Steps, level.Step) ~= nil)
		end
	end)
end

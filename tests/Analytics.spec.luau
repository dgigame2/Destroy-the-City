-- Métricas: passo do funil só na 1ª vez e soma de ganhos/gastos de uma moeda.
local Analytics = require("../src/shared/Logic/Analytics")
local AnalyticsConfig = require("../src/shared/Config/AnalyticsConfig")

local cfg = AnalyticsConfig :: any

return function(t)
	t.test("contadores: somam, recusam texto estranho e saem no máximo de `max` por vez", function()
		local bag = {}
		t.truthy(Analytics.count(bag, "Menu", "SHOP"))
		t.truthy(Analytics.count(bag, "Menu", "SHOP"))
		t.truthy(Analytics.count(bag, "Pull", nil))
		t.falsy(Analytics.count(bag, "Menu", "a|b"))
		t.falsy(Analytics.count(bag, 5, "x"))
		t.falsy(Analytics.count(bag, "Menu", string.rep("x", 41)))
		t.equal(#Analytics.drain(bag, 1), 1)
		t.equal(#Analytics.drain(bag, 5), 1)
		t.equal(#Analytics.drain(bag, 5), 0)
	end)

	t.test("funil: cada passo sai uma vez por jogador e nome desconhecido é ignorado", function()
		local done = {}
		local progress, crate = cfg.Funnels[1], cfg.Funnels[3]
		t.equal(Analytics.step(progress, done, "Joined"), 1)
		t.equal(Analytics.step(progress, done, "Joined"), nil)
		t.equal(Analytics.step(progress, done, "Rebirth10"), table.find(progress.Steps, "Rebirth10"))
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

	t.test("config: no máximo 10 funis de 100 passos, sem passo repetido", function()
		t.truthy(#cfg.Funnels <= 10)
		for _, funnel in cfg.Funnels do
			t.truthy(#funnel.Steps <= 100)
			local seen = {}
			for _, name in funnel.Steps do
				t.falsy(seen[name])
				seen[name] = true
			end
		end
	end)

	t.test("Progress: 100 passos, e jogar em ordem nunca volta um passo", function()
		local steps = cfg.Funnels[1].Steps
		t.equal(#steps, 100)
		local last, hit = 0, {}
		for rebirths = 0, 10 do
			for level = 1, 14 + rebirths do
				for _, ratio in { 0, 0.3, 0.6, 0.8, 1 } do
					local top = 0
					for _, name in Analytics.reached(level, ratio, rebirths) do
						local index = table.find(steps, name)
						if index then
							hit[index] = true
							top = math.max(top, index)
						end
					end
					if top > 0 then
						t.truthy(top >= last)
						last = top
					end
				end
			end
		end
		for index = 8, 100 do -- os 7 primeiros vêm de eventos (entrar, andar, destruir)
			t.truthy(hit[index])
		end
	end)
end

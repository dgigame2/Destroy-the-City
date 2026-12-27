-- Métricas: ordem dos passos de cada funil e soma de ganhos/gastos de uma moeda.
local Analytics = require("../src/shared/Logic/Analytics")
local AnalyticsConfig = require("../src/shared/Config/AnalyticsConfig")
local TornadoConfig = require("../src/shared/Config/TornadoConfig")
local WindConfig = require("../src/shared/Config/WindConfig")
local Tornado = require("../src/shared/Logic/Tornado")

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

	local function funnel(name: string)
		for _, item in cfg.Funnels do
			if item.Name == name then
				return item
			end
		end
		error(name)
	end
	local function sent(item, track, name: string, mode: any): string
		return table.concat(Analytics.advance(item, track, name, mode), ",")
	end

	t.test("funil: cada passo sai uma vez, passo pulado sai junto e nome desconhecido é ignorado", function()
		local start, track = funnel("1 Start"), { At = 0, Held = {} }
		t.equal(sent(start, track, "Loading done", "hold"), "") -- antes do save: guarda
		t.equal(sent(start, track, "Joined"), "1,2")
		t.equal(sent(start, track, "Joined"), "")
		t.equal(sent(start, track, "Rewards closed", "next"), "") -- janela fechada antes da hora não conta
		t.equal(sent(start, track, "Level 2"), "3,4")
		t.equal(sent(start, track, "Bought crate"), "")
		t.equal(sent(start, { At = math.huge, Held = {} }, "Rebirth 1"), "") -- veterano fica fora
	end)

	t.test("guia dos OBJECTS: objeto que caiu da cidade não conta como caixa comprada", function()
		local guide, track = funnel("4 Objects guide"), { At = 0, Held = {} }
		t.equal(sent(guide, track, "Rebirth 1"), "1")
		t.equal(sent(guide, track, "Equipped object", "hold"), "")
		t.equal(sent(guide, track, "Opened OBJECTS", "next"), "2")
		t.equal(sent(guide, track, "Closed OBJECTS", "next"), "")
		t.equal(sent(guide, track, "Bought crate"), "3")
		t.equal(sent(guide, track, "Crate animation done", "next"), "4")
		t.equal(sent(guide, track, "Passed crate result", "next"), "5,6") -- o EQUIP guardado sai agora
		t.equal(sent(guide, track, "Closed OBJECTS", "next"), "7")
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

	t.test("config: no máximo 10 funis de 100 passos, sem passo repetido, e todo passo do cliente existe", function()
		local known = {}
		t.truthy(#cfg.Funnels + 1 <= 10) -- + Crates
		for _, item in cfg.Funnels do
			t.truthy(#item.Steps <= 100)
			local seen = {}
			for _, name in item.Steps do
				t.falsy(seen[name])
				seen[name], known[name] = true, true
			end
		end
		for _, name in cfg.ClientSteps do
			t.truthy(known[name])
		end
	end)

	t.test("caixas: cada rebirth de 1 a 10 tem uma, e o id cabe nas 10 sessões do Roblox", function()
		t.equal(#WindConfig.Crates, 10)
		for index, crate in WindConfig.Crates do
			t.equal(crate.Rebirth, index)
		end
	end)

	t.test("níveis: jogar do 1 ao rebirth 10 passa por todos os passos, em ordem e sem buraco", function()
		local tracks, count = {}, {}
		for _, item in cfg.Funnels do
			tracks[item.Name], count[item.Name] = { At = 0, Held = {} }, 0
		end
		local lastLevel, lastRebirths = 1, 0
		for rebirths = 0, 10 do
			local top = Tornado.maxLevel(TornadoConfig :: any, rebirths)
			for level = 1, math.min(top, 24), 3 do -- EVOLVE de 3 níveis por vez
				local to = if level + 3 > math.min(top, 24) then math.min(top, 24) else level
				for _, name in Analytics.climbed(lastLevel, lastRebirths, to, rebirths) do
					for _, item in cfg.Funnels do
						for _, number in Analytics.advance(item, tracks[item.Name], name) do
							count[item.Name] += 1
							t.equal(number, count[item.Name])
						end
					end
				end
				lastLevel, lastRebirths = to, rebirths
			end
		end
		for _, name in { "1 Start", "6 Levels R1 to R6", "9 Levels R6 to R10" } do
			t.equal(count[name], #funnel(name).Steps)
		end
		t.equal(#funnel("6 Levels R1 to R6").Steps + #funnel("9 Levels R6 to R10").Steps, 195)
	end)
end

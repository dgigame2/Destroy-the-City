local FarmSpot = require("../src/shared/Logic/FarmSpot")
local MatchConfig = require("../src/shared/Config/MatchConfig")
local TutorialConfig = require("../src/shared/Config/TutorialConfig")

local R = MatchConfig.Resistance
local S = TutorialConfig.Spawn

-- cidade de teste: { região, classe, quantidade }; cada região fica num x próprio
local function recommend(groups, level, form)
	local infos, placements = {}, {}
	for g, group in groups do
		for i = 1, group[3] do
			table.insert(infos, { Class = group[2], Xp = 10, MinLevel = 0, Category = "Building" })
			table.insert(placements, { Template = "X", X = g * 10000 + i * 100, Z = 0 })
		end
	end
	return FarmSpot.recommend(R, S, TutorialConfig.Farm, infos, placements, function(x)
		return groups[x // 10000][1]
	end, level, form)
end

return function(t)
	t.test("goal: nunca aponta construção caída; todas no chão = nil", function()
		local cell = TutorialConfig.Farm.Cell
		local places = { { X = 1, Z = 1 }, { X = 2, Z = 1 }, { X = cell * 5 + 1, Z = 1 } }
		local ids = { 1, 2, 3 }
		local dead = {}
		t.equal(FarmSpot.goal(TutorialConfig.Farm, ids, places, dead), 1)
		dead[1] = true
		t.equal(FarmSpot.goal(TutorialConfig.Farm, ids, places, dead), 2)
		dead[2] = true
		t.equal(FarmSpot.goal(TutorialConfig.Farm, ids, places, dead), 3)
		dead[3] = true
		t.equal(FarmSpot.goal(TutorialConfig.Farm, ids, places, dead), nil)
	end)

	t.test(
		"quebrável: construção com XP e dano cheio; planta, veículo, forte demais e nível baixo não",
		function()
			local info = { Class = 1, Xp = 20, MinLevel = 1, Category = "Building" }
			t.truthy(FarmSpot.breakable(R, S, info, "X", 1, 1))
			info.MinLevel = 4
			t.falsy(FarmSpot.breakable(R, S, info, "X", 3, 1))
			t.truthy(FarmSpot.breakable(R, S, info, "X", 4, 2))
			info.Class = 3
			t.falsy(FarmSpot.breakable(R, S, info, "X", 4, 2))
			info.Class, info.Xp = 1, 0
			t.falsy(FarmSpot.breakable(R, S, info, "X", 4, 2))
			local prop = { Class = 0, Xp = 5, MinLevel = 0, Category = "Leisure" }
			t.truthy(FarmSpot.breakable(R, S, prop, "Doghouse", 1, 1))
			prop.Category = "Vehicle"
			t.falsy(FarmSpot.breakable(R, S, prop, "Car", 9, 3))
			t.truthy(FarmSpot.breaks(R, prop, 1, 1)) -- cerca, placa...: brilha, mas não vira alvo da seta
			prop.Category = "Stall"
			t.truthy(FarmSpot.breakable(R, S, prop, "FoodCart", 1, 1))
		end
	)

	t.test("local do nível: a região com mais construções do tamanho do jogador", function()
		local groups = { { "Houses", 1, 50 }, { "Towers", 6, 8 }, { "Few", 6, 2 } }
		t.equal((recommend(groups, 4, 2)), "Houses")
		local region, target, ids = recommend(groups, 16, 6) -- casa já é pequena demais para contar
		t.equal(region, "Towers")
		t.equal(#ids, 8)
		t.truthy(target ~= nil and table.find(ids, target) ~= nil)
	end)

	t.test("local do nível: região excluída não conta, empate é fixo e sem alvo dá nil", function()
		t.equal((recommend({ { "Plaza", 1, 50 }, { "A", 1, 3 }, { "B", 1, 3 } }, 4, 2)), "A")
		t.equal((recommend({ { "Plaza", 1, 50 } }, 4, 2)), nil)
		t.equal((recommend({ { "A", 9, 5 } }, 4, 2)), nil)
	end)
end

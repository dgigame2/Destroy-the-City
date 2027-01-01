local ObjectDisplay = require("../src/shared/Logic/ObjectDisplay")
local Wind = require("../src/shared/Logic/Wind")
local Config = require("../src/shared/Config/WindConfig") :: any

local function join(lines): string
	local out = {}
	for i, line in lines do
		out[i] = `{line.Style}:{line.Text}`
	end
	return table.concat(out, " | ")
end

return function(t)
	local function find(id: string): any
		return Wind.find(Config, id)
	end

	t.test("objetos: um tópico por buff, sem recarga nem alvos", function()
		t.equal(join(ObjectDisplay.lines(find("Car"), 5, 20)), "Speed:+14% SPEED | Skill:CAR THROW")
		t.equal(join(ObjectDisplay.lines(find("Car"), 5, 20, " [G]")), "Speed:+14% SPEED | Skill:SKILL [G]: CAR THROW")
		t.equal(join(ObjectDisplay.lines(find("Jet"), 1, 20, " [G]")), "Skill:STRAFING RUN") -- não é do G
		t.equal(join(ObjectDisplay.lines(find("Barrel"), 5, 20)), "Auto:EXPLOSION EVERY 12 DESTROYS")
		t.equal(join(ObjectDisplay.lines(find("BankVault"), 4, 20)), "Scrap:+52 SCRAP/MIN | Skill:VAULT DROP")
		t.equal(join(ObjectDisplay.lines(find("Jet"), 1, 20)), "Skill:STRAFING RUN")
	end)

	t.test("objetos: a próxima estrela mostra só o ganho", function()
		t.equal(join(ObjectDisplay.gains(find("Car"), 4)), "Speed:+2% SPEED | Skill:-11% COOLDOWN")
		t.equal(join(ObjectDisplay.gains(find("BankVault"), 4)), "Scrap:+9% SCRAP | Skill:-9% COOLDOWN")
		t.equal(join(ObjectDisplay.gains(find("Hydrant"), 2)), "Skill:-9% COOLDOWN | Skill:+1 TARGET")
		t.equal(#ObjectDisplay.gains(find("Car"), Config.MaxStars), 0)
	end)

	t.test("objetos: todo buff tem texto e cor", function()
		for _, object in Config.Objects do
			for rank = 1, Config.MaxStars do
				local lines = ObjectDisplay.lines(object, rank, 20)
				t.equal(#lines, #object.Buffs)
				ObjectDisplay.rich(lines) -- quebra se faltar a cor
				local gains = ObjectDisplay.gains(object, rank)
				ObjectDisplay.rich(gains)
				if rank < Config.MaxStars then
					t.truthy(#gains > 0) -- nenhuma estrela paga pode não dar nada
				end
			end
		end
	end)
end

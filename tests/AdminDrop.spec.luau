-- Eventos ADMIN: prêmio por golpe e carga do tubarão.
local AdminDrop = require("../src/shared/Logic/AdminDrop")

local cfg = { DropChance = 0.01, GearChance = 0.1 }

local function fake(value: number): () -> number
	return function()
		return value
	end
end

return function(t)
	t.test("objeto, gears, scrap e xp saem na ordem certa", function()
		t.equal(AdminDrop.reward(fake(0), cfg, false, true, true), "Object")
		t.equal(AdminDrop.reward(fake(0), cfg, true, true, true), "Gears")
		t.equal(AdminDrop.reward(fake(0.5), cfg, false, true, true), "Scrap")
		t.equal(AdminDrop.reward(fake(0.2), cfg, false, false, false), "XpBar")
		t.equal(AdminDrop.reward(fake(0.7), cfg, false, false, false), "XpBuff")
	end)

	t.test("anel é o mesmo para todos: volta e quanto encheu", function()
		local index, fill = AdminDrop.cycle(100, 8, 102)
		t.equal(index, 0)
		t.equal(fill, 0.25)
		index, fill = AdminDrop.cycle(100, 8, 120)
		t.equal(index, 2)
		t.equal(fill, 0.5)
	end)

	t.test("progresso da poça fica entre 0 e 1", function()
		t.equal(AdminDrop.progress(10, 4, 9), 0)
		t.equal(AdminDrop.progress(10, 4, 12), 0.5)
		t.equal(AdminDrop.progress(10, 4, 99), 1)
		t.equal(AdminDrop.progress(10, 0, 10), 1)
	end)
end

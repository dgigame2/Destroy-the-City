-- Reviver por Robux: compra atrasada nunca tira rebirth, nível nem XP.
local Revive = require("../src/shared/Logic/Revive")

return function(t)
	t.test("compra normal: volta o nível e o XP da hora da morte", function()
		local death = { Level = 12, Xp = 500, Rebirths = 3 }
		local back = Revive.restore({ Level = 6, Xp = 0, Rebirths = 3 }, death)
		t.equal(back.Level, 12)
		t.equal(back.Xp, 500)
		t.equal(back.Rebirths, 3)
	end)

	t.test("compra atrasada: já fez rebirth depois de morrer, nada é desfeito", function()
		local current = { Level = 1, Xp = 0, Rebirths = 4 }
		local back = Revive.restore(current, { Level = 20, Xp = 9, Rebirths = 3 })
		t.equal(back.Rebirths, 4)
		t.equal(back.Level, 1)
	end)

	t.test("compra atrasada: já passou do nível/XP da morte, fica o atual", function()
		local back = Revive.restore({ Level = 14, Xp = 0, Rebirths = 2 }, { Level = 12, Xp = 500, Rebirths = 2 })
		t.equal(back.Level, 14)
		back = Revive.restore({ Level = 12, Xp = 700, Rebirths = 2 }, { Level = 12, Xp = 500, Rebirths = 2 })
		t.equal(back.Xp, 700)
	end)
end

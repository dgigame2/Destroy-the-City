-- Revive pago: recibo repetido nunca entrega duas vezes e nunca consome sem registro (com mocks).
local ReviveState = require("../src/server/ReviveState")

return function(t)
	local function setup()
		local calls = 0
		ReviveState.setHandler(function(_player, _death)
			calls += 1
			return "Revived"
		end)
		return function()
			return calls
		end
	end
	local death = { CFrame = nil :: any, Level = 3, Xp = 5, Rebirths = 0 }

	t.test("sem morte registrada: não entrega nada", function()
		local calls = setup()
		local player: any = {}
		t.equal(ReviveState.revive(player), ReviveState.NOTHING)
		t.equal(calls(), 0)
	end)

	t.test("com registro: entrega uma vez; recibo repetido vira NOTHING", function()
		local calls = setup()
		local player: any = {}
		ReviveState.record(player, death)
		t.equal(ReviveState.revive(player), "Revived")
		t.equal(ReviveState.revive(player), ReviveState.NOTHING)
		t.equal(calls(), 1)
	end)

	t.test("handler que falha (save não carregou) devolve vazio e mantém o registro para tentar de novo", function()
		local player: any = {}
		ReviveState.setHandler(function()
			return ""
		end)
		ReviveState.record(player, death)
		t.equal(ReviveState.revive(player), "")
		local calls = setup()
		t.equal(ReviveState.revive(player), "Revived")
		t.equal(calls(), 1)
	end)
end

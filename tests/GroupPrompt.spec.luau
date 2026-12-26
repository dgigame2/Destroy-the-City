-- Pop-up do grupo: só para quem está parado de verdade e não é membro.
local GroupPrompt = require("../src/shared/Logic/GroupPrompt")
local GroupConfig = require("../src/shared/Config/GroupConfig")
local TutorialConfig = require("../src/shared/Config/TutorialConfig")
local Tornado = require("../src/shared/Logic/Tornado")
local TornadoConfig = require("../src/shared/Config/TornadoConfig")

return function(t)
	local idle = GroupConfig.IdleSeconds
	t.test("grupo: aparece só com o jogador parado e sem fazer nada, uma vez", function()
		t.truthy(GroupPrompt.ready(idle, 1, false, idle, idle))
		t.falsy(GroupPrompt.ready(idle, 1, false, idle - 0.1, idle)) -- andou
		t.falsy(GroupPrompt.ready(idle, 1, false, idle, idle - 0.1)) -- apanhou, clicou ou fechou uma janela agora
		t.falsy(GroupPrompt.ready(idle, 1, true, idle, idle))
	end)
	t.test("grupo: nunca para membro nem enquanto a consulta não respondeu", function()
		t.falsy(GroupPrompt.ready(idle, GroupConfig.XpMult, false, idle, idle))
		t.falsy(GroupPrompt.ready(idle, nil, false, idle, idle))
	end)
	t.test("grupo: aparece antes da seta de parado e o bônus multiplica o XP", function()
		t.truthy(idle < TutorialConfig.IdleSeconds)
		t.near(
			Tornado.xpMult(TornadoConfig :: any, 0, 0, GroupConfig.XpMult),
			Tornado.xpMult(TornadoConfig :: any, 0, 0) * 1.5
		)
	end)
end

-- Pop-up do grupo: uma vez, depois do 1º rebirth, só para quem não é membro.
local GroupPrompt = require("../src/shared/Logic/GroupPrompt")
local GroupConfig = require("../src/shared/Config/GroupConfig")

return function(t)
	local wait = GroupConfig.AfterRebirth
	t.test("grupo: aparece depois do 1º rebirth, com a tela livre", function()
		t.truthy(GroupPrompt.ready(wait, false, true, wait))
		t.falsy(GroupPrompt.ready(wait, false, false, wait)) -- sem rebirth agora, ou já viu
		t.falsy(GroupPrompt.ready(wait, false, true, wait - 0.1)) -- apanhou ou fechou uma janela agora
	end)
	t.test("grupo: nunca para membro nem enquanto a consulta não respondeu", function()
		t.falsy(GroupPrompt.ready(wait, true, true, wait))
		t.falsy(GroupPrompt.ready(wait, nil, true, wait))
	end)
end

--!strict
-- Passo a passo depois do 1º rebirth, um botão por vez com FOCO (TutorialFocus): OBJECTS -> CRATES -> comprar ->
-- ver o objeto -> EQUIP -> fechar -> skill do objeto (G) -> (QuestsDelay s jogando) -> QUESTS -> coletar. Cada tela diz o próprio passo: WindClient preenche `objects` PvpClient `skill` e
-- QuestHud `quests`; aqui só se decide qual vem antes e com que verbo (clique, toque ou controle).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local TutorialConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.TutorialConfig)
local PassModal = require(script.Parent.Parent.Ui.PassModal)
local TutorialFocus = require(script.Parent.TutorialFocus)

-- (nome do texto em TutorialConfig.After, botão); nil = nada a ensinar agora
type Step = () -> (string?, GuiObject?, string?) -- 3º: texto pronto (tecla do jogador), no lugar do de After

local RebirthGuide = {
	objects = nil :: Step?,
	skill = nil :: Step?, -- 1ª vez usando a skill do objeto (PvpClient)
	quests = nil :: Step?,
	crateName = nil :: string?,
	active = false, -- a seta está na tela: o tutorial do mundo espera
}

function RebirthGuide.init()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local focus =
		TutorialFocus.new(playerGui, "RebirthGuide", 25, TutorialConfig.After.Timeout, nil, TutorialConfig.After.Again)
	local crateFocus = TutorialFocus.new(playerGui, "NewCrateGuide", 25, TutorialConfig.After.Timeout, true)
	local objectsAt = os.clock() -- último passo de objeto (ou rebirth): as quests esperam a pessoa jogar um pouco
	player:GetAttributeChangedSignal("Rebirths"):Connect(function()
		objectsAt = os.clock()
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			local key: string?, target: GuiObject?, ready: string? = nil, nil, nil
			-- pop-up de compra aberto por cima: o alvo está atrás dele
			if player:GetAttribute("InMatch") == true and player:GetAttribute("Hp") ~= 0 and not PassModal.isOpen() then
				if RebirthGuide.objects then
					key, target = RebirthGuide.objects()
				end
				if key == nil and RebirthGuide.skill then
					key, target, ready = RebirthGuide.skill()
				end
				if key then
					objectsAt = os.clock()
				elseif RebirthGuide.quests and os.clock() - objectsAt >= TutorialConfig.After.QuestsDelay then
					key, target = RebirthGuide.quests()
				end
			end
			local input = UserInputService.PreferredInput
			local verb = if input == Enum.PreferredInput.Touch
				then "TAP"
				elseif input == Enum.PreferredInput.KeyboardAndMouse then "CLICK"
				else "PRESS"
			local text = if ready
				then ready
				elseif key then string.gsub((TutorialConfig.After :: any)[key], "%%s", verb)
				else ""
			if key == "NewCrate" or key == "NewCrateTab" or key == "NewCrateBuy" then
				focus(nil, nil, "")
				RebirthGuide.active = crateFocus(key, target, text) -- pedido: sem o nome da caixa
			else
				crateFocus(nil, nil, "")
				RebirthGuide.active = focus(key, target, text)
			end
		end
	end)
end

return RebirthGuide

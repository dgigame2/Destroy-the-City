--!strict
-- Passo a passo dos sistemas, um botão por vez com FOCO (TutorialFocus). No nível do presente (WindConfig.Gift): caixa de graça -> EQUIP do
-- objeto que saiu -> skill dele (G) (a ordem e o tempo de cada um: Onboarding.first e WindClient). Cada
-- tela diz o próprio passo: WindClient preenche `objects` e PvpClient `skill`; aqui só se decide qual vem antes e com que verbo (clique, toque ou controle).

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
	rebirth = nil :: Step?, -- janela do 1º rebirth aberta: o botão REBIRTH! dela (TornadoClient)
	crateName = nil :: string?,
	strike = nil :: ((string) -> ())?, -- ataca com o objeto que acabou de melhorar (PvpClient)
	active = false, -- a seta está na tela: o tutorial do mundo espera
	lastStep = os.clock(), -- último passo de objeto na tela (RewardsController espera a sequência dos objetos acabar)
}

-- passos que não escurecem a tela
local LIGHT: { [string]: boolean } = {
	ScrapObjects = true,
	NewCrate = true,
	CrateAgain = true,
	NewCrateTab = true,
	NewCrateBuy = true,
	ObjectSkill = true,
	EquipHere = true,
	CloseNew = true,
}

function RebirthGuide.init()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local focus =
		TutorialFocus.new(playerGui, "RebirthGuide", 25, TutorialConfig.After.Timeout, nil, TutorialConfig.After.Again)
	-- sem escurecer: caixa nova, 1ª caixa com Scrap e skill do objeto
	local crateFocus = TutorialFocus.new(
		playerGui,
		"NewCrateGuide",
		25,
		TutorialConfig.After.Timeout,
		true,
		TutorialConfig.After.Again
	)
	player:GetAttributeChangedSignal("ObjectRank"):Connect(function()
		RebirthGuide.lastStep = os.clock() -- objetos abriram: o 1º passo ainda vem
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			local key: string?, target: GuiObject?, ready: string? = nil, nil, nil
			-- pop-up de compra aberto por cima: o alvo está atrás dele
			if player:GetAttribute("InMatch") == true and player:GetAttribute("Hp") ~= 0 and not PassModal.isOpen() then
				if RebirthGuide.rebirth then
					key, target = RebirthGuide.rebirth()
				end
				if key == nil and RebirthGuide.objects then
					key, target = RebirthGuide.objects()
				end
				if key == nil and RebirthGuide.skill then
					key, target, ready = RebirthGuide.skill()
				end
				if key then
					RebirthGuide.lastStep = os.clock()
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
			if key and LIGHT[key] then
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

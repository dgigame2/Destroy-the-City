--!strict
-- Ponto de entrada do cliente do Disaster Evolution (um place só: a cidade).

local Feedback = require(script.Feedback)
local Options = require(script.Options)

local InterfaceController = require(script.Controllers.InterfaceController)
local CameraController = require(script.Controllers.CameraController)
local MovementController = require(script.Controllers.MovementController)

-- chat começa fechado (o jogador abre pelo botão) e o menu do Roblox não oferece "Reset Character";
-- SetCore só existe depois que o CoreGui registra, então tenta de novo
local function setCore(name: string, value: any)
	task.spawn(function()
		local starterGui = game:GetService("StarterGui")
		for _ = 1, 20 do
			if pcall(starterGui.SetCore, starterGui, name, value) then
				return
			end
			task.wait(0.5)
		end
	end)
end
setCore("ChatActive", false)
setCore("ResetButtonCallback", false)

Options.init() -- opções salvas (menu Settings)
Feedback.init()

InterfaceController.init()
CameraController.init()
MovementController.init()

-- a cidade é montada AQUI pela semente; do servidor só chegam dados (ids + vida)
require(script.Track).purchases()
require(script.Track).clicks()
require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").PriceService).start() -- preço da região
require(script.City.CityClient).init()
require(script.City.TornadoClient).init() -- o jogador é o tornado (visual, colisão e barra de XP)
require(script.City.PvpClient).init() -- PULL (clique), Q, vida e escudo (o servidor decide)
require(script.City.PullFx).init() -- animação do PULL: sucção em espiral + onda de choque
require(script.City.TargetBars).init() -- barra de vida do que está apanhando perto de você
require(script.City.TutorialClient).init() -- tutorial (destroy, fill, EVOLVE), esconde UIs avançadas e dica quando parado
require(script.City.AdminFxClient).init() -- shows dos eventos ADMIN (vaca, tubarão, meteoro)
require(script.City.SkillFx).init() -- efeitos das skills (Q) de todos
require(script.City.WindClient).init() -- Objetos no Vento: órbita, efeitos e janela OBJECTS
require(script.City.OrbClient).init() -- orbs de vento em volta de você (o servidor decide coleta e XP)
require(script.City.StormGuide).init() -- Storm Orb: aviso + setas até ela (o servidor decide quando nasce)
require(script.City.TornadoJuice).init() -- som e tremida do seu tornado (quebrar, XP, evoluir, dano)
require(script.City.DeathScreen).init() -- "você estava a X% do próximo nível" e comemoração de quem matou
require(script.Controllers.AmbienceController).init()
require(script.Controllers.MenuController).init() -- botões e janelas SHOP, INDEX e SETTINGS
require(script.Controllers.RewardsController).init() -- botão REWARDS no HUD, janela e aviso do ESC
require(script.City.NameTags).init()
require(script.City.AmbientClient).init() -- vento, fundo da cidade, tornados dos outros, região
require(script.City.SfxEvents).init() -- sons de rajada, empurrão, morte e troca de forma
require(script.Ui.SocialBanner).init() -- "fulano just bought" com botão de comprar
require(script.City.CrowdClient).init() -- pessoas da cidade (só visual; amigos do Roblox ou Bacon Hair)
require(script.City.HorizonClient).init() -- névoa por tier + horizonte falso (mapa vasto)
require(script.City.RegionClient).init() -- detecta troca de região do mapa (só informa; banner é da UI)
require(script.City.KillFeed).init() -- "FULANO destroyed CICLANO" no topo centro
require(script.City.QuestHud).init() -- botão TOP (canto de cima à direita)
require(script.City.RebirthGuide).init() -- depois do 1º rebirth: OBJECTS, caixa e EQUIP com seta
require(script.City.BuffHud).init() -- buffs-orbs ativos (contagem) e oferta de compra
require(script.City.StarterHud).init() -- botão do STARTER PACK (topo esquerdo)
require(script.City.BoostPopup).init() -- oferta redonda do 2x XP 15 min, a cada 3 min de jogo
require(script.City.CrateStrip).init() -- faixa dos últimos objetos ganhos (caixas), acima do SPRINT
require(script.City.SprintTrial).init() -- SPRINT grátis: faixa com CLAIM quando o jogador abre o ESC
require(script.City.SprintButton).init() -- botão SPRINT (liga/desliga ou compra) acima de PULL/SKILL
require(script.City.AutoSkillSwitch).init() -- AUTO SKILL acima do SPRINT
require(script.City.MachineFx).init() -- Máquina Climática da praça: funil, partículas, core e anéis dos canhões

--!strict
-- Ponto de entrada do cliente do Disaster Evolution (um place só: a cidade).

local Feedback = require(script.Feedback)
local Options = require(script.Options)

local InterfaceController = require(script.Controllers.InterfaceController)
local CameraController = require(script.Controllers.CameraController)
local MovementController = require(script.Controllers.MovementController)

Options.init() -- opções salvas (menu Settings)
Feedback.init()

InterfaceController.init()
CameraController.init()
MovementController.init()

-- a cidade é montada AQUI pela semente; do servidor só chegam dados (ids + vida)
require(script.City.CityClient).init()
require(script.City.TornadoClient).init() -- o jogador é o tornado (visual, colisão e barra de XP)
require(script.City.PvpClient).init() -- rajada, Q, vida e escudo (o servidor decide)
require(script.City.TargetBars).init() -- barra de vida do que está apanhando perto de você
require(script.City.FirstGuide).init() -- setas até a 1ª construção (some ao destruir, subir de nível ou em 2 min)
require(script.City.AdminFxClient).init() -- shows dos eventos ADMIN (vaca, tubarão, meteoro)
require(script.City.SkillFx).init() -- efeitos das skills (Q) de todos
require(script.City.WindClient).init() -- Objetos no Vento: órbita, efeitos e janela OBJECTS
require(script.City.TornadoJuice).init() -- som e tremida do seu tornado (quebrar, XP, evoluir, dano)
require(script.City.DeathScreen).init() -- "você estava a X% do próximo nível" e comemoração de quem matou
require(script.Controllers.AmbienceController).init()
require(script.Controllers.MenuController).init() -- botões e janelas SHOP, INDEX e SETTINGS
require(script.City.NameTags).init()

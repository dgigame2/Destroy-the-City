--!strict
-- Ponto de entrada do servidor do Disaster Evolution. Um place só: todo servidor é a cidade.
-- A cidade é só DADO no servidor (Match/CityService); cada cliente monta a própria.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local MovementConfig = require(Shared.Config.MovementConfig)

local StoreService = require(script.StoreService)
local BundleStock = require(script.BundleStock)
local LightingService = require(script.LightingService)
local MatchService = require(script.Match.MatchService)
local TornadoService = require(script.Match.TornadoService)
local PvpService = require(script.Match.PvpService)

Remotes.init()
-- O mapa vai para o cliente JÁ (são valores fixos): se algo abaixo demorar ou quebrar, a tela de carregamento não
-- fica parada em 4% esperando. Escala antes do mapa (o cliente lê a escala quando o mapa chega).
do
	local RunConfig = require(Shared.Config.RunConfig)
	for _, d in require(Shared.Config.DifficultyConfig) do
		if d.Id == RunConfig.City.Difficulty then
			ReplicatedStorage:SetAttribute("MatchScale", d.MapScale)
			ReplicatedStorage:SetAttribute("MatchMap", RunConfig.City.Map)
		end
	end
end
LightingService.apply()
Workspace.Gravity = MovementConfig.Gravity
Players.RespawnTime = MovementConfig.RespawnSeconds

-- Remove o chão padrão do place (o mapa traz o próprio chão).
for _, name in { "Baseplate", "SpawnLocation" } do
	local existing = Workspace:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end
end

-- Animação padrão do Roblox: remove uma cópia antiga vazia do Animate se ela tiver ficado salva no place.
local oldAnimate = StarterPlayer:FindFirstChild("StarterCharacterScripts")
	and StarterPlayer.StarterCharacterScripts:FindFirstChild("Animate")
if oldAnimate then
	oldAnimate:Destroy()
end

StoreService.init()
BundleStock.init()
require(script.LimitedBundlePassService).start()
require(script.PerkService).start() -- compras permanentes, game passes, name tag e opções salvas
require(script.GiftService).start() -- presente para outro jogador (loja toda, menos ADMIN)
require(script.PaidRandom).start() -- política do Roblox para caixa paga (falha = bloqueia)
require(game:GetService("ReplicatedStorage").Shared.PriceService).start() -- preço real do site nos atributos Price_<Key>

MatchService.init()
task.spawn(MatchService.run)
TornadoService.start()
PvpService.start()
require(script.Match.BotService).start() -- bots: completam 3 tornados além do jogador
require(script.FriendBoost).start() -- +10% de XP por amigo no servidor
require(script.GroupBoost).start() -- bônus de XP de quem está no grupo
require(script.Leaderboards).start() -- placas Most Kills / Most Rebirths na SAFE ZONE
require(script.BadgeAwards).start() -- badges do Roblox (BadgeConfig)
require(script.Analytics).start() -- métricas: eventos soltos e economia (AnalyticsService)
require(script.Match.SkillService).start() -- Q: uma skill por forma
require(script.Match.WindService).start() -- Objetos no Vento: drops, Scrap, loja e buffs
require(script.Match.OrbService).start() -- orbs de vento em volta de cada jogador (XP pequeno)
require(script.RetentionService).start() -- presentes por tempo, metas do dia, login visível, fique no jogo, salvar agora
require(script.Match.CrowdAvatars).start() -- avatares (amigos/Bacon Hair) das pessoas da cidade, só pro dono
require(script.Match.DevCommands).start() -- comandos de chat de teste (só Studio ou dono do jogo)

-- Só no Studio: atalhos de teste (não existem no jogo publicado).
if RunService:IsStudio() then
	require(script.Match.DevBench).start() -- benchmark de casters simulados
end

-- XP da vaca/tubarão (eventos ADMIN) para quem ainda não abriu Scrap
do
	local AdminShows = require(script.AdminShows)
	local PlayerData = require(script.PlayerData)
	local OrbService = require(script.Match.OrbService)
	local Retention = require(Shared.Logic.Retention)
	local Tornado = require(Shared.Logic.Tornado)
	local TornadoConfig = require(Shared.Config.TornadoConfig)
	AdminShows.giveXpBar = function(player: Player, share: number): number
		local entry = PlayerData.get(player)
		if entry == nil then
			return 0
		end
		local xp = Retention.xpOf(Tornado.rewardBar(TornadoConfig :: any, entry.Level), share)
		TornadoService.give(player, xp)
		return xp
	end
	AdminShows.giveXpBuff = OrbService.grantReward
end

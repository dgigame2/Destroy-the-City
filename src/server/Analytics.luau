--!strict
-- Envia as métricas ao AnalyticsService (config em Config/AnalyticsConfig, regras em Logic/Analytics).
-- Funil dos primeiros minutos: entrou, 1ª destruição, nível 2, nível 5, 1º rebirth.
-- Economia: Scrap e Gears (ganho = Source "Gameplay", gasto = Sink "Shop") somados e enviados a cada FlushSeconds.
-- shortcut: o saldo vem dos atributos "Scrap"/"Gears" do jogador (publicados pelo PlayerData); só funciona em jogo publicado.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnalyticsConfig = require(Shared.Config.AnalyticsConfig)
local Logic = require(Shared.Logic.Analytics)

local TornadoService = require(script.Parent.Match.TornadoService)

local Analytics = {}

local cfg = AnalyticsConfig
local done: { [Player]: { [string]: boolean } } = {}
local wallets: { [Player]: { [string]: Logic.Wallet } } = {}

local function step(player: Player, name: string)
	local steps = done[player]
	local number = steps and Logic.step(cfg :: any, steps, name)
	if number then
		pcall(function()
			AnalyticsService:LogFunnelStepEvent(player, cfg.Funnel, cfg.FunnelSession, number, name)
		end)
	end
end

local function flush(player: Player)
	for attribute, currency in cfg.Currencies do
		local wallet = wallets[player] and wallets[player][attribute]
		if wallet then
			local earned, spent = Logic.take(wallet)
			local balance = (player:GetAttribute(attribute) :: number?) or 0
			if earned > 0 then
				pcall(function()
					AnalyticsService:LogEconomyEvent(
						player,
						Enum.AnalyticsEconomyFlowType.Source,
						currency,
						earned,
						balance,
						Enum.AnalyticsEconomyTransactionType.Gameplay.Name
					)
				end)
			end
			if spent > 0 then
				pcall(function()
					AnalyticsService:LogEconomyEvent(
						player,
						Enum.AnalyticsEconomyFlowType.Sink,
						currency,
						spent,
						balance,
						Enum.AnalyticsEconomyTransactionType.Shop.Name
					)
				end)
			end
		end
	end
end

local function onPlayer(player: Player)
	done[player] = {}
	wallets[player] = {}
	step(player, "Joined")
	for attribute in cfg.Currencies do
		local wallet = Logic.wallet()
		wallets[player][attribute] = wallet
		wallet.Last = (player:GetAttribute(attribute) :: number?) or 0
		player:GetAttributeChangedSignal(attribute):Connect(function()
			local balance = (player:GetAttribute(attribute) :: number?) or 0
			if player:GetAttribute("InMatch") == true then
				Logic.observe(wallet, balance)
			else
				wallet.Last = balance -- o save carregando não é ganho: só marca o saldo
			end
		end)
	end
	for _, level in cfg.Levels do
		local function check()
			if ((player:GetAttribute(level.Attribute) :: number?) or 0) >= level.Min then
				step(player, level.Step)
			end
		end
		player:GetAttributeChangedSignal(level.Attribute):Connect(check)
		check()
	end
end

function Analytics.start()
	TornadoService.onKill(function(player)
		step(player, "FirstDestroy")
	end)
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		flush(player)
		done[player] = nil
		wallets[player] = nil
	end)
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			flush(player)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(cfg.FlushSeconds)
			for _, player in Players:GetPlayers() do
				flush(player)
			end
		end
	end)
end

return Analytics

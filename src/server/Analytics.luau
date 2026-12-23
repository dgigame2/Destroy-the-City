--!strict
-- Envia as métricas ao AnalyticsService (config em Config/AnalyticsConfig, regras em Logic/Analytics).
-- Funis: do "entrou" ao rebirth 10, 1º rebirth -> 1ª caixa comprada (Scrap só é gasto em caixa) e Newcomer (tutorial,
-- só quem nunca jogou). Eventos soltos do novato: TutorialStep, FirstSkill, HintShown, TutorialRespawn, TutorialLeft.
-- Economia: Scrap e Gears (ganho = Source "Gameplay", gasto = Sink "Shop") somados e enviados a cada FlushSeconds.
-- shortcut: o saldo vem dos atributos "Scrap"/"Gears" do jogador (publicados pelo PlayerData); só funciona em jogo publicado.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnalyticsConfig = require(Shared.Config.AnalyticsConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local Logic = require(Shared.Logic.Analytics)
local Tornado = require(Shared.Logic.Tornado)
local Remotes = require(Shared.Remotes)

local SkillService = require(script.Parent.Match.SkillService)
local TornadoService = require(script.Parent.Match.TornadoService)

local Analytics = {}

local cfg = AnalyticsConfig
local done: { [Player]: { [string]: { [string]: boolean } } } = {} -- jogador -> funil -> passos já enviados
local wallets: { [Player]: { [string]: Logic.Wallet } } = {}

type Newcomer = { At: number, Device: string, Last: string, Sent: { [string]: boolean } }
local newcomers: { [Player]: Newcomer } = {}
local DEVICES = { Touch = true, Gamepad = true, KeyboardAndMouse = true }

-- Evento solto do novato: valor = segundos desde a entrada; campos = passo, aparelho e versão do tutorial.
local function custom(player: Player, event: string, stepName: string)
	local who = newcomers[player]
	if who then
		pcall(function()
			AnalyticsService:LogCustomEvent(player, event, math.floor(os.clock() - who.At + 0.5), {
				[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = stepName,
				[Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = who.Device,
				[Enum.AnalyticsCustomFieldKeys.CustomField03.Name] = `v{TutorialConfig.Version}`,
			})
		end)
	end
end

local function customOnce(player: Player, event: string)
	local who = newcomers[player]
	if who and not who.Sent[event] then
		who.Sent[event] = true
		custom(player, event, who.Last)
	end
end

local function step(player: Player, name: string)
	local funnels = done[player]
	if funnels == nil then
		return
	end
	for _, funnel in cfg.Funnels do
		local seen = funnels[funnel.Name] -- nil: funil de novato e este não é
		local number = if seen then Logic.step(funnel :: any, seen, name) else nil
		if number then
			if (funnel :: any).Newcomer then
				newcomers[player].Last = name
				custom(player, "TutorialStep", name)
			end
			pcall(function()
				AnalyticsService:LogFunnelStepEvent(player, funnel.Name, cfg.FunnelSession, number, name)
			end)
		end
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

-- Save carregado e zerado = novato: liga o funil dele. O PlayerData publica TutorialFirstDestroy por último.
local function watchNewcomer(player: Player, joinedAt: number)
	if
		newcomers[player]
		or not Logic.newcomer(
			player:GetAttribute("TutorialDone") :: boolean?,
			player:GetAttribute("TutorialFirstDestroy") :: boolean?,
			player:GetAttribute("TornadoLevel") :: number?,
			player:GetAttribute("TornadoXp") :: number?,
			player:GetAttribute("Rebirths") :: number?
		)
	then
		return
	end
	newcomers[player] = { At = joinedAt, Device = "Unknown", Last = "", Sent = {} }
	for _, funnel in cfg.Funnels do
		if (funnel :: any).Newcomer then
			done[player][funnel.Name] = {}
		end
	end
	step(player, "SaveLoaded")
	if player.Character then
		step(player, "Spawned")
	end
	player.CharacterAdded:Connect(function()
		step(player, "Spawned")
		if newcomers[player].Sent.Ready and player:GetAttribute("TutorialDone") ~= true then
			customOnce(player, "TutorialRespawn")
		end
	end)
	player:GetAttributeChangedSignal("SessionDamaged"):Connect(function()
		step(player, "FirstDamage")
	end)
	player:GetAttributeChangedSignal("TornadoXp"):Connect(function()
		local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
		local xp = (player:GetAttribute("TornadoXp") :: number?) or 0
		if level == 1 and Tornado.canEvolve(TornadoConfig :: any, level, xp, 0) then
			step(player, "BarFull")
		end
	end)
end

-- Tela de carregamento saiu (o cliente avisa uma vez): espera ele andar.
local function onReady(player: Player, device: any)
	local who = newcomers[player]
	if who == nil or who.Sent.Ready then
		return
	end
	who.Sent.Ready = true
	who.Device = if type(device) == "string" and DEVICES[device] then device else "Unknown"
	step(player, "GameplayReady")
	local from: Vector3? = nil
	while newcomers[player] do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local start = from or root.Position
			from = start
			if ((root.Position - start) * Vector3.new(1, 0, 1)).Magnitude >= cfg.MoveStuds then
				step(player, "FirstMove")
				return
			end
		end
		task.wait(0.25)
	end
end

local function onPlayer(player: Player)
	local joinedAt = os.clock()
	done[player] = {}
	for _, funnel in cfg.Funnels do
		if not (funnel :: any).Newcomer then
			done[player][funnel.Name] = {}
		end
	end
	player:GetAttributeChangedSignal("TutorialFirstDestroy"):Connect(function()
		watchNewcomer(player, joinedAt)
	end)
	watchNewcomer(player, joinedAt)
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
				if attribute == "Scrap" and wallet.Spent > 0 then
					step(player, "FirstCrate")
				end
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
	SkillService.onUse(function(player)
		customOnce(player, "FirstSkill")
	end)
	Remotes.event(Remotes.Names.Events.Loaded).OnServerEvent:Connect(onReady)
	Remotes.event(Remotes.Names.Events.TutorialHint).OnServerEvent:Connect(function(player)
		customOnce(player, "HintShown")
	end)
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		flush(player)
		if player:GetAttribute("TutorialDone") ~= true then
			customOnce(player, "TutorialLeft")
		end
		newcomers[player] = nil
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

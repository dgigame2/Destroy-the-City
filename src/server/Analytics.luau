--!strict
-- Envia as métricas ao AnalyticsService (config em Config/AnalyticsConfig, regras em Logic/Analytics).
-- Sem funis (removidos em 27/12/2026 para reestruturar). Eventos soltos do novato: TutorialStep, FirstSkill, HintShown, TutorialRespawn, TutorialLeft.
-- Economia: Scrap e Gears (ganho = Source "Gameplay", gasto = Sink "Shop") somados e enviados a cada FlushSeconds.
-- shortcut: o saldo vem dos atributos "Scrap"/"Gears" do jogador (publicados pelo PlayerData); só funciona em jogo publicado.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnalyticsConfig = require(Shared.Config.AnalyticsConfig)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local Logic = require(Shared.Logic.Analytics)
local RateLimit = require(Shared.Logic.RateLimit)
local Remotes = require(Shared.Remotes)

local OrbService = require(script.Parent.Match.OrbService)
local RetentionService = require(script.Parent.RetentionService)
local PvpService = require(script.Parent.Match.PvpService)
local CityService = require(script.Parent.Match.CityService)
local SkillService = require(script.Parent.Match.SkillService)
local TornadoService = require(script.Parent.Match.TornadoService)

local Analytics = {}

local cfg = AnalyticsConfig
local wallets: { [Player]: { [string]: Logic.Wallet } } = {}

type Newcomer = { At: number, Device: string, Last: string, Sent: { [string]: boolean } }
local newcomers: { [Player]: Newcomer } = {}
local DEVICES = { Touch = true, Gamepad = true, KeyboardAndMouse = true }

local bags: { [Player]: Logic.Bag } = {}
local rates: { [Player]: RateLimit.Bucket } = {}

local firsts: { [Player]: { [string]: boolean } } = {} -- "First" já enviados
local joined: { [Player]: number } = {}
local devices: { [Player]: string } = {}
local queue: { { Player: Player, Key: string, At: number } } = {}

-- 1ª vez de uma ação na sessão: entra na fila do evento "First".
local function first(player: Player, name: string, detail: string?)
	local mine = firsts[player]
	local key = if detail and detail ~= "" then `{name} {detail}` else name
	if mine and not mine[key] then
		mine[key] = true
		table.insert(queue, { Player = player, Key = key, At = math.floor(os.clock() - joined[player] + 0.5) })
	end
end

local function sendFirst(item: { Player: Player, Key: string, At: number })
	pcall(function()
		AnalyticsService:LogCustomEvent(item.Player, "First", item.At, {
			[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = item.Key,
			[Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = if newcomers[item.Player] then "new" else "returning",
			[Enum.AnalyticsCustomFieldKeys.CustomField03.Name] = devices[item.Player] or "Unknown",
		})
	end)
end

-- Conta uma ação (soma para o evento e "First").
function Analytics.count(player: Player, name: string, detail: string?): boolean
	local bag = bags[player]
	if bag == nil or not Logic.count(bag, name, detail) then
		return false
	end
	first(player, name, detail)
	return true
end

local function flushCounts(player: Player, max: number)
	for _, item in Logic.drain(bags[player] or {}, max) do
		pcall(function()
			AnalyticsService:LogCustomEvent(player, item.Name, item.Count, {
				[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = item.Detail,
			})
		end)
	end
end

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

-- Passo do novato: evento TutorialStep, uma vez.
local function note(player: Player, name: string)
	local who = newcomers[player]
	if who and not who.Sent[name] then
		who.Sent[name] = true
		who.Last = name
		custom(player, "TutorialStep", name)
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

-- Save carregado e zerado = novato: liga os eventos dele. O PlayerData publica TutorialFirstDestroy por último.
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
	note(player, "SaveLoaded")
	if player.Character then
		note(player, "Spawned")
	end
	player.CharacterAdded:Connect(function()
		note(player, "Spawned")
		if newcomers[player].Sent.Ready and player:GetAttribute("TutorialDone") ~= true then
			customOnce(player, "TutorialRespawn")
		end
	end)
	player:GetAttributeChangedSignal("SessionDamaged"):Connect(function()
		note(player, "FirstDamage")
	end)
end

-- Tela de carregamento saiu (o cliente avisa uma vez): espera ele andar.
local function onReady(player: Player, device: any)
	devices[player] = if type(device) == "string" and DEVICES[device] then device else "Unknown"
	local who = newcomers[player]
	if who == nil or who.Sent.Ready then
		return
	end
	who.Sent.Ready = true
	who.Device = devices[player]
	note(player, "GameplayReady")
	local from: Vector3? = nil
	while newcomers[player] do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local start = from or root.Position
			from = start
			if ((root.Position - start) * Vector3.new(1, 0, 1)).Magnitude >= cfg.MoveStuds then
				note(player, "FirstMove")
				return
			end
		end
		task.wait(0.25)
	end
end

local function onPlayer(player: Player)
	local joinedAt = os.clock()
	player:GetAttributeChangedSignal("TutorialFirstDestroy"):Connect(function()
		watchNewcomer(player, joinedAt)
	end)
	watchNewcomer(player, joinedAt)
	wallets[player] = {}
	bags[player] = {}
	rates[player] = RateLimit.new(cfg.ClientRate, cfg.ClientBurst, os.clock())
	firsts[player], joined[player] = {}, joinedAt
	for _, attribute in cfg.Firsts do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			if player:GetAttribute("InMatch") == true then
				first(player, "Attribute", attribute)
			end
		end)
	end
	local spawns = 0
	player.CharacterAdded:Connect(function()
		spawns += 1
		if spawns > 1 then
			Analytics.count(player, "Respawn")
		end
	end)
	for _, minutes in cfg.PlayMinutes do
		task.delay(minutes * 60, function()
			first(player, "Minute", tostring(minutes))
		end)
	end
	local function watch(attribute: string, event: string)
		local last = (player:GetAttribute(attribute) :: number?) or 0
		player:GetAttributeChangedSignal(attribute):Connect(function()
			local value = (player:GetAttribute(attribute) :: number?) or 0
			if value > last and player:GetAttribute("InMatch") == true then
				Analytics.count(player, event, tostring(value))
			end
			last = value
		end)
	end
	watch("TornadoLevel", "LevelUp")
	watch("Rebirths", "Rebirth")
	watch("SessionKills", "Kill")
	for attribute in cfg.Currencies do
		local wallet = Logic.wallet()
		wallets[player][attribute] = wallet
		wallet.Last = (player:GetAttribute(attribute) :: number?) or 0
		player:GetAttributeChangedSignal(attribute):Connect(function()
			local balance = (player:GetAttribute(attribute) :: number?) or 0
			if player:GetAttribute("InMatch") == true then
				Logic.observe(wallet, balance)
				if attribute == "Gears" and wallet.Spent > 0 then
					first(player, "FirstUpgrade") -- 1ª Gear gasta
				end
			else
				wallet.Last = balance -- o save carregando não é ganho: só marca o saldo
			end
		end)
	end
end

function Analytics.start()
	TornadoService.onKill(function(player, id)
		Analytics.count(player, "Destroy")
		local template = CityService.templateOf(id)
		if template then
			first(player, "Destroy", template)
		end
	end)
	RetentionService.onClaim(function(player, name)
		first(player, name)
	end)
	SkillService.onUse(function(player)
		customOnce(player, "FirstSkill")
		Analytics.count(player, "Skill")
	end)
	PvpService.onPull(function(player)
		Analytics.count(player, "Pull")
	end)
	OrbService.onTake(function(player)
		Analytics.count(player, "Orb")
	end)
	for _, name in { "Burst", "SaveSettings", "Sprint", "OrbDecline" } do
		Remotes.event((Remotes.Names.Events :: any)[name]).OnServerEvent:Connect(function(player)
			first(player, name)
		end)
	end
	Remotes.event(Remotes.Names.Events.Track).OnServerEvent:Connect(function(player, name: unknown, detail: unknown)
		local bucket = rates[player]
		if bucket == nil or not RateLimit.take(bucket, os.clock()) then
			return
		end
		if (cfg.ClientEvents :: any)[name] then
			Analytics.count(player, name :: any, detail :: any)
		end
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
		flushCounts(player, cfg.CountMax)
		if player:GetAttribute("TutorialDone") ~= true then
			customOnce(player, "TutorialLeft")
		end
		newcomers[player] = nil
		wallets[player] = nil
		-- o que ainda está na fila sai agora (o jogador está indo embora)
		for i = #queue, 1, -1 do
			if queue[i].Player == player then
				sendFirst(table.remove(queue, i) :: any)
			end
		end
		bags[player] = nil
		rates[player] = nil
		firsts[player], joined[player], devices[player] = nil, nil, nil
	end)
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			flush(player)
			flushCounts(player, cfg.CountMax)
		end
	end)
	task.spawn(function()
		local credit = 0
		while true do
			task.wait(1)
			local rate = (cfg.FirstPerMinute + cfg.FirstPerPlayer * #Players:GetPlayers()) / 60
			credit = math.min(credit + rate, 10)
			while credit >= 1 and #queue > 0 do
				credit -= 1
				sendFirst(table.remove(queue, 1) :: any)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(cfg.CountSeconds)
			for _, player in Players:GetPlayers() do
				flushCounts(player, cfg.CountMax)
			end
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

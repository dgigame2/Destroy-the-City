--!strict
-- Envia as métricas ao AnalyticsService (config em Config/AnalyticsConfig, regras em Logic/Analytics).
-- Funis numerados na ordem dos acontecimentos (AnalyticsConfig). Eventos soltos do novato: TutorialStep, FirstSkill, HintShown, TutorialRespawn, TutorialLeft.
-- Economia: Scrap e Gears (ganho = Source "Gameplay", gasto = Sink "Shop") somados e enviados a cada FlushSeconds.
-- shortcut: o saldo vem dos atributos "Scrap"/"Gears" do jogador (publicados pelo PlayerData); só funciona em jogo publicado.

local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnalyticsConfig = require(Shared.Config.AnalyticsConfig)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local WindConfig = require(Shared.Config.WindConfig)
local Logic = require(Shared.Logic.Analytics)
local RateLimit = require(Shared.Logic.RateLimit)
local Remotes = require(Shared.Remotes)

local OrbService = require(script.Parent.Match.OrbService)
local RetentionService = require(script.Parent.RetentionService)
local PvpService = require(script.Parent.Match.PvpService)
local CityService = require(script.Parent.Match.CityService)
local SkillService = require(script.Parent.Match.SkillService)
local TornadoService = require(script.Parent.Match.TornadoService)
local WindService = require(script.Parent.Match.WindService)

local Analytics = {}

local cfg = AnalyticsConfig
local tracks: { [Player]: { [string]: Logic.Track } } = {} -- jogador -> funil -> onde ele está
local climbs: { [Player]: { Level: number, Rebirths: number } } = {} -- última leitura; nil = save ainda não chegou
local cratesSent: { [Player]: { [string]: boolean } } = {}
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

-- Passo do novato que não é de funil: só o evento TutorialStep, uma vez.
local function note(player: Player, name: string)
	local who = newcomers[player]
	if who and not who.Sent[name] then
		who.Sent[name] = true
		who.Last = name
		custom(player, "TutorialStep", name)
	end
end

-- Cumpre `name` em um funil (Logic.advance explica o `mode`).
local function stepIn(player: Player, funnel: Logic.Config & { Name: string }, name: string, mode: ("next" | "hold")?)
	local mine = tracks[player]
	if mine == nil then
		return
	end
	for _, number in Logic.advance(funnel, mine[funnel.Name], name, mode) do
		local stepName = funnel.Steps[number]
		if funnel.Name == "1 Start" then
			note(player, stepName)
		end
		pcall(function()
			AnalyticsService:LogFunnelStepEvent(player, funnel.Name, cfg.FunnelSession, number, stepName)
		end)
	end
end

-- O mesmo em todo funil que tem o passo.
local function step(player: Player, name: string, mode: ("next" | "hold")?)
	for _, funnel in cfg.Funnels do
		stepIn(player, funnel :: any, name, mode)
	end
end

-- Caixa de cada rebirth: cada caixa é uma volta do funil (o id é a sessão); o Custom Field 1 separa no painel.
local function crateStep(player: Player, crate: { Id: string, Rebirth: number }, number: number)
	local sent = cratesSent[player]
	local key = crate.Id .. number
	if sent == nil or sent[key] then
		return
	end
	sent[key] = true
	pcall(function()
		AnalyticsService:LogFunnelStepEvent(player, cfg.Crates.Name, crate.Id, number, cfg.Crates.Steps[number], {
			[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = `R{crate.Rebirth} {crate.Id}`,
		})
	end)
end

-- Rebirths `from`..`to` liberaram caixas. Quem não pode abrir caixa (regra do Roblox) não entra na conta.
local function cratesUnlocked(player: Player, from: number, to: number, bought: { [string]: boolean })
	if player:GetAttribute("CratesBlocked") == true then
		if tracks[player] then
			tracks[player]["4 Objects guide"].At = math.huge
		end
		return
	end
	for _, crate in WindConfig.Crates do
		if crate.Rebirth >= from and crate.Rebirth <= to and bought[crate.Id] == nil then
			crateStep(player, crate, 1)
		end
	end
end

-- Nível ou rebirth mudou.
local function climb(player: Player)
	local last = climbs[player]
	if last == nil then
		return
	end
	local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
	local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
	local names = Logic.climbed(last.Level, last.Rebirths, level, rebirths)
	if rebirths > last.Rebirths then
		cratesUnlocked(player, last.Rebirths + 1, rebirths, {})
	end
	climbs[player] = { Level = level, Rebirths = rebirths }
	for _, name in names do
		step(player, name)
	end
end

-- O save chegou: põe o jogador no ponto certo de cada funil. O que ele já tinha feito antes não é enviado de novo.
local function resume(player: Player)
	local mine = tracks[player]
	if mine == nil or climbs[player] or player:GetAttribute("Settings") == nil then
		return -- "Settings" é o último atributo que o PlayerData publica
	end
	local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
	local rebirths = (player:GetAttribute("Rebirths") :: number?) or 0
	climbs[player] = { Level = level, Rebirths = rebirths }
	local ok, wind = pcall(function()
		return HttpService:JSONDecode((player:GetAttribute("Wind") :: string?) or "{}")
	end)
	local bought = (ok and wind.PurchasedCrates or {}) :: { [string]: boolean }
	local onboarding = (ok and wind.Onboarding or {}) :: { [string]: boolean }
	local function put(funnelName: string, stepName: string?)
		for _, funnel in cfg.Funnels do
			if funnel.Name == funnelName then
				mine[funnelName].At = if stepName then table.find(funnel.Steps, stepName) or math.huge else math.huge
			end
		end
	end

	if rebirths > 0 then
		put("1 Start") -- já passou de tudo: fora do funil, senão contaria como novato que foi até o fim
	elseif level > 1 then
		put("1 Start", Logic.levelName(level, 0))
	elseif player:GetAttribute("TutorialFirstDestroy") == true then
		put("1 Start", "First building")
	else
		step(player, "Joined")
	end
	if rebirths == 0 then
		return
	end
	if onboarding.EquippedObject then
		put("4 Objects guide")
	elseif next(bought) ~= nil then
		put("4 Objects guide", "Bought crate")
	end
	if onboarding.GearUpgrade then
		put("7 Gears guide")
	end
	cratesUnlocked(player, rebirths, rebirths, bought)
	step(player, "Rebirth 1")
	if rebirths >= 2 then
		step(player, "Rebirth 2")
	end
	-- nível de agora: os de trás o próprio Roblox marca
	local now = Logic.levelName(level, rebirths)
	for _, funnel in cfg.Funnels do
		local index = table.find(funnel.Steps, now)
		if index then
			mine[funnel.Name].At = index - 1
			stepIn(player, funnel :: any, now)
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
	step(player, "Loading done", "hold") -- pode chegar antes do save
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
	tracks[player], cratesSent[player] = {}, {}
	for _, funnel in cfg.Funnels do
		tracks[player][funnel.Name] = { At = 0, Held = {} }
	end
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
	for _, attribute in { "TornadoLevel", "Rebirths" } do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			climb(player)
		end)
	end
	player:GetAttributeChangedSignal("Settings"):Connect(function()
		resume(player)
	end)
	resume(player)
end

function Analytics.start()
	TornadoService.onKill(function(player, id)
		step(player, "First building")
		Analytics.count(player, "Destroy")
		local template = CityService.templateOf(id)
		if template then
			first(player, "Destroy", template)
		end
	end)
	RetentionService.onClaim(function(player, name)
		first(player, name)
		if name == "ClaimQuest" then
			step(player, "Quest collected")
		end
	end)
	WindService.onAct(function(player, action, id)
		if action == "Crate" then
			step(player, "Bought crate")
			for _, crate in WindConfig.Crates do
				if crate.Id == id then
					crateStep(player, crate, 2)
				end
			end
		elseif action == "Upgrade" then
			step(player, "Upgraded object")
		elseif action == "Equip" then
			-- objeto que caiu da cidade também equipa: sem caixa comprada, espera ela para contar
			local guide = tracks[player] and tracks[player]["4 Objects guide"]
			step(player, "Equipped object", if guide and guide.At >= 3 then nil else "hold")
		end
	end)
	SkillService.onUse(function(player)
		customOnce(player, "FirstSkill")
		step(player, "SKILL used", "next")
		Analytics.count(player, "Skill")
	end)
	PvpService.onPull(function(player)
		step(player, "PULL used", "next")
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
		if name == "Guide" then -- passo que só o cliente vê: vale só na hora certa
			if table.find(cfg.ClientSteps :: { any }, detail) then
				step(player, detail :: any, "next")
			end
			return
		end
		if not (cfg.ClientEvents :: any)[name] or not Analytics.count(player, name :: any, detail :: any) then
			return
		end
		if name == "Menu" and detail == "OBJECTS" then
			step(player, "Opened OBJECTS", "next")
		end
		if name ~= "Click" then
			step(player, "Looked")
		end
		if name == "Prompt" then
			step(player, "Prompted")
			if type(detail) == "string" and string.sub(detail, -3) == " ok" then
				step(player, "Bought")
			end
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
		if climbs[player] == nil then
			step(player, "Joined") -- saiu antes de o save chegar: também entrou no jogo
		end
		flush(player)
		flushCounts(player, cfg.CountMax)
		if player:GetAttribute("TutorialDone") ~= true then
			customOnce(player, "TutorialLeft")
		end
		newcomers[player] = nil
		tracks[player], climbs[player], cratesSent[player] = nil, nil, nil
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

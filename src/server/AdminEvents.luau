--!strict
-- Eventos "ADMIN ABUSE" comprados com Robux (aba ADMIN do Shop): valem para o servidor inteiro por alguns minutos.
-- Prontos: XP e Scrap (multiplicador) e os shows COW, SHARK, METEOR e PARTY (Kind em MonetizationConfig.Admin); sem Kind = SOON.
-- shortcut: o evento vale só neste servidor e some se ele fechar; comprar de novo o mesmo tipo soma o tempo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local WindConfig = require(Shared.Config.WindConfig)
local Wind = require(Shared.Logic.Wind)
local Remotes = require(Shared.Remotes)

local AdminShows = require(script.Parent.AdminShows)
local PlayerData = require(script.Parent.PlayerData)

local AdminEvents = {}

type Run = { Until: number, Mult: number, Def: any, Rolled: { [number]: boolean } }
local active: { [string]: Run } = {}
local rng = Random.new()
local ROLL_WAIT = 30 -- s esperando o save de quem acabou de entrar carregar
local ICONS: { [string]: string } = { Shark = "🦈", Cow = "🐮" }

local function now(): number
	return os.time()
end

-- Multiplicador em vigor para "Xp" ou "Scrap" (1 = nenhum evento).
function AdminEvents.mult(kind: string): number
	local event = active[kind]
	if event and event.Until > now() then
		return event.Mult
	end
	return 1
end

-- Uma tentativa de sortear os objetos do evento (def.Gives, chance def.ObjectChance) para o jogador. Vale uma vez por
-- jogador (UserId) por execução do evento: sair e entrar não rola de novo. Devolve false se o save ainda não carregou.
local function rollObjects(player: Player, run: Run): boolean
	local w = PlayerData.wind(player)
	if w == nil then
		return false
	end
	if run.Rolled[player.UserId] then
		return true
	end
	run.Rolled[player.UserId] = true
	local won: { string } = {}
	local icon = ""
	for _, id in run.Def.Gives do
		local object = Wind.find(WindConfig :: any, id)
		if object and Wind.eventRoll(rng, run.Def.ObjectChance, w.Owned[id] ~= nil) then
			Wind.addCopy(WindConfig :: any, w, id)
			table.insert(won, string.upper(object.Name))
			icon = ICONS[id] or icon
		end
	end
	if #won > 0 then
		PlayerData.publishWind(player)
		task.spawn(PlayerData.save, player) -- item permanente: salva já
		Remotes.event(Remotes.Names.Events.RewardGranted)
			:FireClient(player, `You got {table.concat(won, " and ")}!`, icon)
	else
		Remotes.event(Remotes.Names.Events.Notice):FireClient(player, "Better luck next time")
	end
	return true
end

local function tryRoll(player: Player, run: Run)
	for _ = 1, ROLL_WAIT do
		if player.Parent == nil or run.Until <= now() or rollObjects(player, run) then
			return
		end
		task.wait(1)
	end
end

-- quem entra durante o evento também tenta (uma vez)
Players.PlayerAdded:Connect(function(player)
	for _, run in active do
		if run.Def.Gives ~= nil and run.Until > now() then
			task.spawn(tryRoll, player, run)
		end
	end
end)

-- Liga o evento `key`. Devolve o texto do prêmio ("" se a chave não é um evento pronto).
function AdminEvents.start(player: Player, key: string): string
	for _, def in MonetizationConfig.Admin do
		if def.Key == key and def.Kind ~= nil then
			local current = active[def.Kind]
			local from = if current and current.Until > now() then current.Until else now()
			if current and current.Until > now() then
				current.Until = from + def.Seconds -- compra durante o evento: estende a mesma execução
			else
				local run: Run = { Until = from + def.Seconds, Mult = def.Mult, Def = def, Rolled = {} }
				active[def.Kind] = run
				if (def :: any).Gives ~= nil then
					for _, who in Players:GetPlayers() do
						task.spawn(tryRoll, who, run)
					end
				end
				AdminShows.start(def, function()
					return run.Until -- cada loop lê só a própria execução (nunca duplica depois de vencer)
				end)
			end
			-- o cliente pode ler o fim do evento em "Admin<Kind>Until"
			ReplicatedStorage:SetAttribute(`Admin{def.Kind}Until`, from + def.Seconds)
			Remotes.event(Remotes.Names.Events.Notice)
				:FireAllClients(`{player.DisplayName} started {def.Name}! ({def.Seconds // 60} min)`)
			return def.Name
		end
	end
	return ""
end

return AdminEvents

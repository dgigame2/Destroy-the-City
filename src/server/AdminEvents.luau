--!strict
-- Eventos "ADMIN ABUSE" comprados com Robux (aba ADMIN do Shop): valem para o servidor inteiro por alguns minutos.
-- Prontos: multiplicadores de XP e de Scrap e LOW GRAVITY (Kind em MonetizationConfig.Admin); os outros cartões seguem como SOON.
-- shortcut: o evento vale só neste servidor e some se ele fechar; comprar de novo o mesmo tipo soma o tempo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local Remotes = require(Shared.Remotes)

local AdminShows = require(script.Parent.AdminShows)

local AdminEvents = {}

local active: { [string]: { Until: number, Mult: number } } = {}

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

-- Liga o evento `key`. Devolve o texto do prêmio ("" se a chave não é um evento pronto).
function AdminEvents.start(player: Player, key: string): string
	for _, def in MonetizationConfig.Admin do
		if def.Key == key and def.Kind ~= nil then
			local current = active[def.Kind]
			local from = if current and current.Until > now() then current.Until else now()
			if current and current.Until > now() then
				current.Until = from + def.Seconds -- compra durante o evento: estende a mesma execução
			else
				local run = { Until = from + def.Seconds, Mult = def.Mult }
				active[def.Kind] = run
				AdminShows.start(def, function()
					return run.Until -- cada loop lê só a própria execução (nunca duplica depois de vencer)
				end)
			end
			-- o cliente lê o fim do evento (WreckPresenter usa "AdminGravityUntil" para a gravidade dos destroços)
			ReplicatedStorage:SetAttribute(`Admin{def.Kind}Until`, from + def.Seconds)
			Remotes.event(Remotes.Names.Events.Notice)
				:FireAllClients(`{player.DisplayName} started {def.Name}! ({def.Seconds // 60} min)`)
			return def.Name
		end
	end
	return ""
end

return AdminEvents

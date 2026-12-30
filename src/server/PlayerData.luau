--!strict
-- Estado de cada jogador.
-- Salvos na conta (DataStore): tornado (nível, XP, rebirths), Objetos no Vento, compras, opções e recibos.
-- Segurança do save (fwjelaa-datastore-safety): UpdateAsync com trava de sessão (Logic/Lease), save só de quem
-- carregou com sucesso (load que falhou NUNCA grava por cima do save real), schema versionado, Studio em store separado.
-- Campos de saves antigos (gemas, cosméticos, recompensas diárias, vitórias, roleta, boosts, runs salvas, classes)
-- são ignorados ao carregar e somem no próximo save.
-- O cliente recebe tudo o que precisa mostrar por atributos do Player.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TornadoConfig = require(Shared.Config.TornadoConfig)
local WindConfig = require(Shared.Config.WindConfig)
local Lease = require(Shared.Logic.Lease)
local SaveRetry = require(Shared.Logic.SaveRetry)
local Tornado = require(Shared.Logic.Tornado)
local Wind = require(Shared.Logic.Wind)
local Perks = require(Shared.Logic.Perks)
local FreeReward = require(Shared.Config.FreeSkinRewardConfig).Paintball
local Settings = require(Shared.Logic.Settings)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local Retention = require(Shared.Logic.Retention)
local Gifts = require(Shared.Logic.Gifts)
local LevelUp = require(Shared.Logic.LevelUp)
local RetentionConfig = require(Shared.Config.RetentionConfig)
local Onboarding = require(Shared.Logic.Onboarding)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local Tutorial = require(Shared.Logic.Tutorial)
local Loop = require(script.Parent.Loop)

local IS_STUDIO = RunService:IsStudio()
-- Studio grava em outro store: teste nunca mexe no save dos jogadores de verdade.
local STORE_NAME = if IS_STUDIO then "DisasterEvolution_PlayerData_Studio" else "DisasterEvolution_PlayerData_v1"
local SCHEMA = 3 -- 1 = saves sem Schema (base antiga); 2 = + tornado; 3 = + LastSeen (Scrap offline). Save com Schema maior é recusado.
local MAX_RECEIPTS = 500 -- só sobe: recibo apagado = compra antiga reaparecendo podia ser entregue de novo
local LEASE_SECONDS = 90 -- menos de ~30 s é inseguro (relógio dos servidores)
local AUTOSAVE_SECONDS = 30 -- no máximo LEASE / 3 (o autosave também renova a trava)
local CLAIM_ATTEMPTS = 6 -- 6 x 1,5 s = ~7,5 s esperando outro servidor soltar o save
local CLAIM_RETRY_SECONDS = 1.5
local SAVE_ATTEMPTS = 3 -- autosave e saves do meio do jogo (o save final insiste até o prazo, ver SaveRetry)
local SHUTDOWN_DEADLINE = 25 -- o servidor espera no máximo 30 s no BindToClose
-- save final de quem saiu: insiste por até isto. Seguro mesmo depois de a trava vencer: cada gravação confere se a
-- trava ainda é deste servidor, então nunca grava por cima de outro servidor que já pegou o save.
local FINAL_SAVE_SECONDS = 300
-- o autosave só roda se sobrar cota de gravação no DataStore além desta reserva (a cota fica para os saves finais)
local BUDGET_RESERVE = 10
local AUTOSAVE_RETRY_SECONDS = 10 -- autosave que falhou (ou foi pulado) tenta de novo mais cedo

export type Data = {
	Receipts: { string }, -- compras com Robux já entregues (evita entregar duas vezes)
	GiftTo: { [string]: number }, -- passe ou produto -> UserId de quem vai ganhar o presente que está sendo comprado (GiftService)
	Level: number, -- tornado
	Xp: number, -- XP na barra do nível atual
	Rebirths: number,
	Wind: Wind.Data, -- Objetos no Vento: coleção, equipados, slots, Scrap (fica no rebirth)
	Perks: Perks.Data,
	Settings: Settings.Data,
	FormBest: number, -- maior forma já alcançada (só sobe): a tela NEW LEVEL só vale na 1ª vez de cada forma
	Goals: Retention.Goals, -- metas do dia (UTC) e progresso; save antigo sem o campo = padrão
	Onboarding: Onboarding.Progress,
	Tutorial: boolean, -- chegou ao TutorialConfig.RevealLevel (ou rebirth): só sobe (false -> true), nunca volta
	NoPasses: boolean, -- só o /resetdata liga: ignora game passes e passes presenteados (conta "seca" para testar)
}

local PlayerData = {}

local data: { [Player]: Data } = {}
local sessionBundlePasses: { [Player]: { [string]: boolean } } = {}
-- Token da trava de quem carregou com sucesso. Sem token = sem save (load falhou ou trava perdida).
local tokens: { [Player]: string } = {}
-- Save final pedido (saiu ou servidor fechando): o perfil CONGELA. Nada mais muda (XP, Scrap, compras, prêmios),
-- então o save final grava exatamente o último estado e nada ganho depois dele pode se perder.
local closing: { [Player]: boolean } = {}

-- Perfil que ainda pode mudar (nil = não carregou ou está congelado para o save final).
local function editable(player: Player): Data?
	if closing[player] then
		return nil
	end
	return data[player]
end
-- Monotonic match intervals never persist a wall clock or accrue before the profile loads.
local freeSkinClock: { [Player]: number } = {}

local function tickFreeSkin(player: Player, publish: boolean, final: boolean?)
	local entry = editable(player)
	if not entry then
		return
	end
	local now = os.clock()
	local prior = freeSkinClock[player]
	if prior then
		Perks.tickFreeSkin(entry.Perks, now - prior)
	end
	local inMatch = player:GetAttribute("InMatch") == true
	freeSkinClock[player] = if not final
			and inMatch
			and entry.Tutorial -- o tempo da FREE SKIN só conta depois do BASICS COMPLETE!
			and entry.Perks.FreeSkinSeconds < FreeReward.Seconds
		then now
		else nil
	if publish then
		local seconds = math.floor(entry.Perks.FreeSkinSeconds)
		if player:GetAttribute(FreeReward.SecondsAttribute) ~= seconds then
			player:SetAttribute(FreeReward.SecondsAttribute, seconds)
		end
	end
end

function PlayerData.claimFreeSkin(player: Player, requested: unknown): (boolean, string)
	local entry = editable(player)
	if not entry then
		return false, "profile_unavailable"
	end
	tickFreeSkin(player, false)
	local success, reason = Perks.claimFreeSkin(entry.Perks, requested)
	if success and reason == "claimed" then
		player:SetAttribute(FreeReward.SecondsAttribute, FreeReward.Seconds)
		player:SetAttribute(FreeReward.OwnedAttribute, true)
		PlayerData.publishPerks(player)
		task.spawn(PlayerData.save, player)
	end
	return success, reason
end

function PlayerData.claimSprint(player: Player, played: number, owned: boolean): boolean
	local entry = editable(player)
	if not entry or not Perks.claimSprint(MonetizationConfig, entry.Perks, played, owned) then
		return false
	end
	PlayerData.publishPerks(player)
	task.spawn(PlayerData.save, player)
	return true
end

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[PlayerData] DataStore unavailable (publish the place and enable Studio API access to save):", result)
	end
end

local function fresh(): Data
	return {
		Receipts = {},
		GiftTo = {},
		Level = 1,
		Xp = 0,
		Rebirths = 0,
		Wind = Wind.new(WindConfig :: any),
		Perks = Perks.new(),
		Settings = Settings.default(),
		FormBest = 1,
		Goals = Retention.newGoals(),
		Onboarding = Onboarding.progress(nil, false),
		Tutorial = false,
		NoPasses = false,
	}
end

-- Copia só campos conhecidos do que veio salvo (dados antigos ou corrompidos não quebram o jogo). Devolve o Scrap
-- offline já somado: ele e o LastSeen novo vão no mesmo save, então o mesmo tempo fora nunca paga duas vezes.
local function merge(entry: Data, saved: any): number
	if type(saved) ~= "table" then
		return 0
	end
	entry.Level, entry.Xp, entry.Rebirths =
		Tornado.sanitize(TornadoConfig :: Tornado.Config, saved.Level, saved.Xp, saved.Rebirths)
	entry.FormBest = LevelUp.bestForm(TornadoConfig :: Tornado.Config, saved.FormBest, entry.Level, entry.Rebirths)
	entry.Wind = Wind.sanitize(WindConfig :: any, saved.Wind)
	entry.Wind.Slots = Wind.rebirthSlots(WindConfig :: any, entry.Wind.Slots, entry.Rebirths, entry.Wind.Third)
	Wind.open(WindConfig :: any, entry.Wind, entry.Level, entry.Rebirths) -- save de antes de OBJECTS abrir no nível 5
	entry.Onboarding = Onboarding.progress(saved.Onboarding, #entry.Wind.Equipped > 0)
	entry.Perks = Perks.sanitize(MonetizationConfig, saved.Perks)
	entry.Settings = Settings.sanitize(saved.Settings)
	entry.Goals = Retention.sanitize(RetentionConfig :: any, saved.Goals)
	-- save antigo sem o campo: quem já passou do nível 1 (ou fez rebirth) já sabe jogar. Com o campo false, quem saiu
	-- no meio (nível < RevealLevel) continua o tutorial.
	local flag = if type(saved.Tutorial) == "boolean" then saved.Tutorial else nil
	entry.Tutorial = Tutorial.doneAtLoad(flag, entry.Level, entry.Rebirths, TutorialConfig.RevealLevel)
	entry.NoPasses = saved.NoPasses == true
	entry.GiftTo = Gifts.targets(Gifts.list(ProductConfig), saved.GiftTo)
	if type(saved.Receipts) == "table" then
		for _, receipt in saved.Receipts do
			if type(receipt) == "string" then
				table.insert(entry.Receipts, receipt)
			end
		end
	end
	local offline = Retention.offlineScrap(RetentionConfig :: any, saved.LastSeen, os.time(), entry.Rebirths)
	entry.Wind.Scrap += offline
	return offline
end

-- Objetos no Vento para o cliente: "Wind" (JSON da coleção, equipados e slots), "WindEquipped" (ids separados por
-- vírgula: os outros clientes desenham a órbita) e "Scrap" (inteiro).
function PlayerData.publishWind(player: Player)
	local entry = data[player]
	if entry == nil then
		return
	end
	local w = entry.Wind
	player:SetAttribute("ObjectRank", Wind.rank(WindConfig :: any, w, entry.Rebirths)) -- antes de "Wind": quem ouve lê os dois
	player:SetAttribute(
		"Wind",
		HttpService:JSONEncode({
			Owned = w.Owned,
			Equipped = w.Equipped,
			Slots = w.Slots,
			Third = w.Third,
			Legacy = w.Legacy,
			FreeCrates = w.FreeCrates,
			PurchasedCrates = w.PurchasedCrates,
			Kills = w.Kills,
			Onboarding = entry.Onboarding,
		})
	)
	player:SetAttribute("WindEquipped", table.concat(w.Equipped, ","))
	player:SetAttribute("Scrap", math.floor(w.Scrap))
	player:SetAttribute("Gears", w.Gears)
end

-- A posse do passe é mantida só na sessão; o save de Developer Products continua separado.
function PlayerData.effectivePerks(player: Player): Perks.Data?
	local entry = data[player]
	if not entry then
		return nil
	end
	local owned = sessionBundlePasses[player]
	if not owned then
		return entry.Perks
	end
	local perks = table.clone(entry.Perks)
	perks.Bundles = table.clone(entry.Perks.Bundles)
	for id, value in owned do
		if value then
			perks.Bundles[id] = true
		end
	end
	return perks
end

function PlayerData.publishPerks(player: Player)
	local perks = PlayerData.effectivePerks(player)
	if perks then
		player:SetAttribute("Perks", HttpService:JSONEncode(perks))
	end
end

function PlayerData.setBundlePass(player: Player, bundle: string, owned: boolean)
	if not editable(player) then
		return
	end
	local active = sessionBundlePasses[player]
	if (active ~= nil and active[bundle] == true) == owned then
		return
	end
	active = active or {}
	active[bundle] = if owned then true else nil
	sessionBundlePasses[player] = if next(active) then active else nil
	PlayerData.publishPerks(player)
end

-- Objetos no Vento para LER e MUDAR (nil = save não carregou ou está congelado). Quem muda chama publishWind.
function PlayerData.markOnboarding(
	player: Player,
	step: "FirstDestroy" | "EquippedObject" | "GearUpgrade" | "ObjectSkill" | "Index"
): boolean
	local entry = editable(player)
	if entry == nil or entry.Onboarding[step] then
		return false
	end
	entry.Onboarding[step] = true
	if step == "FirstDestroy" then
		player:SetAttribute("TutorialFirstDestroy", true)
	elseif step == "ObjectSkill" then
		player:SetAttribute("ObjectSkillUsed", true)
	elseif step == "Index" then
		player:SetAttribute("IndexSeen", true)
	end
	return true
end

function PlayerData.wind(player: Player): Wind.Data?
	local entry = editable(player)
	return entry and entry.Wind
end

-- Publica para o cliente (atributos). Tabelas viram JSON.
function PlayerData.publish(player: Player)
	local entry = data[player]
	if entry == nil then
		return
	end
	player:SetAttribute("FormBest", entry.FormBest)
	player:SetAttribute("TornadoLevel", entry.Level)
	player:SetAttribute("TornadoXp", entry.Xp)
	player:SetAttribute("Rebirths", entry.Rebirths)
	player:SetAttribute("TutorialDone", entry.Tutorial)
	player:SetAttribute("TutorialFirstDestroy", entry.Onboarding.FirstDestroy)
	player:SetAttribute("ObjectSkillUsed", entry.Onboarding.ObjectSkill)
	player:SetAttribute("IndexSeen", entry.Onboarding.Index)
	PlayerData.publishWind(player)
	PlayerData.publishPerks(player)
	player:SetAttribute("Settings", HttpService:JSONEncode(entry.Settings))
end

local function keyOf(player: Player): string
	return tostring(player.UserId)
end

-- Erro que não adianta repetir (Studio sem acesso à API, sem permissão).
local function permanent(err: any): boolean
	local text = tostring(err)
	return text:find("NotAllowed") ~= nil or text:find("403") ~= nil
end

type LoadStatus = "ready" | "locked" | "newer" | "failed"

-- Lê o save e trava a sessão no MESMO UpdateAsync. "ready" com saved == nil = jogador novo de verdade.
local function claim(player: Player, token: string): (LoadStatus, any)
	local status: LoadStatus, saved: any = "failed", nil
	for attempt = 1, CLAIM_ATTEMPTS do
		local now = os.time()
		local ok, err = pcall(function()
			(store :: DataStore):UpdateAsync(keyOf(player), function(old: any, keyInfo: DataStoreKeyInfo?)
				-- sem yield aqui dentro
				if type(old) == "table" and (tonumber(old.Schema) or 1) > SCHEMA then
					status = "newer"
					return nil
				end
				if type(old) == "table" and not Lease.canClaim(old.Session, token, now) then
					status = "locked"
					return nil
				end
				status, saved = "ready", old
				local new = if type(old) == "table" then table.clone(old) else {}
				new.Session = Lease.new(token, game.JobId, now, LEASE_SECONDS)
				return new, { player.UserId }, keyInfo and keyInfo:GetMetadata()
			end)
		end)
		if not ok then
			status = "failed"
			warn("[PlayerData] failed to load", player.Name, err)
			if permanent(err) then
				break
			end
		elseif status ~= "locked" then
			break
		end
		if attempt < CLAIM_ATTEMPTS and player.Parent then
			task.wait(CLAIM_RETRY_SECONDS)
		end
	end
	return status, saved
end

-- Cópia funda (as tabelas de dentro também): o save grava UM momento, nunca metade antes e metade depois.
local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value do
		out[k] = deepCopy(v)
	end
	return out
end

-- O que vai para o DataStore (só os campos de Data: os dos saves antigos saem), com a trava renovada AGORA.
local function snapshotOf(entry: Data, token: string, release: boolean): any
	local snapshot = deepCopy(entry)
	snapshot.Schema = SCHEMA
	snapshot.LastSeen = os.time() -- último save com o jogador aqui: o tempo fora conta deste instante
	snapshot.Session = if release then nil else Lease.new(token, game.JobId, os.time(), LEASE_SECONDS)
	return snapshot
end

-- Grava o save (e renova ou solta a trava). Só grava se a trava ainda é deste servidor.
-- O retrato e a validade da trava saem DENTRO do UpdateAsync: um save que esperou na fila grava o estado de agora.
local function writeNow(player: Player, release: boolean, deadline: number?): boolean
	local entry, token = data[player], tokens[player]
	if entry == nil or token == nil or store == nil then
		return false
	end
	local attempt = 0
	while true do
		attempt += 1
		local lost = false
		local ok, err = pcall(function()
			(store :: DataStore):UpdateAsync(keyOf(player), function(old: any, keyInfo: DataStoreKeyInfo?)
				if type(old) ~= "table" or not Lease.owns(old.Session, token) then
					lost = true
					return nil
				end
				return snapshotOf(entry, token, release), { player.UserId }, keyInfo and keyInfo:GetMetadata()
			end)
		end)
		if ok and lost then
			-- outro servidor pegou o save: este para de gravar para sempre
			tokens[player] = nil
			warn("[PlayerData] lost the session lock for", player.Name)
			player:Kick("Your progress was opened on another server. Please rejoin.")
			return false
		end
		if ok then
			if release then
				tokens[player] = nil
			end
			return true
		end
		warn("[PlayerData] failed to save", player.Name, err)
		if permanent(err) then
			break
		end
		-- save final insiste até o prazo; autosave para cedo e cede a vez se o save final foi pedido
		local closingNow = closing[player] == true and not release
		local wait = SaveRetry.nextWait(attempt, os.clock(), deadline, SAVE_ATTEMPTS, closingNow, math.random())
		if wait == nil then
			break
		end
		task.wait(wait)
	end
	return false
end

-- Um save por vez por jogador (autosave, compra, rebirth e saída na fila): um save antigo nunca termina depois
-- de um mais novo e grava por cima.
local writing: { [Player]: boolean } = {}
local function write(player: Player, release: boolean, deadline: number?): boolean
	while writing[player] do
		task.wait(0.05)
	end
	writing[player] = true
	local ok, result = pcall(writeNow, player, release, deadline)
	writing[player] = nil
	if not ok then
		warn("[PlayerData] save error", player.Name, result)
		return false
	end
	return result
end

local releasing: { [Player]: boolean } = {} -- saves finais em andamento; o BindToClose espera todos
local shutdownAt: number? = nil -- prazo do fechamento do servidor (nil = não está fechando)
-- UserId com save final ainda tentando gravar: quem volta para ESTE servidor espera, senão carregaria o save velho
local pendingFinal: { [number]: boolean } = {}
local resetOnLeave: { [Player]: boolean } = {}

-- Só o /resetdata chama (DevCommands já limita a Studio, dono e testers). Zera só o próprio perfil.
function PlayerData.queueReset(player: Player): "queued" | "temporary" | "unavailable"
	if editable(player) == nil then
		return "unavailable"
	end
	if tokens[player] == nil then
		return "temporary" -- esta sessao nao tem save; nao invente uma trava para zerar o perfil
	end
	resetOnLeave[player] = true
	return "queued"
end

-- Save final: congela o perfil, grava (insistindo até o prazo), solta a trava e esquece o jogador
-- (uma vez só, mesmo saindo enquanto o servidor fecha).
local function release(player: Player, shutdown: number?)
	if releasing[player] then
		return
	end
	releasing[player] = true
	tickFreeSkin(player, false, true)
	closing[player] = true
	pendingFinal[player.UserId] = true
	if resetOnLeave[player] then
		resetOnLeave[player] = nil
		local old = data[player]
		local entry = fresh() -- o save final usa a mesma trava, mas com o perfil inicial
		entry.Receipts = old and old.Receipts or entry.Receipts -- sem os recibos, compra antiga era entregue de novo
		entry.NoPasses = true
		data[player] = entry
	end
	if tokens[player] and not write(player, true, shutdown or os.clock() + FINAL_SAVE_SECONDS) then
		-- só acontece com o DataStore fora do ar durante todo o prazo: fica o último save que deu certo
		warn("[PlayerData] FINAL SAVE FAILED for", player.Name, "- kept the last successful save")
	end
	data[player] = nil
	freeSkinClock[player] = nil
	sessionBundlePasses[player] = nil
	tokens[player] = nil
	closing[player] = nil
	releasing[player] = nil
	pendingFinal[player.UserId] = nil
end

function PlayerData.save(player: Player): boolean
	return write(player, false)
end

-- Perfil do jogador para LER e MUDAR. nil = save não carregou ou está congelado para o save final (quem chama
-- trata como "não carregou": não dá XP, não entrega compra, não muda nada).
function PlayerData.get(player: Player): Data?
	return editable(player)
end

-- Progresso do tornado (só o TornadoService chama). Atualiza o save e os atributos que o cliente lê.
function PlayerData.setTornado(player: Player, level: number, xp: number, rebirths: number)
	local entry = editable(player)
	if entry == nil then
		return
	end
	entry.Level, entry.Xp, entry.Rebirths = level, xp, rebirths
	local slots = Wind.rebirthSlots(WindConfig :: any, entry.Wind.Slots, rebirths, entry.Wind.Third)
	local opened = Wind.open(WindConfig :: any, entry.Wind, level, rebirths)
	if slots ~= entry.Wind.Slots or opened then
		entry.Wind.Slots = slots
		PlayerData.publishWind(player)
	end
	entry.FormBest = LevelUp.raise(TornadoConfig :: Tornado.Config, entry.FormBest, level)
	player:SetAttribute("FormBest", entry.FormBest)
	-- chegou ao fim do tutorial (TutorialConfig.RevealLevel) ou fez rebirth = tutorial feito; só sobe
	if not entry.Tutorial and (level >= TutorialConfig.RevealLevel or rebirths > 0) then
		entry.Tutorial = true
		player:SetAttribute("TutorialDone", true)
	end
	player:SetAttribute("TornadoLevel", level)
	player:SetAttribute("TornadoXp", xp)
	player:SetAttribute("ObjectRank", Wind.rank(WindConfig :: any, entry.Wind, rebirths)) -- antes de "Rebirths"
	player:SetAttribute("Rebirths", rebirths)
end

-- Só o /skiptutorial (teste) chama. O atributo TutorialSkipped faz o cliente largar o tutorial na hora.
function PlayerData.skipTutorial(player: Player): boolean
	local entry = editable(player)
	if entry == nil then
		return false
	end
	entry.Tutorial = true
	player:SetAttribute("TutorialDone", true)
	player:SetAttribute("TutorialSkipped", true)
	return true
end

-- Esta compra com Robux já foi entregue (está nos recibos)?
function PlayerData.hasReceipt(player: Player, receiptId: string): boolean
	local entry = data[player]
	return entry ~= nil and table.find(entry.Receipts, receiptId) ~= nil
end

-- Marca uma compra com Robux como entregue. Retorna false se já tinha sido entregue.
function PlayerData.markReceipt(player: Player, receiptId: string): boolean
	local entry = editable(player)
	if entry == nil or table.find(entry.Receipts, receiptId) then
		return false
	end
	table.insert(entry.Receipts, receiptId)
	while #entry.Receipts > MAX_RECEIPTS do
		table.remove(entry.Receipts, 1)
	end
	return true
end

-- Chamado antes de salvar quem está saindo (ou todo mundo, quando o servidor fecha).
-- A run usa para guardar o próprio estado e atualizar a lista de runs salvas antes da conta ser salva.
local beforeSave: (({ Player }) -> ())? = nil

function PlayerData.beforeSave(callback: ({ Player }) -> ())
	beforeSave = callback
end

local function runBeforeSave(players: { Player })
	if beforeSave then
		local ok, err = pcall(beforeSave, players)
		if not ok then
			warn("[PlayerData] beforeSave failed:", err)
		end
	end
end

-- Ainda sobra cota de gravação além da reserva dos saves finais? (sem como medir: sim)
local function budgetLeft(): boolean
	local ok, budget = pcall(function()
		return DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync)
	end)
	return not ok or budget > BUDGET_RESERVE + #Players:GetPlayers()
end

local function autosave(player: Player)
	task.wait(math.random() * AUTOSAVE_SECONDS) -- espalha: os jogadores não salvam no mesmo segundo
	while tokens[player] and player.Parent and not closing[player] do
		-- com a cota no fim, pula esta vez: um autosave preso na fila do DataStore atrasaria o save final
		local saved = budgetLeft() and write(player, false)
		-- falhou ou pulou: tenta de novo em 10 s (menos progresso fica só na memória)
		task.wait(if saved then AUTOSAVE_SECONDS else AUTOSAVE_RETRY_SECONDS)
	end
end

local FAIL_MESSAGE = {
	locked = "Your progress is still saving on another server. Please rejoin in a minute.",
	newer = "This server is out of date. Please rejoin to get a newer server.",
	failed = "We could not load your progress. Nothing was changed. Please rejoin.",
}

function PlayerData.init(onReady: (Player) -> ())
	local function added(player: Player)
		local entry = fresh()
		local token: string? = nil
		-- voltou para este servidor com o save final da sessão anterior ainda gravando: espera ele terminar
		while pendingFinal[player.UserId] and player.Parent do
			task.wait(0.5)
		end
		if store == nil and not IS_STUDIO then
			-- sem DataStore no jogo publicado: não deixa jogar sem save (o progresso sumiria ao sair)
			player:Kick(FAIL_MESSAGE.failed)
			return
		end
		if store then
			local candidate = HttpService:GenerateGUID(false)
			local status, saved = claim(player, candidate)
			if status == "ready" then
				-- a tela de volta (RewardsData.welcomeBack) lê este atributo
				player:SetAttribute("OfflineScrap", merge(entry, saved))
				token = candidate
			elseif IS_STUDIO then
				-- Studio sem acesso à API: joga com o padrão, sem salvar nada
				warn("[PlayerData] Studio: playing without saving (" .. status .. ")")
			else
				player:Kick(FAIL_MESSAGE[status])
				return
			end
		end
		if player.Parent == nil or shutdownAt then
			if token then
				-- saiu (ou o servidor começou a fechar) enquanto carregava: devolve a trava sem mudar os dados
				data[player], tokens[player] = entry, token
				release(player, shutdownAt)
			end
			return
		end
		-- Fixa a elegibilidade desta entrada: terminar o tutorial na primeira sessão não dispara DAILY.
		player:SetAttribute("DailyAutoEligible", entry.Tutorial)
		data[player] = entry
		player:SetAttribute(FreeReward.SeenAttribute, entry.Perks.FreeSkins.Paintball == true)
		tickFreeSkin(player, true)
		player:SetAttribute(FreeReward.OwnedAttribute, entry.Perks.FreeSkins.Paintball == true)
		player:GetAttributeChangedSignal("InMatch"):Connect(function()
			tickFreeSkin(player, false)
		end)
		if token then
			tokens[player] = token
			task.spawn(autosave, player)
		end
		PlayerData.publish(player)
		onReady(player)
	end
	Players.PlayerAdded:Connect(added)
	for _, player in Players:GetPlayers() do
		task.spawn(added, player)
	end
	Loop.every("PlayerData.freeSkin", 1, function()
		for player in data do
			tickFreeSkin(player, true)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		if data[player] == nil then
			return -- ainda carregando: `added` devolve a trava
		end
		runBeforeSave({ player })
		release(player)
	end)
	game:BindToClose(function()
		runBeforeSave(Players:GetPlayers())
		local deadline = os.clock() + SHUTDOWN_DEADLINE
		shutdownAt = deadline -- quem ainda está carregando devolve a trava assim que terminar
		-- congela TODO mundo antes de começar a gravar: nada ganho durante o fechamento fica de fora do save
		for player in data do
			tickFreeSkin(player, false, true)
			closing[player] = true
		end
		-- pelos tokens, não por GetPlayers: quem acabou de sair já não está na lista, mas o save dele pode estar no meio
		for player in tokens do
			task.spawn(release, player, deadline)
		end
		while next(releasing) and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return PlayerData

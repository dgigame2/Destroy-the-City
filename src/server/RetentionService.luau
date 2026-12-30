--!strict
-- Retenção no SERVIDOR (regras em Logic/Retention, números em Config/RetentionConfig). O servidor decide tudo:
--   * presentes por tempo de jogo (só na sessão, não salva), QUESTS rotativas (SALVAS em PlayerData.Goals):
--     CLAIM paga e troca a quest na hora por outra sorteada,
--   * vista e CLAIM explícito do login diário (WindService valida e concede),

--   * "salvar agora" (reusa PlayerData.save).
-- O cliente lê o atributo "Retention" (JSON, ver docs/RETENCAO-UI.md) e chama o RemoteFunction "Retention".
-- Prêmio é entregue na MESMA chamada que marca como pego (sem yield no meio): nunca entrega duas vezes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Retention = require(Shared.Logic.Retention)
local Tornado = require(Shared.Logic.Tornado)
local RateLimit = require(Shared.Logic.RateLimit)
local RetentionConfig = require(Shared.Config.RetentionConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local WindConfig = require(Shared.Config.WindConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.PlayerData)
local Loop = require(script.Parent.Loop)
local TornadoService = require(script.Parent.Match.TornadoService)
local SkillService = require(script.Parent.Match.SkillService)
local OrbService = require(script.Parent.Match.OrbService)
local WindService = require(script.Parent.Match.WindService)
local CityService = require(script.Parent.Match.CityService)
local Wind = require(Shared.Logic.Wind)
local PaidRandom = require(script.Parent.PaidRandom)
local Grants = require(script.Parent.Grants)
local PvpService = require(script.Parent.Match.PvpService)

local RetentionService = {}

local cfg = RetentionConfig :: any
local tcfg = TornadoConfig :: Tornado.Config
local PUBLISH_EVERY = 0.5 -- progresso de quest agrupado: no máximo 2 atualizações por segundo

type Runtime = {
	Played: number, -- segundos jogados na partida (só na sessão)
	Gifts: { [number]: boolean },
	LastSave: number?, -- os.clock() do último "salvar agora" que gravou
	Saving: boolean,
	Dirty: boolean,
	LoginDay: number?, -- Wind.LoginDay na última publicação (só muda no CLAIM)
	PublishedDay: number?,
	Bucket: RateLimit.Bucket,
}
local runtime: { [Player]: Runtime } = {}

local function today(): number
	return math.floor(os.time() / 86400)
end

local function rt(player: Player): Runtime
	local r = runtime[player]
	if r == nil then
		r = {
			Played = 0,
			Gifts = {},
			LastSave = nil,
			Saving = false,
			Dirty = false,
			LoginDay = nil,
			PublishedDay = nil,
			Bucket = RateLimit.new(cfg.RemoteRate, cfg.RemoteBurst, os.clock()),
		}
		runtime[player] = r
	end
	return r :: Runtime
end

local function questPay(player: Player): number
	return (player:GetAttribute("PerkQuestPay") :: number?) or 1 -- VIP: 2x
end

-- Quests ativas (sorteia as que faltam). nil = save não carregou ou está congelado.
local function goalsOf(player: Player): Retention.Goals?
	local entry = PlayerData.get(player)
	if entry == nil then
		return nil
	end
	if Retention.fill(cfg, entry.Goals, cfg.GoalCount, player.UserId, entry.Level) then
		rt(player).Dirty = true
	end
	return entry.Goals
end

-- Gears abertos (rebirth WindConfig.GearsUnlock)? Antes disso toda quest paga Scrap.
local function gearsOpen(player: Player): boolean
	local entry = PlayerData.get(player)
	return entry ~= nil and Wind.gearsUnlocked(WindConfig :: any, entry.Rebirths)
end

local function inMatch(player: Player): boolean
	return player:GetAttribute("InMatch") == true
end

-- O tempo dos presentes corre? Na partida e com o tutorial feito (o PlayerData grava e publica TutorialDone).
local function counting(player: Player): boolean
	return inMatch(player) and player:GetAttribute("TutorialDone") == true
end

-- Tudo que a UI precisa (também vai no atributo "Retention" como JSON).
function RetentionService.state(player: Player): any
	local r = rt(player)
	local entry = PlayerData.get(player)
	local goals = goalsOf(player)
	local out: any = {
		Day = today(),
		Played = math.floor(r.Played),
		At = Workspace:GetServerTimeNow(), -- Played valia neste instante; segue contando enquanto Counting
		Counting = counting(player),
		Gifts = {},
		Goals = {},
		Active = if goals then Retention.active(goals) else nil, -- a quest da vez
		Rerolls = if goals then goals.Rerolls else 0,
		SaveEvery = cfg.SaveEvery,
	}
	for i, gift in cfg.Gifts do
		local claimed = r.Gifts[i] == true or Retention.takenToday(goals, i, today())
		out.Gifts[i] = {
			Minutes = gift.Minutes,
			XpBar = gift.XpBar,
			Buff = gift.Buff,
			Crate = gift.Crate,
			Scrap = gift.Scrap,
			Gears = gift.Gears,
			Claimed = claimed,
			Ready = not claimed and r.Played >= gift.Minutes * 60,
		}
	end
	if goals and entry then
		local open = gearsOpen(player)
		for i, id in goals.Ids do
			local g = Retention.find(cfg, id) :: Retention.Goal
			local target = Retention.targetAt(goals, i, g)
			local amount, currency = Retention.goalPrize(cfg, g, target, i, open, questPay(player))
			out.Goals[i] = {
				Id = id,
				Kind = g.Kind,
				Text = Retention.goalText(g, target),
				Target = target,
				Progress = math.floor(goals.Progress[i] * 10) / 10, -- fração (XpBar, Minutes): 1 casa
				Done = goals.Progress[i] >= target,
				Prize = Retention.prize(amount),
				PrizeKind = currency, -- "Scrap" | "Gears": o cliente põe o ícone certo
				Claimed = false, -- formato antigo: o CLAIM troca a quest na hora
				XpBar = g.XpBar,
				Scrap = if currency == "Scrap" then amount else 0,
				Gears = if currency == "Gears" then amount else 0,
			}
		end
	end
	if goals and entry then
		local goal, progress, step = Retention.chain(cfg, goals, entry.Rebirths)
		if goal and player:GetAttribute("TutorialDone") == true then
			local buff = Retention.chainBuff(cfg, entry.Level)
			out.Chain = {
				Step = step,
				Kind = goal.Kind,
				Text = goal.Text,
				Target = goal.Target,
				Progress = if goal.Kind == "Level" then math.min(entry.Level, goal.Target) else math.floor(progress),
				Seconds = if buff then cfg.Chain.Buff.Seconds else nil, -- XP em dobro por tanto tempo
				Scrap = if buff then nil else goal.Scrap,
			}
		end
	end
	local w = if entry then entry.Wind else nil
	if w then
		local mult = player:GetAttribute("PerkLogin") :: number?
		out.Login = Retention.loginView(w.Streak, w.LoginDay, today(), WindConfig.LoginMaxStreak, mult)
	end
	return out
end

local function publish(player: Player)
	local r = rt(player)
	r.Dirty = false
	local w = PlayerData.wind(player)
	r.LoginDay = if w then w.LoginDay else r.LoginDay
	r.PublishedDay = today()
	player:SetAttribute("Retention", HttpService:JSONEncode(RetentionService.state(player)))
end

-- Prêmio: XP em fração da barra do nível atual + Scrap. false = perfil não pode mudar (nada foi entregue).
local function grant(player: Player, xpBar: number, scrap: number): (boolean, number)
	local entry = PlayerData.get(player)
	if entry == nil then
		return false, 0
	end
	local xp = Retention.xpOf(Tornado.rewardBar(tcfg, entry.Level), xpBar)
	if xp > 0 then
		TornadoService.give(player, xp)
	end
	local w = PlayerData.wind(player)
	if w and scrap > 0 then
		w.Scrap += scrap
		PlayerData.publishWind(player)
	end
	return true, xp
end

local function reply(player: Player, ok: boolean, xp: number, xpBar: number, scrap: number): (boolean, any)
	rt(player).Dirty = true
	return ok, { Xp = xp, XpBar = xpBar, Scrap = scrap }
end

-- Buff, Gears e caixa de um presente (o XP/Scrap saem no grant). Devolve o que veio da caixa ("NEW PLANE") ou nil.
-- `paid` = veio do produto AllGifts: caixa sorteada comprada com Robux é item aleatório pago, então quem a política
-- do Roblox bloqueia recebe o valor dela em 2x XP (Grants.paidScrap).
local function giveExtras(player: Player, gift: Retention.Gift, paid: boolean): string?
	local buff = gift.Buff
	if buff then
		OrbService.grantReward(player, buff.Mult, buff.Seconds)
	end
	local w = PlayerData.wind(player)
	if w and gift.Gears then
		w.Gears += gift.Gears
		PlayerData.publishWind(player)
	end
	if gift.Crate == nil or w == nil then
		return nil
	end
	local got = nil
	if paid and PaidRandom.restricted(player) then
		for _, crate in WindConfig.Crates do
			if crate.Id == gift.Crate then
				Grants.paidScrap(player, w, crate.Price)
			end
		end
	else
		got = Wind.freeCrate(WindConfig :: any, w, gift.Crate, math.random())
	end
	PlayerData.publishWind(player)
	task.spawn(PlayerData.save, player)
	if got == nil then
		return nil
	end
	local object = Wind.find(WindConfig :: any, got.Id)
	local name = if object then object.Name else got.Id
	return (if got.Result == "new" then "NEW " else "+1 ") .. string.upper(name)
end

-- Marca como pego SÓ se o perfil aceita o prêmio (ver grant): checa antes, marca e entrega sem yield.
local function claimGift(player: Player, index: any): (boolean, any)
	local r = rt(player)
	local entry = PlayerData.get(player)
	if entry == nil then
		return false, "not loaded"
	end
	if Retention.takenToday(entry.Goals, index, today()) then
		return false, "taken today"
	end
	local gift = Retention.claimGift(cfg, r.Played, r.Gifts, index)
	if gift == nil then
		return false, "not ready"
	end
	local once = Retention.oncePerDay(gift)
	if once then
		Retention.markTaken(entry.Goals, index, today())
	end
	local _, xp = grant(player, gift.XpBar, gift.Scrap)
	local got = giveExtras(player, gift, false)
	if once and gift.Crate == nil then -- com caixa o giveExtras já salva
		task.spawn(PlayerData.save, player)
	end
	local ok, info = reply(player, true, xp, gift.XpBar, gift.Scrap)
	info.Buff, info.Crate, info.Got, info.Gears = gift.Buff, gift.Crate, got, gift.Gears
	return ok, info
end

local function claimGoal(player: Player, index: any): (boolean, any)
	local goals = goalsOf(player)
	if goals == nil then
		return false, "not loaded"
	end
	-- confere o progresso real, troca a quest e paga na mesma chamada (sem yield): nunca paga duas vezes
	local entry = PlayerData.get(player) :: any -- goalsOf já garantiu que carregou
	local open = gearsOpen(player)
	local g, target = Retention.claimGoal(cfg, goals, index, cfg.GoalCount, player.UserId, entry.Level)
	if g == nil then
		return false, "not ready"
	end
	-- moeda e quantidade pela posição/meta que a quest TINHA (o servidor decide; o cliente só pediu o índice)
	local amount, currency = Retention.goalPrize(cfg, g, target, index, open, questPay(player))
	local scrap = if currency == "Scrap" then amount else 0
	local _, xp = grant(player, g.XpBar, scrap)
	local w = PlayerData.wind(player)
	if currency == "Gears" and w then
		w.Gears += amount
		PlayerData.publishWind(player)
	end
	task.spawn(PlayerData.save, player) -- quest paga vai pro save logo (o prêmio junto, mesmo perfil)
	local ok, info = reply(player, true, xp, g.XpBar, scrap)
	info.Gears = if currency == "Gears" then amount else nil
	return ok, info
end

-- Produto pago "AllGifts" (o StoreService chama no recibo): pega TODOS os presentes que faltam, ignorando o tempo.
-- Devolve quantos pegou (0 = nenhum faltando: o StoreService compensa); nil = save não carregou (recibo fica pendente).
function RetentionService.claimAllGifts(player: Player): number?
	if PlayerData.get(player) == nil then
		return nil
	end
	local gifts = Retention.claimAllGifts(cfg, rt(player).Gifts)
	local xpBar, scrap = 0, 0
	for _, gift in gifts do
		xpBar += gift.XpBar
		scrap += gift.Scrap
		giveExtras(player, gift, true)
	end
	if #gifts > 0 then
		grant(player, xpBar, 0)
		local w = PlayerData.wind(player)
		if w and scrap > 0 then
			Grants.paidScrap(player, w, scrap)
			PlayerData.publishWind(player)
		end
		rt(player).Dirty = true
	end
	return #gifts
end

local rerollProduct = 0
for _, product in ProductConfig do
	if product.Key == "GoalReroll" then
		rerollProduct = product.ProductId
	end
end

-- Pedido de troca de meta paga: valida o índice, guarda a escolha em "RerollPick" (atributo posto AQUI, no servidor;
-- o recibo do StoreService lê) e abre a compra. Com ProductId 0 (vendas OFF): "soon".
local function askReroll(player: Player, index: any): (boolean, any)
	local goals = goalsOf(player)
	if goals == nil then
		return false, "not loaded"
	end
	if type(index) ~= "number" or index ~= math.floor(index) or goals.Ids[index] == nil then
		return false, "bad goal"
	end
	if rerollProduct == 0 then
		return false, "soon"
	end
	player:SetAttribute("RerollPick", index)
	MarketplaceService:PromptProductPurchase(player, rerollProduct)
	return true, "prompt"
end

-- "Salvar agora": reusa PlayerData.save (UpdateAsync com trava, 1 por vez). No máximo 1 save pedido a cada SaveEvery
-- segundos; dentro da janela devolve "recent" (o último deu certo, o progresso está salvo).
local function saveNow(player: Player): (boolean, any)
	local r = rt(player)
	local now = os.clock()
	if r.Saving then
		return false, "busy"
	end
	if r.LastSave and now - r.LastSave < cfg.SaveEvery then
		return true, "recent"
	end
	r.Saving = true
	local ok = PlayerData.save(player)
	r.Saving = false
	if ok then
		r.LastSave = os.clock()
		return true, "saved"
	end
	return false, "nosave" -- sem save carregado (ou DataStore fora do ar): a UI NÃO deve dizer "salvo"
end

-- Ações aceitas pelo remote Retention -> maior índice válido do argumento (0 = sem argumento).
local ACTIONS: { [string]: number } = table.freeze({
	state = 0,
	gift = #cfg.Gifts,
	goal = cfg.GoalCount,
	bonus = 0,
	login = 0,
	save = 0,
	reroll = cfg.GoalCount,
})

-- Quem quer saber de resgate (métricas): recebe "ClaimGift", "ClaimQuest" ou "ClaimLogin".
local claimed: { (Player, string) -> () } = {}
function RetentionService.onClaim(callback: (Player, string) -> ())
	table.insert(claimed, callback)
end

local function announce(player: Player, name: string, ok: boolean)
	if ok then
		for _, callback in claimed do
			task.spawn(callback, player, name)
		end
	end
end

local function onInvoke(player: Player, action: any, arg: any): (boolean, any)
	if not RateLimit.take(rt(player).Bucket, os.clock()) then
		return false, "slow down"
	end
	-- tudo que vem do cliente: ação da lista fixa e índice inteiro na faixa (gift: 1..#Gifts; goal/reroll: 1..GoalCount)
	if type(action) ~= "string" or ACTIONS[action] == nil then
		return false, "unknown"
	end
	local maxIndex = ACTIONS[action]
	if maxIndex > 0 and (type(arg) ~= "number" or arg ~= math.floor(arg) or arg < 1 or arg > maxIndex) then
		return false, if action == "reroll" then "bad goal" else "not ready"
	end
	if action == "state" then
		return true, RetentionService.state(player)
	elseif action == "gift" then
		local ok, info = claimGift(player, arg)
		announce(player, "ClaimGift", ok)
		return ok, info
	elseif action == "goal" then
		local ok, info = claimGoal(player, arg)
		announce(player, "ClaimQuest", ok)
		return ok, info
	elseif action == "login" then
		-- CLAIM explícito: WindService valida perfil, tutorial e o dia já resgatado.
		local streak, got = WindService.claimLogin(player)
		if streak == nil then
			publish(player) -- já estava pego: reenvia o estado, o botão vira "TOMORROW" na hora
			return false, "not ready"
		end
		publish(player) -- sem esperar o laço de 1 s: o CLAIM some no clique
		announce(player, "ClaimLogin", true)
		return true, got or {}
	elseif action == "save" then
		return saveNow(player)
	elseif action == "reroll" then
		return askReroll(player, arg)
	end
	return false, "unknown"
end

-- Troca a quest `index` do jogador por outra (progresso volta a 0). Gancho do produto pago (sessão monetizacao):
-- NÃO é chamado por nenhum remote; quem cobra o Robux chama isto depois de entregar. true = trocou.
function RetentionService.rerollGoal(player: Player, index: number): boolean
	local goals = goalsOf(player)
	local entry = PlayerData.get(player)
	if goals == nil or entry == nil or not Retention.reroll(cfg, goals, index, player.UserId, entry.Level) then
		return false
	end
	rt(player).Dirty = true
	task.spawn(PlayerData.save, player)
	return true
end

-- Meta única até o 1º rebirth: completou, paga na hora e a próxima entra (a faixa do cliente mostra).
local function addChain(player: Player, goals: Retention.Goals, kind: string, amount: number)
	local entry = PlayerData.get(player)
	if entry == nil or player:GetAttribute("TutorialDone") ~= true then
		return
	end
	local changed, paid = Retention.chainAdd(cfg, goals, entry.Rebirths, kind, amount)
	if changed then
		rt(player).Dirty = true
	end
	if paid == nil then
		return
	end
	if Retention.chainBuff(cfg, entry.Level) then
		OrbService.grantReward(player, cfg.Chain.Buff.Mult, cfg.Chain.Buff.Seconds)
	else
		grant(player, 0, paid.Scrap)
	end
	addChain(player, goals, "Level", entry.Level) -- a próxima pode ser um nível que ele já tem
end

local function addProgress(player: Player, kind: string, amount: number)
	local goals = goalsOf(player)
	if goals == nil then
		return
	end
	-- a quest só conta enquanto está na tela (GoalStrip): antes do 1º rebirth vale a meta única, e no último nível antes
	-- de cada rebirth a faixa mostra o rebirth
	local entry = PlayerData.get(player) :: any -- goalsOf já garantiu que carregou
	local r = entry.Rebirths
	local shown = r > 0 and (r >= Tornado.maxRebirths(tcfg) or entry.Level < Tornado.tierLevel(tcfg, r))
	if shown and Retention.progress(cfg, goals, kind, amount) then
		rt(player).Dirty = true
	end
	addChain(player, goals, kind, amount)
end

local function onPlayer(player: Player)
	local r = rt(player)
	player:GetAttributeChangedSignal("InMatch"):Connect(function()
		r.Dirty = true -- o cliente para/volta a contar o relógio
	end)
	player:GetAttributeChangedSignal("TutorialDone"):Connect(function()
		r.Dirty = true -- terminou o tutorial: o relógio dos presentes começa
	end)
	player:GetAttributeChangedSignal("PerkQuestPay"):Connect(function()
		r.Dirty = true -- VIP chegou: o prêmio mostrado dobra na hora
	end)
	-- EVOLVE subiu o nível / XP entrou na barra (rebirth e /lvl baixam o nível: não contam)
	local level = player:GetAttribute("TornadoLevel") :: number?
	local xp = player:GetAttribute("TornadoXp") :: number?
	player:GetAttributeChangedSignal("TornadoLevel"):Connect(function()
		local now = player:GetAttribute("TornadoLevel") :: number?
		if level and now and now > level then
			addProgress(player, "Evolve", 1)
		end
		local goals = if now then goalsOf(player) else nil
		if goals and now then
			addChain(player, goals, "Level", now)
		end
		level, xp = now, player:GetAttribute("TornadoXp") :: number?
	end)
	player:GetAttributeChangedSignal("TornadoXp"):Connect(function()
		local now = player:GetAttribute("TornadoXp") :: number?
		local lvl = player:GetAttribute("TornadoLevel") :: number?
		if xp and now and lvl and lvl == level and now > xp then
			addProgress(player, "XpBar", (now - xp) / math.max(Tornado.xpToNext(tcfg, lvl), 1))
		end
		xp, level = now, lvl
	end)
	player:GetAttributeChangedSignal("PerkLogin"):Connect(function()
		r.Dirty = true
	end)
	player:GetAttributeChangedSignal("Rebirths"):Connect(function()
		r.Dirty = true -- Gears abriram: as quests de posição par passam a mostrar Gears
	end)
	task.spawn(function()
		while PlayerData.get(player) == nil and player.Parent do
			task.wait(1) -- espera o save carregar
		end
		if player.Parent then
			publish(player)
		end
	end)
end

function RetentionService.start()
	Remotes.func(Remotes.Names.Functions.Retention).OnServerInvoke = onInvoke
	TornadoService.onKill(function(player, id, info)
		local kind = Retention.killKind(cfg, CityService.templateOf(id), info.Category)
		if kind then
			addProgress(player, kind, 1)
		end
	end)
	TornadoService.onEat(function(player, count)
		addProgress(player, "People", count)
	end)
	SkillService.onUse(function(player)
		addProgress(player, "Skills", 1)
	end)
	OrbService.onTake(function(player, count)
		addProgress(player, "Orbs", count)
	end)
	OrbService.onBuff(function(player)
		addProgress(player, "Buff", 1)
	end)
	PvpService.onPull(function(player)
		addProgress(player, "Pull", 1)
	end)
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		runtime[player] = nil
	end)
	-- relógio de jogo + publicação agrupada
	local last = os.clock()
	Loop.every("RetentionService", PUBLISH_EVERY, function()
		local now = os.clock()
		local dt = now - last
		last = now
		for player, r in runtime do
			if inMatch(player) then
				addProgress(player, "Minutes", dt / 60)
			end
			if counting(player) then
				local before = r.Played
				r.Played += dt
				for _, gift in cfg.Gifts do -- presente ficou pronto agora: a UI fica sabendo já
					if before < gift.Minutes * 60 and r.Played >= gift.Minutes * 60 then
						r.Dirty = true
					end
				end
			end
			local w = PlayerData.wind(player)
			if w and (w.LoginDay ~= r.LoginDay or r.PublishedDay ~= today()) then
				r.Dirty = true -- atualização no CLAIM ou na virada UTC, inclusive sem jogar
			end
			if r.Dirty and PlayerData.get(player) ~= nil then
				publish(player)
			end
		end
	end)
end

return RetentionService

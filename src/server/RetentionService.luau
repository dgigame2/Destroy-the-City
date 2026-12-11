--!strict
-- Retenção no SERVIDOR (regras em Logic/Retention, números em Config/RetentionConfig). O servidor decide tudo:
--   * presentes por tempo de jogo (só na sessão, não salva), metas do dia (SALVAS em PlayerData.Goals, UTC),
--   * vista do login diário (WindService já paga; aqui só expõe os dados),
--   * "fique no jogo" (bônus de XP pequeno, 1x a cada Stay.Cooldown) e "salvar agora" (reusa PlayerData.save).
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
local TornadoService = require(script.Parent.Match.TornadoService)
local SkillService = require(script.Parent.Match.SkillService)
local OrbService = require(script.Parent.Match.OrbService)

local RetentionService = {}

local cfg = RetentionConfig :: any
local tcfg = TornadoConfig :: Tornado.Config
local PUBLISH_EVERY = 0.5 -- progresso de meta agrupado: no máximo 2 atualizações por segundo
local DAY_CHECK_EVERY = 30 -- vira o dia (UTC) com o jogador online: metas novas

type Runtime = {
	Played: number, -- segundos jogados na partida (só na sessão)
	Gifts: { [number]: boolean },
	LastStay: number?, -- os.clock() do último "fique no jogo"
	LastSave: number?, -- os.clock() do último "salvar agora" que gravou
	Saving: boolean,
	Dirty: boolean,
	LoginDay: number?, -- Wind.LoginDay na última publicação (o WindService paga o login sozinho ao entrar)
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
			LastStay = nil,
			LastSave = nil,
			Saving = false,
			Dirty = false,
			LoginDay = nil,
			Bucket = RateLimit.new(cfg.RemoteRate, cfg.RemoteBurst, os.clock()),
		}
		runtime[player] = r
	end
	return r :: Runtime
end

-- Metas de hoje (sorteia se o dia virou). nil = save não carregou ou está congelado.
local function goalsOf(player: Player): Retention.Goals?
	local entry = PlayerData.get(player)
	if entry == nil then
		return nil
	end
	local count = Retention.goalCount(cfg, player:GetAttribute("PerkGoals")) -- VIP: +1 meta
	if Retention.ensureDay(cfg, entry.Goals, today(), player.UserId, count) then
		rt(player).Dirty = true
	end
	return entry.Goals
end

local function inMatch(player: Player): boolean
	return player:GetAttribute("InMatch") == true
end

-- Tudo que a UI precisa (também vai no atributo "Retention" como JSON).
function RetentionService.state(player: Player): any
	local r = rt(player)
	local entry = PlayerData.get(player)
	local goals = goalsOf(player)
	local now = os.clock()
	local out: any = {
		Day = today(),
		Played = math.floor(r.Played),
		At = Workspace:GetServerTimeNow(), -- Played valia neste instante; segue contando enquanto Counting
		Counting = inMatch(player),
		Gifts = {},
		Goals = {},
		Rerolls = if goals then goals.Rerolls else 0,
		StayWait = Retention.stayWait(cfg, r.Played, r.LastStay, now),
		StayXpBar = cfg.Stay.XpBar,
		SaveEvery = cfg.SaveEvery,
	}
	for i, gift in cfg.Gifts do
		out.Gifts[i] = {
			Minutes = gift.Minutes,
			XpBar = gift.XpBar,
			Scrap = gift.Scrap,
			Claimed = r.Gifts[i] == true,
			Ready = r.Gifts[i] ~= true and r.Played >= gift.Minutes * 60,
		}
	end
	if goals then
		for i, id in goals.Ids do
			local g = Retention.find(cfg, id) :: Retention.Goal
			out.Goals[i] = {
				Id = id,
				Kind = g.Kind,
				Target = g.Target,
				Progress = goals.Progress[i],
				Claimed = goals.Claimed[i],
				XpBar = g.XpBar,
				Scrap = g.Scrap,
			}
		end
		local allDone = #goals.Ids > 0
		for i = 1, #goals.Ids do
			allDone = allDone and goals.Claimed[i]
		end
		out.Bonus = {
			XpBar = cfg.AllGoalsXpBar,
			Scrap = cfg.AllGoalsScrap,
			Ready = allDone and not goals.Bonus,
			Claimed = goals.Bonus,
		}
	end
	local w = if entry then entry.Wind else nil
	if w then
		local mult = player:GetAttribute("PerkLogin") :: number? -- VIP 2x: o WindService já paga em dobro
		out.Login =
			Retention.loginView(w.Streak, w.LoginDay, today(), WindConfig.LoginMaxStreak, WindConfig.LoginBar, mult)
	end
	return out
end

local function publish(player: Player)
	local r = rt(player)
	r.Dirty = false
	local w = PlayerData.wind(player)
	r.LoginDay = if w then w.LoginDay else r.LoginDay
	player:SetAttribute("Retention", HttpService:JSONEncode(RetentionService.state(player)))
end

-- Prêmio: XP em fração da barra do nível atual + Scrap. false = perfil não pode mudar (nada foi entregue).
local function grant(player: Player, xpBar: number, scrap: number): (boolean, number)
	local entry = PlayerData.get(player)
	if entry == nil then
		return false, 0
	end
	local xp = Retention.xpOf(Tornado.xpToNext(tcfg, entry.Level), xpBar)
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

-- Marca como pego SÓ se o perfil aceita o prêmio (ver grant): checa antes, marca e entrega sem yield.
local function claimGift(player: Player, index: any): (boolean, any)
	local r = rt(player)
	if PlayerData.get(player) == nil then
		return false, "not loaded"
	end
	local gift = Retention.claimGift(cfg, r.Played, r.Gifts, index)
	if gift == nil then
		return false, "not ready"
	end
	local _, xp = grant(player, gift.XpBar, gift.Scrap)
	return reply(player, true, xp, gift.XpBar, gift.Scrap)
end

local function claimGoal(player: Player, index: any): (boolean, any)
	local goals = goalsOf(player)
	if goals == nil then
		return false, "not loaded"
	end
	local g = Retention.claimGoal(cfg, goals, index)
	if g == nil then
		return false, "not ready"
	end
	local _, xp = grant(player, g.XpBar, g.Scrap)
	task.spawn(PlayerData.save, player) -- meta pega vai pro save logo (o XP junto, mesmo perfil)
	return reply(player, true, xp, g.XpBar, g.Scrap)
end

local function claimBonus(player: Player): (boolean, any)
	local goals = goalsOf(player)
	if goals == nil then
		return false, "not loaded"
	end
	local b = Retention.claimBonus(cfg, goals)
	if b == nil then
		return false, "not ready"
	end
	local _, xp = grant(player, b.XpBar, b.Scrap)
	task.spawn(PlayerData.save, player)
	return reply(player, true, xp, b.XpBar, b.Scrap)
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
	end
	if #gifts > 0 then
		grant(player, xpBar, scrap)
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
	if type(index) ~= "number" or index ~= math.floor(index) or goals.Ids[index] == nil or goals.Claimed[index] then
		return false, "bad goal"
	end
	if rerollProduct == 0 then
		return false, "soon"
	end
	player:SetAttribute("RerollPick", index)
	MarketplaceService:PromptProductPurchase(player, rerollProduct)
	return true, "prompt"
end

-- "Fique no jogo" (menu ESC/sair): só em partida, depois de Stay.MinPlayed jogados e 1x a cada Stay.Cooldown.
local function claimStay(player: Player): (boolean, any)
	local r = rt(player)
	if not inMatch(player) or PlayerData.get(player) == nil then
		return false, "not ready"
	end
	local wait = Retention.stayWait(cfg, r.Played, r.LastStay, os.clock())
	if wait > 0 then
		return false, { Wait = wait }
	end
	r.LastStay = os.clock()
	local _, xp = grant(player, cfg.Stay.XpBar, 0)
	return reply(player, true, xp, cfg.Stay.XpBar, 0)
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
	stay = 0,
	save = 0,
	reroll = cfg.GoalCount,
})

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
		return claimGift(player, arg)
	elseif action == "goal" then
		return claimGoal(player, arg)
	elseif action == "bonus" then
		return claimBonus(player)
	elseif action == "stay" then
		return claimStay(player)
	elseif action == "save" then
		return saveNow(player)
	elseif action == "reroll" then
		return askReroll(player, arg)
	end
	return false, "unknown"
end

-- Troca a meta `index` do jogador por outra (progresso volta a 0). Gancho do produto pago (sessão monetizacao):
-- NÃO é chamado por nenhum remote; quem cobra o Robux chama isto depois de entregar. true = trocou.
function RetentionService.rerollGoal(player: Player, index: number): boolean
	local goals = goalsOf(player)
	if goals == nil or not Retention.reroll(cfg, goals, index, player.UserId) then
		return false
	end
	rt(player).Dirty = true
	task.spawn(PlayerData.save, player)
	return true
end

local function addProgress(player: Player, kind: string, amount: number)
	local goals = goalsOf(player)
	if goals and Retention.progress(cfg, goals, kind, amount) then
		rt(player).Dirty = true
	end
end

local function onPlayer(player: Player)
	local r = rt(player)
	player:GetAttributeChangedSignal("InMatch"):Connect(function()
		r.Dirty = true -- o cliente para/volta a contar o relógio
	end)
	player:GetAttributeChangedSignal("PerkGoals"):Connect(function()
		if goalsOf(player) then -- VIP chegou: sorteia a meta a mais já
			r.Dirty = true
		end
	end)
	player:GetAttributeChangedSignal("PerkLogin"):Connect(function()
		r.Dirty = true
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
	TornadoService.onKill(function(player, _, info)
		addProgress(player, if info.Class >= 1 then "Destroy" else "Props", 1)
	end)
	SkillService.onUse(function(player)
		addProgress(player, "Skills", 1)
	end)
	OrbService.onTake(function(player, count)
		addProgress(player, "Orbs", count)
	end)
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		runtime[player] = nil
	end)
	-- relógio de jogo (1 s) + publicação agrupada + virada de dia
	task.spawn(function()
		local sinceDay = 0
		local last = os.clock()
		while true do
			task.wait(PUBLISH_EVERY)
			local now = os.clock()
			local dt = now - last
			last = now
			sinceDay += dt
			local dayCheck = sinceDay >= DAY_CHECK_EVERY
			if dayCheck then
				sinceDay = 0
			end
			for player, r in runtime do
				if inMatch(player) then
					local before = r.Played
					r.Played += dt
					for _, gift in cfg.Gifts do -- presente ficou pronto agora: a UI fica sabendo já
						if before < gift.Minutes * 60 and r.Played >= gift.Minutes * 60 then
							r.Dirty = true
						end
					end
				end
				if dayCheck then
					goalsOf(player)
				end
				local w = PlayerData.wind(player)
				if w and w.LoginDay ~= r.LoginDay then
					r.Dirty = true -- login do dia foi pago: a UI mostra "DIA N/7" pego
				end
				if r.Dirty and PlayerData.get(player) ~= nil then
					publish(player)
				end
			end
		end
	end)
end

return RetentionService

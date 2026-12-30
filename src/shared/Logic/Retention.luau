--!strict
-- Retenção, regras puras (sem Instances): presentes por tempo, quests rotativas, vista do login, "fique no jogo".
-- Números em Config/RetentionConfig. O servidor (RetentionService) decide tudo; o cliente só pede e desenha.

local Rng = if script then require(script.Parent.Rng) else require("./Rng")

local Retention = {}

export type Reward = { XpBar: number, Scrap: number }
export type Gift = {
	Minutes: number,
	XpBar: number,
	Scrap: number,
	Buff: { Mult: number, Seconds: number }?,
	Crate: string?,
	Gears: number?,
}
-- Scales = a meta sobe com o nível do tornado na hora do sorteio (contagem de destruição); sem o campo = meta fixa.
export type Goal = {
	Id: string,
	Kind: string,
	Target: number,
	Text: string,
	XpBar: number,
	Scrap: number,
	Scales: boolean?,
	MinLevel: number?, -- nível em que o tornado já quebra o alvo
}
export type ChainGoal = { Kind: string, Target: number, Text: string, Scrap: number }
export type Config = {
	Gifts: { Gift },
	GoalCount: number,
	GoalScale: { PerLevel: number, Max: number },
	GoalRewardExponent: number,
	GoalGears: number,
	Goals: { Goal },
	Kills: { ByTemplate: { [string]: string }, ByCategory: { [string]: string } },
	Chain: { BuffLevel: number, Buff: { Mult: number, Seconds: number }, Goals: { ChainGoal } },
	Stay: { XpBar: number, Cooldown: number, MinPlayed: number },
	Offline: { PerHour: number, PerRebirth: number, MinSeconds: number, MaxSeconds: number },
}

-- Quests ativas (salvas em PlayerData.Goals). Ids/Progress/Claimed têm o mesmo tamanho. Claimed fica sempre false
-- (o CLAIM troca a quest na hora); o campo segue por causa do StoreService (troca paga). Rolls = sorteios feitos
-- (semente do próximo), Rerolls = trocas pagas. Progresso pode ter fração (XpBar, Minutes).
-- Targets = meta de cada quest, fixada no sorteio pelo nível do tornado (save antigo sem o campo = meta base).
export type Goals = {
	Ids: { string },
	Progress: { number },
	Claimed: { boolean },
	Targets: { number }?,
	Active: number?, -- a quest da vez: só ela conta e paga (nil = 1ª); as outras são a fila
	Rolls: number,
	Rerolls: number,
	Taken: { Day: number, Gifts: { number } }?, -- presentes por tempo já pegos no dia UTC (Retention.oncePerDay)
	Chain: { Step: number, Progress: number }?, -- meta única até o 1º rebirth (nil = ainda na primeira)
}

-- ───── Presentes por tempo de jogo ─────

-- Quais presentes (índices) já podem ser pegos: tempo jogado bateu e ainda não foram pegos. `claimed[i]` = pego.
function Retention.giftsReady(cfg: Config, played: number, claimed: { [number]: boolean }): { number }
	local out = {}
	for i, gift in cfg.Gifts do
		if played >= gift.Minutes * 60 and not claimed[i] then
			table.insert(out, i)
		end
	end
	return out
end

-- Pega o presente `index`: devolve o prêmio ou nil (índice ruim, cedo demais ou já pego). Marca como pego.
function Retention.claimGift(cfg: Config, played: number, claimed: { [number]: boolean }, index: any): Gift?
	if type(index) ~= "number" or index ~= math.floor(index) then
		return nil
	end
	local gift = cfg.Gifts[index]
	if gift == nil or claimed[index] or played < gift.Minutes * 60 then
		return nil
	end
	claimed[index] = true
	return gift
end

-- Vale uma vez por dia (o tempo zera ao reentrar): tudo menos o XP mais fraco (abaixo de 2x).
function Retention.oncePerDay(gift: Gift): boolean
	return gift.Scrap > 0 or gift.Crate ~= nil or gift.Gears ~= nil or (gift.Buff ~= nil and gift.Buff.Mult >= 2)
end

function Retention.takenToday(goals: Goals?, index: number, today: number): boolean
	local taken = if goals then goals.Taken else nil
	return taken ~= nil and taken.Day == today and table.find(taken.Gifts, index) ~= nil
end

function Retention.markTaken(goals: Goals, index: number, today: number)
	local taken = goals.Taken
	if taken == nil or taken.Day ~= today then
		taken = { Day = today, Gifts = {} }
		goals.Taken = taken
	end
	table.insert((taken :: any).Gifts, index)
end

-- Produto pago "pegar todos": marca como pegos TODOS os presentes que faltam, ignorando o tempo. Devolve os prêmios.
function Retention.claimAllGifts(cfg: Config, claimed: { [number]: boolean }): { Gift }
	local out = {}
	for i, gift in cfg.Gifts do
		if not claimed[i] then
			claimed[i] = true
			table.insert(out, gift)
		end
	end
	return out
end

-- ───── Scrap offline ─────

-- Scrap por hora fora do jogo (0 antes do rebirth 1).
function Retention.offlineRate(cfg: Config, rebirths: number): number
	return if rebirths < 1 then 0 else cfg.Offline.PerHour + cfg.Offline.PerRebirth * (rebirths - 1)
end

-- Scrap ganho entre o último save (`lastSeen`, os.time() do servidor; vem do save, pode ser lixo ou nil) e agora.
function Retention.offlineScrap(cfg: Config, lastSeen: any, now: number, rebirths: number): number
	if type(lastSeen) ~= "number" or lastSeen ~= lastSeen or lastSeen <= 0 then
		return 0
	end
	local away = now - lastSeen
	if away < cfg.Offline.MinSeconds then
		return 0
	end
	return math.floor(Retention.offlineRate(cfg, rebirths) * math.min(away, cfg.Offline.MaxSeconds) / 3600)
end

-- ───── Quests rotativas ─────

local function find(cfg: Config, id: string): Goal?
	for _, goal in cfg.Goals do
		if goal.Id == id then
			return goal
		end
	end
	return nil
end
Retention.find = find

local function empty(): Goals
	return { Ids = {}, Progress = {}, Claimed = {}, Targets = {}, Rolls = 0, Rerolls = 0 }
end
Retention.newGoals = empty

-- Meta da quest para o nível do tornado: base x (1 + PerLevel por nível acima do 1), com teto Max. Fixa = base.
function Retention.goalTarget(cfg: Config, g: Goal, level: any): number
	if not g.Scales then
		return g.Target
	end
	local lvl = if type(level) == "number" and level == level then math.max(1, math.floor(level)) else 1
	local mult = math.min(1 + cfg.GoalScale.PerLevel * (lvl - 1), cfg.GoalScale.Max)
	return math.floor(g.Target * mult + 0.5)
end

-- Meta gravada da quest `i` (save antigo sem Targets = meta base).
local function targetAt(goals: Goals, i: number, g: Goal): number
	local t = goals.Targets and goals.Targets[i]
	return if type(t) == "number" then t else g.Target
end
Retention.targetAt = targetAt

-- Garante a lista Targets do mesmo tamanho das outras (tabela montada à mão / formato antigo).
local function targetsOf(cfg: Config, goals: Goals): { number }
	local targets = goals.Targets or {}
	goals.Targets = targets
	for i, id in goals.Ids do
		local g = find(cfg, id)
		targets[i] = if g then targetAt(goals, i, g) else 0
	end
	return targets
end

-- Sorteio sem repetir id nem Kind (NUNCA duas quests do mesmo tipo ativas). `avoid` = ids a evitar.
-- nil = nenhum tipo livre (não acontece: há mais tipos que GoalCount; o teste da Config garante).
local function pick(cfg: Config, rng: Rng.Rng, taken: { string }, avoid: { [string]: boolean }, level: any): string?
	local pool: { Goal } = {}
	local usedKind: { [string]: boolean } = {}
	for _, id in taken do
		local g = find(cfg, id)
		if g then
			usedKind[g.Kind] = true
		end
	end
	for _, g in cfg.Goals do
		local low = type(level) == "number" and level < (g.MinLevel or 0) -- ainda não quebra isso
		if not low and not table.find(taken, g.Id) and not avoid[g.Id] and not usedKind[g.Kind] then
			table.insert(pool, g)
		end
	end
	if #pool == 0 then
		return nil
	end
	return rng:pick(pool).Id
end

-- Próximo sorteio: semente muda a cada quest sorteada (seed = userId).
local function nextRng(goals: Goals, seed: number): Rng.Rng
	goals.Rolls += 1
	return Rng.new(seed * 31 + goals.Rolls * 104723)
end

-- Sorteia quests até ter `want` (as que já existem ficam como estão; nunca tira). Devolve true se mudou.
-- `level` = nível do tornado agora: fixa a meta das quests que escalam (goalTarget).
function Retention.fill(cfg: Config, goals: Goals, want: number, seed: number, level: any): boolean
	want = math.min(want, #cfg.Goals)
	local targets = targetsOf(cfg, goals)
	local changed = false
	while #goals.Ids < want do
		local id = pick(cfg, nextRng(goals, seed), goals.Ids, {}, level)
		if id == nil then
			break
		end
		table.insert(goals.Ids, id)
		local n = #goals.Ids
		goals.Progress[n], goals.Claimed[n] = 0, false
		targets[n] = Retention.goalTarget(cfg, find(cfg, id) :: Goal, level)
		changed = true
	end
	return changed
end

-- Posição da quest da vez. A fila pode ter encolhido desde que foi salva: dá a volta.
function Retention.active(goals: Goals): number
	return if #goals.Ids == 0 then 1 else ((goals.Active or 1) - 1) % #goals.Ids + 1
end

-- Soma `amount` na quest da vez, se for do `kind` (só sobe, nunca passa de Target). Devolve true se algo mudou.
function Retention.progress(cfg: Config, goals: Goals, kind: string, amount: number): boolean
	if amount ~= amount or amount <= 0 then
		return false
	end
	local i = Retention.active(goals)
	local g = find(cfg, goals.Ids[i])
	if g == nil or g.Kind ~= kind then
		return false
	end
	local target = targetAt(goals, i, g)
	if goals.Progress[i] >= target then
		return false
	end
	goals.Progress[i] = math.min(target, goals.Progress[i] + amount)
	return true
end

-- Troca a quest `index` por outra sorteada (progresso 0), sem repetir as ativas nem a que sai.
local function replace(cfg: Config, goals: Goals, index: number, seed: number, level: any): boolean
	local current = goals.Ids[index]
	local others: { string } = {}
	for i, id in goals.Ids do
		if i ~= index then
			table.insert(others, id)
		end
	end
	local id = pick(cfg, nextRng(goals, seed), others, { [current] = true }, level)
	if id == nil then
		return false
	end
	local targets = targetsOf(cfg, goals)
	goals.Ids[index], goals.Progress[index], goals.Claimed[index] = id, 0, false
	targets[index] = Retention.goalTarget(cfg, find(cfg, id) :: Goal, level)
	return true
end

-- CLAIM da quest `index` completa: devolve a quest paga e a meta dela, ou nil (índice ruim / incompleta). Na MESMA
-- chamada troca a quest por outra sorteada (meta pelo `level` de agora); se o jogador tem mais quests que `want`
-- (VIP acabou), só tira a quest paga. A vez passa para a seguinte, que começa do zero.
function Retention.claimGoal(
	cfg: Config,
	goals: Goals,
	index: any,
	want: number,
	seed: number,
	level: any
): (Goal?, number)
	if type(index) ~= "number" or index ~= math.floor(index) then
		return nil, 0
	end
	local id = goals.Ids[index]
	local g = if id then find(cfg, id) else nil
	if g == nil or index ~= Retention.active(goals) then
		return nil, 0
	end
	local target = targetAt(goals, index, g)
	if goals.Progress[index] < target then
		return nil, 0
	end
	local targets = targetsOf(cfg, goals) -- completa antes de tirar (formato antigo sem Targets)
	if #goals.Ids > want or not replace(cfg, goals, index, seed, level) then
		table.remove(goals.Ids, index)
		table.remove(goals.Progress, index)
		table.remove(goals.Claimed, index)
		table.remove(targets, index)
		goals.Active = index -- a seguinte desceu para este lugar
	else
		goals.Active = index + 1
	end
	goals.Active = Retention.active(goals)
	if #goals.Ids > 0 then
		goals.Progress[goals.Active] = 0 -- saves de quando todas contavam juntas
	end
	return g, target
end

-- Troca paga (produto GoalReroll): troca a quest `index` por outra (progresso volta a 0). true = trocou.
function Retention.reroll(cfg: Config, goals: Goals, index: any, seed: number, level: any): boolean
	if type(index) ~= "number" or index ~= math.floor(index) or goals.Ids[index] == nil then
		return false
	end
	if not replace(cfg, goals, index, seed, level) then
		return false
	end
	goals.Rerolls += 1
	return true
end

-- Prêmio maior para meta maior, um pouco mais que proporcional: base x (meta / base)^Exponent, inteiro, nunca < base.
function Retention.goalReward(cfg: Config, base: number, baseTarget: number, target: number): number
	if base <= 0 or baseTarget <= 0 or target <= baseTarget then
		return base
	end
	return math.max(base, math.floor(base * (target / baseTarget) ^ cfg.GoalRewardExponent + 0.5))
end

-- Moeda da quest pela POSIÇÃO: ímpar = Scrap, par = Gears (com 2+ quests o jogador vê as duas). Antes dos Gears
-- abrirem (WindConfig.GearsUnlock) tudo paga Scrap. Não precisa salvar: o CLAIM troca a quest na mesma posição.
-- shortcut: quando o VIP acaba e a 4ª quest sobe de posição, a moeda dela pode mudar; aceitável (raro).
function Retention.currency(index: number, gearsOpen: boolean): string
	return if gearsOpen and index % 2 == 0 then "Gears" else "Scrap"
end

-- Prêmio da quest `index` (meta `target`): quantidade e moeda ("Scrap" | "Gears"). Quest não dá XP (XpBar = 0).
-- pay = multiplicador do VIP (atributo PerkQuestPay).
function Retention.goalPrize(
	cfg: Config,
	g: Goal,
	target: number,
	index: number,
	gearsOpen: boolean,
	pay: number?
): (number, string)
	local currency = Retention.currency(index, gearsOpen)
	local base = if currency == "Gears" then cfg.GoalGears else g.Scrap
	return Retention.goalReward(cfg, base, g.Target, target) * (pay or 1), currency
end

-- Texto curto do prêmio para a UI ("+60"); a moeda vira ícone ao lado.
function Retention.prize(amount: number): string
	return "+" .. amount
end

-- Texto da quest com a meta escalada ("Smash 60 small objects" -> "Smash 72 small objects").
function Retention.goalText(g: Goal, target: number): string
	if target == g.Target then
		return g.Text
	end
	return (string.gsub(g.Text, tostring(g.Target), tostring(target), 1))
end

-- O que uma construção derrubada conta nas quests (nil = nada).
function Retention.killKind(cfg: Config, template: string?, category: string?): string?
	return cfg.Kills.ByTemplate[template or ""] or cfg.Kills.ByCategory[category or ""]
end

-- ───── Meta única até o 1º rebirth ─────

-- A meta de agora e o progresso dela; nil = todas feitas ou já renasceu.
function Retention.chain(cfg: Config, goals: Goals, rebirths: number): (ChainGoal?, number, number)
	local at = goals.Chain or { Step = 1, Progress = 0 }
	return if rebirths > 0 then nil else cfg.Chain.Goals[at.Step], at.Progress, at.Step
end

-- Soma na meta atual ("Level": `amount` é o nível de agora, não uma soma). Completou: passa à próxima e devolve a paga.
function Retention.chainAdd(
	cfg: Config,
	goals: Goals,
	rebirths: number,
	kind: string,
	amount: number
): (boolean, ChainGoal?)
	local goal, progress, step = Retention.chain(cfg, goals, rebirths)
	if goal == nil or goal.Kind ~= kind or amount ~= amount or amount <= 0 then
		return false, nil
	end
	local now = math.min(goal.Target, if kind == "Level" then amount else progress + amount)
	if now >= goal.Target then
		goals.Chain = { Step = step + 1, Progress = 0 }
		return true, goal
	end
	goals.Chain = { Step = step, Progress = now }
	return now ~= progress, nil
end

-- Prêmio da meta: XP em dobro por uns segundos no começo (true); depois, Scrap.
function Retention.chainBuff(cfg: Config, level: number): boolean
	return level < cfg.Chain.BuffLevel
end

-- Limpa o que veio do save (lixo, tipos errados, ids que saíram da Config, quests já pegas do formato antigo
-- "metas do dia" e quest de tipo repetido: essas saem e o fill sorteia outras). Day/Bonus antigos são ignorados.
-- Progresso fica entre 0 e Target (pode ter fração).
function Retention.sanitize(cfg: Config, saved: any): Goals
	local out = empty()
	local taken = if type(saved) == "table" then saved.Taken else nil
	if type(taken) == "table" and type(taken.Day) == "number" and type(taken.Gifts) == "table" then
		local list = {}
		for i in cfg.Gifts do
			if table.find(taken.Gifts, i) then
				table.insert(list, i)
			end
		end
		out.Taken = { Day = taken.Day, Gifts = list }
	end
	if type(saved) ~= "table" or type(saved.Ids) ~= "table" then
		return out
	end
	local max = cfg.GoalCount -- save antigo do VIP tinha 4: a última sai
	for i = 1, max do
		local id = saved.Ids[i]
		local g = if type(id) == "string" then find(cfg, id) else nil
		local done = type(saved.Claimed) == "table" and saved.Claimed[i] == true
		local sameKind = false
		for _, other in out.Ids do
			sameKind = sameKind or (find(cfg, other) :: Goal).Kind == (g and g.Kind)
		end
		if g and not done and not sameKind then
			-- meta salva: só aceita entre a base e o teto do GoalScale (fixa = base); sem o campo = base
			local t = if type(saved.Targets) == "table" then tonumber(saved.Targets[i]) else nil
			local maxT = Retention.goalTarget(cfg, g, math.huge)
			local target = if t and t == t then math.clamp(math.floor(t), g.Target, maxT) else g.Target
			local p = if type(saved.Progress) == "table" then tonumber(saved.Progress[i]) else nil
			table.insert(out.Ids, id)
			table.insert(out.Progress, if p and p == p then math.clamp(p, 0, target) else 0)
			table.insert(out.Claimed, false)
			local targets = out.Targets :: { number }
			targets[#out.Ids] = target
		end
	end
	local chain = saved.Chain
	if type(chain) == "table" then
		local step, p = tonumber(chain.Step), tonumber(chain.Progress)
		if step and step == step then
			step = math.clamp(math.floor(step), 1, #cfg.Chain.Goals + 1)
			local goal = cfg.Chain.Goals[step]
			out.Chain = {
				Step = step,
				Progress = if goal and p and p == p then math.clamp(p, 0, goal.Target - 1) else 0,
			}
		end
	end
	local active = tonumber(saved.Active)
	out.Active = if active and active == active then math.clamp(math.floor(active), 1, max) else nil
	local rolls, r = tonumber(saved.Rolls), tonumber(saved.Rerolls)
	out.Rolls = if rolls and rolls == rolls then math.clamp(math.floor(rolls), 0, 1e9) else 0
	out.Rerolls = if r and r == r then math.clamp(math.floor(r), 0, 1e6) else 0
	return out
end

-- ───── Login diário (vista) ─────

export type LoginView = {
	Day: number,
	Max: number,
	Claimed: boolean,
	TomorrowDay: number,
	Mult: number, -- VIP: multiplica o Scrap do dia
}

-- Dados para a UI mostrar o dia da sequência e o de amanhã. `streak`/`loginDay` = Wind.Data.Streak/LoginDay,
-- `today` = dia UTC. `mult` = PerkLogin do VIP; nil = 1.
function Retention.loginView(
	streak: number,
	loginDay: number,
	today: number,
	maxStreak: number,
	mult: number?
): LoginView
	local claimed = loginDay >= today -- relógio recuou: o Wind.login também não paga, então conta como pego
	local day
	if claimed then
		day = math.max(streak, 1)
	elseif loginDay == today - 1 and streak >= 1 then
		day = streak % maxStreak + 1 -- mesmo ciclo do Wind.login (dia 7 volta ao 1)
	else
		day = 1
	end
	return {
		Day = day,
		Max = maxStreak,
		Claimed = claimed,
		TomorrowDay = day % maxStreak + 1,
		Mult = if type(mult) == "number" and mult > 0 then mult else 1,
	}
end

-- ───── "Fique no jogo" ─────

-- Segundos até poder pegar de novo (0 = pode). `lastClaim` = relógio do último pego (nil = nunca).
function Retention.stayWait(cfg: Config, played: number, lastClaim: number?, now: number): number
	local wait = math.max(cfg.Stay.MinPlayed - played, 0)
	if lastClaim then
		wait = math.max(wait, lastClaim + cfg.Stay.Cooldown - now)
	end
	return math.ceil(math.max(wait, 0))
end

-- XP do prêmio: fração da barra do nível atual, no mínimo 1.
function Retention.xpOf(bar: number, share: number): number
	return math.max(math.floor(bar * share), if share > 0 then 1 else 0)
end

return Retention

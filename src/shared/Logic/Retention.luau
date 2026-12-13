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
}
export type Goal = { Id: string, Kind: string, Target: number, Text: string, XpBar: number, Scrap: number }
export type Config = {
	Gifts: { Gift },
	GoalCount: number,
	ExtraGoalsMax: number,
	Goals: { Goal },
	Stay: { XpBar: number, Cooldown: number, MinPlayed: number },
}

-- Quests ativas (salvas em PlayerData.Goals). Ids/Progress/Claimed têm o mesmo tamanho. Claimed fica sempre false
-- (o CLAIM troca a quest na hora); o campo segue por causa do StoreService (troca paga). Rolls = sorteios feitos
-- (semente do próximo), Rerolls = trocas pagas. Progresso pode ter fração (XpBar, Minutes).
export type Goals = {
	Ids: { string },
	Progress: { number },
	Claimed: { boolean },
	Rolls: number,
	Rerolls: number,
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
	return { Ids = {}, Progress = {}, Claimed = {}, Rolls = 0, Rerolls = 0 }
end
Retention.newGoals = empty

-- Sorteio sem repetir id nem Kind (NUNCA duas quests do mesmo tipo ativas). `avoid` = ids a evitar.
-- nil = nenhum tipo livre (não acontece: há mais tipos que GoalCount + ExtraGoalsMax; o teste da Config garante).
local function pick(cfg: Config, rng: Rng.Rng, taken: { string }, avoid: { [string]: boolean }): string?
	local pool: { Goal } = {}
	local usedKind: { [string]: boolean } = {}
	for _, id in taken do
		local g = find(cfg, id)
		if g then
			usedKind[g.Kind] = true
		end
	end
	for _, g in cfg.Goals do
		if not table.find(taken, g.Id) and not avoid[g.Id] and not usedKind[g.Kind] then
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

-- Quantas quests o jogador tem: GoalCount + extra do VIP (PerkGoals), com teto.
function Retention.goalCount(cfg: Config, extra: any): number
	local n = if type(extra) == "number" and extra == extra
		then math.clamp(math.floor(extra), 0, cfg.ExtraGoalsMax)
		else 0
	return math.min(cfg.GoalCount + n, #cfg.Goals)
end

-- Sorteia quests até ter `want` (as que já existem ficam como estão; nunca tira). Devolve true se mudou.
function Retention.fill(cfg: Config, goals: Goals, want: number, seed: number): boolean
	want = math.min(want, #cfg.Goals)
	local changed = false
	while #goals.Ids < want do
		local id = pick(cfg, nextRng(goals, seed), goals.Ids, {})
		if id == nil then
			break
		end
		table.insert(goals.Ids, id)
		goals.Progress[#goals.Ids], goals.Claimed[#goals.Ids] = 0, false
		changed = true
	end
	return changed
end

-- Soma `amount` nas quests do `kind` (só sobe, nunca passa de Target). Devolve true se algo mudou.
function Retention.progress(cfg: Config, goals: Goals, kind: string, amount: number): boolean
	if amount ~= amount or amount <= 0 then
		return false
	end
	local changed = false
	for i, id in goals.Ids do
		local g = find(cfg, id)
		if g and g.Kind == kind and goals.Progress[i] < g.Target then
			goals.Progress[i] = math.min(g.Target, goals.Progress[i] + amount)
			changed = true
		end
	end
	return changed
end

-- Troca a quest `index` por outra sorteada (progresso 0), sem repetir as ativas nem a que sai.
local function replace(cfg: Config, goals: Goals, index: number, seed: number): boolean
	local current = goals.Ids[index]
	local others: { string } = {}
	for i, id in goals.Ids do
		if i ~= index then
			table.insert(others, id)
		end
	end
	local id = pick(cfg, nextRng(goals, seed), others, { [current] = true })
	if id == nil then
		return false
	end
	goals.Ids[index], goals.Progress[index], goals.Claimed[index] = id, 0, false
	return true
end

-- CLAIM da quest `index` completa: devolve o prêmio ou nil (índice ruim / incompleta). Na MESMA chamada troca a
-- quest por outra sorteada; se o jogador tem mais quests que `want` (VIP acabou), só tira a quest paga.
function Retention.claimGoal(cfg: Config, goals: Goals, index: any, want: number, seed: number): Goal?
	if type(index) ~= "number" or index ~= math.floor(index) then
		return nil
	end
	local id = goals.Ids[index]
	local g = if id then find(cfg, id) else nil
	if g == nil or goals.Progress[index] < g.Target then
		return nil
	end
	if #goals.Ids > want or not replace(cfg, goals, index, seed) then
		table.remove(goals.Ids, index)
		table.remove(goals.Progress, index)
		table.remove(goals.Claimed, index)
	end
	return g
end

-- Troca paga (produto GoalReroll): troca a quest `index` por outra (progresso volta a 0). true = trocou.
function Retention.reroll(cfg: Config, goals: Goals, index: any, seed: number): boolean
	if type(index) ~= "number" or index ~= math.floor(index) or goals.Ids[index] == nil then
		return false
	end
	if not replace(cfg, goals, index, seed) then
		return false
	end
	goals.Rerolls += 1
	return true
end

-- Texto do prêmio para a UI: só Scrap ("+60"). Quest não dá XP (XpBar = 0 na Config).
function Retention.prize(g: Goal): (string, string)
	return "+" .. g.Scrap, "Scrap"
end

-- Limpa o que veio do save (lixo, tipos errados, ids que saíram da Config, quests já pegas do formato antigo
-- "metas do dia" e quest de tipo repetido: essas saem e o fill sorteia outras). Day/Bonus antigos são ignorados.
-- Progresso fica entre 0 e Target (pode ter fração).
function Retention.sanitize(cfg: Config, saved: any): Goals
	local out = empty()
	if type(saved) ~= "table" or type(saved.Ids) ~= "table" then
		return out
	end
	local max = cfg.GoalCount + cfg.ExtraGoalsMax
	for i = 1, max do
		local id = saved.Ids[i]
		local g = if type(id) == "string" then find(cfg, id) else nil
		local done = type(saved.Claimed) == "table" and saved.Claimed[i] == true
		local sameKind = false
		for _, other in out.Ids do
			sameKind = sameKind or (find(cfg, other) :: Goal).Kind == (g and g.Kind)
		end
		if g and not done and not sameKind then
			local p = if type(saved.Progress) == "table" then tonumber(saved.Progress[i]) else nil
			table.insert(out.Ids, id)
			table.insert(out.Progress, if p and p == p then math.clamp(p, 0, g.Target) else 0)
			table.insert(out.Claimed, false)
		end
	end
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
	elseif loginDay == today - 1 then
		day = math.min(streak + 1, maxStreak)
	else
		day = 1
	end
	return {
		Day = day,
		Max = maxStreak,
		Claimed = claimed,
		TomorrowDay = math.min(day + 1, maxStreak),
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

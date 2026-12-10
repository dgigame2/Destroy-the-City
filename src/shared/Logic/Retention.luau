--!strict
-- Retenção, regras puras (sem Instances): presentes por tempo, metas do dia, vista do login, "fique no jogo".
-- Números em Config/RetentionConfig. O servidor (RetentionService) decide tudo; o cliente só pede e desenha.

local Rng = if script then require(script.Parent.Rng) else require("./Rng")

local Retention = {}

export type Reward = { XpBar: number, Scrap: number }
export type Gift = { Minutes: number, XpBar: number, Scrap: number }
export type Goal = { Id: string, Kind: string, Target: number, XpBar: number, Scrap: number }
export type Config = {
	Gifts: { Gift },
	GoalCount: number,
	ExtraGoalsMax: number,
	Goals: { Goal },
	AllGoalsXpBar: number,
	AllGoalsScrap: number,
	Stay: { XpBar: number, Cooldown: number, MinPlayed: number },
}

-- Metas salvas do dia (UTC). Ids/Progress/Claimed têm o mesmo tamanho; Bonus = prêmio das 3 já pego.
export type Goals = {
	Day: number,
	Ids: { string },
	Progress: { number },
	Claimed: { boolean },
	Bonus: boolean,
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

-- ───── Metas do dia ─────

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
	return { Day = -1, Ids = {}, Progress = {}, Claimed = {}, Bonus = false, Rerolls = 0 }
end
Retention.newGoals = empty

-- Sorteio sem repetir id nem Kind igual enquanto houver Kind diferente (3 metas variadas). `skip` = ids a evitar.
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
	if #pool == 0 then -- acabou os Kinds novos: aceita qualquer id livre
		for _, g in cfg.Goals do
			if not table.find(taken, g.Id) and not avoid[g.Id] then
				table.insert(pool, g)
			end
		end
	end
	if #pool == 0 then
		return nil
	end
	return rng:pick(pool).Id
end

-- Quantas metas o jogador tem hoje: GoalCount + extra do VIP (PerkGoals), com teto.
function Retention.goalCount(cfg: Config, extra: any): number
	local n = if type(extra) == "number" and extra == extra
		then math.clamp(math.floor(extra), 0, cfg.ExtraGoalsMax)
		else 0
	return math.min(cfg.GoalCount + n, #cfg.Goals)
end

-- Sorteia metas até ter `want` (as que já existem ficam como estão).
local function fill(cfg: Config, goals: Goals, want: number, rng: Rng.Rng)
	while #goals.Ids < want do
		local id = pick(cfg, rng, goals.Ids, {})
		if id == nil then
			break
		end
		table.insert(goals.Ids, id)
		goals.Progress[#goals.Ids], goals.Claimed[#goals.Ids] = 0, false
	end
end

-- Dia mudou? Sorteia metas novas (seed = userId, igual no mesmo dia). Mesmo dia com menos metas que `count`
-- (VIP chegou depois do sorteio): sorteia só as que faltam. Nunca tira meta (VIP que acabou fica com a dele hoje).
-- Devolve true se mudou. `count` padrão = GoalCount.
function Retention.ensureDay(cfg: Config, goals: Goals, day: number, seed: number, count: number?): boolean
	local want = math.min(count or cfg.GoalCount, #cfg.Goals)
	if goals.Day == day then
		if #goals.Ids >= want then
			return false
		end
		fill(cfg, goals, want, Rng.new(seed * 31 + day * 7919 + #goals.Ids * 104723))
		return true
	end
	goals.Day, goals.Ids, goals.Bonus, goals.Rerolls = day, {}, false, 0
	goals.Progress, goals.Claimed = {}, {}
	fill(cfg, goals, want, Rng.new(seed * 31 + day * 7919))
	return true
end

-- Soma `amount` nas metas do `kind` (só sobe, nunca passa de Target). Devolve true se algo mudou.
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

-- Pega a meta `index` completa: devolve o prêmio ou nil. Marca como pega (uma vez só).
function Retention.claimGoal(cfg: Config, goals: Goals, index: any): Goal?
	if type(index) ~= "number" or index ~= math.floor(index) then
		return nil
	end
	local id = goals.Ids[index]
	local g = if id then find(cfg, id) else nil
	if g == nil or goals.Claimed[index] or goals.Progress[index] < g.Target then
		return nil
	end
	goals.Claimed[index] = true
	return g
end

-- Prêmio das 3 metas do dia (uma vez): nil se falta meta pegar ou já veio.
function Retention.claimBonus(cfg: Config, goals: Goals): Reward?
	if goals.Bonus or #goals.Ids == 0 then
		return nil
	end
	for i = 1, #goals.Ids do
		if not goals.Claimed[i] then
			return nil
		end
	end
	if cfg.AllGoalsXpBar <= 0 and cfg.AllGoalsScrap <= 0 then
		return nil
	end
	goals.Bonus = true
	return { XpBar = cfg.AllGoalsXpBar, Scrap = cfg.AllGoalsScrap }
end

-- Troca a meta `index` por outra (progresso volta a 0). Só meta ainda não pega. Gancho do produto pago.
function Retention.reroll(cfg: Config, goals: Goals, index: any, seed: number): boolean
	if type(index) ~= "number" or index ~= math.floor(index) then
		return false
	end
	local current = goals.Ids[index]
	if current == nil or goals.Claimed[index] then
		return false
	end
	local others: { string } = {}
	for i, id in goals.Ids do
		if i ~= index then
			table.insert(others, id)
		end
	end
	local rng = Rng.new(seed * 131 + goals.Day * 7919 + (goals.Rerolls + 1) * 104729)
	local id = pick(cfg, rng, others, { [current] = true })
	if id == nil then
		return false
	end
	goals.Ids[index], goals.Progress[index] = id, 0
	goals.Rerolls += 1
	return true
end

-- Limpa o que veio do save (lixo, tipos errados, ids que saíram da Config). Dia errado/inconsistente = padrão
-- (o ensureDay sorteia de novo). Progresso nunca passa do Target.
function Retention.sanitize(cfg: Config, saved: any): Goals
	local out = empty()
	if type(saved) ~= "table" or type(saved.Ids) ~= "table" then
		return out
	end
	local day = tonumber(saved.Day)
	if day == nil or day ~= day or day < 0 or day > 1e9 then
		return out
	end
	local n = 0
	while saved.Ids[n + 1] ~= nil and n < cfg.GoalCount + cfg.ExtraGoalsMax do
		n += 1
	end
	if n < cfg.GoalCount then
		return out
	end
	local ids, progress, claimed = {}, {}, {}
	for i = 1, n do
		local id = saved.Ids[i]
		local g = if type(id) == "string" then find(cfg, id) else nil
		if g == nil or table.find(ids, id) then
			return out
		end
		local p = if type(saved.Progress) == "table" then tonumber(saved.Progress[i]) else nil
		ids[i] = id
		progress[i] = if p and p == p then math.clamp(math.floor(p), 0, g.Target) else 0
		claimed[i] = type(saved.Claimed) == "table" and saved.Claimed[i] == true and progress[i] >= g.Target
	end
	out.Day, out.Ids, out.Progress, out.Claimed = math.floor(day), ids, progress, claimed
	out.Bonus = saved.Bonus == true
	local r = tonumber(saved.Rerolls)
	out.Rerolls = if r and r == r then math.clamp(math.floor(r), 0, 1e6) else 0
	return out
end

-- ───── Login diário (vista) ─────

export type LoginView = {
	Day: number,
	Max: number,
	Claimed: boolean,
	Pct: number,
	TomorrowDay: number,
	TomorrowPct: number,
}

-- Dados para a UI mostrar "DIA 3/7 +24%" e a prévia de amanhã. `streak`/`loginDay` = Wind.Data.Streak/LoginDay,
-- `today` = dia UTC, `bar` = LoginBar (fração da barra por dia da sequência). Pct em % inteiro da barra.
-- `mult` = PerkLogin do VIP (2 = paga em dobro, igual ao WindService.claimLogin); nil = 1.
function Retention.loginView(
	streak: number,
	loginDay: number,
	today: number,
	maxStreak: number,
	bar: number,
	mult: number?
): LoginView
	bar *= if type(mult) == "number" and mult > 0 then mult else 1
	local claimed = loginDay >= today -- relógio recuou: o Wind.login também não paga, então conta como pego
	local day
	if claimed then
		day = math.max(streak, 1)
	elseif loginDay == today - 1 then
		day = math.min(streak + 1, maxStreak)
	else
		day = 1
	end
	local tomorrow = math.min(day + 1, maxStreak)
	return {
		Day = day,
		Max = maxStreak,
		Claimed = claimed,
		Pct = math.floor(day * bar * 100 + 0.5),
		TomorrowDay = tomorrow,
		TomorrowPct = math.floor(tomorrow * bar * 100 + 0.5),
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

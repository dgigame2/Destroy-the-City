--!strict
-- Objetos no Vento: regras puras (sem Instances), testadas em tests/Wind.spec.luau. Números em Config/WindConfig.
-- Data = parte do save do jogador (PlayerData.Wind).

export type Buff = {
	Kind: string,
	From: number?,
	To: number?,
	Every: number?,
	EveryFrom: number?,
	EveryTo: number?,
	PeriodFrom: number?,
	PeriodTo: number?,
	Seconds: number?,
	Radius: number?,
	Range: number?,
	TargetsFrom: number?,
	TargetsTo: number?,
}

export type Object = {
	Id: string,
	Source: string,
	Drop: number?,
	Buffs: { Buff },
}

-- Prêmio de um dia da recompensa de entrada.
export type TimedBuff = { Mult: number, Seconds: number }
export type LoginPrize = { Scrap: number?, Buff: TimedBuff?, Crate: string?, Count: number? }

export type Crate = { Id: string, Price: number, Items: { { Id: string, Weight: number } } }

export type Config = {
	Objects: { Object },
	Crates: { Crate },
	BuyMany: number,
	UnlockRebirths: number,
	GuaranteeAt: number,
	StarCost: { number },
	MaxStars: number,
	FreeSlots: number,
	MaxSlots: number,
	XpCap: number,
	DailyKills: number,
	Login: { LoginPrize },
	LoginMaxStreak: number,
	GearsUnlock: number,
	GearsPerRebirth: number,
	GearsStep: number,
	GearsDrop: number,
	GearCost: { number },
}

export type Owned = { Stars: number, Pieces: number }

export type Data = {
	Owned: { [string]: Owned },
	Equipped: { string },
	Slots: number,
	Kills: { [string]: number }, -- destruições do objeto até a 1ª cópia (garantia)
	Scrap: number,
	Gears: number, -- 2ª moeda: sobe 1★ direto (forceStar)
	Day: number, -- dia da missão diária das peças
	DayKills: number,
	LoginDay: number, -- último dia em que pegou a recompensa de entrada
	Streak: number, -- dias seguidos entrando (1 = hoje)
}

-- Bônus somados dos objetos equipados (frações; 0.1 = +10%).
export type Bonus = { Speed: number, Xp: number, Hp: number, Blast: number, Heal: number }

local Wind = {}

-- Objetos no Vento abertos com estes rebirths?
function Wind.unlocked(cfg: Config, rebirths: number): boolean
	return rebirths >= cfg.UnlockRebirths
end

-- Sorteio do objeto de um evento ADMIN (só no servidor): quem já tem o objeto não rola. rng:NextNumber() em [0, 1).
function Wind.eventRoll(rng: any, chance: number, has: boolean): boolean
	return not has and rng:NextNumber() < chance
end

function Wind.find(cfg: Config, id: string): Object?
	for _, object in cfg.Objects do
		if object.Id == id then
			return object
		end
	end
	return nil
end

-- 1★ = from, 5★ = to (linear).
function Wind.value(from: number, to: number, stars: number, maxStars: number): number
	local t = math.clamp((stars - 1) / math.max(maxStars - 1, 1), 0, 1)
	return from + (to - from) * t
end

function Wind.new(cfg: Config): Data
	return {
		Owned = {},
		Equipped = {},
		Slots = cfg.FreeSlots,
		Kills = {},
		Scrap = 0,
		Gears = 0,
		Day = -1,
		DayKills = 0,
		LoginDay = -1,
		Streak = 0,
	}
end

local function count(value: any, low: number, high: number, default: number): number
	local n = tonumber(value)
	if n == nil or n ~= n then
		return default
	end
	return math.clamp(math.floor(n), low, high)
end

-- Copia só o que é válido do save (objeto que saiu do jogo some; números fora da faixa voltam para a faixa).
function Wind.sanitize(cfg: Config, saved: any): Data
	local data = Wind.new(cfg)
	if type(saved) ~= "table" then
		return data
	end
	if type(saved.Owned) == "table" then
		for id, owned in saved.Owned do
			if type(id) == "string" and type(owned) == "table" and Wind.find(cfg, id) then
				data.Owned[id] = {
					Stars = count(owned.Stars, 1, cfg.MaxStars, 1),
					Pieces = count(owned.Pieces, 0, 1e6, 0),
				}
			end
		end
	end
	data.Slots = count(saved.Slots, cfg.FreeSlots, cfg.MaxSlots, cfg.FreeSlots)
	if type(saved.Equipped) == "table" then
		for _, id in saved.Equipped do
			if type(id) == "string" and data.Owned[id] and not table.find(data.Equipped, id) then
				if #data.Equipped < data.Slots then
					table.insert(data.Equipped, id)
				end
			end
		end
	end
	if type(saved.Kills) == "table" then
		for id, n in saved.Kills do
			if type(id) == "string" and Wind.find(cfg, id) then
				data.Kills[id] = count(n, 0, 1e9, 0)
			end
		end
	end
	local scrap = tonumber(saved.Scrap)
	data.Scrap = if scrap and scrap == scrap then math.clamp(scrap, 0, 1e12) else 0
	data.Gears = count(saved.Gears, 0, 1e9, 0)
	data.Day = count(saved.Day, -1, 1e9, -1)
	data.DayKills = count(saved.DayKills, 0, 1e9, 0)
	data.LoginDay = count(saved.LoginDay, -1, 1e9, -1)
	data.Streak = count(saved.Streak, 0, 1e6, 0)
	return data
end

-- Sobe estrelas enquanto houver peças.
local function promote(cfg: Config, owned: Owned): boolean
	local up = false
	while owned.Stars < cfg.MaxStars and owned.Pieces >= cfg.StarCost[owned.Stars] do
		owned.Pieces -= cfg.StarCost[owned.Stars]
		owned.Stars += 1
		up = true
	end
	return up
end

-- Ganhou uma cópia: "new" (1ª), "star" (peça que subiu estrela) ou "piece".
function Wind.addCopy(cfg: Config, data: Data, id: string): string
	local owned = data.Owned[id]
	if owned == nil then
		data.Owned[id] = { Stars = 1, Pieces = 0 }
		data.Kills[id] = nil
		return "new"
	end
	if owned.Stars >= cfg.MaxStars then
		return "piece" -- 5★: a peça não tem uso (fica guardada)
	end
	owned.Pieces += 1
	return if promote(cfg, owned) then "star" else "piece"
end

-- Caixa de objetos (Robux): sorteia a raridade pelo peso e depois um objeto "City" dela. a e b em [0, 1).
-- Devolve o id, ou nil se a raridade sorteada não tem objeto.
function Wind.rollCrate(cfg: Config, odds: { { Rarity: string, Weight: number } }, a: number, b: number): string?
	local total = 0
	for _, entry in odds do
		total += entry.Weight
	end
	local pick = a * total
	for _, entry in odds do
		if pick < entry.Weight then
			local pool = {}
			for _, object in cfg.Objects do
				if object.Source == "City" and object.Rarity == entry.Rarity then
					table.insert(pool, object.Id)
				end
			end
			return pool[math.min(math.floor(b * #pool) + 1, #pool)]
		end
		pick -= entry.Weight
	end
	return nil
end

-- Chances (em %) de cada item de uma caixa, pela MESMA tabela de pesos que Wind.openCrates sorteia.
-- Regra do Roblox para item aleatório pago: mostrar as chances. A soma é sempre 100.
function Wind.crateOdds(crate: Crate): { { Id: string, Percent: number } }
	local total = 0
	for _, item in crate.Items do
		total += item.Weight
	end
	local odds = {}
	for _, item in crate.Items do
		table.insert(odds, { Id = item.Id, Percent = if total > 0 then item.Weight / total * 100 else 0 })
	end
	return odds
end

-- Chance (em %) por raridade da caixa de rebirth, pela mesma tabela que Wind.rollCrate usa.
function Wind.rarityOdds(odds: { { Rarity: string, Weight: number } }): { { Rarity: string, Percent: number } }
	local total = 0
	for _, entry in odds do
		total += entry.Weight
	end
	local out = {}
	for _, entry in odds do
		table.insert(out, { Rarity = entry.Rarity, Percent = if total > 0 then entry.Weight / total * 100 else 0 })
	end
	return out
end

-- Chance (em %) de cada objeto cair da cidade, sem e com o Lucky Drops (`mult`, igual ao que Wind.onKill recebe
-- dividindo o sorteio). Só objetos que caem; o garantido depois de GuaranteeAt mortes não entra aqui.
function Wind.dropChances(cfg: Config, mult: number): { { Id: string, Before: number, After: number } }
	local list = {}
	for _, object in cfg.Objects do
		if object.Source == "City" and object.Drop ~= nil then
			table.insert(list, {
				Id = object.Id,
				Before = math.min(1, object.Drop) * 100,
				After = math.min(1, object.Drop * mult) * 100,
			})
		end
	end
	return list
end

-- Compra de slots (dev product): sobe até o máximo; o que não cabe vira Scrap (o Robux nunca some sem entregar).
-- Devolve (slots novos, slots que sobraram).
function Wind.slotGrant(slots: number, maxSlots: number, amount: number): (number, number)
	local fits = math.clamp(maxSlots - slots, 0, math.max(0, amount))
	return slots + fits, math.max(0, amount) - fits
end

-- Destruiu este objeto da cidade. `roll` em [0, 1). Devolve o resultado de addCopy ou nil (não caiu).
function Wind.onKill(cfg: Config, data: Data, id: string, roll: number): string?
	local object = Wind.find(cfg, id)
	if object == nil or object.Source ~= "City" or object.Drop == nil then
		return nil
	end
	if data.Owned[id] == nil then
		local kills = (data.Kills[id] or 0) + 1
		data.Kills[id] = kills
		if kills >= cfg.GuaranteeAt then
			return Wind.addCopy(cfg, data, id)
		end
	end
	if roll < object.Drop then
		return Wind.addCopy(cfg, data, id)
	end
	return nil
end

local function findCrate(cfg: Config, crateId: string): Crate?
	for _, crate in cfg.Crates do
		if crate.Id == crateId then
			return crate
		end
	end
	return nil
end

-- Sorteia um objeto da caixa pelo peso e entrega. `roll` em [0, 1).
local function drawFrom(cfg: Config, data: Data, crate: Crate, roll: number): { Id: string, Result: string }
	local total = 0
	for _, item in crate.Items do
		total += item.Weight
	end
	local pick = math.clamp(roll, 0, 0.999999) * total
	local chosen = crate.Items[#crate.Items].Id
	for _, item in crate.Items do
		if pick < item.Weight then
			chosen = item.Id
			break
		end
		pick -= item.Weight
	end
	return { Id = chosen, Result = Wind.addCopy(cfg, data, chosen) }
end

-- Caixa grátis (recompensa de entrada): mesmas chances da comprada, sem cobrar. nil = caixa não existe.
function Wind.freeCrate(cfg: Config, data: Data, crateId: string, roll: number): { Id: string, Result: string }?
	local crate = findCrate(cfg, crateId)
	return if crate then drawFrom(cfg, data, crate, roll) else nil
end

-- Compra `count` caixas de Scrap (1 ou cfg.BuyMany) e sorteia o objeto de cada uma pelo peso dos Items.
-- `rolls` = um número em [0, 1) por caixa (quem chama sorteia; aqui continua puro).
-- Devolve true + { { Id, Result } } (Result = o de addCopy) ou false + motivo.
function Wind.openCrates(cfg: Config, data: Data, crateId: string, amount: number, rolls: { number }): (boolean, any)
	local crate = findCrate(cfg, crateId)
	if crate == nil then
		return false, "No such crate"
	end
	if amount ~= 1 and amount ~= cfg.BuyMany then
		return false, "Bad amount"
	end
	local cost = crate.Price * amount
	if data.Scrap < cost then
		return false, "Not enough Scrap"
	end
	data.Scrap -= cost
	local results = {}
	for i = 1, amount do
		table.insert(results, drawFrom(cfg, data, crate, rolls[i] or 0))
	end
	return true, results
end

-- Gears abertos com estes rebirths?
function Wind.gearsUnlocked(cfg: Config, rebirths: number): boolean
	return rebirths >= cfg.GearsUnlock
end

-- Gears ganhos ao chegar neste nº de rebirths. `bars` = XP no rebirth ÷ XP da barra do nível máximo (1 = barra
-- cheia, 3 = três barras). Sem teto: quanto mais XP acumulado além da barra, mais Gears.
function Wind.gearsForRebirth(cfg: Config, rebirths: number, bars: number?): number
	if not Wind.gearsUnlocked(cfg, rebirths) then
		return 0
	end
	local base = cfg.GearsPerRebirth + cfg.GearsStep * (rebirths - cfg.GearsUnlock)
	return math.floor(base * math.max(1, bars or 1))
end

-- Gasta Gears para subir 1★ direto. As peças guardadas continuam (e podem subir mais uma).
function Wind.forceStar(cfg: Config, data: Data, id: string): (boolean, string)
	local owned = data.Owned[id]
	if owned == nil then
		return false, "Not owned"
	end
	if owned.Stars >= cfg.MaxStars then
		return false, "Max stars"
	end
	local cost = cfg.GearCost[owned.Stars]
	if data.Gears < cost then
		return false, "Not enough Gears"
	end
	data.Gears -= cost
	owned.Stars += 1
	promote(cfg, owned)
	return true, "OK"
end

-- Equipa (ou tira, se já está equipado). Sem slot livre: tira o equipado mais antigo e põe o novo no lugar.
function Wind.equip(data: Data, id: string): (boolean, string)
	if data.Owned[id] == nil then
		return false, "Not owned"
	end
	local at = table.find(data.Equipped, id)
	if at then
		table.remove(data.Equipped, at)
		return true, "Unequipped"
	end
	while #data.Equipped >= data.Slots and #data.Equipped > 0 do
		table.remove(data.Equipped, 1)
	end
	if data.Slots <= 0 then
		return false, "No free slot"
	end
	table.insert(data.Equipped, id)
	return true, "Equipped"
end

-- Bônus fixos dos equipados. XP somado tem teto (cfg.XpCap).
function Wind.bonus(cfg: Config, data: Data): Bonus
	local b = { Speed = 0, Xp = 0, Hp = 0, Blast = 0, Heal = 0 }
	for _, id in data.Equipped do
		local object, owned = Wind.find(cfg, id), data.Owned[id]
		if object and owned then
			for _, buff in object.Buffs do
				local add = (b :: any)[buff.Kind]
				if add ~= nil and buff.From and buff.To then
					(b :: any)[buff.Kind] = add + Wind.value(buff.From, buff.To, owned.Stars, cfg.MaxStars)
				end
			end
		end
	end
	b.Xp = math.min(b.Xp, cfg.XpCap)
	return b
end

-- Buffs com gatilho (Burst, Auto, Scrap, Skill) dos equipados, com a estrela de cada um.
function Wind.triggers(data: Data, cfg: Config): { { Id: string, Buff: Buff, Stars: number } }
	local list = {}
	for _, id in data.Equipped do
		local object, owned = Wind.find(cfg, id), data.Owned[id]
		if object and owned then
			for _, buff in object.Buffs do
				if buff.Kind == "Burst" or buff.Kind == "Auto" or buff.Kind == "Scrap" or buff.Kind == "Skill" then
					table.insert(list, { Id = id, Buff = buff, Stars = owned.Stars })
				end
			end
		end
	end
	return list
end

-- Missão diária das peças: conta destruições do dia; ao chegar em DailyKills, cada item que não cai
-- (evento/Robux) e ainda não está no 5★ ganha 1 peça. Devolve os ids que ganharam (uma vez por dia).
function Wind.daily(cfg: Config, data: Data, day: number): { string }
	if data.Day ~= day then
		data.Day = day
		data.DayKills = 0
	end
	data.DayKills += 1
	local got = {}
	if data.DayKills == cfg.DailyKills then
		for id, owned in data.Owned do
			local object = Wind.find(cfg, id)
			if object and object.Source ~= "City" and owned.Stars < cfg.MaxStars then
				Wind.addCopy(cfg, data, id)
				table.insert(got, id)
			end
		end
	end
	return got
end

-- Recompensa de entrada: 1x por dia. Dia seguinte ao último soma na sequência; pulou um dia, recomeça em 1.
-- Devolve o dia da sequência (1..maxStreak) ou nil se já pegou hoje.
function Wind.login(data: Data, day: number, maxStreak: number): number?
	if day <= data.LoginDay then -- já pegou hoje (ou o relógio recuou: nunca paga duas vezes o mesmo dia)
		return nil
	end
	data.Streak = if data.LoginDay == day - 1 then math.min(data.Streak + 1, maxStreak) else 1
	data.LoginDay = day
	return data.Streak
end

-- Prêmio do dia `day` da sequência. `mult` (VIP) dobra SÓ o Scrap; buff e caixa são sempre 1x.
function Wind.loginPrize(
	cfg: Config,
	day: number,
	mult: number?
): { Scrap: number, Buff: TimedBuff?, Crate: string?, Count: number }
	local prize = cfg.Login[math.clamp(day, 1, #cfg.Login)]
	return {
		Scrap = (prize.Scrap or 0) * (mult or 1),
		Buff = prize.Buff,
		Crate = prize.Crate,
		Count = if prize.Crate then prize.Count or 1 else 0,
	}
end

return Wind

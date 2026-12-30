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
	LevelGrowth: number?,
	Threshold: number?,
	Cap: number?,
	Cooldown: number?,
	MinDot: number?,
}

export type Object = {
	Id: string,
	Rarity: string,
	Source: string,
	Drop: number?,
	Template: string?, -- modelo da cidade quando difere do Id
	Skill: string?, -- nome da skill (buff Active)
	Unlock: number?, -- rebirths para o objeto novo cair/entrar na mérito; nil = sempre
	Buffs: { Buff },
}

-- Prêmio de um dia da recompensa de entrada.
export type TimedBuff = { Mult: number, Seconds: number }
export type LoginPrize = { Scrap: number?, Buff: TimedBuff?, Crate: string?, Count: number? }

export type Crate = {
	Id: string,
	Price: number,
	Rebirth: number,
	Legacy: boolean?,
	Items: { { Id: string, Weight: number } },
}

export type Config = {
	Objects: { Object },
	Crates: { Crate },
	BuyMany: number,
	UnlockRebirths: number,
	Gift: { Id: string, Level: number },
	SkillExtra: number,
	Aim: { Clear: number, MinDot: number, Range: number },
	UpgradeStrike: number,
	GuaranteeAt: number,
	StarCost: { number }, -- peças por estrela de Event/Exclusive e régua da migração v1->v2
	StarCostByRarity: { [string]: { number } }, -- peças por estrela da coleção normal (por raridade)
	CopyScrapShares: { number }, -- parte do valor do objeto devolvida por cópia repetida, na ordem dos Items da caixa
	MaxStars: number,
	FreeSlots: number,
	MaxSlots: number,
	SecondSlotRebirth: number,
	XpCap: number,
	BonusCap: { [string]: number }?,
	ObjectEconomy: { ActiveGrace: number, MaxDelta: number, Interval: number, LevelCap: number },
	DailyKills: number,
	Login: { LoginPrize },
	LoginMaxStreak: number,
	GearsUnlock: number,
	RebirthCrates: { number },
	GearsPerRebirth: number,
	GearsStep: number,
	GearsDrop: number,
	GearCost: { number }, -- Gears por estrela de Event/Exclusive
	GearCostByRarity: { [string]: { number } }, -- Gears por estrela da coleção normal (por raridade)
	GearsBarsCap: number, -- teto do multiplicador de barras do Gears do rebirth
	Merit: { Kills: number, MinClass: number },
	SaveVersion: number,
}

export type Owned = { Stars: number, Pieces: number }

export type Data = {
	Owned: { [string]: Owned },
	Equipped: { string },
	Slots: number,
	Third: boolean, -- comprou o slot 3 (dá para comprar antes do 2)
	Kills: { [string]: number }, -- destruições do objeto até a 1ª cópia (garantia)
	Scrap: number,
	Gears: number, -- 2ª moeda: sobe 1★ direto (forceStar)
	Day: number, -- dia da missão diária das peças
	DayKills: number,
	LoginDay: number, -- último dia em que pegou a recompensa de entrada
	Streak: number, -- dias seguidos entrando (1 = hoje)
	Ver: number, -- versão da migração (cfg.SaveVersion)
	PurchasedCrates: { [string]: boolean }, -- true = confirmed Scrap purchase; false = unknown legacy history
	Legacy: boolean, -- perfil anterior às caixas por rebirth: segue comprando as caixas Legacy no R1
	Open: boolean, -- OBJECTS já abriu (Wind.open): só sobe, morrer e perder nível não fecha
	FreeCrates: { [string]: boolean }, -- caixas de graça ainda por abrir (nível 5 e cfg.RebirthCrates), 1 de cada
}

-- Bônus somados dos objetos equipados (frações; 0.1 = +10%).
export type Bonus = { Speed: number, Xp: number, Hp: number, Blast: number, Heal: number }

local Pvp = if script then require(script.Parent.Pvp) else require("./Pvp")

local Wind = {}

-- Abre OBJECTS no nível do presente (ou com rebirth) e dá a 1ª caixa de graça a quem ainda não fez rebirth (os outros
-- já receberam os 500 Scrap antigos do rebirth 1). Só faz efeito uma vez por conta; devolve se abriu agora.
function Wind.open(cfg: Config, data: Data, level: number, rebirths: number): boolean
	if data.Open or (level < cfg.Gift.Level and rebirths < cfg.UnlockRebirths) then
		return false
	end
	data.Open = true
	if rebirths < cfg.UnlockRebirths then
		data.FreeCrates[cfg.Crates[1].Id] = true
	end
	return true
end

-- Caixa que este rebirth dá de graça: a que ele abre, só nos rebirths de cfg.RebirthCrates.
function Wind.rebirthCrate(cfg: Config, rebirths: number): Crate?
	if table.find(cfg.RebirthCrates, rebirths) then
		for _, crate in cfg.Crates do
			if crate.Rebirth == rebirths then
				return crate
			end
		end
	end
	return nil
end

-- Rebirths que valem para OBJETOS e CAIXAS: OBJECTS aberto antes do 1º rebirth conta como UnlockRebirths. É o número
-- que as funções abaixo recebem em `rebirths` (o servidor publica no atributo "ObjectRank"); dano e XP usam os reais.
function Wind.rank(cfg: Config, data: Data, rebirths: number): number
	return if data.Open then math.max(rebirths, cfg.UnlockRebirths) else rebirths
end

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

-- Objeto que este jogador já pode equipar e usar: todos depois do rebirth; antes, só o presente.
function Wind.usable(cfg: Config, id: string, rebirths: number): boolean
	return Wind.unlocked(cfg, rebirths) or id == cfg.Gift.Id
end

-- Hora de dar o 1º objeto direto (quem não pode abrir caixa)? Só antes do 1º rebirth e para quem ainda não tem um (a posse nunca some: vale 1 vez).
function Wind.giftDue(cfg: Config, data: Data, level: number, rebirths: number): boolean
	return not Wind.unlocked(cfg, rebirths) and level >= cfg.Gift.Level and data.Owned[cfg.Gift.Id] == nil
end

-- O buff Active (skill da tecla G) deste objeto, se ele tiver.
function Wind.activeBuff(cfg: Config, id: string): Buff?
	local object = Wind.find(cfg, id)
	for _, buff in if object then object.Buffs else {} do
		if buff.Kind == "Active" then
			return buff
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
		Third = false,
		Kills = {},
		Scrap = 0,
		Gears = 0,
		Day = -1,
		DayKills = 0,
		LoginDay = -1,
		Streak = 0,
		Ver = cfg.SaveVersion,
		PurchasedCrates = {},
		Legacy = false,
		Open = false,
		FreeCrates = {},
	}
end

local function count(value: any, low: number, high: number, default: number): number
	local n = tonumber(value)
	if n == nil or n ~= n then
		return default
	end
	return math.clamp(math.floor(n), low, high)
end

-- Migração v1 -> v2: o custo das estrelas passou a depender da raridade. Nunca baixa estrela nem peça: primeiro
-- promove (uma vez) o que as peças já pagavam pela régua antiga, depois converte a fração da próxima promoção
-- para a régua nova (maior entre o saldo e o proporcional arredondado para cima). Event/Exclusive: régua igual.
local function migrateStars(cfg: Config, data: Data)
	for id, owned in data.Owned do
		while owned.Stars < cfg.MaxStars and owned.Pieces >= cfg.StarCost[owned.Stars] do
			owned.Pieces -= cfg.StarCost[owned.Stars]
			owned.Stars += 1
		end
		if owned.Stars < cfg.MaxStars and owned.Pieces > 0 then
			local old = cfg.StarCost[owned.Stars]
			local new = Wind.starCost(cfg, id, owned.Stars)
			owned.Pieces = math.max(owned.Pieces, math.ceil(owned.Pieces * new / old))
		end
	end
end

-- O objeto equipado que tem skill (no máximo um); nil = nenhum.
function Wind.skillObject(cfg: Config, data: Data): string?
	for _, id in data.Equipped do
		if data.Owned[id] and Wind.activeBuff(cfg, id) then
			return id
		end
	end
	return nil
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
	-- Legacy saves never recorded purchases. Existing ownership is ambiguous (city drops/free crates).
	-- Suppress first-purchase hints for those uncertain crates but do not claim they were bought.
	for _, crate in cfg.Crates do
		if type(saved.PurchasedCrates) == "table" then
			local history = saved.PurchasedCrates[crate.Id]
			if type(history) == "boolean" then
				data.PurchasedCrates[crate.Id] = history
			end
		else
			for _, item in crate.Items do
				if data.Owned[item.Id] then
					data.PurchasedCrates[crate.Id] = false
					break
				end
			end
		end
	end
	-- v1 -> v2 (custo por raridade): Ver só vira 2 quando o save grava; reconectar antes refaz o mesmo cálculo
	if not ((tonumber(saved.Ver) or 0) >= 2) then
		migrateStars(cfg, data)
	end
	data.Slots = count(saved.Slots, cfg.FreeSlots, cfg.MaxSlots, cfg.FreeSlots)
	data.Third = saved.Third == true
	if type(saved.Equipped) == "table" then
		for _, id in saved.Equipped do
			if type(id) == "string" and data.Owned[id] and not table.find(data.Equipped, id) then
				-- save de antes da regra "um objeto com skill": fica o 1º, os outros só saem do slot
				local second = Wind.activeBuff(cfg, id) ~= nil and Wind.skillObject(cfg, data) ~= nil
				if #data.Equipped < data.Slots and not second then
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
	-- migração versionada e idempotente: save sem Ver é de antes das caixas por rebirth (mantém o acesso); com Ver
	-- o Legacy salvo vale (conta nova nunca ganha). Rodar de novo não muda nada.
	data.Legacy = if saved.Ver == nil then true else saved.Legacy == true
	data.Open = saved.Open == true
	local free = if type(saved.FreeCrates) == "table" then saved.FreeCrates else {}
	for _, crate in cfg.Crates do
		if free[crate.Id] == true then
			data.FreeCrates[crate.Id] = true
		end
	end
	return data
end

-- Peças para ir de `stars`★ para a próxima. Raridade sem tabela (Event/Exclusive) segue cfg.StarCost.
function Wind.starCost(cfg: Config, id: string, stars: number): number
	local object = Wind.find(cfg, id)
	local costs = object and cfg.StarCostByRarity[object.Rarity] or cfg.StarCost
	return costs[stars] or math.huge
end

-- Gears para ir de `stars`★ para a próxima (forceStar). Raridade sem tabela (Event/Exclusive) segue cfg.GearCost.
function Wind.gearCost(cfg: Config, id: string, stars: number): number
	local object = Wind.find(cfg, id)
	local costs = object and cfg.GearCostByRarity[object.Rarity] or cfg.GearCost
	return costs[stars] or math.huge
end

-- Scrap devolvido por uma cópia repetida do objeto `id` desta caixa (inteiro, arredondado para baixo).
function Wind.copyScrap(cfg: Config, crate: Crate, id: string): number
	for i, item in crate.Items do
		if item.Id == id then
			return math.floor(crate.Price / #crate.Items * (cfg.CopyScrapShares[i] or 0))
		end
	end
	return 0
end

-- Sobe estrelas enquanto houver peças.
local function promote(cfg: Config, id: string, owned: Owned): boolean
	local up = false
	while owned.Stars < cfg.MaxStars and owned.Pieces >= Wind.starCost(cfg, id, owned.Stars) do
		owned.Pieces -= Wind.starCost(cfg, id, owned.Stars)
		owned.Stars += 1
		up = true
	end
	return up
end

-- Ganhou uma cópia. Devolve (tipo, Scrap creditado): "new" (1ª), "star" (peça que subiu estrela), "piece" (peça
-- guardada), "scrap" (já no máximo: `scrapBack` creditado) ou "max" (já no máximo, nada creditado).
function Wind.addCopy(cfg: Config, data: Data, id: string, scrapBack: number?): (string, number)
	local owned = data.Owned[id]
	if owned == nil then
		data.Owned[id] = { Stars = 1, Pieces = 0 }
		data.Kills[id] = nil
		return "new", 0
	end
	if owned.Stars >= cfg.MaxStars then
		local back = math.max(0, math.floor(scrapBack or 0))
		if back > 0 then
			data.Scrap += back
			return "scrap", back
		end
		return "max", 0
	end
	owned.Pieces += 1
	return if promote(cfg, id, owned) then "star" else "piece", 0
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
				if object.Source == "City" and object.Unlock == nil and object.Rarity == entry.Rarity then
					table.insert(pool, object.Id)
				end
			end
			return pool[math.min(math.floor(b * #pool) + 1, #pool)]
		end
		pick -= entry.Weight
	end
	return nil
end

-- Item de uma caixa de itens fixos (OP CRATE) pelos pesos; `roll` em [0, 1).
function Wind.pickItem(crate: Crate, roll: number): string
	local total = 0
	for _, item in crate.Items do
		total += item.Weight
	end
	local pick = roll * total
	for _, item in crate.Items do
		if pick < item.Weight then
			return item.Id
		end
		pick -= item.Weight
	end
	return crate.Items[#crate.Items].Id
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

-- Slots depois do presente do rebirth: garante o 2º, sem somar a quem já comprou. `third`: tem o slot 3 comprado,
-- então com o 2º de graça fica com os três.
function Wind.rebirthSlots(cfg: Config, slots: number, rebirths: number, third: boolean?): number
	return if rebirths >= cfg.SecondSlotRebirth then math.max(slots, if third then 3 else 2) else slots
end

-- Card de slot `i`: qual posição de Equipped ele mostra (nil = fechado). Só com o 3 comprado, o 2 continua fechado.
function Wind.slotIndex(i: number, slots: number, third: boolean): number?
	if third and slots == 2 and i >= 2 then
		return if i == 3 then 2 else nil
	end
	return if i <= slots then i else nil
end

-- Objeto da coleção pelo nome do modelo da cidade (Template, ou o próprio Id).
function Wind.findByTemplate(cfg: Config, template: string): Object?
	for _, object in cfg.Objects do
		if (object.Template or object.Id) == template then
			return object
		end
	end
	return nil
end

-- Este objeto já está liberado para quem tem `rebirths`? (os 12 originais: sempre.)
function Wind.itemUnlocked(object: Object, rebirths: number): boolean
	return object.Unlock == nil or rebirths >= object.Unlock
end

-- Destruiu a construção do modelo `template`. `roll` em [0, 1). Devolve o resultado de addCopy ou nil (não caiu).
-- Objeto novo ainda bloqueado pelo rebirth não cai nem conta para a garantia. Devolve também o id que caiu.
function Wind.onKill(cfg: Config, data: Data, template: string, roll: number, rebirths: number): (string?, string?)
	local object = Wind.findByTemplate(cfg, template)
	if object == nil or object.Source ~= "City" or object.Drop == nil or not Wind.itemUnlocked(object, rebirths) then
		return nil, nil
	end
	local id = object.Id
	local have = data.Owned[id]
	if have and have.Stars >= cfg.MaxStars then
		return nil, nil -- já no máximo: nada a ganhar, não rola (sem aviso falso)
	end
	if have == nil then
		local kills = (data.Kills[id] or 0) + 1
		data.Kills[id] = kills
		if kills >= cfg.GuaranteeAt then
			return (Wind.addCopy(cfg, data, id)), id
		end
	end
	if roll < object.Drop then
		return (Wind.addCopy(cfg, data, id)), id
	end
	return nil, nil
end

-- Mérito (sem sorte, sem compra): conta uma destruição de classe `class` para o 1º objeto "Crate" liberado que ainda
-- não é do jogador. Ao chegar em cfg.Merit.Kills entrega a 1ª cópia. Devolve (id, resultado) ou nil.
function Wind.merit(cfg: Config, data: Data, class: number, rebirths: number): (string?, string?)
	if class < cfg.Merit.MinClass then
		return nil, nil
	end
	for _, object in cfg.Objects do
		if object.Source == "Crate" and data.Owned[object.Id] == nil and Wind.itemUnlocked(object, rebirths) then
			local n = (data.Kills[object.Id] or 0) + 1
			data.Kills[object.Id] = n
			if n >= cfg.Merit.Kills then
				return object.Id, (Wind.addCopy(cfg, data, object.Id))
			end
			return nil, nil
		end
	end
	return nil, nil
end

-- Contador do detalhe: { Have, Need } de destruições até a 1ª cópia (garantia da cidade ou mérito); nil se já tem
-- ou se o objeto não tem esse caminho.
function Wind.progress(cfg: Config, data: Data, id: string): { Have: number, Need: number }?
	local object = Wind.find(cfg, id)
	if object == nil or data.Owned[id] ~= nil then
		return nil
	end
	if object.Source == "City" and object.Drop ~= nil then
		return { Have = data.Kills[id] or 0, Need = cfg.GuaranteeAt }
	elseif object.Source == "Crate" then
		return { Have = data.Kills[id] or 0, Need = cfg.Merit.Kills }
	end
	return nil
end

-- Pode comprar esta caixa? true ou false + motivo. Perfil Legacy segue nas caixas antigas desde o R de abertura dos Objects.
function Wind.canBuy(cfg: Config, data: Data, crate: Crate, rebirths: number): (boolean, string)
	if rebirths < cfg.UnlockRebirths then
		return false, `Unlocks at Rebirth {cfg.UnlockRebirths}`
	end
	if rebirths >= crate.Rebirth or (data.Legacy and crate.Legacy == true) then
		return true, "OK"
	end
	return false, `Unlocks at Rebirth {crate.Rebirth}`
end

-- Cada caixa de graça vale para UMA abertura daquela caixa.
function Wind.isFreeCrate(data: Data, crateId: string, amount: number): boolean
	return amount == 1 and data.FreeCrates ~= nil and data.FreeCrates[crateId] == true
end

-- Preflight usado na compra e na dica; a resposta final ainda vem do servidor.
function Wind.cratePurchaseCost(
	cfg: Config,
	data: Data,
	crate: Crate,
	amount: number,
	rebirths: number
): (number?, string)
	local can, why = Wind.canBuy(cfg, data, crate, rebirths)
	if not can then
		return nil, why
	end
	if amount ~= 1 and amount ~= cfg.BuyMany then
		return nil, "Bad amount"
	end
	local cost = if Wind.isFreeCrate(data, crate.Id, amount) then 0 else crate.Price * amount
	if data.Scrap < cost then
		return nil, "Not enough Scrap"
	end
	return cost, "OK"
end

-- A caixa mais nova que o jogador pode comprar (a que a UI põe em destaque); nil = nenhuma.
function Wind.newestCrate(cfg: Config, data: Data, rebirths: number): Crate?
	local best: Crate? = nil
	for _, crate in cfg.Crates do
		if Wind.canBuy(cfg, data, crate, rebirths) then
			best = crate
		end
	end
	return best
end

-- Start at an affordable unlocked crate; otherwise show the cheapest unlocked crate.
function Wind.crateSpotlight(cfg: Config, data: Data, rebirths: number): Crate?
	local affordable: Crate? = nil
	local cheapest: Crate? = nil
	for _, crate in cfg.Crates do
		if Wind.canBuy(cfg, data, crate, rebirths) then
			if cheapest == nil or crate.Price < cheapest.Price then
				cheapest = crate
			end
			if Wind.cratePurchaseCost(cfg, data, crate, 1, rebirths) then
				affordable = crate
			end
		end
	end
	return affordable or cheapest
end

local function findCrate(cfg: Config, crateId: string): Crate?
	for _, crate in cfg.Crates do
		if crate.Id == crateId then
			return crate
		end
	end
	return nil
end

-- Only currently affordable, unlocked Scrap crates with known-unpurchased history can guide.
-- Do not infer a first purchase from ownership: free crates and city drops are independent.
function Wind.newCrateAffordable(cfg: Config, data: Data, id: string, rebirths: number): boolean
	local crate = findCrate(cfg, id)
	return crate ~= nil
		and crate.Price > 0
		and type(data.PurchasedCrates) == "table"
		and data.PurchasedCrates[id] == nil
		and Wind.cratePurchaseCost(cfg, data, crate, 1, rebirths) ~= nil
end

function Wind.newCrateGuide(cfg: Config, data: Data, rebirths: number, offered: { [string]: boolean }): Crate?
	local best: Crate? = nil
	for _, crate in cfg.Crates do
		if not offered[crate.Id] and Wind.newCrateAffordable(cfg, data, crate.Id, rebirths) then
			best = crate
		end
	end
	return best
end

-- AUTO OPEN: o que fazer agora com a caixa escolhida. "open" = tem Scrap; "wait" = falta Scrap (continua ligado);
-- "stop" = caixa não existe ou ainda fechada. Caixa toda 5★ também abre: a cópia a mais volta em Scrap.
function Wind.autoCrateState(cfg: Config, data: Data, crateId: string, rebirths: number): string
	local crate = findCrate(cfg, crateId)
	if crate == nil or not Wind.canBuy(cfg, data, crate, rebirths) then
		return "stop"
	end
	return if data.Scrap >= crate.Price then "open" else "wait"
end

-- Resultado de uma cópia vinda de caixa: Result = tipo de addCopy; Scrap = o que de fato foi creditado (0 se nada).
export type CrateResult = { Id: string, Result: string, Scrap: number }

-- Sorteia um objeto da caixa pelo peso e entrega. `roll` em [0, 1). `scrapBack`: Scrap se a cópia já estava no máximo.
local function drawFrom(cfg: Config, data: Data, crate: Crate, roll: number, scrapBack: number): CrateResult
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
	local result, back = Wind.addCopy(cfg, data, chosen, scrapBack)
	return { Id = chosen, Result = result, Scrap = back }
end

-- Caixa grátis (recompensa de entrada): mesmas chances da comprada, sem cobrar. nil = caixa não existe.
function Wind.freeCrate(cfg: Config, data: Data, crateId: string, roll: number): CrateResult?
	local crate = findCrate(cfg, crateId)
	return if crate then drawFrom(cfg, data, crate, roll, 0) else nil
end

-- Compra `count` caixas de Scrap (1 ou cfg.BuyMany) e sorteia o objeto de cada uma pelo peso dos Items.
-- `rolls` = um número em [0, 1) por caixa (quem chama sorteia; aqui continua puro).
-- Devolve true + { CrateResult } (Result = o de addCopy; repetido traz Scrap) ou false + motivo.
function Wind.openCrates(
	cfg: Config,
	data: Data,
	crateId: string,
	amount: number,
	rolls: { number },
	rebirths: number
): (boolean, any)
	local crate = findCrate(cfg, crateId)
	if crate == nil then
		return false, "No such crate"
	end
	local cost, why = Wind.cratePurchaseCost(cfg, data, crate, amount, rebirths)
	if not cost then
		return false, why
	end
	data.Scrap -= cost
	if cost == 0 then
		data.FreeCrates[crateId] = nil
	end
	local results = {}
	if cost == 0 and crateId == cfg.Crates[1].Id and data.Owned[cfg.Gift.Id] == nil then
		-- a caixa de graça do nível 5 sempre traz o objeto com skill
		table.insert(results, { Id = cfg.Gift.Id, Result = Wind.addCopy(cfg, data, cfg.Gift.Id), Scrap = 0 })
	end
	for i = #results + 1, amount do
		local got = drawFrom(cfg, data, crate, rolls[i] or 0, 0)
		if got.Result ~= "new" then -- repetido: Scrap de volta, além da peça ou estrela
			got.Scrap = Wind.copyScrap(cfg, crate, got.Id)
			data.Scrap += got.Scrap
			if got.Result == "max" then
				got.Result = "scrap"
			end
		end
		table.insert(results, got)
	end
	data.PurchasedCrates[crateId] = true -- manual and auto-open both bought it with Scrap
	return true, results
end

-- Only the paid receipt handler may call this for the separate OP crate.
-- All rolls must be valid before any inventory mutation; never silently default a paid roll.
function Wind.openOpCrates(
	cfg: Config,
	data: Data,
	crate: Crate,
	amount: number,
	rolls: { number },
	scrapBack: number
): { CrateResult }?
	if crate.Id ~= "OP" or (amount ~= 1 and amount ~= cfg.BuyMany) or #rolls ~= amount or scrapBack < 1 then
		return nil
	end
	for _, roll in rolls do
		if not (roll >= 0 and roll < 1) then
			return nil
		end
	end
	local results = {}
	for _, roll in rolls do
		table.insert(results, drawFrom(cfg, data, crate, roll, scrapBack))
	end
	return results
end

-- Gears abertos com estes rebirths?
function Wind.gearsUnlocked(cfg: Config, rebirths: number): boolean
	return rebirths >= cfg.GearsUnlock
end

-- Gears ganhos ao chegar neste nº de rebirths. `bars` = XP no rebirth ÷ XP da barra do nível máximo (1 = barra
-- cheia, 3 = três barras). Multiplicador entre 1 e cfg.GearsBarsCap (servidor e prévia do cliente usam esta função).
function Wind.gearsForRebirth(cfg: Config, rebirths: number, bars: number?): number
	if not Wind.gearsUnlocked(cfg, rebirths) then
		return 0
	end
	local base = cfg.GearsPerRebirth + cfg.GearsStep * (rebirths - cfg.GearsUnlock)
	return math.floor(base * math.clamp(bars or 1, 1, cfg.GearsBarsCap))
end

-- A dica e o upgrade real usam a mesma tabela e rejeitam objetos/estrelas invalidos.
function Wind.starUpgradeCost(cfg: Config, id: string, stars: number?, gears: number): (number?, string)
	if stars == nil or stars < 1 or stars % 1 ~= 0 or Wind.find(cfg, id) == nil then
		return nil, "Not owned"
	end
	if stars >= cfg.MaxStars then
		return nil, "Max stars"
	end
	local cost = Wind.gearCost(cfg, id, stars)
	if cost == math.huge or gears < cost then
		return nil, "Need more Gears: Rebirth or Quests"
	end
	return cost, "OK"
end

-- Objetos do jogador que os Gears dele já conseguem melhorar (seta verde no OBJECTS e no cartão).
function Wind.gearReady(cfg: Config, owned: { [string]: Owned }, gears: number): { [string]: boolean }
	local ready = {}
	for id, mine in owned do
		if gears >= Wind.gearCost(cfg, id, mine.Stars) then -- sem preço (5 estrelas) = math.huge
			ready[id] = true
		end
	end
	return ready
end

-- Gear tutorial target: selected equipped affordable first, then equipped order, then equip an affordable owned object.
-- If nobody can be upgraded yet, return an honest gear target/cost rather than guiding an unavailable Upgrade button.
function Wind.gearGuideTarget(
	cfg: Config,
	owned: { [string]: Owned },
	equipped: { string },
	gears: number,
	selected: string?
): (string?, number?, boolean)
	local function costOf(id: string): number?
		local item = owned[id]
		if not item or not Wind.find(cfg, id) or item.Stars < 1 or item.Stars >= cfg.MaxStars then
			return nil
		end
		local cost = Wind.gearCost(cfg, id, item.Stars)
		return if cost < math.huge then cost else nil
	end
	if selected and table.find(equipped, selected) then
		local cost = costOf(selected)
		if cost and gears >= cost then
			return selected, cost, false
		end
	end
	local cheaperEquipped, equippedCost
	for _, id in equipped do
		local cost = costOf(id)
		if cost then
			if gears >= cost then
				return id, cost, false
			elseif not equippedCost or cost < equippedCost then
				cheaperEquipped, equippedCost = id, cost
			end
		end
	end
	local other, otherCost
	for id in owned do
		if table.find(equipped, id) then
			continue
		end
		local cost = costOf(id)
		if cost and (not otherCost or cost < otherCost or (cost == otherCost and id < (other :: string))) then
			other, otherCost = id, cost
		end
	end
	if otherCost and gears >= otherCost then
		return other, otherCost, true
	end
	if equippedCost then
		return cheaperEquipped, equippedCost, false
	end
	return other, otherCost, other ~= nil
end

function Wind.forceStar(cfg: Config, data: Data, id: string): (boolean, string)
	local owned = data.Owned[id]
	if owned == nil then
		return false, "Not owned"
	end
	local cost, why = Wind.starUpgradeCost(cfg, id, owned.Stars, data.Gears)
	if not cost then
		return false, why
	end
	data.Gears -= cost
	owned.Stars += 1
	promote(cfg, id, owned)
	return true, "OK"
end

-- Equipa (ou tira, se já está equipado). Sem slot livre: tira o equipado mais antigo e põe o novo no lugar.
-- Só um objeto com skill por vez: o novo entra no lugar do outro (devolve o id do que saiu).
function Wind.equip(cfg: Config, data: Data, id: string): (boolean, string, string?)
	if data.Owned[id] == nil then
		return false, "Not owned"
	end
	local at = table.find(data.Equipped, id)
	if at then
		table.remove(data.Equipped, at)
		return true, "Unequipped"
	end
	local old = if Wind.activeBuff(cfg, id) then Wind.skillObject(cfg, data) else nil
	if old then
		data.Equipped[table.find(data.Equipped, old) :: number] = id
		return true, "Swapped", old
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
	for kind, cap in cfg.BonusCap or {} do
		(b :: any)[kind] = math.min((b :: any)[kind], cap)
	end
	return b
end

-- Buffs com gatilho (Burst, Auto, Scrap, Skill) dos equipados, com a estrela de cada um.
function Wind.triggers(data: Data, cfg: Config): { { Id: string, Buff: Buff, Stars: number } }
	local list = {}
	for _, id in data.Equipped do
		local object, owned = Wind.find(cfg, id), data.Owned[id]
		if object and owned then
			for _, buff in object.Buffs do
				if
					buff.Kind == "Burst"
					or buff.Kind == "Auto"
					or buff.Kind == "Scrap"
					or buff.Kind == "Skill"
					or buff.Kind == "ScrapPerKill"
					or buff.Kind == "ScrapIncome"
					or buff.Kind == "ClutchHeal"
				then
					table.insert(list, { Id = id, Buff = buff, Stars = owned.Stars })
				end
			end
		end
	end
	return list
end

-- New Object triggers use only a positive server contribution to a direct real building.
function Wind.qualifyingBuilding(class: number, share: number, alive: boolean, fromObject: boolean): boolean
	return alive and not fromObject and class >= 1 and share > 0 and share <= 1
end

function Wind.mailboxScrap(buff: Buff, stars: number, maxStars: number, share: number): number
	return Wind.value(buff.From or 0, buff.To or 0, stars, maxStars) * math.clamp(share, 0, 1)
end

function Wind.incomeRate(buff: Buff, stars: number, maxStars: number, level: number, levelCap: number?): number
	local lv = math.clamp(math.floor(level), 1, levelCap or 24)
	return Wind.value(buff.From or 0, buff.To or 0, stars, maxStars) * (1 + (buff.LevelGrowth or 0) * (lv - 1))
end

function Wind.activeIncome(data: Data, cfg: Config, level: number): (string?, number)
	local winner, rate = nil, 0
	for _, t in Wind.triggers(data, cfg) do
		if t.Buff.Kind == "ScrapIncome" then
			local candidate = Wind.incomeRate(t.Buff, t.Stars, cfg.MaxStars, level, cfg.ObjectEconomy.LevelCap)
			if candidate > rate or (candidate == rate and winner ~= nil and t.Id < winner) then
				winner, rate = t.Id, candidate
			end
		end
	end
	return winner, rate
end

export type IncomeClock = { Id: string?, Token: any, Now: number, Seconds: number, Credit: number }

function Wind.advanceIncome(
	old: IncomeClock?,
	now: number,
	token: any,
	id: string?,
	rate: number,
	eligible: boolean,
	policy: { ActiveGrace: number, MaxDelta: number, Interval: number, LevelCap: number }
): (IncomeClock?, number)
	if not eligible or id == nil then
		return nil, 0
	end
	if old == nil or old.Id ~= id or old.Token ~= token or now < old.Now then
		return { Id = id, Token = token, Now = now, Seconds = 0, Credit = 0 }, 0
	end
	local delta = math.min(now - old.Now, policy.MaxDelta)
	old.Now = now
	local first = math.min(delta, policy.Interval - old.Seconds)
	local payout = 0
	old.Seconds += first
	old.Credit += first * rate / policy.Interval
	if old.Seconds >= policy.Interval then
		payout = old.Credit
		old.Seconds = delta - first
		old.Credit = old.Seconds * rate / policy.Interval
	end
	return old, payout
end

function Wind.clutchHeal(
	buff: Buff,
	stars: number,
	maxStars: number,
	hp: number,
	maxHp: number,
	now: number,
	readyAt: number
): number
	if maxHp <= 0 or hp <= 0 or hp >= maxHp * (buff.Threshold or 0) or now < readyAt then
		return 0
	end
	return math.min(maxHp * (buff.Cap or 0), (maxHp - hp) * Wind.value(buff.From or 0, buff.To or 0, stars, maxStars))
end

export type Target = { Id: number, Box: { number } }

-- Separa os alvos: fora do funil primeiro (na mesma ordem), os que ele já cobre no fim. Devolve também quantos estão fora.
local function clearFirst(cfg: Config, items: { Target }, x: number, z: number, radius: number): ({ Target }, number)
	local clear = (radius * cfg.Aim.Clear) ^ 2
	local out, under = {}, {}
	for _, item in items do
		local box = item.Box
		local nx, nz = math.clamp(x, box[1], box[3]) - x, math.clamp(z, box[2], box[4]) - z
		table.insert(if nx * nx + nz * nz >= clear then out else under, item)
	end
	local outside = #out
	table.move(under, 1, #under, outside + 1, out)
	return out, outside
end

-- Alvo de um golpe automático: fora do funil e na direção (dx, dz); senão fora do funil em qualquer lado; senão o mais
-- perto. `items` da mais perto para a mais longe; nil = nenhum.
function Wind.autoTarget(
	cfg: Config,
	items: { Target },
	x: number,
	z: number,
	dx: number,
	dz: number,
	range: number,
	radius: number
): Target?
	local sorted, clear = clearFirst(cfg, items, x, z, radius)
	for i = 1, clear do
		if Pvp.coneBox(x, z, dx, dz, range, cfg.Aim.MinDot, sorted[i].Box) then
			return sorted[i]
		end
	end
	return sorted[1]
end

-- Alvos da skill do objeto (fora do funil primeiro): `items` = construções que o nível quebra, da mais perto para a mais longe.
function Wind.skillTargets(
	cfg: Config,
	buff: Buff,
	stars: number,
	items: { Target },
	x: number,
	z: number,
	dx: number,
	dz: number,
	radius: number -- raio do tornado
): { number }
	local limit = math.round(Wind.value(buff.TargetsFrom or 1, buff.TargetsTo or 1, stars, cfg.MaxStars))
	local range = Wind.skillRange(cfg, buff, radius)
	local ids: { number } = {}
	local cx, cz = 0, 0
	for _, item in clearFirst(cfg, items, x, z, radius) do
		local box = item.Box
		local hit = Pvp.coneBox(x, z, dx, dz, range, buff.MinDot or 0.5, box)
		if hit and buff.Radius and #ids > 0 then
			local nx, nz = math.clamp(cx, box[1], box[3]) - cx, math.clamp(cz, box[2], box[4]) - cz
			hit = nx * nx + nz * nz <= (radius * buff.Radius + cfg.SkillExtra) ^ 2
		end
		if hit then
			if #ids == 0 then
				cx, cz = (box[1] + box[3]) / 2, (box[2] + box[4]) / 2
			end
			table.insert(ids, item.Id)
			if #ids >= limit then
				break
			end
		end
	end
	return ids
end

function Wind.skillRange(cfg: Config, buff: Buff, radius: number): number
	return radius * (buff.Range or 0) + cfg.SkillExtra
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
			if object and object.Source ~= "City" and object.Source ~= "Crate" and owned.Stars < cfg.MaxStars then
				Wind.addCopy(cfg, data, id)
				table.insert(got, id)
			end
		end
	end
	return got
end

-- Recompensa de entrada: 1x por dia. Dia seguinte ao último soma na sequência; depois do dia maxStreak volta ao 1
-- (ciclo, sem dia novo); pulou um dia, recomeça em 1. Devolve o dia da sequência (1..maxStreak) ou nil se já pegou hoje.
function Wind.login(data: Data, day: number, maxStreak: number): number?
	if day <= data.LoginDay then -- já pegou hoje (ou o relógio recuou: nunca paga duas vezes o mesmo dia)
		return nil
	end
	data.Streak = if data.LoginDay == day - 1 and data.Streak >= 1 then data.Streak % maxStreak + 1 else 1 -- depois do último dia volta ao 1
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

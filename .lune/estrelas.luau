-- ESTIMATIVA da etapa 05 (estrelas e duplicatas): N trajetórias por perfil, sementes repetíveis, com as regras REAIS de
-- Logic/Wind (addCopy, promote, merit, openCrates, freeCrate, forceStar) e a cidade/Config atuais.
-- Uso: lune run estrelas [N] [escalaScrap] [curto]   (padrão 1000, 1, completo; ex.: lune run estrelas 1000 0.5 curto)
-- shortcut: renda NÃO medida em Play. Scrap = Σ classe x contagem da cidade (ScrapPerClass), 1 limpeza da cidade por ciclo
-- (o ciclo é limitado por XP, não por tempo), sem objetos de Scrap equipados, sem perks, solo. Recalibrar com Scrap/ciclo
-- medido no Play (ver DIARIO 05). Contagens do Garden Village de 17/12 (lune run classes): refazer se a cidade mudar.
local process = require("@lune/process")
local Wind = require("../src/shared/Logic/Wind")
local WindConfig = require("../src/shared/Config/WindConfig")

local base = WindConfig :: any
local N = tonumber(process.args[1]) or 1000
local SCALE = tonumber(process.args[2]) or 1 -- sensibilidade da renda de Scrap (a renda real não foi medida)
local SHORT = process.args[3] == "curto"

-- por limpeza da cidade (Garden Village): modelos que caem objeto e totais por classe
local CITY = {
	Car = 295,
	Cone = 181,
	Mailbox = 599,
	Barrel = 246,
	Hydrant = 69,
	Truck = 265,
	IceCreamStand = 24,
	FoodCart = 22,
	Plane = 15,
	OilTank = 17,
	CoolingTower = 3,
	Crane = 1,
	Skyscraper = 9,
	Bus = 13,
	ContainerStack = 171,
}
local SCRAP_CLEAR = 4410 * SCALE -- Σ classe x contagem (C1..C13)
local KILLS_C2 = 1044 -- destruições de classe >= 2 (mérito)
local KILLS_C1 = 1673 -- classe >= 1 (Gears 0,2%)
local GUARANTEE = base.GuaranteeAt

type Profile = { Name: string, Minutes: number, Days: number, Login: number, Policy: string }
local PROFILES: { Profile } = {
	{ Name = "casual", Minutes = 80, Days = 2, Login = 0.6, Policy = "casual" },
	{ Name = "conquistador", Minutes = 50, Days = 0.5, Login = 1, Policy = "achiever" },
	{ Name = "colecionador", Minutes = 60, Days = 0.8, Login = 0.9, Policy = "collector" },
}

-- gerador repetível (mulberry32)
local function rng(seed: number)
	local a = seed % 4294967296
	return function(): number
		a = (a + 0x6D2B79F5) % 4294967296
		local t = bit32.bxor(a, bit32.rshift(a, 15)) * bit32.bor(a, 1) % 4294967296
		t = bit32.bxor(t, (t + bit32.bxor(t, bit32.rshift(t, 7)) * bit32.bor(t, 61)) % 4294967296)
		return bit32.bxor(t, bit32.rshift(t, 14)) / 4294967296
	end
end

local function poisson(rand: () -> number, lambda: number): number
	if lambda <= 0 then
		return 0
	end
	if lambda > 30 then
		return math.max(0, math.floor(lambda + math.sqrt(lambda) * (rand() + rand() + rand() - 1.5) * 2 + 0.5))
	end
	local limit, k, p = math.exp(-lambda), 0, 1
	repeat
		k += 1
		p *= rand()
	until p <= limit
	return k - 1
end

local function copy(t: any): any
	return table.clone(t)
end

local function percentile(list: { number }, q: number): number
	if #list == 0 then
		return 0 / 0
	end
	table.sort(list)
	return list[math.clamp(math.ceil(#list * q), 1, #list)]
end

type Variant = { Name: string, Cfg: any, GearMult: number }
local function variant(name: string, newCosts: boolean, gearMult: number): Variant
	local c = copy(base)
	if not newCosts then
		c.StarCostByRarity = {} -- régua antiga em todas as raridades
		c.CopyScrapPercent = 0
	end
	return { Name = name, Cfg = c, GearMult = gearMult }
end

local SNAPS = { "R1", "R3", "R5", "R7", "R10 chegada", "R10 +3 ciclos" }

type Snap = { Unique: number, UniqueNoR10: number, Maxed: number, Useless: number, ScrapBack: number }

local function trajectory(v: Variant, p: Profile, seed: number)
	local cfg = v.Cfg
	local rand = rng(seed)
	local data = Wind.new(cfg)
	local rank = base.RarityRank
	local minutes, dayAcc, streak, day = 0, 0, 0, 0
	local useless, scrapBack, scrapSpent, gearsSpent = 0, 0, 0, 0
	local firstStar: number? = nil
	local firstMax: { Min: number, Scrap: number, Gears: number }? = nil
	local favorite: string? = nil
	local favorStart: number? = nil
	local favorDone: { Min: number, Gears: number }? = nil
	local favorGears = 0
	local snaps: { [string]: Snap } = {}
	local r = 0

	local function onKind(kind: string, back: number, id: string?)
		if kind == "star" and firstStar == nil then
			firstStar = minutes
		end
		if kind == "max" or kind == "scrap" then
			useless += 1
			scrapBack += back
		end
		local owned = id and data.Owned[id]
		if owned and owned.Stars >= cfg.MaxStars and firstMax == nil then
			firstMax = { Min = minutes, Scrap = scrapSpent, Gears = gearsSpent }
		end
		if id and id == favorite and owned and owned.Stars >= cfg.MaxStars and favorDone == nil then
			favorDone = { Min = minutes - (favorStart or 0), Gears = favorGears }
		end
	end

	local function give(id: string)
		local kind, back = Wind.addCopy(cfg, data, id, 0)
		onKind(kind, back, id)
	end

	local function snap(name: string)
		local unique, noR10, maxed = 0, 0, 0
		for id, owned in data.Owned do
			unique += 1
			local object = Wind.find(cfg, id) :: any
			if object.Unlock ~= 10 then
				noR10 += 1
			end
			if owned.Stars >= cfg.MaxStars then
				maxed += 1
			end
		end
		snaps[name] = { Unique = unique, UniqueNoR10 = noR10, Maxed = maxed, Useless = useless, ScrapBack = scrapBack }
	end

	local function login()
		if rand() > p.Login then
			streak = 0
			return
		end
		streak = streak % cfg.LoginMaxStreak + 1
		local prize = Wind.loginPrize(cfg, streak, 1)
		data.Scrap += prize.Scrap
		if prize.Crate then
			for _ = 1, prize.Count do
				local got = Wind.freeCrate(cfg, data, prize.Crate, rand())
				if got then
					onKind(got.Result, got.Scrap, got.Id)
				end
			end
		end
	end

	local function city()
		local noise = 0.85 + rand() * 0.3
		for template, n in CITY do
			local object = Wind.findByTemplate(cfg, template) :: any
			if object and object.Source == "City" and object.Drop and Wind.itemUnlocked(object, r) then
				local owned = data.Owned[object.Id]
				if owned == nil or owned.Stars < cfg.MaxStars then
					local k = math.floor(n * noise)
					local copies = poisson(rand, k * object.Drop)
					if owned == nil then
						local kills = (data.Kills[object.Id] or 0) + k
						data.Kills[object.Id] = kills
						if copies == 0 and kills >= GUARANTEE then
							copies = 1
						end
					end
					for _ = 1, copies do
						local now = data.Owned[object.Id]
						if now and now.Stars >= cfg.MaxStars then
							break
						end
						give(object.Id)
					end
				end
			end
		end
		-- mérito: 1 objeto de caixa por vez, Merit.Kills destruições de classe >= 2
		local left = math.floor(KILLS_C2 * noise)
		while left > 0 do
			local target: any = nil
			for _, object in cfg.Objects do
				if object.Source == "Crate" and data.Owned[object.Id] == nil and Wind.itemUnlocked(object, r) then
					target = object
					break
				end
			end
			if target == nil then
				break
			end
			local need = cfg.Merit.Kills - (data.Kills[target.Id] or 0)
			if left >= need then
				data.Kills[target.Id] = cfg.Merit.Kills - 1
				local id, kind = Wind.merit(cfg, data, 2, r)
				if id and kind then
					onKind(kind, 0, id)
				end
				left -= need
			else
				data.Kills[target.Id] = (data.Kills[target.Id] or 0) + left
				left = 0
			end
		end
		data.Scrap += SCRAP_CLEAR * noise
		if Wind.gearsUnlocked(cfg, r) then
			data.Gears += poisson(rand, KILLS_C1 * noise * cfg.GearsDrop)
		end
	end

	local function gearStar(id: string): boolean
		local owned = data.Owned[id]
		if owned == nil or owned.Stars >= cfg.MaxStars then
			return false
		end
		local object = Wind.find(cfg, id) :: any
		local raw = Wind.gearCost(cfg, id, owned.Stars)
		local cost = if rank[object.Rarity] >= rank.Rare and rank[object.Rarity] <= rank.Mythic
			then math.ceil(raw * (1 + v.GearMult))
			else raw
		if data.Gears < cost then
			return false
		end
		local c2 = copy(cfg)
		c2.GearCost = { [owned.Stars] = 0 } -- o custo já foi cobrado aqui; forceStar só promove
		c2.GearCostByRarity = {} -- sem tabela por raridade: gearCost cai no GearCost zerado acima
		data.Gears -= cost
		local gears = data.Gears
		Wind.forceStar(c2, data, id)
		data.Gears = gears
		gearsSpent += cost
		if id == favorite then
			favorGears += cost
		end
		if firstStar == nil then
			firstStar = minutes
		end
		onKind("gear", 0, id)
		return true
	end

	local function buy(crate: any, amount: number)
		local before = data.Scrap
		local rolls = { rand(), rand(), rand() }
		local ok, results = Wind.openCrates(cfg, data, crate.Id, amount, rolls, r)
		if ok then
			scrapSpent += crate.Price * amount
			for _, res in results do
				onKind(res.Result, res.Scrap, res.Id)
			end
		else
			data.Scrap = before
		end
		return ok
	end

	local function buyable(): { any }
		local list = {}
		for _, crate in cfg.Crates do
			if Wind.canBuy(cfg, data, crate, r) then
				table.insert(list, crate)
			end
		end
		return list
	end

	local function pickFavorite()
		local best, bestRank = nil, 0
		for id, owned in data.Owned do
			local object = Wind.find(cfg, id) :: any
			local rk = rank[object.Rarity]
			if owned.Stars < cfg.MaxStars and rk <= rank.Mythic and rk >= rank.Epic and rk > bestRank then
				best, bestRank = id, rk
			end
		end
		if best ~= favorite then
			favorite = best
			favorStart = minutes
			favorGears = 0
			favorDone = if favorDone then favorDone else nil
		end
	end

	local function spend()
		if r < 1 then
			return
		end
		local list = buyable()
		if p.Policy == "casual" then
			local newest = list[#list]
			if newest and data.Scrap >= newest.Price then
				buy(newest, 1)
			end
		elseif p.Policy == "achiever" then
			if favorite == nil or (data.Owned[favorite] and data.Owned[favorite].Stars >= cfg.MaxStars) then
				pickFavorite()
			end
			local gearing = favorite ~= nil and gearStar(favorite)
			while gearing do
				gearing = favorite ~= nil and gearStar(favorite)
			end
			local pool = {}
			for _, crate in list do
				for _, item in crate.Items do
					if item.Id == favorite then
						table.insert(pool, crate)
					end
				end
			end
			if #pool == 0 then
				pool = { list[#list] }
			end
			local guard = 0
			while guard < 60 do
				guard += 1
				local crate = pool[1 + math.floor(rand() * #pool)]
				if crate == nil or data.Scrap < crate.Price then
					break
				end
				buy(crate, 1)
			end
		else
			local guard = 0
			while guard < 80 do
				guard += 1
				local crate = list[1 + math.floor(rand() * #list)]
				if crate == nil or data.Scrap < crate.Price then
					break
				end
				buy(crate, if data.Scrap >= crate.Price * cfg.BuyMany then cfg.BuyMany else 1)
			end
			-- Gears no próximo degrau mais barato
			for _ = 1, 20 do
				local pickId, pickCost = nil, math.huge
				for id, owned in data.Owned do
					if owned.Stars < cfg.MaxStars and Wind.gearCost(cfg, id, owned.Stars) < pickCost then
						pickId, pickCost = id, Wind.gearCost(cfg, id, owned.Stars)
					end
				end
				if pickId == nil or not gearStar(pickId) then
					break
				end
			end
		end
	end

	local function cycle()
		dayAcc += p.Days
		while dayAcc >= 1 do
			dayAcc -= 1
			day += 1
			login()
		end
		if r >= 1 then
			city()
		else
			data.Scrap += SCRAP_CLEAR * (0.85 + rand() * 0.3) -- ciclo 0: Scrap existe (travado para gastar até o R1)
		end
		minutes += p.Minutes
		spend()
	end

	for round = 0, 9 do
		r = round
		login() -- dia 0
		cycle()
		if r == 1 or r == 3 or r == 5 or r == 7 then
			snap("R" .. r)
		end
		r = round + 1
		if Wind.gearsUnlocked(cfg, r) then
			data.Gears += Wind.gearsForRebirth(cfg, r, 1)
		end
	end
	snap("R10 chegada")
	for _ = 1, 3 do
		cycle()
	end
	snap("R10 +3 ciclos")
	return snaps, firstStar, firstMax, favorDone, favorite ~= nil
end

local function run(v: Variant)
	print(`\n##### {v.Name}`)
	for pi, p in PROFILES do
		local acc: { [string]: { [string]: { number } } } = {}
		local firstStars, mins, scr, gea, favMin, favGears = {}, {}, {}, {}, {}, {}
		local favReached, maxReached = 0, 0
		for i = 1, N do
			local snaps, firstStar, firstMax, favorDone = trajectory(v, p, pi * 100000 + i)
			for name, s in snaps do
				acc[name] = acc[name] or { Unique = {}, UniqueNoR10 = {}, Maxed = {}, Useless = {}, ScrapBack = {} }
				for k, val in s do
					table.insert(acc[name][k], val)
				end
			end
			if firstStar then
				table.insert(firstStars, firstStar)
			end
			if firstMax then
				maxReached += 1
				table.insert(mins, firstMax.Min)
				table.insert(scr, firstMax.Scrap)
				table.insert(gea, firstMax.Gears)
			end
			if favorDone then
				favReached += 1
				table.insert(favMin, favorDone.Min)
				table.insert(favGears, favorDone.Gears)
			end
		end
		print(`\n== {p.Name} ({N} trajetórias)  mediana [p10-p90]`)
		for _, name in SNAPS do
			local a = acc[name]
			local function f(key: string): string
				local list = a[key]
				return `{percentile(list, 0.5)} [{percentile(list, 0.1)}-{percentile(list, 0.9)}]`
			end
			print(
				string.format(
					"%-14s únicos %-12s (sem R10: %-12s) máx %-10s inúteis %-12s scrap devolvido %s",
					name,
					f("Unique"),
					f("UniqueNoR10"),
					f("Maxed"),
					f("Useless"),
					f("ScrapBack")
				)
			)
		end
		local function g(list: { number }): string
			return if #list == 0
				then "nunca"
				else `{percentile(list, 0.5)} [{percentile(list, 0.1)}-{percentile(list, 0.9)}]`
		end
		print(`1ª evolução (min de jogo): {g(firstStars)}  ({#firstStars}/{N} chegaram)`)
		print(`1º 5★ qualquer ({maxReached}/{N}): min {g(mins)} · Scrap gasto {g(scr)} · Gears gastos {g(gea)}`)
		if p.Policy == "achiever" then
			print(`favorito 5★ ({favReached}/{N}): min desde a escolha {g(favMin)} · Gears nele {g(favGears)}`)
		end
	end
end

run(variant("ANTES: régua antiga (2/3/4/6), 5★ sem crédito", false, 0))
run(variant("PROPOSTA: custo por raridade + 5% Scrap (caixa de Scrap)", true, 0))
for _, m in if SHORT then {} else { 0.1, 0.2, 0.3, 0.4 } do
	run(variant(`PROPOSTA + Gears +{m * 100}% em Rare..Mythic`, true, m))
end

--!strict
-- Presentation only: the server's existing buff arithmetic is the source of all displayed values.
local Wind = if script then require(script.Parent.Wind) else require("./Wind")
local WindConfig = if script then require(script.Parent.Parent.Config.WindConfig) else require("../Config/WindConfig")

type Object = WindConfig.Object
type Buff = WindConfig.Buff

local ObjectDisplay = {}

function ObjectDisplay.upgradeReceipt(value: unknown): Wind.Owned?
	if type(value) ~= "table" then
		return nil
	end
	local rank, pieces = value.Stars, value.Pieces
	if type(rank) ~= "number" or rank < 1 or rank > WindConfig.MaxStars or rank ~= math.floor(rank) then
		return nil
	end
	if type(pieces) ~= "number" or pieces < 0 or pieces >= math.huge or pieces ~= math.floor(pieces) then
		return nil
	end
	return { Stars = rank, Pieces = pieces }
end

-- Receipt and attribute replication are separate: never replace a higher confirmed rank with an older view.
function ObjectDisplay.newestOwned(replicated: Wind.Owned?, confirmed: Wind.Owned?): (Wind.Owned?, boolean)
	if not confirmed then
		return replicated, false
	end
	if replicated and replicated.Stars >= confirmed.Stars then
		return replicated, true
	end
	return confirmed, false
end

function ObjectDisplay.sorted(items: { Object }, ranks: { [string]: number }): { Object }
	local ranked: { { Object: Object, Rank: number, Position: number } } = {}
	for i, item in items do
		ranked[i] = { Object = item, Rank = ranks[item.Rarity] or math.huge, Position = i }
	end
	table.sort(ranked, function(a, b)
		if a.Rank == b.Rank then
			return a.Position < b.Position
		end
		return a.Rank < b.Rank
	end)
	local result: { Object } = {}
	for i, item in ranked do
		result[i] = item.Object
	end
	return result
end

local function buffOf(item: Object, kind: string): Buff?
	for _, buff in item.Buffs do
		if buff.Kind == kind then
			return buff
		end
	end
	return nil
end

local function number(v: number): string
	local fixed = string.format("%.3f", v)
	return (string.gsub((string.gsub(fixed, "0+$", "")), "%.$", ""))
end

local function percent(v: number): string
	return number(v * 100) .. "%"
end

local function buildingCount(n: number): string
	return tostring(n) .. (if n == 1 then " building" else " buildings")
end

local stats: { [string]: { string } } = table.freeze({
	Car = { "Speed" },
	Cone = { "Xp" },
	Truck = { "Hp" },
	IceCreamStand = { "Blast" },
	FoodCart = { "Heal" },
	CoolingTower = { "Hp" },
	ArmoredTruck = { "Speed" },
	Container = { "Hp" },
	Submarine = { "Blast" },
	CruiseShip = { "Xp", "Heal" },
	Bus = { "Xp" },
	Train = { "Speed" },
	Skyscraper = { "Xp", "Hp" },
	Rocket = { "Blast" },
	Satellite = { "Xp" },
	Meteor = { "Speed" },
	MiniBlackHole = { "Xp" },
	Cow = { "Xp" },
	Shark = { "Xp" },
	BabyDragon = { "Xp" },
})
local units: { [string]: string } = table.freeze({
	Speed = "Speed",
	Xp = "XP",
	Hp = "Max HP",
	Blast = "PULL strength",
})
local literal: { [string]: string } = table.freeze({
	Plane = "Bombs buildings",
	CargoShip = "Drops explosive cargo on buildings",
	Cow = "Jumps on buildings",
	Shark = "Bites buildings",
	BabyDragon = "Breathes fire",
})

function ObjectDisplay.describe(item: Object, stars: number?, level: number?, detail: boolean?): string
	local rank = math.clamp(stars or 1, 1, WindConfig.MaxStars)
	local maxStars = WindConfig.MaxStars
	local levelNow = level or 1
	local id = item.Id
	local function between(from: number, to: number): number
		return Wind.value(from, to, rank, maxStars)
	end
	if id == "Mailbox" then
		local scrap = buffOf(item, "ScrapPerKill")
		if scrap then
			local amount = Wind.mailboxScrap(scrap, rank, maxStars, 1)
			local text = "+" .. number(amount) .. " Scrap per direct building kill"
			return if detail then text .. " (full destruction credit)" else text
		end
	end
	if id == "ATM" or id == "BankVault" then
		local income = buffOf(item, "ScrapIncome")
		if income then
			local text = "+"
				.. number(Wind.incomeRate(income, rank, maxStars, levelNow, WindConfig.ObjectEconomy.LevelCap))
				.. " Scrap per active minute"
			return if detail then text .. ". Scales with level; only the best equipped income counts." else text
		end
	end
	if id == "OilTank" then
		local pressure = buffOf(item, "Pressure")
		if pressure then
			local cadence = math.round(between(pressure.EveryFrom or 9, pressure.EveryTo or 6))
			local targets = math.round(between(pressure.TargetsFrom or 2, pressure.TargetsTo or 3))
			return "Pressure blast hits up to "
				.. buildingCount(targets)
				.. " in a line"
				.. " every "
				.. cadence
				.. (if detail then " buildings destroyed" else " kills")
		end
	end
	if id == "Buoy" then
		local heal = buffOf(item, "ClutchHeal")
		if heal then
			local gain = percent(between(heal.From or 0, heal.To or heal.From or 0))
			local threshold = percent(heal.Threshold or 0)
			local text = "Heal " .. gain .. " missing HP on kill below " .. threshold .. " HP"
			return if detail
				then text .. "; max " .. percent(heal.Cap or 0) .. " max HP, " .. number(heal.Cooldown or 0) .. "s cooldown"
				else text
		end
	end
	local parts = {}
	for _, kind in stats[id] or {} do
		local buff = buffOf(item, kind)
		if buff then
			local value = percent(between(buff.From or 0, buff.To or buff.From or 0))
			if kind == "Heal" then
				table.insert(parts, "Heal " .. value .. " max HP on building kill")
			else
				table.insert(parts, "+" .. value .. " " .. units[kind])
			end
		end
	end
	local skill = buffOf(item, "Skill")
	local strike = buffOf(item, "Auto")
	local burst = buffOf(item, "Burst")
	if skill then
		local targets = math.round(between(skill.TargetsFrom or 1, skill.TargetsTo or 3))
		local name = if id == "Plane"
			then "Bombs"
			elseif id == "CargoShip" then "Cargo barrage hits"
			elseif id == "Jet" then "Strafes"
			elseif id == "Rocket" then "Rocket barrage hits"
			elseif id == "MiniBlackHole" then "Singularity hits"
			else "Skyscraper barrage hits"
		table.insert(
			parts,
			name
				.. " up to "
				.. buildingCount(targets)
				.. " ahead"
				.. (if detail then " when you use your skill" else "")
		)
	elseif strike then
		local seconds = between(strike.PeriodFrom or 12, strike.PeriodTo or 8)
		local text = if id == "Satellite" then "Orbital strike" else literal[id] or item.Text
		table.insert(
			parts,
			text .. " every " .. number(seconds) .. "s" .. (if detail then " when a building is in range" else "")
		)
	elseif burst then
		local every = math.round(between(burst.EveryFrom or 8, burst.EveryTo or 5))
		local text = if id == "Meteor"
			then "Meteor blasts"
			elseif id == "Train" then "Explodes buildings"
			else literal[id] or item.Text
		table.insert(parts, text .. " every " .. every .. (if detail then " buildings destroyed" else " kills"))
	elseif literal[id] then
		table.insert(parts, literal[id])
	end
	return if #parts == 0 then item.Text else table.concat(parts, " · ")
end

-- Para que servem os Gears, com o efeito real deste objeto agora e com +1 estrela.
function ObjectDisplay.gearText(item: Object, stars: number, cost: number, level: number?): string
	local now, after = ObjectDisplay.describe(item, stars, level), ObjectDisplay.describe(item, stars + 1, level)
	local gain = if now == after then "" else `: {now} becomes {after}`
	return `Gears make objects stronger. {cost} Gears = +1 star on {item.Name}{gain}.`
end

return ObjectDisplay

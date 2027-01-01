--!strict
-- Presentation only: the server's existing buff arithmetic is the source of all displayed values.
local Wind = if script then require(script.Parent.Wind) else require("./Wind")
local WindConfig = if script then require(script.Parent.Parent.Config.WindConfig) else require("../Config/WindConfig")

type Object = WindConfig.Object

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

export type Line = { Style: string, Text: string } -- Style = chave de WindConfig.BuffColor

local function number(v: number): string
	return (string.gsub(string.format("%.1f", math.floor(v * 10 + 0.5 + 1e-6) / 10), "%.0$", ""))
end

local function percent(v: number): string
	return number(v * 100) .. "%"
end

local unit: { [string]: string } = table.freeze({
	Speed = "SPEED",
	Xp = "XP",
	Hp = "MAX HP",
	Blast = "PULL",
	Heal = "HP PER DESTROY",
})
-- ataques sem nome próprio na Config (os da tecla G usam item.Skill)
local attack: { [string]: string } = table.freeze({
	Barrel = "EXPLOSION",
	Train = "EXPLOSION",
	Crane = "CARGO DROP",
	Helicopter = "CHOPPER STRIKE",
	Satellite = "ORBITAL STRIKE",
	Cow = "COW JUMP",
	Shark = "SHARK BITE",
	BabyDragon = "FIRE BREATH",
	Jet = "STRAFING RUN",
})

local function at(from: number?, to: number?, rank: number): number
	return Wind.value(from or 0, to or from or 0, rank, WindConfig.MaxStars)
end

-- O que o objeto faz, um tópico por buff. key = marca da tecla da skill (" [G]"; "" no toque): o nome dela vem com SKILL. Recarga e alvos ficam de fora: o jogador vê usando.
function ObjectDisplay.lines(item: Object, stars: number?, level: number?, key: string?): { Line }
	local rank = math.clamp(stars or 1, 1, WindConfig.MaxStars)
	local out: { Line } = {}
	for _, buff in item.Buffs do
		local kind, style, text = buff.Kind, buff.Kind, nil :: string?
		local value = at(buff.From, buff.To, rank)
		if unit[kind] then
			text = `+{percent(value)} {unit[kind]}`
		elseif kind == "ClutchHeal" then
			style, text = "Heal", `LOW HP: +{percent(value)} HP PER DESTROY`
		elseif kind == "ScrapPerKill" then
			style, text = "Scrap", `+{number(value)} SCRAP PER DESTROY`
		elseif kind == "ScrapIncome" then
			local rate = Wind.incomeRate(buff, rank, WindConfig.MaxStars, level or 1, WindConfig.ObjectEconomy.LevelCap)
			style, text = "Scrap", `+{math.round(rate)} SCRAP/MIN`
		elseif kind == "Scrap" then
			text = `+{number(value)} SCRAP EVERY {buff.Every or 10} DESTROYS`
		elseif kind == "Burst" then
			style = "Auto"
			text = `{attack[item.Id] or "ATTACK"} EVERY {math.round(at(buff.EveryFrom, buff.EveryTo, rank))} DESTROYS`
		elseif kind == "Auto" then
			text = attack[item.Id] or "ATTACK"
		elseif kind == "Active" or kind == "Skill" then
			style, text = "Skill", item.Skill or attack[item.Id] or "SKILL"
			if kind == "Active" and key then
				text = `SKILL{key}: {text}`
			end
		end
		if text then
			table.insert(out, { Style = style, Text = text })
		end
	end
	return out
end

-- O que a próxima estrela soma. Buff que já é % mostra os pontos a mais; Scrap e recarga, a mudança sobre o valor de hoje.
function ObjectDisplay.gains(item: Object, stars: number): { Line }
	local out: { Line } = {}
	if stars >= WindConfig.MaxStars then
		return out
	end
	local function add(style: string, text: string)
		table.insert(out, { Style = style, Text = text })
	end
	for _, buff in item.Buffs do
		local kind = buff.Kind
		local now, after = at(buff.From, buff.To, stars), at(buff.From, buff.To, stars + 1)
		if unit[kind] or kind == "ClutchHeal" then
			if after > now then
				local heal = kind == "Heal" or kind == "ClutchHeal"
				add(if heal then "Heal" else kind, `+{percent(after - now)} {if heal then "HEAL" else unit[kind]}`)
			end
		elseif kind == "ScrapPerKill" or kind == "ScrapIncome" or kind == "Scrap" then
			add("Scrap", `+{math.round((after / now - 1) * 100)}% SCRAP`)
		elseif kind == "Burst" then
			local less = math.round(at(buff.EveryFrom, buff.EveryTo, stars))
				- math.round(at(buff.EveryFrom, buff.EveryTo, stars + 1))
			if less > 0 then
				add("Auto", `-{less} {if less == 1 then "DESTROY" else "DESTROYS"}`)
			end
		else
			local style = if kind == "Auto" then "Auto" else "Skill"
			if buff.PeriodFrom then
				local wait = at(buff.PeriodFrom, buff.PeriodTo, stars)
				local faster = 1 - at(buff.PeriodFrom, buff.PeriodTo, stars + 1) / wait
				add(style, `-{math.round(faster * 100)}% COOLDOWN`)
			end
			if buff.TargetsFrom then
				local more = math.round(at(buff.TargetsFrom, buff.TargetsTo, stars + 1))
					- math.round(at(buff.TargetsFrom, buff.TargetsTo, stars))
				if more > 0 then
					add(style, `+{more} {if more == 1 then "TARGET" else "TARGETS"}`)
				end
			end
		end
	end
	return out
end

-- Tópicos em RichText: bolinha e texto na cor do buff, a mesma em todos os objetos.
function ObjectDisplay.rich(lines: { Line }): string
	local rows = {}
	for i, line in lines do
		local c = WindConfig.BuffColor[line.Style]
		rows[i] = string.format('<font color="#%02X%02X%02X">• %s</font>', c[1], c[2], c[3], line.Text)
	end
	return table.concat(rows, "\n")
end

-- Para que servem os Gears. O que muda no objeto está no cartão dele (WindClient), na próxima estrela.
function ObjectDisplay.gearText(item: Object, cost: number): string
	return `Gears make objects stronger. {cost} Gears = +1 star on {item.Name}.`
end

return ObjectDisplay

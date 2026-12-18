-- Etapa 06: efeito de cada objeto em 1★ e 5★, agrupado por Kind, com o melhor item original ao lado (uso: lune run objetos)
local WindConfig = require("../src/shared/Config/WindConfig")
local Wind = require("../src/shared/Logic/Wind")

local cfg = WindConfig :: any
local rows: { [string]: { string } } = {}
for _, object in cfg.Objects do
	for _, b in object.Buffs do
		local at1, at5
		if b.From and b.To then
			at1, at5 = Wind.value(b.From, b.To, 1, cfg.MaxStars), Wind.value(b.From, b.To, 5, cfg.MaxStars)
		elseif b.Every then
			at1, at5 = b.From, b.To -- Scrap: a cada Every kills, +From→To
		elseif b.EveryFrom then
			at1, at5 = b.EveryFrom, b.EveryTo
		elseif b.PeriodFrom then
			at1, at5 = b.PeriodFrom, b.PeriodTo
		else
			at1, at5 = b.TargetsFrom, b.TargetsTo
		end
		rows[b.Kind] = rows[b.Kind] or {}
		local tag = if object.Unlock then `R{object.Unlock}` else "orig"
		table.insert(
			rows[b.Kind],
			string.format(
				"  %-14s %-4s %-9s 1★=%s 5★=%s",
				object.Id,
				tag,
				object.Rarity,
				tostring(at1),
				tostring(at5)
			)
		)
	end
end
for kind, list in rows do
	print(kind)
	for _, line in list do
		print(line)
	end
end
print("tetos:", cfg.XpCap, cfg.BonusCap.Speed, cfg.BonusCap.Hp, cfg.BonusCap.Blast, cfg.BonusCap.Heal)

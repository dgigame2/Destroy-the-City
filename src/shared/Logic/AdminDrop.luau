--!strict
-- Prêmio e carga dos eventos ADMIN (vaca na cabeça / pulo do tubarão). Números: MonetizationConfig.EventDrop.
local AdminDrop = {}

export type Kind = "Object" | "Gears" | "Scrap" | "XpBar" | "XpBuff"

-- Um golpe, um prêmio: objeto (se não tem) > Gears (se abertos) > Scrap (se aberto) > XP (barra ou buff, meio a meio).
function AdminDrop.reward(
	roll: () -> number,
	cfg: { DropChance: number, GearChance: number },
	owned: boolean,
	scrapOpen: boolean,
	gearsOpen: boolean
): Kind
	if not owned and roll() < cfg.DropChance then
		return "Object"
	end
	if gearsOpen and roll() < cfg.GearChance then
		return "Gears"
	end
	if scrapOpen then
		return "Scrap"
	end
	return if roll() < 0.5 then "XpBar" else "XpBuff"
end

-- Anel do tubarão, igual para o servidor inteiro: qual volta é (0, 1, ...) e quanto dela já encheu (0..1).
function AdminDrop.cycle(start: number, full: number, now: number): (number, number)
	local turns = math.max(now - start, 0) / full
	local index = math.floor(turns)
	return index, turns - index
end

-- Quanto do trecho a poça já andou (0..1); servidor e cliente usam o mesmo relógio (GetServerTimeNow).
function AdminDrop.progress(start: number, duration: number, now: number): number
	return if duration <= 0 then 1 else math.clamp((now - start) / duration, 0, 1)
end

return AdminDrop

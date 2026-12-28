--!strict
local Onboarding = {}

export type Progress = { FirstDestroy: boolean, EquippedObject: boolean, GearUpgrade: boolean, ObjectSkill: boolean }
export type Step = "waiting" | "buy" | "scrap" | "find" | "equip" | "gear" | "moreGears" | "max" | "complete"

function Onboarding.progress(raw: any, hasEquipped: boolean): Progress
	local saved = if type(raw) == "table" then raw else {}
	return {
		FirstDestroy = saved.FirstDestroy == true,
		EquippedObject = saved.EquippedObject == true or hasEquipped,
		GearUpgrade = saved.GearUpgrade == true,
		ObjectSkill = saved.ObjectSkill == true, -- já usou a skill de um objeto (G)
	}
end

function Onboarding.rebirthReward(previous: number, current: number, scrap: number, gears: number): (number, number?)
	if current ~= previous + 1 then
		return 0, nil
	end
	return if current == 1 then scrap else 0, if current == 2 then gears else nil
end

function Onboarding.step(
	rebirths: number,
	progress: Progress,
	hasObject: boolean,
	canBuy: boolean?,
	scrapMissing: number,
	gearCost: number?,
	gears: number,
	neverBought: boolean? -- nunca comprou caixa com Scrap
): Step?
	if rebirths < 1 then -- só existe o objeto de presente (WindConfig.Gift): ensina a equipar
		return if hasObject and not progress.EquippedObject then "equip" else nil
	end
	-- quem ganhou objeto de outro jeito (pacote, evento) também aprende a comprar a 1ª caixa, se já tem o Scrap
	if neverBought and canBuy and scrapMissing <= 0 then
		return "buy"
	end
	if not progress.EquippedObject or (rebirths >= 2 and not progress.GearUpgrade and not hasObject) then
		if hasObject then
			return "equip"
		elseif canBuy == nil then
			return "waiting"
		elseif not canBuy then
			return "find"
		end
		return if scrapMissing > 0 then "scrap" else "buy"
	end
	if rebirths < 2 then
		return nil
	end
	if progress.GearUpgrade then
		return "complete"
	elseif not gearCost then
		return "max"
	end
	return if gears < gearCost then "moreGears" else "gear"
end

return Onboarding

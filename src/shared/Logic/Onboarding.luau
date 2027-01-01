--!strict
local Onboarding = {}

export type Progress = {
	FirstDestroy: boolean,
	EquippedObject: boolean,
	GearUpgrade: boolean,
	ObjectSkill: boolean,
	ScrapCrate: boolean,
}
export type Step = "skill" | "waiting" | "buy" | "scrap" | "find" | "equip" | "gear" | "moreGears" | "max" | "complete"

function Onboarding.progress(raw: any, hasEquipped: boolean): Progress
	local saved = if type(raw) == "table" then raw else {}
	return {
		FirstDestroy = saved.FirstDestroy == true,
		EquippedObject = saved.EquippedObject == true or hasEquipped,
		GearUpgrade = saved.GearUpgrade == true,
		ObjectSkill = saved.ObjectSkill == true, -- já usou a skill de um objeto (G)
		ScrapCrate = saved.ScrapCrate == true, -- já comprou uma caixa com Scrap (a de graça não conta)
	}
end

function Onboarding.rebirthReward(previous: number, current: number, scrap: number, gears: number): (number, number?)
	if current ~= previous + 1 then
		return 0, nil
	end
	return if current == 1 then scrap else 0, if current == 1 then gears else nil
end

-- Antes do 1º rebirth, a partir de `minLevel`: "save" = juntando Scrap para a 1ª caixa; "buy" = já dá para comprar.
-- Com a caixa de graça ainda fechada, ou caixas bloqueadas na conta, não há lição.
function Onboarding.scrapLesson(
	level: number,
	minLevel: number,
	rebirths: number,
	bought: boolean,
	canBuy: boolean?,
	freeCrate: boolean,
	scrap: number,
	price: number
): ("save" | "buy")?
	if rebirths > 0 or level < minLevel or bought or not canBuy or freeCrate then
		return nil
	end
	return if scrap >= price then "buy" else "save"
end

-- Scrap de uma construção durante a lição "save": a parte `share` do preço da caixa, mas o extra para no preço (nunca vira fonte infinita).
function Onboarding.lessonScrap(gain: number, share: number, scrap: number, price: number): number
	return math.max(gain, math.min(math.ceil(price * share), price - scrap))
end

-- Antes do 1º rebirth, um passo por vez: abrir a caixa de graça (sempre traz um objeto com skill) -> equipar -> usar a
-- skill -> nil. `scrapReady` = hora de comprar com Scrap (scrapLesson). `waited` = último passo cujo tempo acabou: passa para o próximo sem ter feito.
function Onboarding.first(
	progress: Progress,
	hasObject: boolean,
	canBuy: boolean?,
	freeCrate: boolean,
	waited: string?,
	scrapReady: boolean?
): Step?
	if freeCrate and canBuy ~= false and waited == nil then
		return if canBuy then "buy" else "waiting" -- a permissão ainda não chegou
	elseif hasObject and not progress.EquippedObject and (waited == nil or waited == "buy") then
		return "equip"
	elseif scrapReady then
		return "buy"
	elseif progress.EquippedObject and not progress.ObjectSkill and waited ~= "skill" then
		return "skill"
	end
	return if freeCrate and canBuy then "buy" else nil -- não abriu a tempo: continua disponível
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
	if rebirths < 1 then -- antes do 1º rebirth quem manda é Onboarding.first
		return nil
	end
	-- quem ganhou objeto de outro jeito (pacote, evento) também aprende a comprar a 1ª caixa, se já tem o Scrap
	if neverBought and canBuy and scrapMissing <= 0 then
		return "buy"
	end
	if not progress.EquippedObject or (not progress.GearUpgrade and not hasObject) then
		if hasObject then
			return "equip"
		elseif canBuy == nil then
			return "waiting"
		elseif not canBuy then
			return "find"
		end
		return if scrapMissing > 0 then "scrap" else "buy"
	end
	if progress.GearUpgrade then
		return "complete"
	elseif not gearCost then
		return "max"
	end
	return if gears < gearCost then "moreGears" else "gear"
end

return Onboarding

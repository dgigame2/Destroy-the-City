--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Onboarding = require(Shared.Logic.Onboarding)
local Wind = require(Shared.Logic.Wind)
local ObjectDisplay = require(Shared.Logic.ObjectDisplay)

local TutorialLocalization = require(script.Parent.TutorialLocalization)

local Coach = {}
export type Step = Onboarding.Step | "equipForUpgrade"

function Coach.read(
	cfg: Wind.Config,
	rebirths: number,
	data: any,
	scrap: number,
	gears: number,
	policy: any,
	inCrates: boolean,
	level: number,
	selected: string?,
	early: boolean, -- antes do 1º rebirth: Onboarding.first
	waited: string?
): (Step?, string?, string?, string?) -- passo, dica da janela, objeto da dica, aviso com a janela fechada
	local owned = data.Owned or {}
	local equipped = data.Equipped or {}
	local progress = Onboarding.progress(data.Onboarding, #equipped > 0)
	local free = data.FreeCrates ~= nil and data.FreeCrates[cfg.Crates[1].Id] == true
	local missing = if free then 0 else math.max(0, cfg.Crates[1].Price - scrap)
	local upgradeId, cost, equipNeeded = Wind.gearGuideTarget(cfg, owned, equipped, gears, selected)
	local firstId
	for id in owned do
		if Wind.usable(cfg, id, rebirths) then
			firstId = if not firstId or id < firstId then id else firstId
		end
	end
	local gift = (cfg :: any).Gift.Id
	if early and owned[gift] then
		firstId = gift -- o presente do nível 5 tem skill (G), que é o passo seguinte
	end
	local canBuy: boolean? = nil
	if policy ~= nil then
		canBuy = policy == false
	end
	local step = if early
		then Onboarding.first(progress, firstId ~= nil, canBuy, free, waited)
		else Onboarding.step(
			rebirths,
			progress,
			firstId ~= nil,
			canBuy,
			missing,
			cost,
			gears,
			free or (type(data.PurchasedCrates) == "table" and next(data.PurchasedCrates) == nil)
		)
	if step == "buy" then
		return step,
			if free
				then "FREE crate! It always has an object with a SKILL."
				elseif inCrates then "Tap BUY 1 on Neighborhood Crate. You get 1 object with a bonus."
				else "You have the Scrap for a crate. Open CRATES.",
			nil,
			nil -- com a janela fechada quem chama é a seta do RebirthGuide
	elseif step == "scrap" then
		return step,
			TutorialLocalization.format(
				"tutorial_objects_need_scrap",
				{ amount = missing },
				`Earn {missing} more Scrap for your first crate. Break buildings and finish Quests.`
			),
			nil,
			TutorialLocalization.format(
				"tutorial_objects_earn_scrap",
				{ amount = missing },
				`Break buildings to earn Scrap. Your first crate needs {missing} more.`
			)
	elseif step == "equip" then
		return step,
			if inCrates
				then "Open INVENTORY. Tap EQUIP: the bonus only works on equipped objects."
				else "Tap EQUIP: objects only work when equipped.",
			firstId,
			nil
	elseif step == "gear" then
		local object = Wind.find(cfg, upgradeId :: string) :: any
		if equipNeeded then
			return "equipForUpgrade",
				"Equip " .. object.Name .. " first, then use your Gears to upgrade it.",
				upgradeId,
				nil
		end
		return step, ObjectDisplay.gearText(object, owned[upgradeId].Stars, cost :: number, level), upgradeId, nil -- idem: aviso GEARS UNLOCKED! + seta do RebirthGuide
	elseif step == "moreGears" then
		local missingGears = (cost or 0) - gears
		if equipNeeded then
			local obj = Wind.find(cfg, upgradeId :: string) :: any
			local hint = "Earn " .. missingGears .. " more Gears, then equip " .. obj.Name .. " to upgrade it."
			return step, hint, upgradeId, hint
		end
		return step,
			nil, -- sem faixa dentro da janela (usuário, 28/12)
			upgradeId,
			TutorialLocalization.format(
				"tutorial_objects_earn_gears",
				{ amount = missingGears },
				`Gears make objects stronger. You need {missingGears} more for +1 star.`
			)
	elseif step == "find" then
		return step,
			"Crates are not available. Break buildings to find an object.",
			nil,
			"Break buildings to find your first object!"
	elseif step == "max" then
		return step, "Your objects have all their stars. Gears can upgrade your next object.", nil
	end
	return step, nil, nil, nil
end

return Coach

--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Onboarding = require(Shared.Logic.Onboarding)
local Wind = require(Shared.Logic.Wind)
local ObjectDisplay = require(Shared.Logic.ObjectDisplay)

local TutorialLocalization = require(script.Parent.TutorialLocalization)

local Coach = {}
export type Step = Onboarding.Step

function Coach.read(
	cfg: Wind.Config,
	rebirths: number,
	data: any,
	scrap: number,
	gears: number,
	policy: any,
	inCrates: boolean,
	level: number
): (Step?, string?, string?, string?) -- passo, dica da janela, objeto da dica, aviso com a janela fechada
	local owned = data.Owned or {}
	local equipped = data.Equipped or {}
	local progress = Onboarding.progress(data.Onboarding, #equipped > 0)
	local missing = math.max(0, cfg.Crates[1].Price - scrap)
	local cost, upgradeId, firstId
	for id, mine in owned do
		firstId = if not firstId or id < firstId then id else firstId
		if mine.Stars < cfg.MaxStars and Wind.find(cfg, id) then
			local price = Wind.gearCost(cfg, id, mine.Stars)
			if not cost or price < cost or (price == cost and (upgradeId == nil or id < upgradeId)) then
				cost, upgradeId = price, id
			end
		end
	end
	local step = Onboarding.step(
		rebirths,
		progress,
		firstId ~= nil,
		if policy == nil then nil else policy == false,
		missing,
		cost,
		gears
	)
	if step == "buy" then
		return step,
			if inCrates
				then "Tap BUY 1 on Neighborhood Crate. You get 1 object with a bonus."
				else "You have the Scrap for a crate. Open CRATES.",
			nil,
			"You have the Scrap for your first crate! Tap OBJECTS."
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
				else "Tap EQUIP: the bonus only works on equipped objects.",
			firstId,
			"Tap OBJECTS and equip your object to get its bonus."
	elseif step == "gear" then
		local object = Wind.find(cfg, upgradeId :: string) :: any
		return step,
			ObjectDisplay.gearText(object, owned[upgradeId].Stars, cost :: number, level),
			upgradeId,
			TutorialLocalization.format(
				"tutorial_objects_use_gears",
				{ amount = cost or 0 },
				`Gears make objects stronger! Tap OBJECTS: {cost} Gears = +1 star.`
			)
	elseif step == "moreGears" then
		local missingGears = (cost or 0) - gears
		return step,
			TutorialLocalization.format(
				"tutorial_objects_need_gears",
				{ amount = missingGears },
				`Gears add stars to objects. More stars = stronger. Get {missingGears} more from Gear Quests or a rebirth.`
			),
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

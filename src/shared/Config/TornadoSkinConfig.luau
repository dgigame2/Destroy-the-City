--!strict
-- O Breeze Dragon antigo serve de fallback até seu V3 estar completo em SkillAssets.
local models: { [string]: string } = {
	Candy = "Breeze_CandySwirl",
	Dragon = "Breeze_PurpleBabyDragon",
}
local candyForms: { [string]: string } = {
	["Dust Devil"] = "Dust_Devil_CandySwirl",
	["Tornado"] = "Tornado_CandySwirl",
	["Supertornado"] = "Supertornado_CandySwirl",
	["Hurricane"] = "Hurricane_CandySwirl",
	["Typhoon"] = "Typhoon_CandySwirl",
	["Firenado"] = "Firenado_CandySwirl",
	["Void Storm"] = "Void_Storm_CandySwirl",
	["Ash Twister"] = "Ash_Twister_CandySwirl",
	["Maelstrom"] = "Maelstrom_CandySwirl",
	["Reefbreaker"] = "Reefbreaker_CandySwirl",
	["Twin Vortex"] = "Twin_Vortex_CandySwirl",
	["Obsidian Fang"] = "Obsidian_Fang_CandySwirl",
	["Magma Titan"] = "Magma_Titan_CandySwirl",
}
local dragonForms: { [string]: string } = {
	["Breeze"] = "Breeze_GalaxyDragonV3",
	["Dust Devil"] = "Dust_Devil_GalaxyDragonV3",
	["Tornado"] = "Tornado_GalaxyDragonV3",
	["Supertornado"] = "Supertornado_GalaxyDragonV3",
	["Hurricane"] = "Hurricane_GalaxyDragonV3",
	["Typhoon"] = "Typhoon_GalaxyDragonV3",
	["Firenado"] = "Firenado_GalaxyDragonV3",
	["Void Storm"] = "Void_Storm_GalaxyDragonV3",
	["Ash Twister"] = "Ash_Twister_GalaxyDragonV3",
	["Maelstrom"] = "Maelstrom_GalaxyDragonV3",
	["Reefbreaker"] = "Reefbreaker_GalaxyDragonV3",
	["Twin Vortex"] = "Twin_Vortex_GalaxyDragonV3",
	["Obsidian Fang"] = "Obsidian_Fang_GalaxyDragonV3",
	["Magma Titan"] = "Magma_Titan_GalaxyDragonV3",
}
local formModels: { [string]: { [string]: string } } = {
	Candy = table.freeze(candyForms),
	Dragon = table.freeze(dragonForms),
}
return table.freeze({
	Attribute = "EquippedTornadoSkin",
	Default = "Default",
	Form = "Breeze",
	Models = table.freeze(models),
	FormModels = table.freeze(formModels),
	Parts = table.freeze({ "Outer", "Inner", "Base", "Wind", "Leaves", "Core" }),
})

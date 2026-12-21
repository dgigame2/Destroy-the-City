--!strict
-- Capturas dos modelos Candy Swirl aprovados; os IDs sao imagens da conta do jogo.
local candy: { [string]: string } = {
	["Breeze"] = "rbxassetid://139632597911979",
	["Dust Devil"] = "rbxassetid://95740865439189",
	["Tornado"] = "rbxassetid://111733585624478",
	["Supertornado"] = "rbxassetid://135093205998608",
	["Hurricane"] = "rbxassetid://73331939205343",
	["Typhoon"] = "rbxassetid://93211425801697",
	["Firenado"] = "rbxassetid://85296791101468",
	["Void Storm"] = "rbxassetid://110739147993932",
	["Ash Twister"] = "rbxassetid://97399834381785",
	["Maelstrom"] = "rbxassetid://133065357871069",
	["Reefbreaker"] = "rbxassetid://98929367666559",
	["Twin Vortex"] = "rbxassetid://108388225466383",
	["Obsidian Fang"] = "rbxassetid://138306947700715",
	["Magma Titan"] = "rbxassetid://135359189537823",
}
-- GALAXY_V3_ART_BEGIN
local dragon: { [string]: string } = {
	["Breeze"] = "rbxassetid://73785455371799",
	["Dust Devil"] = "rbxassetid://105072224041849",
	["Tornado"] = "rbxassetid://98577951950560",
	["Supertornado"] = "rbxassetid://132355598651833",
	["Hurricane"] = "rbxassetid://114822366425501",
	["Typhoon"] = "rbxassetid://93123424771306",
	["Firenado"] = "rbxassetid://104902967837127",
	["Void Storm"] = "rbxassetid://79339601110724",
	["Ash Twister"] = "rbxassetid://103655039930787",
	["Maelstrom"] = "rbxassetid://132049372586307",
	["Reefbreaker"] = "rbxassetid://128068570128759",
	["Twin Vortex"] = "rbxassetid://100709269448311",
	["Obsidian Fang"] = "rbxassetid://74427647038717",
	["Magma Titan"] = "rbxassetid://140563897259387",
}
-- GALAXY_V3_ART_END
return table.freeze({ Candy = table.freeze(candy), Dragon = table.freeze(dragon) })

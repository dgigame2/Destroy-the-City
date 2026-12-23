--!strict
-- Arte aprovada em assets/ui/emoji-replacements/Aprovados/PNG. Preencha IDs após importar;
-- vazio mantém o visual anterior. A seta é a arte apontando para cima (a UI rotaciona).
local WindConfig = require(script.Parent.WindConfig)

local ids: { [string]: string } = {
	Crown = "rbxassetid://127136735011686", -- Coroa.png
	Lock = "rbxassetid://71206897638516", -- Cadeado.png
	StormOrb = "rbxassetid://123147044531091", -- StormOrb.png
	Reward = "rbxassetid://110384490303475", -- Recompensa.png
	SafeZone = "rbxassetid://94601061305767", -- SafeZone.png
	Arrow = "rbxassetid://95220232332200", -- SetaCima.png
	-- setas de guia (assets/ui/guia/desenhar.py): cinza, o jogo dá a cor
	GuideChevron = "rbxassetid://129783857010341", -- SetaChao.png
	GuideArrow = "rbxassetid://139050721187809", -- SetaAlvo.png
	StarFull = "rbxassetid://119694264329903", -- EstrelaCheia.png
	StarEmpty = "rbxassetid://86982870328942", -- EstrelaVazia.png
}
for _, object in WindConfig.Objects do
	if object.Id == "Cow" or object.Id == "Shark" then
		ids[object.Id] = object.Icon
	end
end
return table.freeze(ids)

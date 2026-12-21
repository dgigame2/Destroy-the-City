--!strict
-- Visual de malha do Coral Crush (client/City/CoralMeshFx). Só aparência: dano, alcance e duração em Config/SkillConfig.
-- Malha = assets/blender/build_coral.py -> Coral.glb (base de raio ~20 studs em escala 1, coral central 36,3 de altura),
-- 5 peças, cada uma MeshPart em ReplicatedStorage.Assets (assets/malhas.luau, "M_Coral_<Peça>").
-- Offset = centro da caixa da peça em relação ao centro da BASE do coral (studs, escala 1, eixos do Roblox), medido
-- nas malhas importadas: o Roblox recentra cada malha na própria caixa e o import girou 180° em Y (X e Z com sinal
-- trocado em relação ao glTF). Frente do coral (estrela, cracas, esponjas) = +Z local, virada para quem soltou o Q.
-- Sem as peças essenciais em Assets, CoralMeshFx.new devolve nil e o SkillFx usa o coral de Parts (ReefCoralFx).

return table.freeze({
	Prefix = "M_Coral_",
	Texture = "rbxassetid://130110148495328", -- Coral_Palette.png (Image)
	Material = "SmoothPlastic",
	ModelRadius = 20, -- raio da base da malha em escala 1: escala = raio da zona / isto (nível 21: R ~84 => x4,2)
	Height = 0, -- sobe/desce o coral inteiro (studs em escala 1): se ficar afundado, aumente; flutuando, diminua
	Yaw = 0, -- graus extras em volta do Y (0 = frente virada para quem soltou)
	Overshoot = 1.2, -- "back" do crescimento (0 = sem passar do tamanho)
	SinkSeconds = 0.4, -- nos últimos segundos da skill afunda e encolhe
	SinkDepth = 12, -- quanto afunda no fim (studs em escala 1)
	LastBranchShrink = 0.6,
	LastBranchSink = 2,
	LastBranchTilt = 6,
	LastBranchFade = 0.15,
	Shrink = 0.7, -- no fim encolhe até 1 - isto do tamanho
	LowFx = 0.6, -- Options.fxScale() abaixo disto (qualidade Low = 0,5): sem as peças Optional
	Pieces = table.freeze({
		-- Delay/Time em segundos desde o Q; a skill dura 1,5 s, então tudo termina antes do fim (1,1 s). Ordem: rochas, depois do menor ao maior (detalhes, discos, galhos laterais, galho central)
		Rochas = table.freeze({
			Delay = 0,
			Time = 0.3,
			Offset = table.freeze({ -0.001, 5.034, -1.545 }),
			Optional = false,
		}),
		Galhos_Central = table.freeze({
			Delay = 0.39,
			Time = 0.26,
			Offset = table.freeze({ 0.911, 17.866, -2.777 }),
			Optional = false,
		}),
		Galhos_Lados = table.freeze({
			Delay = 0.26,
			Time = 0.29,
			Offset = table.freeze({ -0.374, 8.582, -7.065 }),
			Optional = false,
		}),
		Discos = table.freeze({
			Delay = 0.21,
			Time = 0.25,
			Offset = table.freeze({ -0.536, 4.741, -1.409 }),
			Optional = true,
		}),
		Detalhes = table.freeze({
			Delay = 0.14,
			Time = 0.25,
			Offset = table.freeze({ 0.505, 4.988, 6.132 }),
			Optional = true, -- some na qualidade baixa
		}),
	}),
})

--!strict
-- Placas de ranking global na SAFE ZONE (server/Leaderboards + Logic/LeaderboardMath).
-- Modelo: assets/blender/Leaderboard (Leaderboard.fbx, já em studs finais: 19,2 x 29,3 x 20,1; frente para -Z;
-- origem no centro da base, no chão). Enquanto ReplicatedStorage.SkillAssets não tiver um Model "Leaderboard" com as
-- malhas carregadas (Builder.prefab), o servidor monta uma placa simples de peças com as MESMAS medidas.
-- Quando o modelo for importado (Model "Leaderboard" em assets/skills), ele é usado sozinho, sem mudar código.
-- Medidas do desenho (Layout) em studs do modelo (escala 1), x = direita de quem olha de frente, y = altura.
return table.freeze({
	Prefab = "Leaderboard", -- nome do Model em ReplicatedStorage.SkillAssets
	YawOffset = 0, -- graus: corrige se o modelo importado ficar de costas (180) ou de lado (90)
	Scale = 1.5, -- placa no mundo: 28,8 x 44 x 30 studs (fixa; não cresce com o tornado)
	Top = 10,
	Hidden = table.freeze({ 509787337, 468632439 }), -- contas de teste (jvfontana, dgigame): fora das duas listas
	Attribute = "Top", -- ReplicatedStorage: "TopXp" e "TopKills" = lista em JSON para a janela TOP 10
	KillsAttribute = "SavedKills", -- jogador: kills de antes desta sessão
	FlushSeconds = 60, -- grava kills/XP de quem está no servidor (e ao sair / fechar)
	RefreshSeconds = 90, -- relê o top 10 de cada placa
	Ring = 0.73, -- distância ao centro da praça, fração do raio (~110 studs no GardenVillage)
	-- Angle: graus a partir de +X girando para +Z (270 = norte). Entradas da praça em 0/90/180/270 e
	-- nascimentos em 22,5 + 45k: as placas ficam a 30 graus da entrada norte, viradas para o centro.
	Boards = table.freeze({
		table.freeze({ Stat = "Xp", Title = "MOST XP", Store = "TopXp", Angle = 240 }),
		table.freeze({ Stat = "Kills", Title = "MOST KILLS", Store = "TopKills", Angle = 300 }),
	}),
	Layout = table.freeze({
		Size = table.freeze({ 19.2, 29.3, 20.1 }),
		Panel = table.freeze({ Width = 13.2, Bottom = 4.2, Top = 24.2 }),
		Front = -0.62, -- profundidade da face das linhas (um pouco à frente de -0,56)
		Rows = table.freeze({ Top = 22.48, Step = 1.84, Height = 1.54 }), -- centro da linha i = Top - i * Step
		Rank = table.freeze({ -6.0, -4.5 }), -- "#N" (só na placa simples: o modelo já tem os números)
		Name = table.freeze({ -4.4, 0.9 }),
		-- o vão 3,5..4,6 do modelo tem só 1,1 stud: o número fica à direita do nome, antes do avatar (legível)
		Value = table.freeze({ 0.9, 2.35 }),
		Avatar = table.freeze({ X = 2.9, Radius = 0.47 }),
		Title = table.freeze({ X = 0.9, Y = 26.75, Width = 12.6, Height = 2.3, Front = -0.75 }),
	}),
	Colors = table.freeze({
		Title = table.freeze({ 255, 140, 26 }), -- laranja do letreiro (cobre o "LEADERBOARD" do modelo)
		Text = table.freeze({ 255, 255, 255 }),
		Value = table.freeze({ 255, 214, 64 }),
		-- só na placa simples
		Frame = table.freeze({ 70, 120, 200 }),
		Panel = table.freeze({ 20, 36, 84 }),
		Row = table.freeze({ 44, 86, 170 }),
		First = table.freeze({ 240, 190, 40 }),
		Base = table.freeze({ 225, 228, 236 }),
	}),
})

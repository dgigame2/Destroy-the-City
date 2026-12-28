--!strict
-- Skills (Q) de cada forma do tornado: uma por forma (Forms[i] usa Skills[i]). Lógica em Logic/Skills.
-- Toda skill é uma ou mais "zonas" que se movem; tudo em RAIOS do tornado de quem usa (cresce com o nível)
-- e o dano é proporcional a quem usa (iguais = equilibrado):
--   Move: "Line" anda na direção do Q (Speed raios/s, até Travel raios; Wobble = zigue-zague)
--         "Self" segue o tornado · "Fixed" fica parada (Ahead raios à frente) · "Orbit" gira em volta
--         (Count zonas a Orbit raios, Spin rad/s; volta ao centro nos últimos Return segundos)
--   Size = raio da zona (raios); Grow = cresce até +Grow no fim (buraco negro)
--   CityRate = x o dano passivo por segundo na cidade
--   Pull = studs/s puxando tornados para o centro da zona (negativo = empurra para fora);
--   Drag = studs/s arrastando na direção do Q
--   Burst (no fim): Size raios, City x dano passivo; cresce com o que a skill destruiu:
--   x(1 + min(destruídos, Cap) * PerItem)
--   Trail = deixa rastro (fogo) que dura TrailSeconds e dá TrailRate x dano passivo por segundo
--     (TrailHidden = o rastro só dá dano, sem desenho)
--   Orbs = { Cap } recolhe as orbs do dono na zona (até Cap por tick) · NoDebris = o que cai na zona não deixa destroços
--   Aim = mirada no chão (mouse; no celular o último toque nos TapSeconds): a skill fica parada no ponto,
--     até Range raios do tornado. Sem ponto, vale o Move normal

local function skill(t: { [string]: any }): any
	return table.freeze(t)
end

return table.freeze({
	-- 1. Breeze — Wind Burst: rajada que empurra
	skill({
		Name = "Wind Burst",
		Info = "A WIND BLAST THAT FLIES AHEAD", -- tela NEW TORNADO
		Look = "Breeze", -- visual em Parts/malhas (client/City/SkillLooks); sem as malhas cai nas partículas
		VisualModel = table.freeze({ Name = "Wind_Burst", Spin = 0 }),
		Color = { 220, 240, 255 },
		Cooldown = 4,
		Move = "Line",
		Speed = 5,
		Travel = 7,
		Size = 0.9, -- tamanho do DESENHO (SkillFx usa Skills.drawn: sem Hit)
		-- hitbox cobrindo o desenho todo (16/12): o feixe sai até ~4,7 raios à frente do ponto da zona e é largo;
		-- centro adiantado de From a To raios e raio 1,15 (antes 0,9 no ponto, sem alcançar a ponta do desenho)
		Hit = table.freeze({ From = 0.3, To = 4.0, Size = 1.15 }),
		CityRate = 4.2,
		Pull = -40,
	}),
	-- 2. Dust Devil — Dust Dash: redemoinho que corre em linha e estoura no fim
	skill({
		Name = "Dust Dash",
		Info = "DASH AHEAD AND BURST AT THE END", -- tela NEW TORNADO
		Look = "Dust", -- client/City/SkillLooks (funil, nuvem arrastada e burst de chão)
		VisualModel = table.freeze({ Name = "Dust_Dash", Impact = "Dust_Dash_Impact", Spin = 3 }),
		Color = { 222, 196, 150 },
		Cooldown = 8,
		Move = "Self", -- o próprio tornado corre: quem anda é o jogador, com SpeedBoost de velocidade
		Duration = 1.4,
		SpeedBoost = 2.6,
		Size = 0.9,
		CityRate = 4.8,
		Pull = 15,
		Burst = { Size = 1.5, City = 2.9, Cap = 20, PerItem = 0.05 },
	}),
	-- 3. Tornado — Vortex Slam: suga em volta e explode com o que juntou
	skill({
		Name = "Vortex Slam",
		Info = "PULLS EVERYTHING IN, THEN EXPLODES", -- tela NEW TORNADO
		Fx = "VortexSlam", -- visual próprio: client/City/VortexSlamFx
		VisualModel = table.freeze({ Name = "Vortex_Slam", Impact = "Vortex_Slam_Impact", Spin = 3 }),
		Color = { 200, 210, 230 },
		Cooldown = 10,
		Move = "Self",
		Duration = 2.5,
		Size = 2.2,
		CityRate = 1.2,
		Pull = 35,
		Burst = { Size = 2.5, City = 2.5, Cap = 30, PerItem = 0.04 },
	}),
	-- 4. Supertornado — Thunder Strike: um raio cai no ponto mirado (sem mira: 3 raios à frente). Sem dano contínuo:
	-- o golpe é a "explosão", Duration depois do aviso no chão. Área = 2x a de um mini tornado do antigo Twin
	-- Cyclones (0,8); City = o que um alvo levava inteiro sob um mini tornado (5 x 4 s + 5 do estouro).
	skill({
		Name = "Thunder Strike",
		Info = "LIGHTNING STRIKES WHERE YOU AIM", -- tela NEW TORNADO
		Fx = "Lightning", -- client/City/LightningFx
		VisualModel = table.freeze({ Spin = 0 }),
		Color = { 170, 215, 255 },
		Cooldown = 4.5, -- 16/12: era 12 (pedido do Carlos 4-5 s); dano 25x -> 15x (meio-termo, decisão do Carlos)
		Move = "Fixed",
		Ahead = 3,
		Duration = 0.35,
		Size = 1.6,
		CityRate = 0,
		Aim = table.freeze({ Range = 6, TapSeconds = 4 }),
		Burst = { Size = 1.6, City = 15, Cap = 0, PerItem = 0 },
	}),
	-- 5. Hurricane — Eye of the Storm: CHUVA. Uma nuvem segue o tornado e a zona (mesma área de antes) vai dando
	-- dano contínuo na cidade enquanto durar; sem puxão e sem explosão no fim.
	-- Balanço (14/12): antes 5 s x 0,8 = 4,0 + estouro 1,9 x (1 a 2) = 5,9 a 7,8 dano-por-segundo-do-tornado no total, parada no lugar;
	-- agora 7 s x 1,0 = 7,0 (a zona anda com o tornado, por isso sem o bônus de destruídos). Recarga igual.
	skill({
		Name = "Eye of the Storm",
		Info = "A STORM CLOUD RAINS DAMAGE AROUND YOU", -- tela NEW TORNADO
		Fx = "Rain", -- client/City/RainFx (nuvem 3D que segue o tornado + chuva); sem a malha usa nuvem simples
		Look = "Eye", -- só de reserva se o RainFx falhar
		VisualModel = table.freeze({ Name = "Eye_Of_The_Storm", Impact = "Eye_Of_The_Storm_Impact", Spin = 3 }),
		Color = { 70, 90, 150 },
		Cooldown = 15,
		Move = "Self",
		Duration = 7,
		Size = 2.8, -- 14/12: -20% (era 3,5); dano e chuva usam este mesmo raio
		CityRate = 1.3, -- 14/12: era 1,0; subiu para compensar a área -20% e manter o poder acima do Thunder Strike (teste de balanceamento)
	}),
	-- 6. Typhoon — Tidal Surge: onda que avança arrastando e joga tudo para o alto no fim
	skill({
		Name = "Tidal Surge",
		Info = "A GIANT WAVE SWEEPS EVERYTHING AHEAD", -- tela NEW TORNADO
		Look = "Tide",
		Fx = "TidalWave", -- onda de malha: client/City/TidalWaveFx
		VisualModel = table.freeze({ Name = "Tidal_Surge", Impact = "Tidal_Surge_Impact", Spin = 0 }),
		Color = { 60, 170, 190 },
		Cooldown = 10, -- 23/12: era 14
		Move = "Line",
		Speed = 4,
		Travel = 6.875, -- 25/12: +25% de alcance (era 5,5). 17/12: +30% (era 4,2; 16/12 tinha sido -40% de 7); largura (Size) e velocidade iguais; duração 1,05 -> 1,375 s
		Size = 1.4, -- 25/12: era 1.2 (onda mais larga e alta; o dano acompanha)
		CityRate = 18.0,
		Drag = 40,
		Burst = { Size = 1.5, City = 12.0, Cap = 40, PerItem = 0.03 },
	}),
	-- 7. Ash Twister — Ashfall: nuvem de cinza grande que acompanha o tornado e vai corroendo a cidade
	skill({
		Name = "Ashfall",
		Info = "AN ASH CLOUD WEARS DOWN ALL AROUND YOU", -- tela NEW TORNADO
		Look = "Ashfall", -- visual em Parts (client/City/SkillLooks)
		VisualModel = table.freeze({ Name = "Vortex_Slam", Impact = "Vortex_Slam_Impact", Spin = 1 }),
		Color = { 90, 90, 100 },
		Cooldown = 16,
		Move = "Self",
		Duration = 5.9, -- 24/12: +2 s (era 3,9)
		Size = 3,
		CityRate = 1.7,
		Burst = { Size = 3, City = 2.7, Cap = 60, PerItem = 0.03 },
	}),
	-- 8. Firenado — Inferno Spiral: tornado de fogo que zigue-zagueia, deixa fogo no chão e explode
	skill({
		Name = "Inferno Spiral",
		Info = "A FIRE TORNADO LEAVES FLAMES BEHIND", -- tela NEW TORNADO
		Look = "Inferno", -- explosão do fim (e visual de reserva sem o modelo)
		Fx = "InfernoMini", -- mini Firenado do jogador + rastro de cinza e brasas: client/City/InfernoMiniFx
		VisualModel = table.freeze({
			Name = "Inferno_Spiral",
			Impact = "Inferno_Spiral_Impact",
			Trail = "Inferno_Spiral_Trail",
			Spin = 3,
		}),
		Color = { 255, 120, 40 },
		Cooldown = 10, -- 24/12: era 15
		Move = "Line",
		Speed = 1.6,
		Travel = 4,
		Wobble = 3,
		Size = 0.9,
		CityRate = 15.0,
		Trail = true,
		TrailSeconds = 3,
		TrailRate = 0.8,
		Burst = { Size = 1.8, City = 15.0, Cap = 30, PerItem = 0.03 },
	}),
	-- 9. Reefbreaker — Coral Crush: o chão racha à frente e o recife sobe, jogando tudo para longe
	skill({
		Name = "Coral Crush",
		Info = "CORAL BURSTS OUT OF THE GROUND", -- tela NEW TORNADO
		Look = "Reef", -- explosão do fim em client/City/SkillLooks (e visual antigo se tirar o Fx)
		Fx = "ReefCoral", -- coral que brota do chão: client/City/ReefCoralFx (tire esta linha para voltar ao antigo)
		VisualModel = table.freeze({ Name = "Black_Hole", Impact = "Inferno_Spiral_Impact", Spin = 0 }),
		Color = { 231, 84, 54 },
		Cooldown = 10, -- 17/12: era 14
		Move = "Fixed",
		Ahead = 3,
		Duration = 1.5,
		Size = 2.2,
		CityRate = 6.5,
		Pull = -80,
		Aim = table.freeze({ Range = 6, TapSeconds = 4 }), -- mirada no mouse (13/12); sem ponto vale o Ahead = 3 de antes
		Burst = { Size = 3, City = 6.5, Cap = 40, PerItem = 0.04 },
	}),
	-- 10. Maelstrom — Spiral Devastation: redemoinho de água à frente que puxa tudo em espiral antes de escoar
	skill({
		Name = "Spiral Devastation",
		Info = "A WHIRLPOOL PULLS EVERYTHING IN", -- tela NEW TORNADO
		Look = "Maelstrom", -- visual em Parts (client/City/SkillLooks)
		Aim = table.freeze({ Range = 6, TapSeconds = 4 }), -- mirada no mouse (13/12); sem ponto vale o Ahead = 2 de antes
		Orbs = table.freeze({ Cap = 30 }), -- recolhe as orbs do dono dentro da zona: até Cap por tick (servidor, OrbService.collectAt)
		NoDebris = true, -- construções que caem DENTRO da zona não deixam destroços nem peças voando (cliente)
		VisualModel = table.freeze({ Name = "Eye_Of_The_Storm", Impact = "Tidal_Surge_Impact", Spin = 4 }),
		Color = { 0, 168, 150 },
		Cooldown = 11, -- 17/12: era 17
		Move = "Fixed",
		Ahead = 2,
		Duration = 5,
		Size = 3.2,
		CityRate = 1.3,
		Pull = 60,
	}),
	-- 11. Twin Vortex — Crosswind Collapse: dois funis abrem para os lados e voltam fechando em pinça
	skill({
		Name = "Crosswind Collapse",
		Info = "TWO TORNADOES SPIN OUT AND CRASH BACK", -- tela NEW TORNADO
		Look = "Crosswind", -- visual em Parts (client/City/SkillLooks)
		VisualModel = table.freeze({
			Zones = { "Twin_Cyclones_CYCLONE_A", "Twin_Cyclones_CYCLONE_B" },
			Impact = "Twin_Cyclones_Impact",
			Spin = 3,
		}),
		Color = { 32, 178, 170 },
		Cooldown = 18,
		Move = "Orbit",
		Duration = 6.5, -- 24/12: +2 s (era 4,5)
		Count = 2,
		Orbit = 4,
		Spin = 2.6,
		Return = 1.5,
		Size = 1.4,
		CityRate = 4.5,
		Burst = { Size = 3.5, City = 6.2, Cap = 60, PerItem = 0.03 },
	}),
	-- 12. Void Storm — Black Hole: singularidade à frente que cresce, puxa tudo e implode
	skill({
		Name = "Black Hole",
		Info = "A BLACK HOLE GROWS, PULLS AND IMPLODES", -- tela NEW TORNADO
		Look = "Hole",
		Fx = "BlackHole", -- buraco negro de malha: client/City/BlackHoleFx (sem a malha no place, usa o Look)
		VisualModel = table.freeze({ Name = "Black_Hole", Impact = "Black_Hole_Impact", Spin = 3 }),
		Color = { 120, 60, 170 },
		Cooldown = 11, -- 24/12: era 18
		Move = "Fixed",
		Ahead = 3,
		Aim = table.freeze({ Range = 6, TapSeconds = 4 }), -- mirada como a do Magma Titan (24/12); sem ponto vale o Ahead
		Duration = 5,
		Size = 1,
		Grow = 2,
		CityRate = 3.5,
		Pull = 50,
		Burst = { Size = 3.5, City = 6.9, Cap = 60, PerItem = 0.03 },
	}),
	-- 13. Obsidian Fang — Fang Storm: cinco presas de obsidiana giram em volta e cortam o que está perto
	skill({
		Name = "Fang Storm",
		Info = "FIVE FANGS SPIN AROUND YOU", -- tela NEW TORNADO
		Look = "Fang", -- visual em Parts (client/City/SkillLooks)
		VisualModel = table.freeze({ Name = "Twin_Cyclones_CYCLONE_A", Impact = "Twin_Cyclones_Impact", Spin = 4 }),
		Color = { 138, 43, 190 },
		Cooldown = 16,
		Move = "Orbit",
		Duration = 6, -- 24/12: +1 s (era 5)
		Count = 5,
		Orbit = 2.2,
		Spin = 3.2,
		Return = 0.5,
		Size = 0.9,
		CityRate = 5.6,
	}),
	-- 14. Magma Titan — Volcanic Cataclysm: o titã bate no chão, abre fissuras de lava e deixa fogo no caminho
	skill({
		Name = "Volcanic Cataclysm",
		Info = "LAVA CRACKS OPEN AND ERUPT", -- tela NEW TORNADO
		Look = "Magma", -- visual em Parts (client/City/SkillLooks): fallback se faltar a malha das rachaduras
		Fx = "MagmaCracks", -- rachaduras de lava de malha + erupção (client/City/MagmaCrackFx)
		VisualModel = table.freeze({
			Name = "Inferno_Spiral",
			Impact = "Inferno_Spiral_Impact",
			Spin = 2,
		}),
		Color = { 255, 69, 0 },
		Cooldown = 12, -- 17/12: era 20
		Move = "Self",
		Duration = 3,
		Size = 4,
		CityRate = 2.6,
		Pull = -50,
		Trail = true,
		TrailHidden = true, -- sem as "montanhas de lava" (pedido 12/12)
		Aim = table.freeze({ Range = 6, TapSeconds = 4, Min = 3 }), -- 24/12: nunca embaixo do tornado
		TrailSeconds = 4,
		TrailRate = 1,
		Burst = { Size = 5, City = 3.2, Cap = 80, PerItem = 0.03 },
	}),
})

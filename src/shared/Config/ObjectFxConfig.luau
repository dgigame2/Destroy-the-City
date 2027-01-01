--!strict
-- Efeitos grandes dos Objetos (client/City/ObjectFx), feitos no Blender (assets/blender/ObjectFx).
return table.freeze({
	-- s até o golpe no 1º alvo e entre um alvo e o próximo. O servidor só dá o dano nessa hora.
	-- Stops = paradas da animação (as outras construções levam o golpe junto da parada mais perto).
	-- Across = visita os alvos em fila, cruzando a frente do jogador; sem isso, do mais perto ao mais longe.
	Strikes = table.freeze({
		Plane = { Lead = 1.65, Gap = 0.35 },
		OilTank = { Lead = 0.6, Gap = 0.12 },
		Barrel = { Lead = 0.7, Gap = 0.18, Stops = 1 },
		BankVault = { Lead = 0.85, Gap = 0.3 },
		Crane = { Lead = 1.6, Gap = 1.05, Stops = 3, Across = true },
		CargoShip = { Lead = 1.7, Gap = 0.5, Across = true },
		Submarine = { Lead = 1.45, Gap = 0.42 },
		Train = { Lead = 1.5, Gap = 0.5, Stops = 4, Across = true },
		Skyscraper = { Lead = 1.35, Gap = 0.07 },
		Helicopter = { Lead = 1.5, Gap = 1.1, Stops = 3, Across = true },
		Jet = { Lead = 1.5, Gap = 0.55, Stops = 6, Across = true },
		Rocket = { Lead = 1.6, Gap = 0.28, Across = true },
		Satellite = { Lead = 1.6, Gap = 0.6, Stops = 3, Across = true },
		Meteor = { Lead = 1.75, Gap = 0.06 },
		MiniBlackHole = { Lead = 1.05, Gap = 0.18 },
		Cow = { Lead = 1, Gap = 0.95, Stops = 3, Across = true },
		Shark = { Lead = 1.75, Gap = 1.35, Stops = 3, Across = true },
		BabyDragon = { Lead = 1.5, Gap = 0.75, Stops = 3, Across = true },
	}) :: { [string]: { Lead: number, Gap: number, Stops: number?, Across: boolean? } },
	-- sem animação própria: s que o objeto leva até a construção (client/City/WindEffects); o dano entra aí
	Contact = table.freeze({ Car = 0.5, Hydrant = 0.45 }) :: { [string]: number },
	EmptyAim = 0.6, -- skill usada sem nada na mira: a animação sai no chão a esta parte do alcance
	Cross = math.rad(60), -- desvio entre a linha tornado -> alvos e o caminho do objeto (ele passa de lado, à vista)
	-- studs por unidade do Blender: cresce com o raio do tornado
	Unit = table.freeze({ PerRadius = 0.2, Min = 2.6, Max = 6 }),
	OrbitShow = 1.5, -- ATM e Bank Vault crescem isto quando cospem Scrap na órbita
	MaxShows = 2, -- do mesmo objeto do mesmo jogador ao mesmo tempo; passou disso, só as explosões
	-- efeitos inteiros de OUTROS jogadores ao mesmo tempo; passou disso, só as explosões (Low nem recebe os dos outros)
	MaxOthers = table.freeze({ Low = 0, Medium = 2, High = 4 }) :: { [string]: number },
	Amount = table.freeze({ Low = 0.4, Medium = 0.7 }) :: { [string]: number }, -- parte dos pedaços de Scrap (High = todos)
	Puffs = table.freeze({
		Dust = "rbxassetid://140454596397493", -- Po_2x2.png
		Fire = "rbxassetid://128937112165942", -- Fogo_4x4.png
		Spark = "rbxassetid://118200889572183",
		Flash = "rbxassetid://99902475657290",
	}) :: { [string]: string },
	Explosion = table.freeze({
		Texture = "rbxassetid://84424890812128", -- Explosao_6x6.png
		Purple = "rbxassetid://75462619128536", -- Explosao_6x6_roxa.png (Mini Black Hole)
		Grid = 6,
		Seconds = 1.15,
		Size = 3.1, -- lado da imagem em raios da explosão
		Lift = 0.95, -- sobe o centro, em raios: menos que isto o chão corta a base da imagem em linha reta
		Light = 1.5,
		Shake = 0.5,
		ShakeDistance = 160,
	}),
	Debris = table.freeze({
		Spread = 0.85, -- a física do Blender espalha demais para a cidade
		Height = 2, -- sobe acima da nuvem
		Scale = 2, -- tamanho dos pedaços
		Fade = 0.45, -- s finais em que o pedaço encolhe
		Count = { Low = 5, Medium = 9 } :: { [string]: number }, -- pedaços por explosão (High = todos os 14)
		MaxFlying = { Low = 20, Medium = 42, High = 70 } :: { [string]: number }, -- teto de pedaços no ar ao mesmo tempo
	}),
	Plane = table.freeze({
		Speed = 0.8, -- 1 = como saiu do Blender (3,1 s)
		Size = 1.9, -- raios do tornado
		MinSize = 42,
		MaxSize = 95,
		Cross = math.rad(65), -- desvio da linha tornado -> alvo
		Run = 2.6, -- comprimento da passada antes e depois dos alvos, em aviões
		Bomb = 0.085, -- escala da malha (2,4 de altura), em aviões
		Spin = 3, -- giro da bomba na queda, rad
		Fall = 0.42, -- s
		Blast = 0.5, -- raio da explosão, em aviões
	}),
	Tank = table.freeze({ Size = 1.2, MinSize = 8, Blast = 1.5, MinBlast = 12, Arc = 1 }),
	-- sai da órbita pegando fogo, sobe à vista e explode na construção
	Barrel = table.freeze({ Size = 0.6, MinSize = 5, Blast = 0.6, MinBlast = 7, Arc = 1.8, Fire = 0.6 }),
})

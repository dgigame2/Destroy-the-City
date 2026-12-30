--!strict
-- Objetos no Vento (28/11, versão 6 da nota "Mecanica extra - Objetos no Vento (Debris)" no Obsidian).
-- Objeto destruído na cidade tem chance de cair na coleção (1ª cópia garantida na GuaranteeAt-ésima destruição dele).
-- Equipado, ele gira em volta do tornado e dá um buff único. Repetido vira Peça; as peças sobem a estrela sozinhas.
-- Moeda nova (Scrap, salva na conta) compra CAIXAS (cada uma sorteia entre os seus objetos). Coleção e Scrap ficam depois do rebirth.
-- Buff de 1★ a 5★: From no 1★, To no 5★ (linear). Números são o 1º chute: calibrar com jogadores.
--
-- Kinds:
--   Speed  +From→To de velocidade (sempre, inclusive em briga)
--   Xp     +From→To de XP por destruição
--   Scrap  a cada Every destruições, +From→To de Scrap
--   Burst  a cada EveryFrom→EveryTo construções derrubadas, dano em área onde a última caiu (Seconds do dano/s,
--          raio = Radius x raio do tornado)
--   Auto   a cada PeriodFrom→PeriodTo s, acerta a construção mais perto (até Range x raio) com Seconds do dano/s
--   Hp     +From→To de vida máxima (PvP)
--   Heal   cada construção derrubada cura From→To da vida máxima (PvP)
--   Blast  a micro explosão do PULL (clique; antes BLAST) dá +From→To de dano na cidade
--   Active skill do objeto (tecla ObjectSkill, G): na direção da mira, até Range x raio, acerta TargetsFrom→TargetsTo
--          construções com Seconds do dano/s; recarga PeriodFrom→PeriodTo s. Com Radius: só as que estão até Radius x
--          raio da primeira. Só um objeto com Active equipado por vez, e no máximo um por caixa.
--   Skill  ao usar o Q, acerta TargetsFrom→TargetsTo construções à frente com Seconds do dano/s

export type Buff = {
	Kind: string,
	From: number?,
	To: number?,
	Every: number?,
	EveryFrom: number?,
	EveryTo: number?,
	PeriodFrom: number?,
	PeriodTo: number?,
	Seconds: number?,
	Radius: number?,
	Range: number?,
	TargetsFrom: number?,
	TargetsTo: number?,
	LevelGrowth: number?,
	Threshold: number?,
	Cap: number?,
	Cooldown: number?,
	MinDot: number?, -- Active: cosseno da meia abertura da mira (0.94 = quase uma linha)
}

export type Object = {
	Id: string, -- também é o nome do modelo da cidade (Templates) quando Source = "City"
	Name: string,
	Rarity: string,
	Source: string, -- "City" (cai e sai de caixa), "Crate" (só caixa ou mérito), "Event" (ainda não existe), "Robux", "Bundle" (Shop)
	Drop: number?, -- chance por destruição DESTE objeto
	Icon: string, -- ícone da janela OBJECTS (assets/ui/objects/Icons)
	Color: { number }, -- cor da órbita/efeito quando não há modelo
	Text: string, -- descrição curta para a coleção
	Template: string?, -- nome do modelo da cidade quando difere do Id (Container cai do ContainerStack)
	Skill: string?, -- nome da skill (só objetos com buff Active)
	Unlock: number?, -- rebirths para o objeto novo cair da cidade/entrar na mérito; nil = sempre (os 12 originais)
	Buffs: { Buff },
}

-- Caixa de Scrap (08/12): sorteia um dos Items pelo peso (antigas 50/30/20, novas 55/30/15; o mais raro nunca é o mais comum). Comprar BuyMany de uma vez custa Price x BuyMany.
export type Crate = {
	Id: string,
	Name: string,
	Price: number,
	Color: { number },
	Icon: string, -- arte da caixa: foto do modelo 3D (assets/ui/crates_3d)
	Rebirth: number, -- R: rebirths concluídos para comprar
	Legacy: boolean?, -- uma das 3 caixas antigas: perfis anteriores à migração (Data.Legacy) seguem comprando no R1
	Items: { { Id: string, Weight: number } },
}

local crates: { Crate } = {
	{
		Id = "Neighborhood",
		Name = "NEIGHBORHOOD CRATE",
		Icon = "rbxassetid://127083491673967",
		Price = 500,
		Rebirth = 1,
		Legacy = true,
		Color = { 60, 140, 255 },
		Items = { { Id = "Car", Weight = 50 }, { Id = "Cone", Weight = 30 }, { Id = "Mailbox", Weight = 20 } },
	},
	{
		Id = "PublicWorks",
		Name = "PUBLIC WORKS CRATE",
		Icon = "rbxassetid://102090683772262",
		Price = 1500,
		Rebirth = 2,
		Legacy = true,
		Color = { 255, 140, 40 },
		Items = { { Id = "Barrel", Weight = 50 }, { Id = "Hydrant", Weight = 30 }, { Id = "Truck", Weight = 20 } },
	},
	{
		Id = "Airport",
		Name = "AIRPORT CRATE",
		Icon = "rbxassetid://77076837775337",
		Price = 4000,
		Rebirth = 3,
		Legacy = true,
		Color = { 60, 200, 190 },
		Items = {
			{ Id = "IceCreamStand", Weight = 50 },
			{ Id = "FoodCart", Weight = 30 },
			{ Id = "Plane", Weight = 20 },
		},
	},
	{
		Id = "Industrial",
		Name = "INDUSTRIAL CRATE",
		Icon = "rbxassetid://128525824420109",
		Price = 5000,
		Rebirth = 4,
		Color = { 120, 120, 130 },
		Items = {
			{ Id = "OilTank", Weight = 55 },
			{ Id = "Excavator", Weight = 30 },
			{ Id = "CoolingTower", Weight = 15 },
		},
	},
	{
		Id = "Financial",
		Name = "FINANCIAL CRATE",
		Icon = "rbxassetid://111686240002492",
		Price = 6000,
		Rebirth = 5,
		Color = { 80, 200, 120 },
		Items = { { Id = "ATM", Weight = 55 }, { Id = "ArmoredTruck", Weight = 30 }, { Id = "BankVault", Weight = 15 } },
	},
	{
		Id = "Harbor",
		Name = "HARBOR CRATE",
		Icon = "rbxassetid://70964346350514",
		Price = 7500,
		Rebirth = 6,
		Color = { 40, 120, 200 },
		Items = { { Id = "Container", Weight = 55 }, { Id = "Crane", Weight = 30 }, { Id = "CargoShip", Weight = 15 } },
	},
	{
		Id = "Ocean",
		Name = "OCEAN CRATE",
		Icon = "rbxassetid://87526886340593",
		Price = 9000,
		Rebirth = 7,
		Color = { 30, 170, 220 },
		Items = { { Id = "Buoy", Weight = 55 }, { Id = "Submarine", Weight = 30 }, { Id = "CruiseShip", Weight = 15 } },
	},
	{
		Id = "Metropolitan",
		Name = "METROPOLITAN CRATE",
		Icon = "rbxassetid://73316102160298",
		Price = 11000,
		Rebirth = 8,
		Color = { 200, 90, 200 },
		Items = { { Id = "Bus", Weight = 55 }, { Id = "Train", Weight = 30 }, { Id = "Skyscraper", Weight = 15 } },
	},
	{
		Id = "Aerospace",
		Name = "AEROSPACE CRATE",
		Icon = "rbxassetid://124841188372469",
		Price = 13000,
		Rebirth = 9,
		Color = { 120, 100, 255 },
		Items = { { Id = "Helicopter", Weight = 55 }, { Id = "Jet", Weight = 30 }, { Id = "Rocket", Weight = 15 } },
	},
	{
		Id = "Ultimate",
		Name = "ULTIMATE CRATE",
		Icon = "rbxassetid://118122208563251",
		Price = 16000,
		Rebirth = 10,
		Color = { 255, 70, 90 },
		Items = {
			{ Id = "Satellite", Weight = 55 },
			{ Id = "Meteor", Weight = 30 },
			{ Id = "MiniBlackHole", Weight = 15 },
		},
	},
}

-- Robux crate is deliberately outside Crates: no Scrap purchase, free draw, spotlight or AUTO OPEN.
local opCrate: Crate = {
	Id = "OP",
	Name = "OP CRATE",
	Icon = "rbxassetid://97403951454621",
	Price = 0,
	Rebirth = 1,
	Color = { 150, 60, 255 },
	Items = {
		{ Id = "Shark", Weight = 5 },
		{ Id = "Cow", Weight = 5 },
		{ Id = "MiniBlackHole", Weight = 90 },
	},
}
for _, item in opCrate.Items do
	table.freeze(item)
end
table.freeze(opCrate.Items)
table.freeze(opCrate.Color)

local objects: { Object } = {
	{
		Id = "Car",
		Icon = "rbxassetid://71226636306956",
		Name = "Car",
		Rarity = "Common",
		Source = "City",
		Drop = 0.00075,
		Color = { 220, 70, 60 },
		Text = "+Speed, throws a car",
		Skill = "CAR THROW",
		Buffs = {
			{ Kind = "Speed", From = 0.06, To = 0.14 },
			{
				Kind = "Active",
				PeriodFrom = 12,
				PeriodTo = 8,
				Seconds = 2.5,
				Range = 5,
				MinDot = 0.94,
				TargetsFrom = 1,
				TargetsTo = 2,
			},
		},
	},
	{
		Id = "Cone",
		Icon = "rbxassetid://100032077554807",
		Name = "Cone",
		Rarity = "Common",
		Source = "City",
		Drop = 0.004,
		Color = { 255, 140, 40 },
		Text = "+XP",
		Buffs = { { Kind = "Xp", From = 0.1, To = 0.25 } },
	},
	{
		Id = "Mailbox",
		Icon = "rbxassetid://111616021435285",
		Name = "Mailbox",
		Rarity = "Common",
		Source = "City",
		Drop = 0.004,
		Color = { 60, 110, 220 },
		Text = "+Scrap for destroying buildings",
		Buffs = { { Kind = "ScrapPerKill", From = 1, To = 2 } },
	},
	{
		Id = "Barrel",
		Icon = "rbxassetid://78326863037271",
		Name = "Barrel",
		Rarity = "Uncommon",
		Source = "City",
		Drop = 0.0015,
		Color = { 200, 90, 30 },
		Text = "Explodes buildings",
		-- 30/12: era 8 a 4 destruições, 2 s de dano e raio 2.2; no nível alto explodia sem parar
		Buffs = { { Kind = "Burst", EveryFrom = 20, EveryTo = 12, Seconds = 1, Radius = 0.6 } },
	},
	{
		Id = "Hydrant",
		Icon = "rbxassetid://92420547336676",
		Name = "Hydrant",
		Rarity = "Uncommon",
		Source = "City",
		Drop = 0.003,
		Color = { 230, 50, 50 },
		Text = "Water jet on buildings ahead",
		Skill = "WATER JET",
		Buffs = {
			{
				Kind = "Active",
				PeriodFrom = 12,
				PeriodTo = 8,
				Seconds = 3,
				Range = 4,
				MinDot = 0.6,
				TargetsFrom = 2,
				TargetsTo = 3,
			},
		},
	},
	{
		Id = "Truck",
		Icon = "rbxassetid://85543532369498",
		Name = "Truck",
		Rarity = "Rare",
		Source = "City",
		Drop = 0.00275,
		Color = { 90, 140, 90 },
		Text = "+Max HP",
		Buffs = { { Kind = "Hp", From = 0.03, To = 0.08 } },
	},
	{
		Id = "IceCreamStand",
		Icon = "rbxassetid://114866568488482",
		Name = "Ice Cream",
		Rarity = "Rare",
		Source = "City",
		Drop = 0.002,
		Color = { 250, 180, 220 },
		Text = "+PULL strength",
		Buffs = { { Kind = "Blast", From = 0.1, To = 0.25 } },
	},
	{
		Id = "FoodCart",
		Icon = "rbxassetid://127309672068455",
		Name = "Food Cart",
		Rarity = "Epic",
		Source = "City",
		Drop = 0.00225,
		Color = { 240, 200, 60 },
		Text = "Heal on kill",
		Buffs = { { Kind = "Heal", From = 0.005, To = 0.015 } },
	},
	{
		Id = "Plane",
		Icon = "rbxassetid://123736420545850",
		Name = "Plane",
		Rarity = "Legendary",
		Source = "City",
		Drop = 0.001,
		Color = { 235, 235, 245 },
		Text = "Bombs buildings ahead",
		Skill = "BOMBING RUN",
		Buffs = {
			{
				Kind = "Active",
				PeriodFrom = 14,
				PeriodTo = 10,
				Seconds = 4,
				Range = 5,
				MinDot = 0.5,
				TargetsFrom = 2,
				TargetsTo = 4,
			},
		},
	},
	{
		Id = "OilTank",
		Icon = "rbxassetid://84275488404554",
		Name = "Oil Tank",
		Rarity = "Uncommon",
		Source = "City",
		Unlock = 4,
		Drop = 0.0015,
		Color = { 80, 80, 90 },
		Text = "Blasts buildings in a line",
		Skill = "OIL BLAST",
		Buffs = {
			{
				Kind = "Active",
				PeriodFrom = 12,
				PeriodTo = 8,
				Seconds = 2.4,
				Range = 4.5,
				MinDot = 0.9,
				TargetsFrom = 2,
				TargetsTo = 3,
			},
		},
	},
	{
		Id = "Excavator",
		Icon = "rbxassetid://137927736953689",
		Name = "Excavator",
		Rarity = "Rare",
		Source = "Crate",
		Unlock = 4,
		Color = { 240, 190, 40 },
		Text = "Digs up Scrap",
		Buffs = { { Kind = "Scrap", Every = 8, From = 12, To = 30 } },
	},
	{
		Id = "CoolingTower",
		Icon = "rbxassetid://90908910544565",
		Name = "Cooling Tower",
		Rarity = "Epic",
		Source = "City",
		Unlock = 4,
		Drop = 0.0012,
		Color = { 200, 205, 215 },
		Text = "+Max HP",
		Buffs = { { Kind = "Hp", From = 0.05, To = 0.12 } },
	},
	{
		Id = "ATM",
		Icon = "rbxassetid://107819783182730",
		Name = "ATM",
		Rarity = "Uncommon",
		Source = "Crate",
		Unlock = 5,
		Color = { 60, 200, 120 },
		Text = "Scrap per active minute, scales with level",
		Buffs = { { Kind = "ScrapIncome", From = 8, To = 12, LevelGrowth = 0.09 } },
	},
	{
		Id = "ArmoredTruck",
		Icon = "rbxassetid://111825388336749",
		Name = "Armored Truck",
		Rarity = "Rare",
		Source = "Crate",
		Unlock = 5,
		Color = { 90, 100, 110 },
		Text = "+Speed",
		Buffs = { { Kind = "Speed", From = 0.08, To = 0.18 } },
	},
	{
		Id = "BankVault",
		Icon = "rbxassetid://95243979481837",
		Name = "Bank Vault",
		Rarity = "Epic",
		Source = "Crate",
		Unlock = 5,
		Color = { 190, 160, 70 },
		Text = "Scrap per active minute, drops a vault",
		Skill = "VAULT DROP",
		Buffs = {
			{ Kind = "ScrapIncome", From = 14, To = 21, LevelGrowth = 0.09 },
			{
				Kind = "Active",
				PeriodFrom = 14,
				PeriodTo = 10,
				Seconds = 3.5,
				Range = 4,
				MinDot = 0.5,
				Radius = 1.5,
				TargetsFrom = 1,
				TargetsTo = 2,
			},
		},
	},
	{
		Id = "Container",
		Icon = "rbxassetid://118485707084599",
		Name = "Container",
		Rarity = "Rare",
		Source = "City",
		Template = "ContainerStack",
		Unlock = 6,
		Drop = 0.002,
		Color = { 200, 90, 50 },
		Text = "+Max HP",
		Buffs = { { Kind = "Hp", From = 0.05, To = 0.1 } },
	},
	{
		Id = "Crane",
		Icon = "rbxassetid://120963862096498",
		Name = "Crane",
		Rarity = "Epic",
		Source = "City",
		Unlock = 6,
		Drop = 0.0012,
		Color = { 240, 170, 30 },
		Text = "Drops cargo on buildings",
		Buffs = { { Kind = "Auto", PeriodFrom = 10, PeriodTo = 6, Seconds = 3.5, Range = 2.5 } },
	},
	{
		Id = "CargoShip",
		Icon = "rbxassetid://71293423727104",
		Name = "Cargo Ship",
		Rarity = "Legendary",
		Source = "City",
		Unlock = 6,
		Drop = 0.0008,
		Color = { 50, 90, 150 },
		Text = "Cargo barrage ahead",
		Skill = "CARGO BARRAGE",
		Buffs = {
			{
				Kind = "Active",
				PeriodFrom = 14,
				PeriodTo = 10,
				Seconds = 4.5,
				Range = 5,
				MinDot = 0.5,
				TargetsFrom = 3,
				TargetsTo = 5,
			},
		},
	},
	{
		Id = "Buoy",
		Icon = "rbxassetid://104907531013671",
		Name = "Buoy",
		Rarity = "Rare",
		Source = "Crate", -- 17/12: não há boia no Garden Village (sem modelo na cidade): só caixa Ocean ou mérito
		Unlock = 7,
		Color = { 255, 90, 60 },
		Text = "Heals on a building kill below 40% HP",
		Buffs = { { Kind = "ClutchHeal", From = 0.08, To = 0.14, Threshold = 0.4, Cap = 0.07, Cooldown = 8 } },
	},
	{
		Id = "Submarine",
		Icon = "rbxassetid://137281339395421",
		Name = "Submarine",
		Rarity = "Epic",
		Source = "Crate",
		Unlock = 7,
		Color = { 240, 200, 50 },
		Text = "+PULL strength, torpedo ahead",
		Skill = "TORPEDO",
		Buffs = {
			{ Kind = "Blast", From = 0.15, To = 0.35 },
			{
				Kind = "Active",
				PeriodFrom = 14,
				PeriodTo = 10,
				Seconds = 4,
				Range = 6,
				MinDot = 0.94,
				TargetsFrom = 2,
				TargetsTo = 3,
			},
		},
	},
	{
		Id = "CruiseShip",
		Icon = "rbxassetid://103303482411597",
		Name = "Cruise Ship",
		Rarity = "Legendary",
		Source = "Crate",
		Unlock = 7,
		Color = { 245, 245, 250 },
		Text = "+XP and heal on kill",
		Buffs = { { Kind = "Xp", From = 0.15, To = 0.3 }, { Kind = "Heal", From = 0.006, To = 0.016 } },
	},
	{
		Id = "Bus",
		Icon = "rbxassetid://114793817943656",
		Name = "Bus",
		Rarity = "Epic",
		Source = "City",
		Unlock = 8,
		Drop = 0.0018,
		Color = { 250, 200, 40 },
		Text = "+XP",
		Buffs = { { Kind = "Xp", From = 0.15, To = 0.35 } },
	},
	{
		Id = "Train",
		Icon = "rbxassetid://94044265632968",
		Name = "Train",
		Rarity = "Legendary",
		Source = "Crate",
		Unlock = 8,
		Color = { 190, 60, 60 },
		Text = "+Speed, explodes buildings",
		Buffs = {
			{ Kind = "Speed", From = 0.1, To = 0.2 },
			{ Kind = "Burst", EveryFrom = 8, EveryTo = 5, Seconds = 2, Radius = 1.2 },
		},
	},
	{
		Id = "Skyscraper",
		Icon = "rbxassetid://80505622186637",
		Name = "Skyscraper",
		Rarity = "Mythic",
		Source = "City",
		Unlock = 8,
		Drop = 0.0005,
		Color = { 120, 200, 240 },
		Text = "+XP, +Max HP, drops a tower",
		Skill = "TOWER DROP",
		Buffs = {
			{ Kind = "Xp", From = 0.2, To = 0.4 },
			{ Kind = "Hp", From = 0.05, To = 0.1 },
			{
				Kind = "Active",
				PeriodFrom = 16,
				PeriodTo = 12,
				Seconds = 5,
				Range = 4,
				MinDot = 0.5,
				Radius = 2,
				TargetsFrom = 3,
				TargetsTo = 5,
			},
		},
	},
	{
		Id = "Helicopter",
		Icon = "rbxassetid://128219186884151",
		Name = "Helicopter",
		Rarity = "Epic",
		Source = "Crate",
		Unlock = 9,
		Color = { 90, 140, 90 },
		Text = "Chopper strikes buildings",
		Buffs = { { Kind = "Auto", PeriodFrom = 8, PeriodTo = 5, Seconds = 3, Range = 3 } },
	},
	{
		Id = "Jet",
		Icon = "rbxassetid://89995746989568",
		Name = "Jet",
		Rarity = "Legendary",
		Source = "Crate",
		Unlock = 9,
		Color = { 150, 170, 200 },
		Text = "Q: strafing run",
		Buffs = { { Kind = "Skill", TargetsFrom = 2, TargetsTo = 6, Seconds = 4 } },
	},
	{
		Id = "Rocket",
		Icon = "rbxassetid://92628508820161",
		Name = "Rocket",
		Rarity = "Mythic",
		Source = "Crate",
		Unlock = 9,
		Color = { 255, 110, 60 },
		Text = "+PULL strength, rocket barrage",
		Skill = "ROCKET BARRAGE",
		Buffs = {
			{ Kind = "Blast", From = 0.25, To = 0.5 },
			{
				Kind = "Active",
				PeriodFrom = 16,
				PeriodTo = 12,
				Seconds = 5,
				Range = 6,
				MinDot = 0.5,
				TargetsFrom = 4,
				TargetsTo = 6,
			},
		},
	},
	{
		Id = "Satellite",
		Icon = "rbxassetid://98423970234517",
		Name = "Satellite",
		Rarity = "Legendary",
		Source = "Crate",
		Unlock = 10,
		Color = { 180, 200, 255 },
		Text = "+XP, orbital strikes",
		Buffs = {
			{ Kind = "Xp", From = 0.2, To = 0.4 },
			{ Kind = "Auto", PeriodFrom = 8, PeriodTo = 5, Seconds = 3.5, Range = 3.5 },
		},
	},
	{
		Id = "Meteor",
		Icon = "rbxassetid://126801136487926",
		Name = "Meteor",
		Rarity = "Mythic",
		Source = "Crate",
		Unlock = 10,
		Color = { 255, 120, 40 },
		Text = "+Speed, meteor strike",
		Skill = "METEOR STRIKE",
		Buffs = {
			{ Kind = "Speed", From = 0.12, To = 0.24 },
			{
				Kind = "Active",
				PeriodFrom = 14,
				PeriodTo = 10,
				Seconds = 4,
				Range = 5,
				MinDot = 0.5,
				Radius = 2.2,
				TargetsFrom = 4,
				TargetsTo = 7,
			},
		},
	},
	{
		Id = "MiniBlackHole",
		Icon = "rbxassetid://80899558385318",
		Name = "Mini Black Hole",
		Rarity = "Mythic",
		Source = "Crate",
		Unlock = 10,
		Color = { 150, 60, 255 },
		Text = "+XP, Q singularity",
		Buffs = {
			{ Kind = "Xp", From = 0.3, To = 0.5 },
			{ Kind = "Skill", TargetsFrom = 3, TargetsTo = 6, Seconds = 5 },
		},
	},
	{
		Id = "Cow",
		Icon = "rbxassetid://96742033925236",
		Name = "Cow",
		Rarity = "Exclusive",
		Source = "Event", -- só sai (sorteio) nos eventos ADMIN COW PARTY / PARTY; não vende, não cai, não sai em caixa
		Color = { 245, 245, 245 },
		Text = "+XP, jumps on buildings",
		Buffs = {
			{ Kind = "Xp", From = 0.1, To = 0.25 },
			{ Kind = "Burst", EveryFrom = 4, EveryTo = 2, Seconds = 1.5, Radius = 1 },
		},
	},
	{
		Id = "Shark",
		Icon = "rbxassetid://101358537322478",
		Name = "Shark",
		Rarity = "Exclusive",
		Source = "Event", -- só sai (sorteio) nos eventos ADMIN SHARK ATTACK / PARTY; não vende, não cai, não sai em caixa
		Color = { 90, 130, 170 },
		Text = "+XP, bites buildings",
		Buffs = {
			{ Kind = "Xp", From = 0.25, To = 0.5 },
			{ Kind = "Auto", PeriodFrom = 9, PeriodTo = 6, Seconds = 3, Range = 2 },
		},
	},
	{
		Id = "BabyDragon",
		Icon = "rbxassetid://121489559084233",
		Name = "Baby Dragon",
		Rarity = "Exclusive",
		Source = "Bundle", -- só vem no bundle Galaxy Dragon
		Color = { 190, 90, 255 },
		Text = "+XP, breathes fire",
		Buffs = {
			{ Kind = "Xp", From = 0.25, To = 0.25 },
			{ Kind = "Auto", PeriodFrom = 9, PeriodTo = 6, Seconds = 3, Range = 2.5 },
		},
	},
}

for _, object in objects do
	for _, buff in object.Buffs do
		table.freeze(buff)
	end
	table.freeze(object.Buffs)
	table.freeze(object.Color)
	table.freeze(object)
end

for _, crate in crates do
	for _, item in crate.Items do
		table.freeze(item)
	end
	table.freeze(crate.Items)
	table.freeze(crate.Color)
	table.freeze(crate)
end

table.freeze(opCrate)
return table.freeze({
	Objects = table.freeze(objects),
	Crates = table.freeze(crates),
	CrateBlocked = "NOT AVAILABLE IN YOUR REGION", -- jogador com ArePaidRandomItemsRestricted (server/PaidRandom)
	OpCrate = opCrate,
	OpCratePrices = table.freeze({ [1] = 19, [3] = 50, [10] = 139 }),
	OpCrateAmounts = table.freeze({ 1, 3, 10 }), -- botões BUY do cartão; cada um é o produto OpCrate<n>
	OpCrateMaxCopyScrap = 30000, -- texto "MAX COPY" do cartão OP CRATE (só exibição)
	BuyMany = 3,
	AutoCrateSeconds = 3, -- AUTO OPEN (passe AutoCrate): no máximo 1 caixa a cada tantos segundos
	-- Abertura de caixa: tempos em segundos desde a resposta do servidor (alvo ~1,2 s até o resultado legível).
	Opening = table.freeze({
		BoxSize = 190, -- px; ~44% da altura útil da janela
		LandAt = 0.14,
		RockAt = 0.37,
		OpenAt = 0.70,
		RevealAt = 0.85,
		Stagger = 0.09,
		SettleTime = 0.35,
		Gestures = table.freeze({
			Neighborhood = "Flag",
			PublicWorks = "Puffs",
			Airport = "Wind",
			Industrial = "Puffs",
			Financial = "Flag",
			Harbor = "Wind",
			Ocean = "Flag",
			Metropolitan = "Puffs",
			Aerospace = "Wind",
			Ultimate = "Puffs",
			OP = "Puffs",
		}), -- gesto de cada caixa (as novas reaproveitam os 3 gestos até a arte da etapa 06)
		RequestTimeout = 15, -- s esperando o servidor; depois devolve o controle sem reenviar
	}),
	-- Tela estreita (celular baixo): a janela encolhe para a tela com escala fixa e as caixas viram vitrine horizontal.
	Compact = table.freeze({
		Below = 0.8, -- escala da janela cheia abaixo disso liga o modo compacto
		Scale = 0.85, -- escala fixa no compacto (botao de 54 vira ~46 px)
		MinH = 348, -- altura de desenho em que a caixa mostra chances + BUY sem cobrir (64 + 192 + 92 de bordas)
		Header = 56,
		Tabs = 60, -- faixa das abas (aba de 52 + folgas)
		CardW = 330,
		CardWide = 300, -- cartão fixo no modo largo: 10 caixas rolam na horizontal (a nova abre à vista)
		BuyH = 54,
		CoachX = 436, -- dica ao lado das 2 abas (2 x 212 + 12), se sobrar pelo menos CoachMinW de largura
		CoachMinW = 240,
		CoachH = 38, -- altura da dica quando não cabe ao lado das abas
	}),
	-- Cartão da caixa (aba CRATES), medidas de desenho. Contas em Logic/UiLayout.crateCard: as chances nunca ficam sob o BUY.
	CrateCard = table.freeze({
		Wide = table.freeze({
			NameY = 4,
			NameH = 26,
			HeroY = 34,
			HeroW = 144,
			HeroMaxH = 128, -- encolhe quando a dica do tutorial tira altura do cartão
			OddsH = 18, -- botão CHANCES
			OddsGap = 6, -- acima e abaixo dele
			ChipW = 84,
			ChipH = 88,
			ChipStep = 94,
			BuyH = 56,
			Bottom = 8,
			Gap = 10, -- vão entre as chances e o BUY
		}),
		Compact = table.freeze({
			NameY = 2,
			NameH = 23,
			HeroX = 6,
			HeroY = 30,
			HeroW = 103,
			HeroH = 101,
			OddsY = 29,
			OddsH = 16,
			ChipX = 112,
			ChipY = 50,
			ChipW = 68,
			ChipH = 71,
			ChipStep = 72,
			Bottom = 4,
		}),
	}),
	-- Aba INVENTORY: grade de ícones com rolagem (Ui/ObjectGrid) + cartão do objeto escolhido. Medidas de desenho.
	Inventory = table.freeze({
		Tiles = table.freeze({
			Tile = 60, -- grande para o dedo no celular
			Gap = 6,
			NavH = 54,
			IconPad = 14,
			Radius = 10,
			Ring = 4,
			Text = 15,
			ScrollBar = 6,
		}),
		DetailW = 350, -- largura do cartão
		Gap = 12, -- vão entre a grade e o cartão
		Pad = 12,
		Icon = 60,
		NameH = 30,
		StarsY = 48, -- linha das estrelas e das peças
		SubY = 78, -- começo do texto do efeito (vai até os botões)
		ButtonH = 54,
		StarW = 0.42, -- parte da largura do botão +1 estrela
		-- estrela de hoje, seta e próxima estrela, com os ganhos à direita (embaixo dos tópicos)
		NextStar = 46,
		NextArrow = 34,
		NextGap = 8,
		-- celular: falta altura, então os tópicos ficam à esquerda e a próxima estrela à direita
		Compact = table.freeze({ SubY = 67, Topics = 0.4, NextStar = 30, NextArrow = 18, NextGap = 4 }),
		NextShare = { 0.42, 0.6 }, -- parte da altura do texto: menor e maior
	}),
	-- Objetos no Vento só abrem depois deste rebirth (28/11: no ciclo 0 só caem props, que não dão Scrap).
	-- Antes disso: nada cai, sem Scrap, não compra nem equipa (botão OBJECTS aparece travado).
	UnlockRebirths = 1,
	-- Neste nível, antes do 1º rebirth, abrem OBJECTS e a caixa NEIGHBORHOOD, com a 1ª caixa de graça (Wind.open). Ela
	-- sempre traz Id, o objeto dela que tem skill (G): ensina a caixa e a skill juntas. Quem não pode abrir caixa recebe
	-- o objeto direto. UnlockRebirths ficou só para quem chega com rebirth.
	Gift = table.freeze({ Id = "Car", Level = 5 }),
	UpgradeStrike = 3, -- s entre melhorar com Gears e o objeto automático atacar
	-- 30/12: golpe de objeto procura primeiro fora do funil (Clear x raio) e, nos automáticos, na frente de quem anda
	-- (MinDot = cosseno da meia abertura). Range = alcance mínimo da procura, em raios.
	Aim = table.freeze({ Clear = 1.15, MinDot = 0.5, Range = 3.5 }),
	SkillExtra = 12, -- studs somados ao alcance da skill do objeto (tornado pequeno)
	GuaranteeAt = 25, -- 1ª cópia garantida nesta destruição do objeto (28/11: era 10, drops caíram pela metade)
	-- Caminho por mérito (etapa 04): objeto "Crate" (só caixa) liberado pelo rebirth vira 1ª cópia sem sorte e sem compra
	-- depois de Merit.Kills destruições de construções de classe >= Merit.MinClass. Um objeto por vez (ordem do catálogo).
	-- Serve a quem a política do Roblox bloqueia a caixa. A CALIBRAR.
	Merit = table.freeze({ Kills = 500, MinClass = 2 }),
	-- Versão do save de Wind: 1 = migração das caixas por rebirth (save sem versão = perfil antigo, mantém acesso Legacy);
	-- 2 = custo de estrela por raridade (Logic/Wind migrateStars converte a fração já cumprida).
	SaveVersion = 2,
	-- Ordem das raridades (índice, filtros, ordenação). Evento/Exclusivo ficam fora da escala de caixa.
	RarityRank = table.freeze({
		Common = 1,
		Uncommon = 2,
		Rare = 3,
		Epic = 4,
		Legendary = 5,
		Mythic = 6,
		Event = 7,
		Exclusive = 8,
	}),
	-- Peças para 2★, 3★, 4★, 5★ (a 1ª cópia é a 1★). StarCost = Event/Exclusive (regra própria) e régua antiga da
	-- migração; StarCostByRarity = coleção normal (etapa 05, A CALIBRAR com .lune/estrelas.luau).
	StarCost = table.freeze({ 2, 3, 4, 6 }),
	StarCostByRarity = table.freeze({
		Common = table.freeze({ 2, 3, 4, 6 }), -- 15
		Uncommon = table.freeze({ 2, 3, 5, 8 }), -- 18
		Rare = table.freeze({ 2, 4, 6, 10 }), -- 22
		Epic = table.freeze({ 3, 5, 8, 12 }), -- 28
		Legendary = table.freeze({ 3, 6, 10, 15 }), -- 34
		Mythic = table.freeze({ 4, 8, 12, 20 }), -- 44
	}),
	-- Scrap de volta por cópia repetida (arredondado para baixo).
	-- Fontes grátis (cidade, mérito, login, evento) devolvem 0; Robux paga em Grants.compensate.
	-- 30/12: cópia repetida de caixa devolve esta parte do valor do objeto (preço da caixa / nº de objetos dela), na ordem
	-- dos Items: o mais comum, o do meio, o mais raro. A peça ou estrela continua vindo junto.
	CopyScrapShares = table.freeze({ 0.35, 0.5, 0.75 }),
	MaxStars = 5,
	FreeSlots = 1,
	MaxSlots = 3,
	SecondSlotRebirth = 3, -- 27/12: era 5; neste rebirth o 2º slot sai de graça (dá para comprar antes)
	-- Gears (28/11): 2ª moeda, sobe 1★ direto num objeto (as peças continuam subindo estrela também).
	-- Ganha a partir do rebirth GearsUnlock: base (GearsPerRebirth no 1º, +GearsStep a cada rebirth seguinte: 5, 15, 25...)
	-- x (XP no rebirth ÷ barra do nível máximo, mínimo 1, teto GearsBarsCap) + chance GearsDrop por construção
	-- derrubada (classe 1+). GearCost[n] = preço para ir de n★ para n+1★. A CALIBRAR.
	-- Rebirths que dão de graça UMA caixa nova (a que eles abrem). 28/12: só os sem outro destaque; {} desliga.
	RebirthCrates = table.freeze({ 2, 4, 6, 8, 9 }),
	RebirthCrateDelay = 2.5, -- segundos depois do rebirth até ela abrir sozinha na tela
	GearsUnlock = 1, -- 28/12: era 2
	GearsPerRebirth = 5,
	GearsStep = 10,
	GearsDrop = 0.002,
	-- Teto do multiplicador de barras (20/12): XP acumulado além de GearsBarsCap barras não dá mais Gears.
	GearsBarsCap = 2,
	-- GearCost = Event/Exclusive (sem tabela). GearCostByRarity = coleção normal (20/12, aprovado pelo usuário).
	GearCost = table.freeze({ 10, 20, 35, 60 }),
	GearCostByRarity = table.freeze({
		Common = table.freeze({ 10, 15, 25, 40 }), -- 90
		Uncommon = table.freeze({ 10, 15, 30, 45 }), -- 100
		Rare = table.freeze({ 10, 20, 30, 50 }), -- 110
		Epic = table.freeze({ 10, 20, 35, 60 }), -- 125
		Legendary = table.freeze({ 15, 30, 50, 90 }), -- 185
		Mythic = table.freeze({ 20, 40, 70, 120 }), -- 250
	}),
	XpCap = 1, -- soma dos buffs de XP: no máximo +100% (2x)
	-- Teto da SOMA dos buffs fixos (etapa 06): com 3 slots e itens R4-R10, sem teto a velocidade passaria de +60% e o
	-- PULL de +100%. Xp usa XpCap (acima). A CALIBRAR em Play.
	BonusCap = table.freeze({ Speed = 0.4, Hp = 0.5, Blast = 0.8, Heal = 0.03 }),
	-- Scrap por construção derrubada = classe da construção (props = 0), dividido como o XP. A CALIBRAR.
	ScrapPerClass = 1,
	ObjectEconomy = table.freeze({ ActiveGrace = 90, MaxDelta = 0.75, Interval = 60, LevelCap = 24 }),
	-- Item que nunca cai (evento/Robux) ganha 1 peça por dia depois de DailyKills destruições no dia.
	DailyKills = 250,
	-- Recompensa de entrada (12/12): prêmio do dia N da sequência; no último dia ela volta ao dia 1 (ciclo de LoginMaxStreak dias).
	-- Buff = XP multiplicado por Seconds (os primeiros dias: ainda sem rebirth, XP vale mais); Scrap = inteiro (VIP
	-- dobra só ele); Crate = caixa grátis (Id de Crates), Count caixas.
	Login = table.freeze({
		table.freeze({ Buff = table.freeze({ Mult = 1.5, Seconds = 300 }) }),
		table.freeze({ Scrap = 500 }),
		table.freeze({ Buff = table.freeze({ Mult = 2, Seconds = 600 }) }),
		table.freeze({ Crate = "Neighborhood" }),
		table.freeze({ Scrap = 1500 }),
		table.freeze({ Crate = "Airport" }),
		table.freeze({ Crate = "Airport", Count = 2, Scrap = 2000 }),
	}),
	LoginMaxStreak = 7,
	-- arte da janela OBJECTS (assets/ui/objects/UI, enviada ao Roblox em 28/11)
	Art = table.freeze({
		Chest = "rbxassetid://76056583989055",
		Row = "rbxassetid://107914993815834",
		Buy = "rbxassetid://79811476843352",
		RobuxBuy = "rbxassetid://98626308365499", -- arte verde que a UI já usa; compra paga disponível e caixa grátis
		Equip = "rbxassetid://81914966759449",
		Unequip = "rbxassetid://134218244481909",
		Locked = "rbxassetid://97067207134096",
		Other = "rbxassetid://98698292678569", -- DROP ONLY / EVENT / ROBUX
		ScrollThumb = "rbxassetid://71289023154681",
		ScrollTrack = "rbxassetid://89019966617211",
		ButtonBase = "rbxassetid://122462625922333", -- botão OBJECTS da esquerda (quadrado azul com studs)
		ButtonChest = "rbxassetid://76056583989055",
		Stud = "rbxassetid://115520133305679", -- tile 32x32 de stud, repetido (ScaleType.Tile)
		-- coluna de slots à direita (Slots_Objects_Claude, enviada em 28/11)
		SlotEmpty = "rbxassetid://78367349255932", -- Slot_Neutro.png
		SlotOn = "rbxassetid://84611538275333", -- Slot_Equipado.png
		SlotLock = "rbxassetid://84918587332901", -- Cadeado.png
		-- moedas no canto superior direito (assets/ui/currency, enviada em 28/11)
		GearIcon = "rbxassetid://132798056821548",
		ScrapIcon = "rbxassetid://80162327673981", -- igual a MonetizationConfig.Icons.ScrapSmall
	}),
	-- cor de cada buff no texto dos objetos (ObjectDisplay): a mesma em todos. Skill = tecla G ou Q; Auto = ataca sozinho
	BuffColor = table.freeze({
		Speed = table.freeze({ 90, 225, 255 }),
		Xp = table.freeze({ 255, 230, 80 }),
		Hp = table.freeze({ 255, 115, 115 }),
		Heal = table.freeze({ 130, 255, 130 }),
		Blast = table.freeze({ 255, 150, 215 }),
		Scrap = table.freeze({ 215, 225, 240 }),
		Skill = table.freeze({ 205, 140, 255 }),
		Auto = table.freeze({ 255, 170, 70 }),
	}),
	RarityColor = table.freeze({
		Common = table.freeze({ 235, 235, 240 }),
		Uncommon = table.freeze({ 90, 200, 90 }),
		Rare = table.freeze({ 70, 140, 255 }),
		Epic = table.freeze({ 180, 90, 255 }),
		Legendary = table.freeze({ 255, 190, 40 }),
		Event = table.freeze({ 255, 120, 180 }),
		Exclusive = table.freeze({ 255, 80, 80 }),
		Mythic = table.freeze({ 255, 60, 200 }),
	}),
})

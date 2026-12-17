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
}

export type Object = {
	Id: string, -- também é o nome do modelo da cidade (Templates) quando Source = "City"
	Name: string,
	Rarity: string,
	Source: string, -- "City" (cai e sai de caixa), "Event" (ainda não existe), "Robux", "Bundle" (Shop)
	Drop: number?, -- chance por destruição DESTE objeto
	Icon: string, -- ícone da janela OBJECTS (assets/ui/objects/Icons)
	Color: { number }, -- cor da órbita/efeito quando não há modelo
	Text: string, -- descrição curta para a coleção
	Buffs: { Buff },
}

-- Caixa de Scrap (08/12): sorteia um dos Items pelo peso (20/30/50). Comprar BuyMany de uma vez custa Price x BuyMany.
export type Crate = {
	Id: string,
	Name: string,
	Price: number,
	Color: { number },
	Icon: string, -- arte da caixa (assets/ui/crates)
	Items: { { Id: string, Weight: number } },
}

local crates: { Crate } = {
	{
		Id = "Neighborhood",
		Name = "NEIGHBORHOOD CRATE",
		Icon = "rbxassetid://115284103209911",
		Price = 500,
		Color = { 60, 140, 255 },
		Items = { { Id = "Car", Weight = 20 }, { Id = "Cone", Weight = 30 }, { Id = "Mailbox", Weight = 50 } },
	},
	{
		Id = "PublicWorks",
		Name = "PUBLIC WORKS CRATE",
		Icon = "rbxassetid://135206817080830",
		Price = 1500,
		Color = { 255, 140, 40 },
		Items = { { Id = "Barrel", Weight = 20 }, { Id = "Hydrant", Weight = 30 }, { Id = "Truck", Weight = 50 } },
	},
	{
		Id = "Airport",
		Name = "AIRPORT CRATE",
		Icon = "rbxassetid://130839657076989",
		Price = 4000,
		Color = { 60, 200, 190 },
		Items = {
			{ Id = "IceCreamStand", Weight = 20 },
			{ Id = "FoodCart", Weight = 30 },
			{ Id = "Plane", Weight = 50 },
		},
	},
}

local objects: { Object } = {
	{
		Id = "Car",
		Icon = "rbxassetid://122666924543024",
		Name = "Car",
		Rarity = "Common",
		Source = "City",
		Drop = 0.00075,
		Color = { 220, 70, 60 },
		Text = "+Speed",
		Buffs = { { Kind = "Speed", From = 0.06, To = 0.14 } },
	},
	{
		Id = "Cone",
		Icon = "rbxassetid://79902108176053",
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
		Icon = "rbxassetid://94347614320105",
		Name = "Mailbox",
		Rarity = "Common",
		Source = "City",
		Drop = 0.004,
		Color = { 60, 110, 220 },
		Text = "Scrap every 10 kills",
		Buffs = { { Kind = "Scrap", Every = 10, From = 5, To = 15 } },
	},
	{
		Id = "Barrel",
		Icon = "rbxassetid://92510293613577",
		Name = "Barrel",
		Rarity = "Uncommon",
		Source = "City",
		Drop = 0.0015,
		Color = { 200, 90, 30 },
		Text = "Explodes buildings",
		Buffs = { { Kind = "Burst", EveryFrom = 8, EveryTo = 5, Seconds = 2, Radius = 1.4 } },
	},
	{
		Id = "Hydrant",
		Icon = "rbxassetid://88253432777498",
		Name = "Hydrant",
		Rarity = "Uncommon",
		Source = "City",
		Drop = 0.003,
		Color = { 230, 50, 50 },
		Text = "Water jet",
		Buffs = { { Kind = "Auto", PeriodFrom = 12, PeriodTo = 8, Seconds = 3, Range = 2.5 } },
	},
	{
		Id = "Truck",
		Icon = "rbxassetid://121783177769122",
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
		Icon = "rbxassetid://111276710457799",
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
		Icon = "rbxassetid://120639680352975",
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
		Icon = "rbxassetid://123018861771053",
		Name = "Plane",
		Rarity = "Legendary",
		Source = "City",
		Drop = 0.001,
		Color = { 235, 235, 245 },
		Text = "Q: bombing run ahead",
		Buffs = { { Kind = "Skill", TargetsFrom = 1, TargetsTo = 3, Seconds = 4 } },
	},
	{
		Id = "Cow",
		Icon = "rbxassetid://127890676211385",
		Name = "Cow",
		Rarity = "Event",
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
		Icon = "rbxassetid://102492331305763",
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
		Icon = "rbxassetid://84247017522349",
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

return table.freeze({
	Objects = table.freeze(objects),
	Crates = table.freeze(crates),
	BuyMany = 3,
	-- Abertura de caixa: tempos em segundos desde a resposta do servidor (alvo ~1,2 s até o resultado legível).
	Opening = table.freeze({
		BoxSize = 190, -- px; ~44% da altura útil da janela
		LandAt = 0.14,
		RockAt = 0.37,
		OpenAt = 0.70,
		RevealAt = 0.85,
		Stagger = 0.09,
		SettleTime = 0.35,
		Gestures = table.freeze({ Neighborhood = "Flag", PublicWorks = "Puffs", Airport = "Wind" }), -- gesto de cada caixa
		RequestTimeout = 15, -- s esperando o servidor; depois devolve o controle sem reenviar
	}),
	-- Tela estreita (celular baixo): a janela encolhe para a tela com escala fixa e as caixas viram vitrine horizontal.
	Compact = table.freeze({
		Below = 0.8, -- escala da janela cheia abaixo disso liga o modo compacto
		Scale = 0.85, -- escala fixa no compacto (botao de 54 vira ~46 px)
		Header = 56,
		Tabs = 60, -- faixa das abas (aba de 52 + folgas)
		CardW = 330,
		BuyH = 54,
	}),
	-- Objetos no Vento só abrem depois deste rebirth (28/11: no ciclo 0 só caem props, que não dão Scrap).
	-- Antes disso: nada cai, sem Scrap, não compra nem equipa (botão OBJECTS aparece travado).
	UnlockRebirths = 1,
	GuaranteeAt = 25, -- 1ª cópia garantida nesta destruição do objeto (28/11: era 10, drops caíram pela metade)
	StarCost = table.freeze({ 2, 3, 4, 6 }), -- peças para 2★, 3★, 4★, 5★
	MaxStars = 5,
	FreeSlots = 1,
	MaxSlots = 3,
	-- Gears (28/11): 2ª moeda, sobe 1★ direto num objeto (as peças continuam subindo estrela também).
	-- Ganha a partir do rebirth GearsUnlock: base (GearsPerRebirth no 1º, +GearsStep a cada rebirth seguinte: 5, 15, 25...)
	-- x (XP no rebirth ÷ barra do nível máximo, mínimo 1, sem teto) + chance GearsDrop por construção
	-- derrubada (classe 1+). GearCost[n] = preço para ir de n★ para n+1★. A CALIBRAR.
	RebirthCrates = 0, -- Object Crates grátis a cada rebirth (era 1 em 04/12; usuário tirou em 13/12; volte a 1 para reativar)
	GearsUnlock = 2,
	GearsPerRebirth = 5,
	GearsStep = 10,
	GearsDrop = 0.002,
	GearCost = table.freeze({ 10, 20, 35, 60 }),
	XpCap = 1, -- soma dos buffs de XP: no máximo +100% (2x)
	-- Scrap por construção derrubada = classe da construção (props = 0), dividido como o XP. A CALIBRAR.
	ScrapPerClass = 1,
	-- Item que nunca cai (evento/Robux) ganha 1 peça por dia depois de DailyKills destruições no dia.
	DailyKills = 250,
	-- Recompensa de entrada (12/12): prêmio do dia N da sequência; no último dia ela para e repete o prêmio.
	-- Buff = XP multiplicado por Seconds (os primeiros dias: ainda sem rebirth, XP vale mais); Scrap = inteiro (VIP
	-- dobra só ele); Crate = caixa grátis (Id de Crates), Count caixas.
	Login = table.freeze({
		table.freeze({ Buff = table.freeze({ Mult = 1.5, Seconds = 300 }) }),
		table.freeze({ Buff = table.freeze({ Mult = 2, Seconds = 300 }) }),
		table.freeze({ Buff = table.freeze({ Mult = 2, Seconds = 600 }) }),
		table.freeze({ Scrap = 500 }),
		table.freeze({ Crate = "Airport" }),
		table.freeze({ Scrap = 1500 }),
		table.freeze({ Crate = "Airport", Count = 2, Scrap = 2000 }),
	}),
	LoginMaxStreak = 7,
	-- arte da janela OBJECTS (assets/ui/objects/UI, enviada ao Roblox em 28/11)
	Art = table.freeze({
		Chest = "rbxassetid://126798031951064",
		Row = "rbxassetid://107914993815834",
		Buy = "rbxassetid://79811476843352",
		Equip = "rbxassetid://81914966759449",
		Unequip = "rbxassetid://134218244481909",
		Locked = "rbxassetid://97067207134096",
		Other = "rbxassetid://98698292678569", -- DROP ONLY / EVENT / ROBUX
		ScrollThumb = "rbxassetid://71289023154681",
		ScrollTrack = "rbxassetid://89019966617211",
		ButtonBase = "rbxassetid://122462625922333", -- botão OBJECTS da esquerda (quadrado azul com studs)
		ButtonChest = "rbxassetid://126798031951064",
		Stud = "rbxassetid://115520133305679", -- tile 32x32 de stud, repetido (ScaleType.Tile)
		-- coluna de slots à direita (Slots_Objects_Claude, enviada em 28/11)
		SlotEmpty = "rbxassetid://78367349255932", -- Slot_Neutro.png
		SlotOn = "rbxassetid://84611538275333", -- Slot_Equipado.png
		SlotLock = "rbxassetid://84918587332901", -- Cadeado.png
		-- moedas no canto superior direito (assets/ui/currency, enviada em 28/11)
		GearIcon = "rbxassetid://136325606268517",
		ScrapIcon = "rbxassetid://114605168140347", -- igual a MonetizationConfig.Icons.ScrapSmall
	}),
	RarityColor = table.freeze({
		Common = table.freeze({ 235, 235, 240 }),
		Uncommon = table.freeze({ 90, 200, 90 }),
		Rare = table.freeze({ 70, 140, 255 }),
		Epic = table.freeze({ 180, 90, 255 }),
		Legendary = table.freeze({ 255, 190, 40 }),
		Event = table.freeze({ 255, 120, 180 }),
		Exclusive = table.freeze({ 255, 80, 80 }),
	}),
})

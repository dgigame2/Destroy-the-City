--!strict
-- Ofertas do Shop (aprovadas no mockup de 01/12). Preços são proposta: o preço real é o do site.
-- Robux por produto: ProductConfig (ProductId = 0 -> "SOON"). Game passes: PassId abaixo (0 -> "SOON").
-- Os números das vantagens são lidos por Logic/Perks; os textos aparecem no Shop.

export type Perk = { Icon: string, Text: string }
export type Bundle = {
	Key: string, -- também a chave do produto no ProductConfig
	Name: string,
	Tag: string,
	Label: string,
	Skin: string,
	Color: string, -- tema do cartão
	Xp: number, -- +fração para sempre
	Damage: number,
	Scrap: number,
	Object: string?, -- objeto do vento que vem junto
	Priority: number, -- name tag mostrada: a de maior prioridade
	Limit: number, -- cópias à venda no total (todos os servidores)
	PassMode: boolean?, -- substitui o prompt de Developer Product, não os recibos antigos
	GamePassId: number?,
	PassLaunchEnabled: boolean?, -- habilitar só após validar API, ID e canal da oferta
	Perks: { Perk },
}
-- Theme = cor do cartão na loja; Short = resumo no cartão quando Text é longo (Text completo abre no botao "i").
export type Pass = {
	Key: string,
	PassId: number,
	Price: string,
	Name: string,
	Icon: string,
	Text: string,
	Theme: string,
	Short: string?,
	ShopHidden: boolean?, -- vendido só no botão dele (fora da aba PASSES, que é uma página cheia de 6)
}

local icons = {
	Skin = "rbxassetid://103745248634320",
	Xp = "rbxassetid://83365346865503", -- mesmo ícone do buff de XP (UiConfig.BuffHud.Icons.Xp)
	Damage = "rbxassetid://103887223858225",
	Scrap = "rbxassetid://80162327673981", -- mesmo que ScrapSmall
	Gear = "rbxassetid://132798056821548",
	-- Shop > PACKS: um ícone por pacote de Scrap (assets/ui/packs/Scrap_*.png), como os de Gears abaixo
	ScrapPacks = {
		Scrap3000 = "rbxassetid://89745347136946",
		Scrap10000 = "rbxassetid://123348075987275",
		Scrap25000 = "rbxassetid://72505893364162",
		Scrap70000 = "rbxassetid://133012798449918",
	},
	-- Shop > PACKS: um ícone por pacote de Gears (a chave é a do produto no ProductConfig); o Gear geral do jogo é o de cima
	GearPacks = {
		Gears40 = "rbxassetid://139828247958112",
		Gears150 = "rbxassetid://135826932238601",
		Gears400 = "rbxassetid://98205175542181",
		Gears1200 = "rbxassetid://132951895327776",
	},
	Crown = "rbxassetid://122647533744052",
	VipTornado = "rbxassetid://101973078372656", -- passe VIP: tornado de cartola, sem contorno branco (assets/ui/icons_novos/vip_tornado.svg)
	Chest = "rbxassetid://76056583989055",
	Basket = "rbxassetid://125743352968070", -- cesta do Shop, sem contorno branco (janela SHOP e lista de atalhos)
	ShopText = "rbxassetid://75462619719165", -- "SHOP" com contorno, por cima da cesta (assets/ui/icons_novos/shop_text.png)
	BasketShop = "rbxassetid://117014035694287", -- cesta do botão SHOP do HUD, com contorno branco e sombra preta já desenhados (assets/ui/icons_novos/basket_shop.png)
	Gift = "rbxassetid://90951425806836", -- mesmo que Gift1
	Star = "rbxassetid://133076583269232",
	Lock = "rbxassetid://84918587332901",
	Barrel = "rbxassetid://78326863037271",
	Blast = "rbxassetid://136733091025851",
	Arrows = "rbxassetid://139495235442928", -- igual a UiConfig.Icons.Rebirth
	Skull = "rbxassetid://116377281481102",
	Mouse = "rbxassetid://112522303112608",
	-- já publicados: vaca e tubarão
	Cow = "rbxassetid://96742033925236",
	Shark = "rbxassetid://101358537322478",
	SharkCowParty = "rbxassetid://121319531066870",
	Power = "rbxassetid://117106869734513",
	-- ícones novos de 12/12 (assets/ui/icons_novos e assets/ui/gifts)
	Rewards = "rbxassetid://75236937615167",
	FreeGifts = "rbxassetid://135004560801619",
	DailyTab = "rbxassetid://94646449691955",
	Gift1 = "rbxassetid://90951425806836",
	Gift2 = "rbxassetid://127384680214204",
	Gift3 = "rbxassetid://123644876544071",
	Gift5 = "rbxassetid://108446296259992", -- 21/12: voltou, este presente dá Scrap de novo
	-- 20/12: Gift4/6/8 (artes com Scrap) saíram: esses presentes não dão Scrap; o cartão usa o ícone do prêmio
	-- (buff de XP ou caixa, RewardsData.GiftIcon). Antigos: 80530706836873, 106250508237632, 96722974798598.
	Gift7 = "rbxassetid://131697666766841",
	ScrapSmall = "rbxassetid://80162327673981",
	ScrapBig = "rbxassetid://134264592322823",
	AirportCrate2 = "rbxassetid://72639385370073",
	TurboWind = "rbxassetid://87919929212946",
	QuickSkill = "rbxassetid://89341785145516",
	LuckyDrops = "rbxassetid://85411128212639",
	MeteorStorm = "rbxassetid://116454941602242",
	Audio = "rbxassetid://72244954548002",
	Settings = "rbxassetid://96421942102659",
	Index = "rbxassetid://83191677960972",
	Graphics = "rbxassetid://87822558081854",
	SettingsGraphics = "rbxassetid://104191116628813",
	SettingsAudio = "rbxassetid://130562898140513",
	SettingsGameplay = "rbxassetid://78758307475215",
	Admin = "rbxassetid://74856166420236",
	Passes = "rbxassetid://87070848736144",
	NameTag = "rbxassetid://98988527376896",
	SlotPlus = "rbxassetid://102623106297550",
	StarterPack = "rbxassetid://98564414737694", -- assets/ui/hud/StarterPack.png
	BundleTab = "rbxassetid://71795360757506",
	Like = "rbxassetid://125515469671737", -- joinha do pop-up do grupo (assets/ui/grupo/Like.png)
}

local bundles: { Bundle } = {
	{
		Key = "BundleCandy",
		Name = "CANDY SWIRL",
		Tag = "SKIN BUNDLE",
		Label = "SWEET",
		Skin = "Candy",
		Color = "cyan",
		Xp = 0.25,
		Damage = 0.1,
		Scrap = 0.25,
		Priority = 2,
		Limit = 1000,
		PassMode = true,
		GamePassId = 2132972440,
		PassLaunchEnabled = true,
		Perks = {
			{ Icon = icons.Skin, Text = "SKIN: ALL TORNADOES" },
			{ Icon = icons.Xp, Text = "+25% XP FOREVER" },
			{ Icon = icons.Power, Text = "+10% DAMAGE" },
			{ Icon = icons.Scrap, Text = "+25% SCRAP FOREVER" },
			{ Icon = icons.NameTag, Text = 'NAME TAG "SWEET"' },
		},
	},
	{
		Key = "BundleDragon",
		Name = "GALAXY DRAGON",
		Tag = "ULTIMATE",
		Label = "DRAGON",
		Skin = "Dragon",
		Color = "purple",
		Xp = 1,
		Damage = 0.25,
		Scrap = 1,
		Object = "BabyDragon",
		Priority = 3,
		Limit = 200,
		PassMode = true,
		GamePassId = 2130013887,
		PassLaunchEnabled = true,
		Perks = {
			{ Icon = icons.Skin, Text = "SKIN: ALL TORNADOES" },
			{ Icon = icons.Xp, Text = "+100% XP FOREVER" },
			{ Icon = icons.Power, Text = "+25% DAMAGE" },
			{ Icon = icons.Scrap, Text = "+100% SCRAP FOREVER" },
			{ Icon = icons.NameTag, Text = 'ANIMATED TAG "DRAGON"' },
		},
	},
}

-- id 0 = ainda não criado no site
local passes: { Pass } = {
	{
		Key = "DoubleScrap",
		PassId = 2132900520,
		Price = "249",
		Name = "2x SCRAP",
		Icon = icons.Scrap,
		Text = "Double Scrap from buildings",
		Theme = "offerOrange",
	},
	{
		Key = "DoubleGears",
		PassId = 2132630151,
		Price = "249",
		Name = "2x GEARS",
		Icon = icons.Gear,
		Text = "Double rebirth and drop Gears",
		Theme = "offerSteel",
	},
	{
		Key = "LuckyDrops",
		PassId = 2129971915,
		Price = "299",
		Name = "LUCKY DROPS",
		Icon = icons.LuckyDrops,
		Text = "2x Object Drop Chance",
		Theme = "offerMagenta",
	},
	{
		Key = "QuickSkill",
		PassId = 2132950408,
		Price = "349",
		Name = "QUICK SKILL",
		Icon = icons.QuickSkill,
		Text = "50% Shorter Skill Cooldown",
		Theme = "offerViolet",
	},
	{
		Key = "TurboWind", -- o jogador vê SPRINT (liga/desliga no HUD, remote Sprint)
		PassId = 2130050065,
		Price = "199",
		Name = "SPRINT",
		Icon = icons.TurboWind,
		Text = "2x Move Speed",
		Theme = "offerCyan",
	},
	{
		Key = "VIP",
		PassId = 2132842898,
		Price = "399",
		Name = "VIP",
		Icon = icons.VipTornado,
		Text = "Gold tag+chat, +10% XP, orb magnet, 4th daily goal, 2x daily Scrap, +50% buff time",
		Short = "Gold tag, +10% XP and more perks",
		Theme = "offerGold",
	},
	{
		Key = "FastEvolve", -- TornadoConfig.Evolve.Fast; PassId 0 = SOON até o passe existir no site
		PassId = 0,
		Price = "99",
		Name = "FAST EVOLVE",
		Icon = "rbxassetid://75887777372960", -- UiConfig.FormIcons.Tornado
		Text = "Evolve instantly with a special glow",
		Theme = "offerCyan",
	},
	{
		Key = "AutoCrate", -- botão AUTO OPEN na janela de caixas (WindService abre no servidor)
		PassId = 2128824155,
		Price = "199",
		Name = "AUTO OPEN",
		Icon = icons.Chest,
		Text = "Opens crates for you while you play",
		Theme = "offerOrange",
		ShopHidden = true,
	},
}

for _, bundle in bundles do
	table.freeze(bundle)
end
for _, pass in passes do
	table.freeze(pass) -- para ligar um pass: troque o PassId acima
end

return table.freeze({
	Icons = table.freeze(icons),
	Bundles = table.freeze(bundles),
	CombinedBundleTag = "SWEET DRAGON",
	Passes = table.freeze(passes),
	-- cada degrau substitui o anterior (compra em ordem)
	Forever = table.freeze({
		table.freeze({ Key = "Forever2", Mult = 2, Price = "49" }),
		table.freeze({ Key = "Forever3", Mult = 3, Price = "99" }),
		table.freeze({ Key = "Forever5", Mult = 5, Price = "199" }),
		table.freeze({ Key = "Forever8", Mult = 8, Price = "399" }),
		table.freeze({ Key = "Forever12", Mult = 12, Price = "699" }),
		table.freeze({ Key = "Forever20", Mult = 20, Price = "1,199" }),
	}),
	Starter = table.freeze({
		Key = "Starter",
		Price = "79",
		Scrap = 15000,
		Gears = 150,
		Object = "Barrel",
		Stars = 3,
		Slots = 1,
		BoostMult = 2,
		BoostSeconds = 1800, -- TEMPO DE JOGO (só desce com o jogador no servidor), não relógio real
		-- conta que não pode receber Scrap de Robux (server/PaidRandom): isto no lugar do Scrap e do 2x acima
		NoScrapBoost = table.freeze({ Mult = 3, Seconds = 1200 }),
		Label = "ROOKIE",
		-- repetido (o botão some depois da compra; isto é só garantia): vira Scrap
	}),
	-- eventos para o servidor inteiro (aba ADMIN). Kind/Mult/Seconds = evento pronto (AdminEvents); sem Kind = ainda sem efeito,
	-- e sem produto no ProductConfig o cartão fica SOON.
	-- Text: no máximo 3 linhas no celular curto, sem chance (as chances ficam só na folha do "i" INFO do cartão).
	-- COW PARTY / SHARK ATTACK / METEOR STORM / PARTY: zona vermelha, um prêmio por golpe (Logic/AdminDrop)
	EventDrop = table.freeze({
		CowRadius = 100, -- studs: zona da vaca (o maior tornado tem raio ~56 no nível 24)
		SharkRadius = 90, -- studs: poça do tubarão
		Fall = 5, -- s de alerta piscando (com contagem) até a vaca bater no chão
		MeteorRadius = 55, -- studs: zona de cada meteoro
		MeteorFall = 5, -- s de alerta piscando (com contagem) até a explosão
		Charge = 8, -- s de cada volta do anel (igual para todos): ao fechar, o tubarão pula
		Jump = 1.2, -- s do pulo do tubarão
		PoolSpeed = 10, -- studs/s: a água anda pela cidade e dá para acompanhar
		DropChance = 0.01, -- chance por golpe de ganhar a Cow / o Shark
		Scrap = 150, -- só depois do rebirth que abre os objetos
		GearChance = 0.1,
		Gears = 1,
		XpBar = 0.05, -- sem Scrap aberto: fração da barra de XP ...
		XpMult = 1.1, -- ... ou um buff de XP curto
		XpSeconds = 10,
	}),
	Admin = table.freeze({
		table.freeze({
			Key = "AdminXp",
			Kind = "Xp",
			Mult = 5,
			Seconds = 150,
			Price = "199",
			Name = "x5 XP",
			Icon = icons.Xp,
			Text = "2:30 of x5 XP, with YOUR name on the banner!",
		}),
		table.freeze({
			Key = "AdminScrap",
			Kind = "Scrap",
			Mult = 5,
			Seconds = 150,
			Price = "149",
			Name = "x5 SCRAP",
			Icon = icons.Scrap,
			Text = "2:30 minutes of x5 Scrap from every building!",
		}),
		table.freeze({
			Key = "AdminCow",
			Objects = table.freeze({ "Cow" }), -- sorteia (EventDrop): chances no "i" da loja; conta restrita não compra
			Mult = 1,
			Seconds = 150,
			Price = "99",
			Name = "COW PARTY",
			Icon = icons.Cow,
			Kind = "Cow", -- AdminShows: a cada Every s cai uma vaca gigante numa zona vermelha
			Every = 3,
			Count = 3, -- vacas por rodada, espalhadas pelo mapa
			Text = "Giant cows fall on red zones. Stand inside for loot!",
		}),
		table.freeze({
			Key = "AdminShark",
			Objects = table.freeze({ "Shark" }), -- sorteia (EventDrop): chances no "i" da loja; conta restrita não compra
			Mult = 1,
			Seconds = 150,
			Price = "399",
			Name = "SHARK ATTACK",
			Icon = icons.Shark,
			Kind = "Shark", -- AdminShows: Pools poças de tubarão fixas pela cidade
			Pools = 5,
			Radius = 22, -- studs derrubados onde o tubarão cai
			Text = "Charge in pools for loot!",
		}),
		table.freeze({
			Key = "AdminMeteor",
			Objects = table.freeze({ "Meteor" }), -- sorteia (EventDrop): chances no "i" da loja; conta restrita não compra
			Kind = "Meteor", -- AdminShows: a cada Every s caem Count meteoros em zonas vermelhas
			Mult = 1,
			Seconds = 150,
			Every = 3,
			Count = 8, -- meteoros por rodada, espalhados pelo mapa
			Radius = 30, -- studs derrubados na explosão
			Price = "299",
			Name = "METEOR STORM",
			Icon = icons.MeteorStorm,
			Text = "Stand in red zones for loot!",
		}),
		table.freeze({
			Key = "AdminParty",
			Objects = table.freeze({ "Cow", "Shark" }), -- sorteia (EventDrop): chances no "i" da loja; conta restrita não compra
			Mult = 1,
			Seconds = 150,
			Price = "449",
			Name = "SHARK & COW",
			Icon = icons.SharkCowParty,
			Kind = "Party", -- AdminShows: vacas (Every) e poças de tubarão (Pools)
			Every = 3,
			Count = 2,
			Pools = 3,
			Radius = 22,
			Text = "Giant cows and sharks all over the city!",
		}),
	}),
	-- OBJECT CRATE (Robux): chances mostradas na janela OBJECTS (regra do Roblox para itens sorteados)
	Crate = table.freeze({
		Odds = table.freeze({
			table.freeze({ Rarity = "Common", Weight = 55 }),
			table.freeze({ Rarity = "Uncommon", Weight = 25 }),
			table.freeze({ Rarity = "Rare", Weight = 12 }),
			table.freeze({ Rarity = "Epic", Weight = 6 }),
			table.freeze({ Rarity = "Legendary", Weight = 2 }),
		}),
	}),
	RepeatScrap = 25000, -- bundle/starter comprado 2x vira Scrap
	-- compra que não tem o que entregar e sem Robux conhecido (teste) paga isto em Scrap; compra real: ScrapPerRobux
	FallbackScrap = 10000,
	-- Slots de objeto NÃO são mais game pass (AllSlots saiu em 10/12): vendidos pelo ProductConfig (WindSlot, WindSlotPack)
	LuckyDrops = 2,
	QuickSkill = 0.5,
	TurboWind = 1,
	-- SPRINT grátis (26/12): quem abre o ESC entre MinPlayed e MaxPlayed segundos da sessão pode pegar Seconds de SPRINT, uma vez
	-- por conta. Grace = folga para clicar no CLAIM depois do fim da janela.
	SprintTrial = table.freeze({ MinPlayed = 90, MaxPlayed = 600, Grace = 60, Seconds = 600 }),
	VipXp = 0.1,
	-- VIP ampliado (11/12). Logic/Perks transforma em atributos do jogador (PerkOrbReach, PerkBuffTime, PerkGoals,
	-- PerkLogin); quem aplica lê o atributo (OrbService, RetentionService, WindService.claimLogin).
	Vip = table.freeze({
		OrbReach = 12, -- ímã: +studs no alcance de pegar orbs
		BuffTime = 1.5, -- buffs de orb (chão e Storm) duram +50%
		ExtraGoals = 1, -- 4ª meta do dia
		LoginMult = 2, -- Scrap do login diário em dobro (buff e caixa não dobram)
	}),
	-- SKIP LVL (sobe 1 nível): preço por nível (usuário 11/12: "entre 2 e 15, subindo aos poucos com o nível"). Faixa = a última com
	-- MinLevel <= nível. Key = produto no ProductConfig (um por preço). Em ordem crescente de MinLevel.
	SkipTiers = table.freeze({
		table.freeze({ Key = "SkipEvolve2", MinLevel = 1 }),
		table.freeze({ Key = "SkipEvolve3", MinLevel = 4 }),
		table.freeze({ Key = "SkipEvolve5", MinLevel = 8 }),
		table.freeze({ Key = "SkipEvolve8", MinLevel = 12 }),
		table.freeze({ Key = "SkipEvolve12", MinLevel = 16 }),
		table.freeze({ Key = "SkipEvolve15", MinLevel = 20 }),
	}),
	-- Compra sem nada a entregar paga Scrap PROPORCIONAL ao Robux gasto (Revive de 7 não pode dar 10.000 Scrap).
	-- Sem valor de Robux (comando de teste, Studio): FallbackScrap.
	ScrapPerRobux = 100,
	-- Boost x2 XP (dev product XpBoost): TEMPO DE JOGO, soma a cada compra, multiplica por cima de tudo
	-- (Forever, Starter, bundles, VIP, buffs de orb).
	XpBoost = table.freeze({
		Key = "XpBoost",
		Mult = 2,
		Seconds = 900,
		Scrap = 3000, -- Scrap que custa o mesmo que uma compra destas (29 Robux): Perks.scrapAsBoost
		MaxSeconds = 86400, -- teto guardado (comprar além disso não soma: vira Scrap)
	}),
})

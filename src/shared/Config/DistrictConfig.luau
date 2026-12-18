--!strict
-- O que cada tipo de bairro tem (Logic/CityGen). Pesos = chance relativa de cada modelo.
-- Cada etapa da cidade ainda limita o tamanho máximo (Cap da planta): numa etapa do começo,
-- prédios grandes nunca aparecem, mesmo que o bairro tenha.
-- Um conjunto por estilo de mapa (campo, praia, neve).
-- Garden e Market são os bairros das primeiras etapas: cheios de coisas pequenas (tier 1) e médias (tier 2),
-- para o começo ser varrer uma região inteira, não caçar coisinhas entre casas.

local ModelCatalog = if script then require(script.Parent.ModelCatalog) else require("./ModelCatalog")

type Mix = { [string]: number }
type Spec = { Ground: string, Buildings: Mix, Nature: Mix, NatureChance: number, BlockFill: number }
export type Fill = {
	Districts: { [string]: Spec },
	Sidewalk: Mix,
	Parking: Mix,
	Beach: Mix,
	Plaza: Mix,
	Boats: Mix,
	BoatChance: number,
	Planner: any?,
}

-- chance = natureza no que sobrar; blockFill = quanto o miolo dos quarteirões é preenchido com construções
local function spec(ground: string, buildings: Mix, nature: Mix, chance: number, blockFill: number?): Spec
	return table.freeze({
		Ground = ground,
		Buildings = buildings,
		Nature = nature,
		NatureChance = chance,
		BlockFill = blockFill or 1,
	})
end

-- Bairros iguais nos três estilos (só a natureza muda)
local function common(nature: Mix, yard: Mix, small: Mix, market: Mix): { [string]: Spec }
	local parkNature = table.clone(nature)
	parkNature.Gazebo = 0.5
	parkNature.Playground = 0.6
	parkNature.PicnicTable = 1
	parkNature.Bench = 1
	-- gramado do estádio: só árvores e arbustos (sem pedra e cogumelo)
	local lawn = table.clone(nature)
	for _, name in { "Rock", "FlatRock", "TallRock", "Mushroom" } do
		lawn[name] = nil
	end
	return {
		-- quadra do estádio (CityPlans): sem construções; o resto vem da Logic/StadiumGrounds
		Stadium = spec("Lot", {}, lawn, 0.3),
		-- casinhas: começo da cidade
		-- Casas grandes (Townhouse, BigHouse, Villa) divididas em ~1/3 cada e com quase o mesmo total de antes nas
		-- 9 cidades reais (3 mapas x 3 escalas; pesos achados por busca). A Villa é a menor e cabe em mais lugares.
		Suburb = spec("Lot", {
			Bungalow = 4,
			House = 4,
			Cottage = 3,
			BigHouse = 0.83,
			Townhouse = 0.45,
			Villa = 0.33,
			Shop = 0.132,
			ShopBakery = 0.192,
			ShopFlowers = 0.276,
			Car = 0.6,
		}, yard, 0.25),
		-- ruas comerciais
		Commercial = spec("Lot", {
			-- lojinhas de toldo: Shop/Cafe (cada grupo soma o peso antigo, a cidade sai igual) divididos em mercadinho,
			-- padaria e floricultura pela conta nas 9 cidades reais: cidade 1 = 26/26/26 (MeshModelsConfig)
			Shop = 0.66,
			ShopBakery = 0.96,
			ShopFlowers = 1.38,
			Cafe = 0.875,
			CafeFlowers = 0.6,
			CafeGrocery = 1.025,
			CornerStore = 2.5,
			Townhouse = 0.42,
			BigHouse = 0.64,
			Villa = 0.30,
			Supermarket = 0.8,
			Museum = 1,
			Office = 1.2,
			FireStation = 0.4,
			Church = 0.3,
			School = 0.4,
			GasStation = 0.6,
		}, nature, 0.15),
		-- prédios residenciais
		Apartments = spec("Lot", {
			Apartment = 3,
			ApartmentTall = 2,
			Townhouse = 0.67,
			BigHouse = 0.57,
			Villa = 0.23,
			Office = 1,
			Hospital = 0.3,
			Shop = 0.22,
			ShopBakery = 0.32,
			ShopFlowers = 0.46,
			Cafe = 0.35,
			CafeFlowers = 0.24,
			CafeGrocery = 0.41,
		}, nature, 0.18),
		-- centro: torres
		Downtown = spec("Lot", {
			OfficeTower = 3,
			GlassTower = 3,
			RedTower = 2,
			ApartmentTall = 1.5,
			Office = 1.5,
			Museum = 1,
			Hotel = 0.6,
			Tower = 1,
			ClockTower = 0.3,
			Skyscraper = 1.2,
			SpireTower = 0.4,
			TwinTowers = 0.3,
		}, {
			Bush = 2,
			FlowerPot = 2,
			Bench = 1,
			Tree = 0.4,
			Oak = 0.3,
			BentTree = 0.3,
			Fountain = 0.6,
			Gazebo = 0.4,
			Playground = 0.3,
		}, 0.12),
		-- indústria e porto (no asfalto)
		Industrial = spec("Asphalt", {
			Warehouse = 3,
			FactoryHall = 2,
			WaterTower = 1,
			ContainerStack = 2,
			Truck = 2, -- era 1 + 1 da chaminé SmokeStack (tirada): o Truck vem logo depois dela na ordem, o resto não muda
			OilTank = 2,
			PowerPylon = 1,
		}, { ContainerStack = 2, Truck = 1, Cone = 2 }, 0.04, 0.3),
		Harbor = spec(
			"Asphalt",
			{ Warehouse = 2, ContainerStack = 4, Truck = 1, OilTank = 1.5 },
			{ ContainerStack = 2, Truck = 1, Cone = 1 },
			0.05,
			0.4
		),
		Airport = spec("Asphalt", { Hangar = 2, Plane = 1.5 }, { Cone = 2, Truck = 0.3 }, 0.02, 0.08),
		-- Garden Village, etapa 02 (17/12): quatro regiões novas. Classes (MatchConfig.Resistance.Override):
		-- Financial = C6-9 no meio de lojas e escritórios pequenos; Refinery/Port = galpões, tanques e torres
		-- administrativas (C10-11); UpperCity = silhuetas altas (C11-12).
		Financial = spec("Lot", {
			OfficeTower = 3,
			Tower = 2,
			GlassTower = 1.5,
			Museum = 0.35,
			Office = 2,
			Hotel = 0.7,
			Supermarket = 0.5,
			CornerStore = 1,
			Cafe = 0.8,
			Shop = 0.5,
			ShopBakery = 0.4,
		}, { Bush = 2, FlowerPot = 2, Bench = 1, Tree = 0.4, Fountain = 0.3 }, 0.12),
		Refinery = spec("Asphalt", {
			OilTank = 3,
			FactoryHall = 2.5,
			Warehouse = 1.5,
			WaterTower = 1,
			PowerPylon = 1,
			ContainerStack = 1,
			TwinTowers = 0.05,
		}, { ContainerStack = 1, Truck = 1, Cone = 2 }, 0.04, 0.4),
		Port = spec("Asphalt", {
			ContainerStack = 4,
			Warehouse = 2,
			OilTank = 1,
			Truck = 1,
			TwinTowers = 0.04,
		}, { ContainerStack = 2, Truck = 1, Cone = 1 }, 0.05, 0.4),
		UpperCity = spec("Lot", {
			Skyscraper = 3,
			SpireTower = 2,
			TwinTowers = 1,
			Tower = 0.4,
			Hotel = 0.5,
			Office = 1.2,
			CornerStore = 0.8,
			Cafe = 0.6,
		}, { Bush = 2, FlowerPot = 2, Bench = 1, Tree = 0.5, Fountain = 0.4 }, 0.1, 0.4),
		-- parque: só natureza e coisas de parque
		Park = spec("Lot", {}, parkNature, 0.45),
		-- jardim (1ª etapa): canteiros, mesinhas e bancos, bem cheio
		Garden = spec("Lot", small, small, 0.55, 0.75),
		-- feirinha (2ª etapa): barraquinhas, carros e árvores, com coisinhas entre eles
		Market = spec("Lot", market, small, 0.4, 0.6),
	}
end

local GARDEN_NATURE = {
	Tree = 1.5,
	Oak = 1.25,
	BentTree = 1.25,
	Pine = 1,
	Bush = 2,
	WideBush = 1,
	Flowers = 1,
	Hedge = 2,
	Rock = 0.2,
	FlatRock = 0.15,
	TallRock = 0.15,
	Mushroom = 1,
}

-- Gerador planejado (Logic/CityGen + Logic/Placement + Config/ModelCatalog). Uma cidade por vez: hoje só a
-- Garden Village usa; (18/12: Beach e Frost foram apagados).
local function group(chance: number, min: number, max: number, radius: number)
	return table.freeze({ Chance = chance, Min = min, Max = max, Radius = radius })
end

-- Microambientes (CityGen.fillKits / dressBack). Posições em células (3 studs), frente do kit em Z = 0.
local function p(model: string, x: number, z: number, rot: number?, chance: number?)
	return table.freeze({ Model = model, X = x, Z = z, Rot = rot, Chance = chance })
end
local function kit(
	name: string,
	ground: string,
	districts: Mix,
	size: { number },
	spacing: number,
	front: number?,
	pieces
)
	return table.freeze({
		Name = name,
		Ground = ground,
		Districts = table.freeze(districts),
		Size = size,
		Spacing = spacing,
		Front = front,
		Pieces = table.freeze(pieces),
	})
end

-- Fundo e lados das construções (iguais nas três cidades; cada uma troca o quintal das casas).
local function backs(houseYard: Mix): { [string]: any }
	local house = table.freeze({ Gate = 0.5, SideFence = 0.7, Items = houseYard, Count = { 1, 3 } })
	local shop = table.freeze({
		Items = { Crate = 2, Barrel = 1.5, Pallet = 1, Dumpster = 1.2 },
		Count = { 1, 3 },
		Depth = 2,
		Side = { BikeRack = 1, PowerBox = 0.5 },
		SideCount = 1,
	})
	local office = table.freeze({ Items = { Dumpster = 1, PowerBox = 1, BikeRack = 0.6 }, Count = { 1, 2 }, Depth = 3 })
	local result: { [string]: any } = {
		Shop = shop,
		ShopBakery = shop,
		ShopFlowers = shop,
		CornerStore = shop,
		SurfShop = shop,
		Cafe = table.freeze({
			Items = { Crate = 1, Barrel = 1, Dumpster = 1 },
			Count = { 1, 2 },
			Depth = 2,
			Side = { PatioSet = 1 },
			SideCount = 1,
		}),
		Supermarket = table.freeze({
			Items = { Pallet = 2, Crate = 2, Dumpster = 1, Barrel = 1 },
			Count = { 2, 4 },
			Depth = 3,
			Side = { ShoppingCart = 3, BikeRack = 1 },
			SideCount = 3,
		}),
		GasStation = table.freeze({
			Items = { Barrel = 2, Crate = 1, Dumpster = 1, PowerBox = 1 },
			Count = { 2, 3 },
			Depth = 3,
			Side = { PowerBox = 0.5, StopSign = 0.5 },
			SideCount = 1,
		}),
		Warehouse = table.freeze({ Items = { Pallet = 2, Crate = 2, Barrel = 2 }, Count = { 2, 4 }, Depth = 3 }),
		FactoryHall = table.freeze({ Items = { Pallet = 1, Barrel = 2, Crate = 1 }, Count = { 2, 3 }, Depth = 3 }),
		Bank = office,
		Office = office,
		Hotel = office,
		Apartment = office,
		ApartmentTall = office,
	}
	for _, name in { "Bungalow", "House", "Cottage", "BigHouse", "Townhouse", "Villa", "BeachHouse", "SnowCabin" } do
		result[name] = house
	end
	result.CafeFlowers = result.Cafe
	result.CafeGrocery = result.Cafe
	return table.freeze(result)
end

local GARDEN_BACKS = backs({ Doghouse = 1, Clothesline = 1.2, Grill = 1, PatioSet = 1, Bicycle = 1.2, FlowerPot = 0.6 })

-- Kits iguais nas três cidades (as peças de cada tema entram por `extra`).
local function cityKits(extra: { any }): { any }
	local list = {
		-- obra pequena: cavaletes e cones na frente, material atrás
		kit(
			"Roadworks",
			"Lot",
			{ Downtown = 0.002, Apartments = 0.0015, Commercial = 0.0015, Suburb = 0.001 },
			{
				6,
				4,
			},
			120,
			nil,
			{
				p("Barrier", 0, 0),
				p("Cone", 2, 0),
				p("Barrier", 3, 0),
				p("Cone", 5, 0),
				p("Pallet", 0, 2),
				p("Pallet", 0, 3, 0, 0.7),
				p("Crate", 2, 2),
				p("Crate", 2, 3, 0, 0.7),
				p("Barrel", 3, 3),
				p("Barrel", 4, 3, 0, 0.7),
				p("WarningSign", 5, 2),
				p("SpeedSign", 4, 2),
			}
		),
		-- pátio de carga: caminhão encostado, paletes, caixas, barris e caçamba
		kit("LoadingYard", "Asphalt", { Industrial = 0.003, Harbor = 0.003, Airport = 0.0015 }, { 8, 5 }, 45, nil, {
			p("Truck", 0, 0),
			p("Pallet", 4, 0),
			p("Pallet", 4, 1, 0, 0.7),
			p("Crate", 6, 0),
			p("Crate", 7, 0, 0, 0.7),
			p("Crate", 6, 1, 0, 0.6),
			p("Barrel", 4, 3),
			p("Barrel", 5, 3, 0, 0.7),
			p("Dumpster", 6, 3),
			p("Barrel", 4, 4, 0, 0.5),
			p("Cone", 3, 0),
			p("Cone", 3, 2),
			p("Cone", 3, 4),
		}),
		-- fileira de vagas nos pátios grandes: postes nas pontas, carros lado a lado
		kit(
			"CarRow",
			"Asphalt",
			{ Industrial = 0.002, Airport = 0.002, Harbor = 0.0015, Parking = 0.02 },
			{
				14,
				6,
			},
			40,
			nil,
			{
				p("Lamp", 0, 0),
				p("Car", 1, 0),
				p("Car", 4, 0, 0, 0.8),
				p("Car", 7, 0, 0, 0.8),
				p("Car", 10, 0, 0, 0.8),
				p("Lamp", 13, 0),
				p("Bin", 0, 5),
				p("ShoppingCart", 13, 5, 0, 0.5),
			}
		),
	}
	for _, k in extra do
		table.insert(list, k)
	end
	return table.freeze(list)
end

-- parquinho completo: escorregador, gangorra, brinquedão (balanços), bancos com lixeira, mesa e postes
local function playground(districts: Mix, decor: string)
	return kit("Playground", "Lot", districts, { 10, 9 }, 80, 3, {
		p(decor, 0, 0),
		p("Lamp", 9, 0),
		p("Slide", 1, 2),
		p("Seesaw", 4, 5),
		p("Bench", 8, 1, 90),
		p("Bin", 8, 3),
		p("Bench", 8, 5, 90, 0.8),
		p("Playground", 1, 6),
		p("PicnicTable", 7, 7, 0, 0.8),
		p("Lamp", 0, 8),
	})
end

-- cantinho de praça: árvore com canteiro, banco, lixeira e poste
local function plazaRest(tree: string, bed: string)
	return kit("PlazaRest", "Plaza", { Park = 0.08, Downtown = 0.08, Garden = 0.1, Market = 0.08 }, { 7, 6 }, 24, nil, {
		p(tree, 0, 2),
		p("Bench", 1, 0),
		p("Bin", 3, 0),
		p("Lamp", 6, 0),
		p(bed, 6, 2, 90),
		p("FlowerPot", 6, 5),
	})
end

-- pracinha no miolo dos quarteirões (fundo dos lotes que ficava vazio)
local function courtyard(tree: string, plant: string, bed: string)
	return kit(
		"Courtyard",
		"Lot",
		{ Downtown = 0.003, Apartments = 0.002, Commercial = 0.0015, Suburb = 0.0015, Park = 0.002 },
		{ 9, 7 },
		40,
		nil,
		{
			p(tree, 0, 0),
			p("PicnicTable", 6, 0),
			p("Grill", 8, 0, 0, 0.7),
			p(plant, 6, 3),
			p(bed, 0, 4),
			p("Bench", 2, 5),
			p("Bin", 4, 5),
			p("FlowerPot", 5, 6, 0, 0.8),
			p("Lamp", 8, 6),
		}
	)
end

local GARDEN_KITS = cityKits({
	playground({ Park = 0.05, Garden = 0.05, Suburb = 0.01, Apartments = 0.006, Downtown = 0.006 }, "Flowers"),
	plazaRest("Tree", "Flowers"),
	courtyard("Tree", "Bush", "Flowers"),
})

local GARDEN_PLANNER = table.freeze({
	Catalog = ModelCatalog,
	BlockReach = 8, -- prédio no miolo só até 24 studs da calçada; mais fundo vira quintal
	FrontClear = 1, -- sem árvore na faixa da fachada
	Groups = group(0.035, 2, 4, 3), -- quintais e bairros
	DistrictGroups = table.freeze({
		Garden = group(0.18, 3, 6, 3), -- 1ª etapa: jardim (canteiros, mesas, bancos) em ilhas
		Market = group(0.06, 2, 4, 3),
		Park = group(0.09, 3, 6, 4),
		Stadium = group(0.03, 2, 4, 4), -- árvores e arbustos no gramado em volta do estádio
		Downtown = group(0.04, 1, 3, 2), -- fontes, coretos e parquinhos nos miolos entre as torres
		-- pátios (asfalto): contêineres e caminhões nas docas da usina e dos galpões; poucos no aeroporto
		Industrial = group(0.02, 1, 3, 3),
		Harbor = group(0.006, 1, 2, 3),
		Airport = group(0.008, 1, 2, 3),
	}),
	DrivewayCar = 0.45,
	Houses = table.freeze({
		Bungalow = true,
		House = true,
		Cottage = true,
		BigHouse = true,
		Townhouse = true,
		Villa = true,
		BeachHouse = true,
		SnowCabin = true,
	}),
	EntrancePots = 0.3,
	Storefronts = table.freeze({
		Shop = true,
		ShopBakery = true,
		ShopFlowers = true,
		Cafe = true,
		CafeFlowers = true,
		CafeGrocery = true,
		CornerStore = true,
		Supermarket = true,
		Bank = true,
		SurfShop = true,
		Hotel = true,
	}),
	Sidewalk = table.freeze({
		Bin = 2,
		Hydrant = 1.5,
		Mailbox = 1,
		BusStop = 0.6,
		StopSign = 0.6,
		WarningSign = 0.6,
		SpeedSign = 0.6,
	}),
	SidewalkChance = 0.09,
	Beach = table.freeze({
		Anchor = table.freeze({ Umbrella = 1 }),
		Companions = table.freeze({ Towel = 2, Umbrella = 1, Palm = 0.4 }),
		NearWater = 8, -- células (24 studs) da água
		Group = group(0.03, 1, 3, 3),
	}),
	Runway = table.freeze({ Plane = 1 }),
	RunwayChance = 0.05,
	Apron = table.freeze({ Plane = 1 }),
	ApronChance = 0.0015,
	Wild = group(0.04, 2, 5, 3), -- bosque na margem antes do mar (mata fechada é natural)
	-- densidade com função (mais coisa para destruir sem perder a cara de cidade)
	Yard = table.freeze({
		Mailbox = 0.7,
		Fence = 0.58,
		BackGap = 3, -- cerca a 9 studs do fundo da casa
		Plant = 0.85,
		Plants = table.freeze({ Bush = 2, WideBush = 1, Hedge = 2, Flowers = 1 }),
	}),
	CurbCars = table.freeze({ Chance = 0.6, Spacing = 19, MinRoad = 6 }),
	ParkingChance = 0.9, -- estacionamento lotado
	PlazaChance = 0.2, -- praça com bancos, vasos e carrinhos (cada um longe do outro igual)
	Backs = GARDEN_BACKS,
	Kits = GARDEN_KITS,
	-- mais postos na vila; mercados e prédios médios (classe 4) no anel do meio
	Boost = table.freeze({
		Commercial = table.freeze({ GasStation = 1.6, Supermarket = 2.4 }),
		Apartments = table.freeze({ Apartment = 6, ApartmentTall = 3 }),
		Downtown = table.freeze({ Tower = 3, OfficeTower = 4, GlassTower = 4 }), -- classe 6 em mais quarteirões
	}),
})

local function fill(
	nature: Mix,
	yard: Mix,
	small: Mix,
	market: Mix,
	extra: { [string]: Spec },
	beach: Mix,
	planner: any?
): Fill
	local districts = common(nature, yard, small, market)
	for name, s in extra do
		districts[name] = s
	end
	-- pesos extras de construção por bairro só nesta cidade (ex.: mais postos na vila)
	if planner and planner.Boost then
		for name, weights in planner.Boost do
			local base = districts[name]
			if base then
				local buildings = table.clone(base.Buildings)
				for model, weight in weights do
					buildings[model] = weight
				end
				local boosted = table.clone(base)
				boosted.Buildings = buildings
				districts[name] = table.freeze(boosted)
			end
		end
	end
	return table.freeze({
		Planner = planner,
		Districts = table.freeze(districts),
		Sidewalk = { Bin = 2, Hydrant = 1.5, FlowerPot = 2, Bench = 1.5, Mailbox = 1, BusStop = 0.5, Cone = 0.4 },
		Parking = { Car = 6, Bus = 0.6, Truck = 1 },
		Beach = beach,
		Plaza = { Bench = 3, FlowerPot = 3, FoodCart = 1.5, Lamp = 1, IceCreamStand = 0.6 },
		Boats = { Boat = 4, Yacht = 1.5 },
		BoatChance = 0.004,
		Wild = nature, -- árvores e moitas da margem antes do mar (destrutíveis)
	})
end

return table.freeze({
	Garden = fill(
		GARDEN_NATURE,
		{ Tree = 1, Oak = 1, BentTree = 1, Pine = 1, Bush = 2, WideBush = 1, Flowers = 1, Hedge = 3 },
		{ Flowers = 1, Hedge = 3, Bush = 2, WideBush = 1, PicnicTable = 2, Bench = 2, FlowerPot = 2, Mushroom = 1.5 },
		{ FoodCart = 3, IceCreamStand = 2, BusStop = 1, Car = 2, Tree = 1, Oak = 1, BentTree = 1, Pine = 1 },
		{},
		{
			Umbrella = 2,
			Towel = 3,
			Palm = 1,
		},
		GARDEN_PLANNER
	),
})

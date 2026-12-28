--!strict
-- GERADO por assets/perto/montar.py (não editar à mão).
-- Modelos de perto otimizados: a malha sem Role tem as cores fixas na textura paleta.png; as com Role usam a cor da
-- paleta do mapa. Tamanho e centro no espaço do modelo (frente -Z). As malhas ficam em ReplicatedStorage.CityNear.

export type Piece = { Role: string?, Mesh: string, Size: { number }, Center: { number } }

local C: { [string]: { Piece } } = {
	Apartment = {
		{ Mesh = "N_Apartment_Base", Size = { 19, 40.95, 18.1 }, Center = { 0, 20.475, -0.55 } },
		{ Role = "Glass", Mesh = "N_Apartment_Glass", Size = { 13.396, 28.66, 15.06 }, Center = { 0, 19.65, -0 } },
	},
	ApartmentTall = {
		{ Mesh = "N_ApartmentTall_Base", Size = { 19.6, 46.4, 16.3 }, Center = { 0, 23.2, -0.35 } },
		{ Role = "Leaves", Mesh = "N_ApartmentTall_Leaves", Size = { 14.65, 0.82, 0.95 }, Center = { 0, 2.05, -7.5 } },
	},
	BallFountain = {
		{ Mesh = "N_BallFountain_Base", Size = { 14, 6.611, 14 }, Center = { 0, 3.304, -0 } },
	},
	Bank = {
		{ Mesh = "N_Bank_Base", Size = { 20, 15.408, 16 }, Center = { 0, 7.704, -0 } },
	},
	Barrel = {
		{ Mesh = "N_Barrel_Base", Size = { 2, 2.997, 1.985 }, Center = { 0, 1.498, -0 } },
	},
	Barrier = {
		{ Mesh = "N_Barrier_Base", Size = { 3.952, 2.567, 1.36 }, Center = { 0.001, 1.289, -0 } },
	},
	Bench = {
		{ Mesh = "N_Bench_Base", Size = { 4.96, 3.431, 1.848 }, Center = { 0, 1.734, -0.001 } },
	},
	BentTree = {
		{ Mesh = "N_BentTree_Base", Size = { 12.7, 17.6, 7.107 }, Center = { 0.35, 8.8, -0.226 } },
	},
	Bicycle = {
		{ Mesh = "N_Bicycle_Base", Size = { 4.4, 2.432, 0.88 }, Center = { 0, 1.216, -0 } },
	},
	BigHouse = {
		{ Mesh = "N_BigHouse_Base", Size = { 19.2, 12.8, 10.932 }, Center = { 0, 6.4, -0.266 } },
		{ Role = "Glass", Mesh = "N_BigHouse_Glass", Size = { 14.62, 5.91, 0.92 }, Center = { 0.05, 5.275, -4.13 } },
		{ Role = "Leaves", Mesh = "N_BigHouse_Leaves", Size = { 15.284, 0.533, 0.763 }, Center = { 0, 1.748, -4.35 } },
		{ Role = "Light", Mesh = "N_BigHouse_Light", Size = { 4.982, 5.045, 0.232 }, Center = { 0, 5.363, -4.73 } },
	},
	BikeRack = {
		{ Mesh = "N_BikeRack_Base", Size = { 4.4, 2.432, 1.53 }, Center = { 0, 1.216, -0.575 } },
	},
	Bin = {
		{ Mesh = "N_Bin_Base", Size = { 2.074, 2.515, 2.074 }, Center = { -0.001, 1.258, -0.001 } },
	},
	Bungalow = {
		{ Mesh = "N_Bungalow_Base", Size = { 12.742, 11.511, 12.332 }, Center = { 0, 5.755, -0.416 } },
		{
			Role = "Leaves",
			Mesh = "N_Bungalow_Leaves",
			Size = { 13.106, 3.201, 5.277 },
			Center = { 0.069, 1.599, -1.282 },
		},
	},
	Buoy = {
		{ Mesh = "N_Buoy_Base", Size = { 1.386, 2.992, 0.604 }, Center = { 0, 1.495, -0.148 } },
	},
	Bus = {
		{ Mesh = "N_Bus_Base", Size = { 7.6, 6, 20.2 }, Center = { 0, 3, -0 } },
		{ Role = "Bus", Mesh = "N_Bus_Bus", Size = { 6, 4.4, 20 }, Center = { 0, 3.2, -0 } },
		{ Role = "Glass", Mesh = "N_Bus_Glass", Size = { 6.8, 2.4, 18.4 }, Center = { 0, 3.6, -1.2 } },
		{ Role = "Light", Mesh = "N_Bus_Light", Size = { 5.2, 0.6, 0.3 }, Center = { 0, 1.7, -10.15 } },
	},
	Bush = {
		{ Mesh = "N_Bush_Base", Size = { 6.001, 4.1, 5.604 }, Center = { 0, 2.05, 0.002 } },
	},
	Cafe = {
		{ Mesh = "N_Cafe_Base", Size = { 12.65, 14.466, 11.553 }, Center = { 0, 7.233, -0.497 } },
		{ Role = "Leaves", Mesh = "N_Cafe_Leaves", Size = { 3.3, 0.529, 0.99 }, Center = { 3.52, 1.1, -5.225 } },
		{ Role = "Light", Mesh = "N_Cafe_Light", Size = { 9.482, 2.223, 0.715 }, Center = { -0.726, 4.355, -4.78 } },
	},
	CafeFlowers = {
		{ Mesh = "N_CafeFlowers_Base", Size = { 13.09, 12.539, 11.554 }, Center = { 0, 6.269, -0.442 } },
		{
			Role = "Glass",
			Mesh = "N_CafeFlowers_Glass",
			Size = { 1.408, 1.386, 0.11 },
			Center = { -3.025, 3.718, -4.565 },
		},
		{
			Role = "Leaves",
			Mesh = "N_CafeFlowers_Leaves",
			Size = { 11.623, 0.308, 0.965 },
			Center = { -0.219, 0.935, -5.363 },
		},
		{
			Role = "Light",
			Mesh = "N_CafeFlowers_Light",
			Size = { 0.44, 0.55, 0.44 },
			Center = { -5.06, 5.335, -5.005 },
		},
	},
	CafeGrocery = {
		{ Mesh = "N_CafeGrocery_Base", Size = { 14.74, 11.495, 11.334 }, Center = { 0, 5.748, -0.387 } },
		{
			Role = "Glass",
			Mesh = "N_CafeGrocery_Glass",
			Size = { 10.807, 2.64, 0.264 },
			Center = { 0.316, 3.905, -4.488 },
		},
		{
			Role = "Leaves",
			Mesh = "N_CafeGrocery_Leaves",
			Size = { 5.456, 0.56, 0.99 },
			Center = { 2.53, 1.045, -5.225 },
		},
		{ Role = "Light", Mesh = "N_CafeGrocery_Light", Size = { 0.44, 0.55, 0.44 }, Center = { -6.16, 4.73, -5.005 } },
	},
	Car = {
		{ Mesh = "N_Car_Base", Size = { 6.9, 4.6, 11 }, Center = { 0, 2.3, -0.1 } },
		{ Role = "Body", Mesh = "N_Car_Body", Size = { 6.2, 4.9, 10 }, Center = { 0, 3.15, -0 } },
		-- vidro 0,03 para cima e para a frente (era 3.7 e 1): o para-brisa caía no mesmo plano da lataria e piscava
		{ Role = "Glass", Mesh = "N_Car_Glass", Size = { 4, 1.8, 5 }, Center = { 0, 3.73, 0.97 } },
		{ Role = "Light", Mesh = "N_Car_Light", Size = { 4.1, 0.8, 0.2 }, Center = { 0, 1.65, -5.1 } },
	},
	CargoShip = {
		{ Mesh = "N_CargoShip_Base", Size = { 24, 40.4, 78 }, Center = { 0, 20.2, -3 } },
	},
	Church = {
		{ Mesh = "N_Church_Base", Size = { 11.73, 20.934, 18.63 }, Center = { 0, 10.504, -0.115 } },
		{ Role = "Glass", Mesh = "N_Church_Glass", Size = { 10.442, 12.88, 17.859 }, Center = { 0, 9.602, -0.144 } },
	},
	ClockTower = {
		{ Mesh = "N_ClockTower_Base", Size = { 20, 68.64, 20 }, Center = { 0, 34.32, -0 } },
	},
	Clothesline = {
		{ Mesh = "N_Clothesline_Base", Size = { 6.781, 3.983, 0.4 }, Center = { 0, 2, -0 } },
	},
	Cone = {
		{ Mesh = "N_Cone_Base", Size = { 1.583, 2.812, 1.584 }, Center = { 0, 1.414, -0 } },
	},
	ContainerStack = {
		{ Mesh = "N_ContainerStack_Base", Size = { 6.24, 6.188, 7.98 }, Center = { 0, 3.106, 0.01 } },
	},
	ControlTower = {
		{ Mesh = "N_ControlTower_Base", Size = { 12.942, 23.2, 12.942 }, Center = { 0, 11.6, -0 } },
		{
			Role = "Light",
			Mesh = "N_ControlTower_Light",
			Size = { 8.93, 19.97, 9.405 },
			Center = { 0, 13.845, -0.237 },
		},
		{
			Role = "TowerGlass",
			Mesh = "N_ControlTower_TowerGlass",
			Size = { 12.2, 3.3, 12.2 },
			Center = { 0, 14.4, -0 },
		},
	},
	ConventionCenter = {
		{ Mesh = "N_ConventionCenter_Base", Size = { 84, 25, 44.77 }, Center = { 0, 12.5, -0.315 } },
	},
	ConventionCenterSlim = {
		{ Mesh = "N_ConventionCenterSlim_Base", Size = { 65.52, 25, 34.32 }, Center = { 0, 12.5, -0 } },
		{
			Role = "Glass",
			Mesh = "N_ConventionCenterSlim_Glass",
			Size = { 57.72, 12, 0.468 },
			Center = { 0, 8, -17.394 },
		},
		{ Role = "Sign", Mesh = "N_ConventionCenterSlim_Sign", Size = { 46.8, 2, 0.624 }, Center = { 0, 15, -17.394 } },
	},
	CoolingTower = {
		{ Mesh = "N_CoolingTower_Base", Size = { 20, 25, 20 }, Center = { 0, 12.5, -0 } },
	},
	CornerStore = {
		{ Mesh = "N_CornerStore_Base", Size = { 12.187, 9.382, 11.074 }, Center = { 0, 4.709, -0.045 } },
		{ Role = "Glass", Mesh = "N_CornerStore_Glass", Size = { 11.38, 3.79, 5.561 }, Center = { 0, 4.16, -1.31 } },
		{
			Role = "Leaves",
			Mesh = "N_CornerStore_Leaves",
			Size = { 11.319, 1.251, 1.571 },
			Center = { -0.025, 0.624, -4.705 },
		},
		{ Role = "Light", Mesh = "N_CornerStore_Light", Size = { 8.668, 0.67, 0.232 }, Center = { 0, 5.75, -4.23 } },
	},
	Cottage = {
		{ Mesh = "N_Cottage_Base", Size = { 12.242, 14.679, 10.45 }, Center = { 0, 7.354, -0.075 } },
		{
			Role = "Leaves",
			Mesh = "N_Cottage_Leaves",
			Size = { 12.169, 2.901, 5.377 },
			Center = { 0.112, 1.449, -1.732 },
		},
		{ Role = "Light", Mesh = "N_Cottage_Light", Size = { 0.352, 0.52, 0.332 }, Center = { 0, 4.98, -4.35 } },
	},
	Crane = {
		{ Mesh = "N_Crane_Base", Size = { 14.4, 28.7, 30.35 }, Center = { 0, 14.35, -9.875 } },
	},
	Crate = {
		{ Mesh = "N_Crate_Base", Size = { 2.905, 2.836, 2.202 }, Center = { 0.028, 1.418, 0.099 } },
	},
	CruiseShip = {
		{ Mesh = "N_CruiseShip_Base", Size = { 28.84, 40.6, 94 }, Center = { 0, 20.3, -7 } },
	},
	Doghouse = {
		{ Mesh = "N_Doghouse_Base", Size = { 5.087, 4.9, 5.662 }, Center = { 0, 2.45, -0.629 } },
		{ Role = "Leaves", Mesh = "N_Doghouse_Leaves", Size = { 5.92, 1.15, 2.91 }, Center = { 0, 0.575, -0.475 } },
	},
	Dumpster = {
		{ Mesh = "N_Dumpster_Base", Size = { 5.57, 3.561, 3.2 }, Center = { 0, 1.78, -0 } },
	},
	FactoryHall = {
		{ Mesh = "N_FactoryHall_Base", Size = { 29.24, 26, 19.94 }, Center = { 1.68, 13, -0.03 } },
		{ Role = "Glass", Mesh = "N_FactoryHall_Glass", Size = { 24.9, 2.4, 18.9 }, Center = { 0, 4.55, -0 } },
	},
	Fence = {
		{ Mesh = "N_Fence_Base", Size = { 8.98, 3.62, 1.38 }, Center = { 0, 1.81, -0 } },
	},
	FireStation = {
		{ Mesh = "N_FireStation_Base", Size = { 21, 17.2, 15 }, Center = { 0, 8.6, -0 } },
		{ Role = "Door", Mesh = "N_FireStation_Door", Size = { 2, 3.4, 0.4 }, Center = { 7.8, 1.7, -7.2 } },
		{ Role = "Window", Mesh = "N_FireStation_Window", Size = { 20.6, 12.2, 14.6 }, Center = { 0, 9.7, -0 } },
	},
	Flag = {
		{ Mesh = "N_Flag_Base", Size = { 4.967, 11.981, 0.78 }, Center = { -0.209, 5.99, -0 } },
	},
	FlatRock = {
		{ Mesh = "N_FlatRock_Base", Size = { 8.38, 2.526, 4.556 }, Center = { -0.204, 1.263, -0.129 } },
	},
	FlowerPot = {
		{ Mesh = "N_FlowerPot_Base", Size = { 2.1, 3.901, 2.1 }, Center = { 0, 1.95, -0 } },
	},
	Flowers = {
		{ Mesh = "N_Flowers_Base", Size = { 3.425, 2.05, 2.792 }, Center = { 0.038, 1.025, 0.054 } },
	},
	FoodCart = {
		{ Mesh = "N_FoodCart_Base", Size = { 6.259, 6.99, 3.677 }, Center = { -0.059, 3.495, 0.094 } },
		{
			Role = "Awning",
			Mesh = "N_FoodCart_Awning",
			Size = { 5.312, 2.174, 3.677 },
			Center = { 0.533, 5.904, 0.094 },
		},
	},
	Fountain = {
		{ Mesh = "N_Fountain_Base", Size = { 14, 9.803, 14 }, Center = { 0, 4.9, -0 } },
	},
	GasStation = {
		{ Mesh = "N_GasStation_Base", Size = { 23, 12.731, 16.8 }, Center = { 0, 6.366, -0 } },
		{ Role = "Glass", Mesh = "N_GasStation_Glass", Size = { 13.598, 3.61, 0.46 }, Center = { 1.363, 2.925, 0.57 } },
		{ Role = "Light", Mesh = "N_GasStation_Light", Size = { 22, 4.957, 15.6 }, Center = { 0, 5.738, -0 } },
		{ Role = "Window", Mesh = "N_GasStation_Window", Size = { 14.05, 4.06, 13.08 }, Center = { 1.475, 2.87, 1.2 } },
	},
	Gate = {
		{ Mesh = "N_Gate_Base", Size = { 8.98, 3.62, 1.38 }, Center = { 0, 1.81, -0 } },
	},
	GateArm = {
		{ Mesh = "N_GateArm_Base", Size = { 11.96, 3.507, 1.2 }, Center = { -0.02, 1.754, -0 } },
	},
	GatePillar = {
		{ Mesh = "N_GatePillar_Base", Size = { 4.954, 11.323, 4.953 }, Center = { -0, 5.68, -0 } },
	},
	Gazebo = {
		{ Mesh = "N_Gazebo_Base", Size = { 9, 7.599, 9 }, Center = { 0, 3.8, -0 } },
	},
	GlassTower = {
		{ Mesh = "N_GlassTower_Base", Size = { 21.6, 76.467, 21.2 }, Center = { 0, 38.234, -0.1 } },
		{ Role = "Leaves", Mesh = "N_GlassTower_Leaves", Size = { 16.75, 0.95, 0.95 }, Center = { 0, 2.175, -9.6 } },
	},
	GrandSpire = {
		{ Mesh = "N_GrandSpire_Base", Size = { 60, 356.6, 60.4 }, Center = { 0, 178.3, -0.2 } },
	},
	Grill = {
		{ Mesh = "N_Grill_Base", Size = { 2.272, 3.256, 1.914 }, Center = { 0, 1.628, -0.005 } },
	},
	GuardBooth = {
		{ Mesh = "N_GuardBooth_Base", Size = { 5.99, 5.777, 5.98 }, Center = { 0, 2.902, -0 } },
	},
	Hangar = {
		{ Mesh = "N_Hangar_Base", Size = { 26.6, 12.698, 22.479 }, Center = { 0, 6.37, -0.261 } },
		{ Role = "Light", Mesh = "N_Hangar_Light", Size = { 25.8, 4.956, 15.9 }, Center = { 0, 4.528, -2.05 } },
		{ Role = "Window", Mesh = "N_Hangar_Window", Size = { 22.6, 8.05, 16.17 }, Center = { 0, 8.005, 1.785 } },
	},
	Hedge = {
		{ Mesh = "N_Hedge_Base", Size = { 4, 3.9, 2.74 }, Center = { 0, 1.95, -0.122 } },
	},
	Hospital = {
		{ Mesh = "N_Hospital_Base", Size = { 26, 36, 20 }, Center = { 0, 18, -0 } },
	},
	Hotel = {
		{ Mesh = "N_Hotel_Base", Size = { 29.08, 51.5, 15.263 }, Center = { 0, 25.75, -0 } },
		{ Role = "Leaves", Mesh = "N_Hotel_Leaves", Size = { 23.6, 1.8, 1.4 }, Center = { 0, 2.9, -6.1 } },
		{ Role = "Light", Mesh = "N_Hotel_Light", Size = { 12.2, 2, 0.45 }, Center = { 0, 4.2, -5.125 } },
	},
	House = {
		{ Mesh = "N_House_Base", Size = { 11.942, 14.669, 10.52 }, Center = { 0, 7.353, 0.09 } },
		{
			Role = "Leaves",
			Mesh = "N_House_Leaves",
			Size = { 12.331, 7.919, 2.733 },
			Center = { -0.006, 3.958, -3.593 },
		},
	},
	IceCreamStand = {
		{ Mesh = "N_IceCreamStand_Base", Size = { 4.95, 6.782, 3 }, Center = { 0, 3.391, -0 } },
		{
			Role = "Awning",
			Mesh = "N_IceCreamStand_Awning",
			Size = { 4.942, 1.863, 2.504 },
			Center = { 0, 5.851, -0.077 },
		},
	},
	Lamp = {
		{ Mesh = "N_Lamp_Base", Size = { 1.409, 7.95, 3.51 }, Center = { -0.002, 3.975, -0.303 } },
		{ Role = "Light", Mesh = "N_Lamp_Light", Size = { 0.753, 0.2, 1.194 }, Center = { 0, 7.34, -1.389 } },
	},
	Mailbox = {
		{ Mesh = "N_Mailbox_Base", Size = { 1.356, 3.196, 1.898 }, Center = { 0.036, 1.598, -0.051 } },
	},
	MegaStadium = {
		{ Mesh = "N_MegaStadium_Base", Size = { 144, 58, 124 }, Center = { 0, 29, -0 } },
	},
	MegaTower = {
		{ Mesh = "N_MegaTower_Base", Size = { 66, 270.4, 66.4 }, Center = { 0, 135.2, -0.2 } },
	},
	Museum = {
		{ Mesh = "N_Museum_Base", Size = { 37.5, 18.226, 33.39 }, Center = { 0, 10.913, -0.495 } },
		{ Role = "Accent", Mesh = "N_Museum_Accent", Size = { 7.5, 1.35, 5.4 }, Center = { 0, 20.7, -0 } },
		{ Role = "Light", Mesh = "N_Museum_Light", Size = { 2.7, 2.7, 2.7 }, Center = { 0, 22.725, -0 } },
		{ Role = "Stone", Mesh = "N_Museum_Stone", Size = { 45, 16.725, 39.9 }, Center = { 0, 8.362, -1.65 } },
		{ Role = "Window", Mesh = "N_Museum_Window", Size = { 30.64, 5.4, 21.525 }, Center = { 0, 7.2, 0.75 } },
	},
	Mushroom = {
		{ Mesh = "N_Mushroom_Base", Size = { 4.2, 3.9, 3.494 }, Center = { 0.5, 1.95, 0.153 } },
	},
	NuclearPlant = {
		{ Mesh = "N_NuclearPlant_Base", Size = { 76, 46.8, 62.4 }, Center = { 0, 23.4, -2.8 } },
	},
	Oak = {
		{ Mesh = "N_Oak_Base", Size = { 14, 12.2, 7.614 }, Center = { 0, 6.1, -0.093 } },
	},
	Office = {
		{ Mesh = "N_Office_Base", Size = { 17.652, 27.772, 14.024 }, Center = { 0, 13.886, -0.481 } },
		{ Role = "Glass", Mesh = "N_Office_Glass", Size = { 16.399, 20.999, 11.799 }, Center = { 0, 12.477, -0 } },
	},
	OfficeTower = {
		{ Mesh = "N_OfficeTower_Base", Size = { 19.64, 84.174, 20.72 }, Center = { 0, 42.087, -0.54 } },
		{ Role = "Light", Mesh = "N_OfficeTower_Light", Size = { 3.84, 0.15, 0.535 }, Center = { 0, 4.755, -10.06 } },
	},
	OilTank = {
		{ Mesh = "N_OilTank_Base", Size = { 20.065, 16.499, 18.947 }, Center = { 0.528, 8.249, -0 } },
	},
	Pallet = {
		{ Mesh = "N_Pallet_Base", Size = { 3.96, 1.712, 2.9 }, Center = { 0, 0.856, -0 } },
	},
	PatioSet = {
		{ Mesh = "N_PatioSet_Base", Size = { 5.786, 5.252, 3.998 }, Center = { 0, 2.626, -0 } },
	},
	PicnicTable = {
		{ Mesh = "N_PicnicTable_Base", Size = { 4.6, 2.05, 4.2 }, Center = { 0, 1.025, -0 } },
	},
	Pine = {
		{ Mesh = "N_Pine_Base", Size = { 6, 17.3, 6.12 }, Center = { 0, 8.65, 0.06 } },
	},
	Plane = {
		{ Mesh = "N_Plane_Base", Size = { 27.4, 6.744, 29.257 }, Center = { 0, 3.383, -0.047 } },
		{ Role = "Accent", Mesh = "N_Plane_Accent", Size = { 28.528, 11.566, 19.165 }, Center = { 0, 6.122, 4.923 } },
	},
	Playground = {
		{ Mesh = "N_Playground_Base", Size = { 10, 5.889, 7.005 }, Center = { 0, 2.944, 0.003 } },
	},
	PowerBox = {
		{ Mesh = "N_PowerBox_Base", Size = { 1.98, 2.809, 1.238 }, Center = { 0, 1.404, -0.024 } },
	},
	PowerPylon = {
		{ Mesh = "N_PowerPylon_Base", Size = { 15, 30.8, 10 }, Center = { 0, 15.4, -0 } },
	},
	RedTower = {
		{ Mesh = "N_RedTower_Base", Size = { 17.4, 62.129, 17.9 }, Center = { 0, 31.064, -0.45 } },
		{ Role = "Glass", Mesh = "N_RedTower_Glass", Size = { 15.12, 52.6, 8.68 }, Center = { 0, 30.1, -3.22 } },
		{ Role = "Leaves", Mesh = "N_RedTower_Leaves", Size = { 15, 1, 1.1 }, Center = { 0, 3.2, -8.2 } },
	},
	Rock = {
		{ Mesh = "N_Rock_Base", Size = { 8.277, 4.452, 4.784 }, Center = { -0.051, 2.226, -0.014 } },
	},
	School = {
		{ Mesh = "N_School_Base", Size = { 30.1, 15.179, 13.279 }, Center = { 1.55, 7.59, -0.14 } },
	},
	Seesaw = {
		{ Mesh = "N_Seesaw_Base", Size = { 6.992, 2.391, 1.4 }, Center = { 0.001, 1.196, -0 } },
	},
	Shop = {
		{ Mesh = "N_Shop_Base", Size = { 17.42, 13.585, 13.395 }, Center = { 0, 6.792, -0.458 } },
		{ Role = "Glass", Mesh = "N_Shop_Glass", Size = { 12.772, 3.12, 0.312 }, Center = { 0.373, 4.615, -5.304 } },
		{ Role = "Leaves", Mesh = "N_Shop_Leaves", Size = { 6.448, 0.662, 1.17 }, Center = { 2.99, 1.235, -6.175 } },
		{ Role = "Light", Mesh = "N_Shop_Light", Size = { 0.496, 0.65, 0.496 }, Center = { -7.28, 5.59, -5.915 } },
	},
	ShopBakery = {
		{ Mesh = "N_ShopBakery_Base", Size = { 14.95, 17.095, 13.655 }, Center = { 0, 8.547, -0.588 } },
		{ Role = "Leaves", Mesh = "N_ShopBakery_Leaves", Size = { 3.9, 0.625, 1.17 }, Center = { 4.16, 1.3, -6.175 } },
		{
			Role = "Light",
			Mesh = "N_ShopBakery_Light",
			Size = { 11.206, 2.631, 0.845 },
			Center = { -0.858, 5.145, -5.649 },
		},
	},
	ShopFlowers = {
		{ Mesh = "N_ShopFlowers_Base", Size = { 15.47, 14.818, 13.655 }, Center = { 0, 7.409, -0.523 } },
		{
			Role = "Glass",
			Mesh = "N_ShopFlowers_Glass",
			Size = { 1.671, 1.647, 0.13 },
			Center = { -3.576, 4.394, -5.395 },
		},
		{
			Role = "Leaves",
			Mesh = "N_ShopFlowers_Leaves",
			Size = { 13.736, 0.364, 1.14 },
			Center = { -0.259, 1.105, -6.338 },
		},
		{
			Role = "Light",
			Mesh = "N_ShopFlowers_Light",
			Size = { 0.496, 0.65, 0.496 },
			Center = { -5.98, 6.305, -5.915 },
		},
	},
	ShoppingCart = {
		{ Mesh = "N_ShoppingCart_Base", Size = { 2.242, 2.6, 2.916 }, Center = { 0, 1.3, -0.021 } },
	},
	ShoppingMall = {
		{ Mesh = "N_ShoppingMall_Base", Size = { 64.8, 21, 43.379 }, Center = { 0, 10.5, -1.31 } },
	},
	Shrub = {
		{ Mesh = "N_Shrub_Base", Size = { 3.4, 2.3, 3.06 }, Center = { 0, 1.15, 0.03 } },
	},
	Skyscraper = {
		{ Mesh = "N_Skyscraper_Base", Size = { 34.4, 191.925, 36.2 }, Center = { 0, 95.962, -0.9 } },
		{ Role = "Light", Mesh = "N_Skyscraper_Light", Size = { 6.4, 0.15, 0.8 }, Center = { 0, 7.875, -17.6 } },
	},
	Slide = {
		{ Mesh = "N_Slide_Base", Size = { 2.98, 6.1, 8.75 }, Center = { 0, 3.05, 0 } },
	},
	SoccerField = {
		{ Mesh = "N_SoccerField_Base", Size = { 30, 3, 46 }, Center = { 0, 1.5, -0 } },
	},
	SpaceCenter = {
		{ Mesh = "N_SpaceCenter_Base", Size = { 99.4, 67.4, 63.28 }, Center = { 3.7, 33.7, -0.24 } },
	},
	SpeedSign = {
		{ Mesh = "N_SpeedSign_Base", Size = { 2.36, 4.829, 1.26 }, Center = { 0, 2.414, 0.14 } },
	},
	SpireTower = {
		{ Mesh = "N_SpireTower_Base", Size = { 28.8, 208, 28.8 }, Center = { 0, 104, -0 } },
		{ Role = "Light", Mesh = "N_SpireTower_Light", Size = { 27.6, 178.4, 27.6 }, Center = { 0, 90.8, -0 } },
	},
	Stadium = {
		{ Mesh = "N_Stadium_Base", Size = { 107, 42.426, 79.6 }, Center = { 0, 21.212, -2.3 } },
		{ Role = "Leaves", Mesh = "N_Stadium_Leaves", Size = { 60, 4.2, 59.2 }, Center = { 0, 2.1, -9.8 } },
		{ Role = "Light", Mesh = "N_Stadium_Light", Size = { 92.722, 35.787, 69.122 }, Center = { 0, 23.494, -1.989 } },
	},
	StadiumFence = {
		{ Mesh = "N_StadiumFence_Base", Size = { 8.92, 5.968, 1.73 }, Center = { -0.015, 2.984, -0 } },
	},
	StadiumFencePost = {
		{ Mesh = "N_StadiumFencePost_Base", Size = { 0.496, 3.031, 0.496 }, Center = { 0, 1.515, -0 } },
	},
	StopSign = {
		{ Mesh = "N_StopSign_Base", Size = { 2.217, 4.758, 1.26 }, Center = { 0, 2.379, 0.14 } },
	},
	SuperSkyscraper = {
		{ Mesh = "N_SuperSkyscraper_Base", Size = { 46, 155.4, 46.4 }, Center = { 0, 77.7, -0.2 } },
	},
	Supermarket = {
		{ Mesh = "N_Supermarket_Base", Size = { 33, 12.3, 23.25 }, Center = { 0, 6.15, -0.225 } },
		{
			Role = "Leaves",
			Mesh = "N_Supermarket_Leaves",
			Size = { 28.335, 1.45, 2.032 },
			Center = { 0, 1.675, -10.601 },
		},
	},
	SuspensionBridge = {
		{ Mesh = "N_SuspensionBridge_Base", Size = { 26.4, 54.3, 160 }, Center = { 0, 27.15, -0 } },
	},
	TVTower = {
		{ Mesh = "N_TVTower_Base", Size = { 14, 99, 14 }, Center = { 0, 49.5, -0 } },
	},
	TallRock = {
		{ Mesh = "N_TallRock_Base", Size = { 7.844, 6.471, 3.974 }, Center = { 0.186, 3.236, -0.039 } },
	},
	Terminal = {
		{ Mesh = "N_Terminal_Base", Size = { 41, 15.8, 17 }, Center = { 0, 7.9, -0 } },
	},
	Tower = {
		{ Mesh = "N_Tower_Base", Size = { 25.663, 100.6, 26.34 }, Center = { 0, 50.3, -0.33 } },
		{ Role = "Leaves", Mesh = "N_Tower_Leaves", Size = { 23.8, 1.85, 24.475 }, Center = { 0, 2.125, -0.338 } },
	},
	Townhouse = {
		{ Mesh = "N_Townhouse_Base", Size = { 19.2, 11.988, 11.012 }, Center = { 0, 6.006, -0.499 } },
		{ Role = "Glass", Mesh = "N_Townhouse_Glass", Size = { 14.445, 4.79, 0.27 }, Center = { 0.503, 4.69, -4.405 } },
		{
			Role = "Leaves",
			Mesh = "N_Townhouse_Leaves",
			Size = { 18.886, 1.02, 2.186 },
			Center = { -0.002, 1.76, -3.005 },
		},
		{ Role = "Light", Mesh = "N_Townhouse_Light", Size = { 12.11, 0.205, 0.458 }, Center = { -1.1, 4.1, -4.589 } },
	},
	Tree = {
		{ Mesh = "N_Tree_Base", Size = { 13.4, 16.7, 7.14 }, Center = { 0.2, 8.35, 0.07 } },
	},
	Truck = {
		{ Mesh = "N_Truck_Base", Size = { 5.9, 6.7, 14.1 }, Center = { 0, 3.35, 0.05 } },
		{ Role = "Glass", Mesh = "N_Truck_Glass", Size = { 4.9, 1.6, 2.95 }, Center = { 0, 4.6, -5.125 } },
		{ Role = "Light", Mesh = "N_Truck_Light", Size = { 4, 0.45, 0.1 }, Center = { 0, 3.15, -6.9 } },
	},
	TwinTowers = {
		{ Mesh = "N_TwinTowers_Base", Size = { 34, 118.8, 16 }, Center = { 0, 59.4, -0 } },
	},
	Villa = {
		{ Mesh = "N_Villa_Base", Size = { 14.55, 12.586, 10.706 }, Center = { 0.075, 6.293, -0.197 } },
		{ Role = "Glass", Mesh = "N_Villa_Glass", Size = { 11.196, 5.41, 0.47 }, Center = { 0.002, 5.075, -4.205 } },
		{ Role = "Leaves", Mesh = "N_Villa_Leaves", Size = { 4.44, 1.251, 1 }, Center = { 0, 1.439, -4.9 } },
		{ Role = "Light", Mesh = "N_Villa_Light", Size = { 4.132, 3.38, 0.249 }, Center = { 0, 5.97, -4.588 } },
	},
	Warehouse = {
		{ Mesh = "N_Warehouse_Base", Size = { 32.3, 18.1, 23.6 }, Center = { 0, 9.05, -0 } },
	},
	WarningSign = {
		{ Mesh = "N_WarningSign_Base", Size = { 2.544, 4.922, 1.26 }, Center = { 0, 2.461, 0.14 } },
	},
	WaterTower = {
		{ Mesh = "N_WaterTower_Base", Size = { 15, 39.407, 15 }, Center = { 0, 19.704, -0 } },
	},
	WideBush = {
		{ Mesh = "N_WideBush_Base", Size = { 9, 4.3, 5.704 }, Center = { 0, 2.15, -0.048 } },
	},
}

return table.freeze(C)

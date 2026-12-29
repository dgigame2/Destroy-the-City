--!strict
-- GERADO por assets/blender/ObjectFx/jogo/gerar.py (não editar à mão): bonecos dos Objetos feitos no Blender.
-- Medidas em unidades do Blender (Unit = maior lado); frente = +X. Pivot = junta em relação à peça de cima.
export type Part = { Name: string, Mesh: string, Parent: string?, Pivot: Vector3, Offset: Vector3, Size: Vector3 }
export type Rig = { Unit: number, Half: number, Tip: Vector3?, Tinted: boolean?, Parts: { Part } }
-- stylua: ignore
local rigs: { [string]: Rig } = {
	Excavator = { Unit = 14, Half = 4.714, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Excavator_corpo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(-1.841, -3.253, 0), Size = Vector3.new(10.318, 2.92, 7.436) },
		{ Name = "giro", Mesh = "M_DX_Excavator_giro", Parent = "corpo", Pivot = Vector3.new(-1.829, -1.948, 0.003), Offset = Vector3.new(-1.555, 2.211, 0.184), Size = Vector3.new(6.684, 4.846, 4.906) },
		{ Name = "lanca", Mesh = "M_DX_Excavator_lanca", Parent = "giro", Pivot = Vector3.new(0.722, 0.962, -0.722), Offset = Vector3.new(3.305, 2.676, -0.218), Size = Vector3.new(7.236, 6.048, 1.663) },
		{ Name = "braco", Mesh = "M_DX_Excavator_braco", Parent = "lanca", Pivot = Vector3.new(2.646, 5.291, 0), Offset = Vector3.new(1.216, -1.662, -0.257), Size = Vector3.new(5.868, 4.013, 1.218) },
		{ Name = "pa", Mesh = "M_DX_Excavator_pa", Parent = "braco", Pivot = Vector3.new(3.848, -2.886, 0), Offset = Vector3.new(0.509, -0.826, -0.015), Size = Vector3.new(2.208, 2.07, 2.122) },
	} },
	ATM = { Unit = 6.5, Half = 3.25, Parts = {
		{ Name = "corpo", Mesh = "M_DX_ATM_corpo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0, 0, 0), Size = Vector3.new(5.074, 6.5, 3.573) },
	} },
	BankVault = { Unit = 7.5, Half = 3.23, Parts = {
		{ Name = "corpo", Mesh = "M_DX_BankVault_corpo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(-0.529, 0, 0), Size = Vector3.new(6.442, 6.461, 5.207) },
		{ Name = "porta", Mesh = "M_DX_BankVault_porta", Parent = "corpo", Pivot = Vector3.new(2.962, 0.28, 1.947), Offset = Vector3.new(-0.091, -0.031, -1.93), Size = Vector3.new(1.215, 4.654, 4.563) },
		{ Name = "volante", Mesh = "M_DX_BankVault_volante", Parent = "porta", Pivot = Vector3.new(0.448, 0, -1.942), Offset = Vector3.new(0.112, -0.054, 0.011), Size = Vector3.new(0.456, 2.503, 2.503) },
	} },
	Crane = { Unit = 24, Half = 11.348, Tip = Vector3.new(9.92, -1.995, 0), Parts = {
		{ Name = "corpo", Mesh = "M_DX_Crane_corpo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0, 0, 0), Size = Vector3.new(24, 22.695, 11.387) },
	} },
	CargoShip = { Unit = 27, Half = 6.992, Parts = {
		{ Name = "corpo", Mesh = "M_DX_CargoShip_corpo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0, 0, 0), Size = Vector3.new(27, 13.985, 8.308) },
	} },
	Submarine = { Unit = 13, Half = 3.104, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Submarine_corpo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0.378, 0, 0), Size = Vector3.new(12.243, 6.207, 5.404) },
		{ Name = "helice", Mesh = "M_DX_Submarine_helice", Parent = "corpo", Pivot = Vector3.new(-6.118, -1.526, 0.005), Offset = Vector3.new(-0.097, -0.024, -0.243), Size = Vector3.new(0.571, 2.212, 1.954) },
	} },
	Train = { Unit = 22, Half = 4.291, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Train_corpo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0, 0, 0), Size = Vector3.new(22, 8.582, 7.216) },
	} },
	Skyscraper = { Unit = 40, Half = 20, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Skyscraper_corpo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0, 0, 0), Size = Vector3.new(7.17, 40, 7.546) },
	} },
	Helicopter = { Unit = 14, Half = 3.034, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Helicopter_corpo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(-0.583, -0.1, 0), Size = Vector3.new(12.833, 5.87, 4.093) },
		{ Name = "rotor", Mesh = "M_DX_Helicopter_rotor", Parent = "corpo", Pivot = Vector3.new(1.325, 2.835, 0), Offset = Vector3.new(0.02, 0, 0), Size = Vector3.new(11.308, 0.399, 11.308) },
		{ Name = "cauda", Mesh = "M_DX_Helicopter_cauda", Parent = "corpo", Pivot = Vector3.new(-6.343, 1.51, -0.947), Offset = Vector3.new(0.193, -0.05, 0.059), Size = Vector3.new(1.549, 1.767, 0.259) },
	} },
	Jet = { Unit = 13, Half = 2.376, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Jet_corpo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0, 0, 0), Size = Vector3.new(13, 4.752, 11.535) },
	} },
	Rocket = { Unit = 15, Half = 7.5, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Rocket_corpo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0, 0, 0), Size = Vector3.new(8.941, 15, 8.941) },
	} },
	Satellite = { Unit = 17, Half = 3.061, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Satellite_corpo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0, 0, 0), Size = Vector3.new(5.896, 6.123, 17) },
	} },
	Meteor = { Unit = 13, Half = 6.315, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Meteor_corpo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0, 0, 0), Size = Vector3.new(13, 12.63, 11.789) },
	} },
	MiniBlackHole = { Unit = 11, Half = 3.056, Parts = {
		{ Name = "corpo", Mesh = "M_DX_MiniBlackHole_corpo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0, 0, 0), Size = Vector3.new(11, 6.111, 11) },
	} },
	Cow = { Unit = 10, Half = 3.625, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Cow_corpo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0, 0, 0), Size = Vector3.new(10, 7.25, 7.384) },
	} },
	BabyDragon = { Unit = 12.231, Half = 4.989, Parts = {
		{ Name = "corpo", Mesh = "M_DX_BabyDragon_corpo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0, 0, 0), Size = Vector3.new(12.231, 9.978, 10.689) },
	} },
	Torpedo = { Unit = 1, Half = 0, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Torpedo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(2.05, 0, 0), Size = Vector3.new(4.9, 1.711, 1.711) },
	} },
	Foguetinho = { Unit = 1, Half = 0, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Foguetinho", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(1.175, 0.245, 0), Size = Vector3.new(2.85, 1.61, 1.859) },
	} },
	Carga = { Unit = 1, Half = 0, Tinted = true, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Carga", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0, 0, 0), Size = Vector3.new(5.4, 2.7, 2.68) },
	} },
	Onda = { Unit = 1, Half = 0, Tinted = true, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Onda", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0, 0.11, 0), Size = Vector3.new(2, 0.22, 2) },
	} },
	Alvo = { Unit = 1, Half = 0, Tinted = true, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Alvo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0, 0.005, 0), Size = Vector3.new(2, 0.03, 2) },
	} },
	Racha = { Unit = 1, Half = 0, Tinted = true, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Racha", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0.029, 0.005, -0.059), Size = Vector3.new(1.873, 0.01, 1.732) },
	} },
	Disco1 = { Unit = 1, Half = 0, Tinted = true, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Disco1", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(-0.012, 0.01, 0.026), Size = Vector3.new(1.206, 0.02, 1.191) },
	} },
	Disco2 = { Unit = 1, Half = 0, Tinted = true, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Disco2", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(-0.008, 0.01, 0.018), Size = Vector3.new(1.495, 0.02, 1.486) },
	} },
	Disco3 = { Unit = 1, Half = 0, Tinted = true, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Disco3", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(-0.013, 0.01, 0.03), Size = Vector3.new(1.865, 0.02, 1.848) },
	} },
	Shark = { Unit = 15, Half = 4.387, Parts = {
		{ Name = "corpo", Mesh = "M_DX_Shark_corpo", Pivot = Vector3.new(0, 0, 0), Offset = Vector3.new(0, 0, 0), Size = Vector3.new(15, 8.774, 8.787) },
	} },
}
return table.freeze(rigs)

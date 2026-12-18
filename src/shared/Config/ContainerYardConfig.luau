--!strict
-- Pátio de contêineres no lugar do desenho de alguns galpões e tanques de óleo (18/12). Só visual (cliente):
-- sorteio, células ocupadas, vida, XP e pontos continuam os do modelo original. Quem decide é um hash da
-- posição + Seed (Logic/ContainerYard), separado do RNG do layout.
-- Só Warehouse e OilTank existem em Industrial, Refinery, Port e Harbor; por isso o filtro é pelo nome do modelo.

return table.freeze({
	Seed = 1812,
	-- chance de cada modelo virar pátio
	Chance = table.freeze({ OilTank = 0.55, Warehouse = 0.45 }),
	-- contêiner (mesmas medidas do ContainerStack): largura, altura, comprimento (studs)
	Size = table.freeze({ 2.9, 2.8, 7.6 }),
	Gap = 0.4, -- vão entre colunas vizinhas
	StacksPerBlock = 3, -- colunas lado a lado antes de um corredor
	Aisle = 2.6, -- corredor entre blocos de colunas
	RowAisle = 2.6, -- corredor entre fileiras (no sentido do comprimento)
	Margin = 0.5, -- folga até a borda da pegada
	MaxLevels = 3, -- altura máxima da pilha
	LevelWeights = table.freeze({ 2, 3, 2 }), -- chance de pilha com 1, 2 e 3 contêineres
	EmptyChance = 0.08, -- pilha que fica vazia (dá aparência de pátio usado)
	-- cores (papéis da paleta do mapa)
	RowMin = 4, -- galpões vizinhos a partir de quantos entram na regra (pontas pequenas, meio pátio)
	LinkDist = 45, -- galpões a até isto (centro a centro) de outro do grupo formam um grupo, sem exigir mesmo eixo
	-- detalhe do contêiner (igual ao ContainerStack): porta, barras brancas e costelas só nas laterais à mostra
	Detail = table.freeze({
		DoorThick = 0.3,
		BarWidth = 0.35,
		BarX = 0.55,
		RibDepth = 0.3,
		RibWidth = 0.6,
		RibZ = table.freeze({ -2.2, 0, 2.2 }),
	}),
	Roles = table.freeze({ "ToyBlue", "ToyRed", "ContainerYellow", "Cone", "TruckGreen", "ToyPurple" }),
})

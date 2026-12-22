--!strict
-- Megaconstruções (etapa 03 do pré-lançamento, 17/12): classes 8 a 14 do Garden Village. Modelos de blocos (sem malha
-- externa: o jogo nunca depende de um asset publicado para tê-los; mesh melhor entra depois pelo campo `Mesh`).
-- Mesmas regras dos outros modelos (Templates.spec): blocos alinhados que só se encostam, tudo ligado ao chão, nada
-- fora do footprint, frente para -Z. Tier 7 = o maior que as etapas do Garden Village aceitam.
-- Classe, HP e XP de cada um: MatchConfig.Resistance (Override + Scale). Lotes: CityPlans.GardenVillage.Sites.

type Voxel = any

local MegaBuildings: { [string]: (Voxel) -> any } = {}

-- Centro comercial: dois andares, claraboia no telhado, entradas recuadas com toldos de três cores.
function MegaBuildings.ShoppingMall(V)
	local box = V.box
	local boxes = {}
	V.add(
		boxes,
		-- térreo: duas alas e o miolo recuado (6 studs para dentro) com a vitrine
		box(24, 8, 40, -20, 0, 0, "WallWhite"),
		box(24, 8, 40, 20, 0, 0, "WallWhite"),
		box(16, 8, 34, 0, 0, 3, "Stone"),
		box(4.5, 5, 0.4, -4.75, 1, -14.2, "Window"),
		box(4.5, 5, 0.4, 4.75, 1, -14.2, "Window"),
		box(5, 5.8, 0.4, 0, 0, -14.2, "Door"),
		-- cinta entre os andares e o andar de cima (cobre o recuo)
		box(64, 0.6, 40, 0, 8, 0, "Trim"),
		box(64, 8, 40, 0, 8.6, 0, "WallWhite"),
		box(64.8, 0.6, 40.8, 0, 16.6, 0, "Trim"),
		-- claraboia
		box(32, 0.8, 18, 0, 17.2, 0, "Trim"),
		box(28, 3, 14, 0, 18, 0, "Glass"),
		-- toldos das três entradas
		box(18, 0.8, 3, -20, 6, -21.5, "ToyRed"),
		box(15, 0.8, 5, 0, 6, -16.5, "ToyBlue"),
		box(18, 0.8, 3, 20, 6, -21.5, "ToyYellow"),
		-- vitrines das alas
		box(14, 4, 0.4, -20, 1, -20.2, "Window"),
		box(14, 4, 0.4, 20, 1, -20.2, "Window"),
		-- letreiro
		box(24, 2, 0.8, 0, 14.4, -20.4, "Sign")
	)
	for _, x in { -24, -8, 8, 24 } do
		table.insert(boxes, box(6, 3.4, 0.4, x, 10.6, -20.2, "Window"))
	end
	return { Name = "ShoppingMall", Tier = 7, Boxes = boxes }
end

-- Pavilhão de convenções: três vãos com arcos brancos em degraus, frente envidraçada, pilares grossos.
function MegaBuildings.ConventionCenter(V)
	local box = V.box
	local boxes = { box(84, 2, 44, 0, 0, 0, "Concrete") }
	for _, x in { -39, -13, 13, 39 } do
		table.insert(boxes, box(4, 14, 44, x, 2, 0, "WallWhite"))
	end
	for _, c in { -26, 0, 26 } do
		V.add(
			boxes,
			box(22, 12, 0.6, c, 2, -22.3, "Glass"),
			box(26, 3, 44, c, 16, 0, "WallWhite"),
			box(18, 3, 44, c, 19, 0, "Trim"),
			box(10, 3, 44, c, 22, 0, "WallWhite"),
			box(8, 2, 0.8, c, 14, -22.3, "Sign")
		)
	end
	return { Name = "ConventionCenter", Tier = 7, Boxes = boxes }
end

-- Usina nuclear: duas torres de resfriamento (perfil em degraus), reator com cúpula, galpão das turbinas e tubulações.
-- Substitui o trio de CoolingTower do lote da usina: não se soma a ele.
function MegaBuildings.NuclearPlant(V)
	local box = V.box
	local boxes = {}
	local profile = { { 28, 6 }, { 26, 6 }, { 23, 6 }, { 21, 6 }, { 20, 6 }, { 20, 6 }, { 21, 5 }, { 22, 5 } }
	for _, x in { -24, 24 } do
		local top = V.stack(boxes, x, -8, 0, profile, { "Concrete" })
		table.insert(boxes, box(23, 0.8, 23, x, top, -8, "Trim"))
	end
	-- reator entre as torres: bloco, cúpula em degraus e chaminé de ventilação
	local rtop = V.stack(
		boxes,
		0,
		-8,
		0,
		{ { 20, 18, 22 }, { 17, 3 }, { 13, 3 }, { 8, 2.6 } },
		{ "WallWhite", "Stone" }
	)
	V.add(boxes, box(2.4, 8, 2.4, 0, rtop, -8, "Metal"), box(1, 1, 1, 0, rtop + 8, -8, "Light"))
	-- galpão das turbinas atrás, com claraboias
	V.add(boxes, box(72, 14, 20, 0, 0, 18, "Stone"), box(72.8, 0.8, 20.8, 0, 14, 18, "Trim"))
	for _, x in { -24, 0, 24 } do
		table.insert(boxes, box(10, 1.8, 6, x, 14.8, 18, "Glass"))
	end
	-- tubulações entre as torres e o galpão (altura 2 a 5) e entrada
	V.add(
		boxes,
		box(4, 3, 2, -24, 2, 7, "Metal"),
		box(4, 3, 2, 24, 2, 7, "Metal"),
		box(8, 6, 5, 0, 0, 5.5, "Stone"),
		box(8, 4, 0.4, 0, 8, -19.2, "Window")
	)
	-- cerca de contêineres de combustível na frente
	for i, x in { -12, -4, 4, 12 } do
		table.insert(boxes, box(5, 4, 8, x, 0, -30, if i % 2 == 0 then "Cone" else "ContainerYellow"))
	end
	return { Name = "NuclearPlant", Tier = 7, Boxes = boxes }
end

-- Navio de carga: casco azul-marinho, cabine branca na popa (+Z), pilhas de contêineres de cor. Proa para -Z.
function MegaBuildings.CargoShip(V)
	local box = V.box
	local boxes = {
		box(24, 10, 60, 0, 0, 6, "TowerNavy"),
		box(20, 10, 8, 0, 0, -28, "TowerNavy"),
		box(14, 10, 6, 0, 0, -35, "TowerNavy"),
		box(8, 10, 4, 0, 0, -40, "TowerNavy"),
		box(24.6, 0.8, 60, 0, 10, 6, "Trim"),
		-- cabine da popa: três andares e antena
		box(20, 9, 10, 0, 10.8, 30, "WallWhite"),
		box(20.6, 0.6, 10.6, 0, 19.8, 30, "Trim"),
		box(16, 7, 8, 0, 20.4, 30, "WallWhite"),
		box(15, 1.4, 0.4, 0, 22.5, 25.8, "Window"),
		box(18, 1.6, 0.4, 0, 14, 24.8, "Window"),
		box(2.4, 8, 2.4, 0, 27.4, 30, "Red"),
		box(1, 5, 1, 0, 35.4, 30, "Metal"),
	}
	local roles = { "ToyRed", "ToyBlue", "TruckGreen", "ToyYellow", "ToyPurple", "Cone" }
	local k = 0
	for row = 0, 5 do
		for col = -1, 1 do
			k += 1
			local z = -20 + row * 7.2
			local x = col * 7.4
			local high = (row * 3 + col + 5) % 3
			table.insert(boxes, box(7, 3.6, 7, x, 10.8, z, roles[(k - 1) % #roles + 1]))
			if high >= 1 then
				table.insert(boxes, box(7, 3.6, 7, x, 14.4, z, roles[k % #roles + 1]))
			end
			if high == 2 then
				table.insert(boxes, box(7, 3.6, 7, x, 18, z, roles[(k + 1) % #roles + 1]))
			end
		end
	end
	return { Name = "CargoShip", Tier = 7, Boxes = boxes }
end

-- Navio de cruzeiro: casco branco, três conveses escalonados, duas chaminés e janelas em faixas. Proa para -Z.
function MegaBuildings.CruiseShip(V)
	local box = V.box
	local boxes = {
		box(28, 6, 76, 0, 0, 2, "ToyBlueDark"),
		box(28, 6, 76, 0, 6, 2, "WallWhite"),
		box(22, 12, 10, 0, 0, -41, "ToyBlueDark"),
		box(14, 12, 8, 0, 0, -50, "WallWhite"),
		box(28.6, 0.6, 76, 0, 12, 2, "Trim"),
		-- janelas do casco e dos conveses
		box(0.4, 1.6, 60, -14.2, 8, 2, "Window"),
		box(0.4, 1.6, 60, 14.2, 8, 2, "Window"),
		box(24, 6, 56, 0, 12.6, 4, "WallWhite"),
		box(0.4, 2.2, 46, -12.2, 14.4, 4, "Window"),
		box(0.4, 2.2, 46, 12.2, 14.4, 4, "Window"),
		box(24.6, 0.6, 56.6, 0, 18.6, 4, "Trim"),
		box(19, 5.6, 40, 0, 19.2, 6, "WallWhite"),
		box(0.4, 2, 32, -9.7, 20.8, 6, "Window"),
		box(0.4, 2, 32, 9.7, 20.8, 6, "Window"),
		box(19.6, 0.6, 40.6, 0, 24.8, 6, "Trim"),
		box(14, 4.4, 24, 0, 25.4, 8, "WallWhite"),
		box(14.4, 1.4, 0.4, 0, 27, -4.2, "Window"),
		box(14.6, 0.6, 24.6, 0, 29.8, 8, "Trim"),
		-- piscina na proa do convés e duas chaminés
		box(10, 0.6, 8, 0, 19.2, -18, "Pool"),
	}
	for _, z in { 6, 16 } do
		V.add(boxes, box(5, 9, 6, 0, 30.4, z, "ToyRed"), box(5.4, 1.2, 6.4, 0, 39.4, z, "ToyDark"))
	end
	return { Name = "CruiseShip", Tier = 7, Boxes = boxes }
end

-- Ponte pênsil: duas torres vermelhas, cabos em degraus e suspensores. O piso é só uma faixa fina (0,3 studs, abaixo
-- do degrau do personagem): destruída a superestrutura, a travessia continua livre. Eixo do vão = Z.
function MegaBuildings.SuspensionBridge(V)
	local box = V.box
	local boxes = { box(14, 0.3, 144, 0, 0, 0, "Metal") }
	local towerZ, towerH, sag = 44, 52, 40
	for _, tz in { -towerZ, towerZ } do
		for _, x in { -11, 11 } do
			V.add(boxes, box(4.4, towerH + 0.3, 4.4, x, 0, tz, "Red"))
		end
		-- travessas entre as pernas
		for _, y in { 18, 36, towerH - 2.1 } do
			table.insert(boxes, box(17.6, 2.4, 3.2, 0, y, tz, "Red"))
		end
		table.insert(boxes, box(6, 2, 6, 0, towerH + 0.3, tz, "Light"))
	end
	-- cabos: de cada âncora (z = ±72, y 4) sobem até a torre; entre as torres fazem a curva
	local function cableY(z: number): number
		local a = math.abs(z)
		if a >= towerZ then
			-- vão lateral: reta da âncora (105, 4) até o topo da torre
			return 4 + (towerH - 4) * (72 - a) / (72 - towerZ)
		end
		return towerH - sag * (1 - (a / towerZ) ^ 2)
	end
	-- trechos de cabo: dos laterais (âncora -> torre) e do vão central, com o fim exato nas faces das pernas (±2,2)
	local legEdge = towerZ - 2.2
	local outer = towerZ + 2.2
	local sections = { { -72, -outer, 6 }, { -legEdge, legEdge, 22 }, { outer, 72, 6 } }
	for _, x in { -11, 11 } do
		for _, sec in sections do
			local step = (sec[2] - sec[1]) / sec[3]
			for i = 0, sec[3] - 1 do
				local z0 = sec[1] + i * step
				local y0, y1 = cableY(z0), cableY(z0 + step)
				local low = math.min(y0, y1)
				table.insert(boxes, box(1.4, math.abs(y1 - y0) + 1.4, step, x, low, z0 + step / 2, "Trim"))
				-- suspensor: do piso até a base do cabo (só no vão central)
				if sec[3] == 22 and low > 3 then
					table.insert(boxes, box(0.5, low - 0.3, 0.5, x, 0.3, z0 + step / 2, "Metal"))
				end
			end
		end
	end
	-- ancoragens dos cabos, ao lado do piso (a faixa central x -7..7 fica livre de ponta a ponta)
	for _, z in { -76, 76 } do
		for _, x in { -11, 11 } do
			table.insert(boxes, box(4, 6, 8, x, 0, z, "Concrete"))
		end
	end
	return { Name = "SuspensionBridge", Tier = 7, Boxes = boxes }
end

-- Super arranha-céu: base larga, três recuos, fachada azul e heliponto. Mais largo e mais azul que o Skyscraper.
function MegaBuildings.SuperSkyscraper(V)
	local box = V.box
	local boxes = { box(46, 6, 46, 0, 0, 0, "Stone") }
	local top = V.banded(boxes, 40, 40, 0, 0, 6, 8, 6, "TowerBlue", "Trim", 0.4)
	top = V.banded(boxes, 32, 32, 0, 0, top, 8, 6, "TowerGlass", "Trim", 0.4)
	top = V.banded(boxes, 24, 24, 0, 0, top, 6, 6, "TowerBlue", "Trim", 0.4)
	-- heliponto no topo: laje, "H" e luzes nos cantos
	V.add(
		boxes,
		box(26, 1.2, 26, 0, top, 0, "Trim"),
		box(1.6, 0.3, 9, -3, top + 1.2, 0, "Red"),
		box(1.6, 0.3, 9, 3, top + 1.2, 0, "Red"),
		box(4.4, 0.3, 1.6, 0, top + 1.2, 0, "Red")
	)
	for _, x in { -12, 12 } do
		for _, z in { -12, 12 } do
			table.insert(boxes, box(1, 3, 1, x, top + 1.2, z, "Light"))
		end
	end
	table.insert(boxes, box(10, 4, 0.4, 0, 0.5, -23.2, "Door"))
	return { Name = "SuperSkyscraper", Tier = 7, Boxes = boxes }
end

-- Mega estádio: anel de arquibancadas em quatro degraus, cobertura segmentada e quatro refletores (sobre os cantos).
function MegaBuildings.MegaStadium(V)
	local box = V.box
	local boxes = { box(60, 0.4, 36, 0, 0, 0, "Grass") }
	for i = 0, 3 do
		local hx, hz = 30 + 10 * i, 18 + 10 * i
		local h = 5 + 5 * i
		local role = if i % 2 == 0 then "ToyBlue" else "WallWhite"
		V.add(
			boxes,
			box(2 * (hx + 10), h, 10, 0, 0, -(hz + 5), role),
			box(2 * (hx + 10), h, 10, 0, 0, hz + 5, role),
			box(10, h, 2 * hz, -(hx + 5), 0, 0, role),
			box(10, h, 2 * hz, hx + 5, 0, 0, role)
		)
	end
	-- cobertura segmentada sobre o degrau de cima, em pilares de aço
	for _, s in { -1, 1 } do
		for _, x in { -60, -20, 20, 60 } do
			table.insert(boxes, box(2.4, 12, 2.4, x, 20, s * 53, "Steel"))
		end
		V.add(
			boxes,
			box(40, 1.6, 18, -40, 32, s * 53, "Trim"),
			box(40, 1.6, 18, 0, 32, s * 53, "ToyBlue"),
			box(40, 1.6, 18, 40, 32, s * 53, "Trim")
		)
	end
	for _, s in { -1, 1 } do
		for _, z in { -24, 24 } do
			table.insert(boxes, box(2.4, 12, 2.4, s * 65, 20, z, "Steel"))
		end
		V.add(boxes, box(14, 1.6, 32, s * 65, 32, -16, "Trim"), box(14, 1.6, 32, s * 65, 32, 16, "ToyBlue"))
	end
	-- quatro refletores nos cantos do anel
	for _, x in { -66, 66 } do
		for _, z in { -54, 54 } do
			V.add(boxes, box(2.4, 34, 2.4, x, 20, z, "Steel"), box(9, 4, 3, x, 54, z, "Light"))
		end
	end
	table.insert(boxes, box(14, 6, 0.4, 0, 0.5, -58.2, "Door"))
	return { Name = "MegaStadium", Tier = 7, Boxes = boxes }
end

-- Centro espacial: hangar de montagem, torre de serviço em treliça e foguete branco preso à plataforma.
function MegaBuildings.SpaceCenter(V)
	local box = V.box
	local boxes = {
		-- hangar (vão de portão azul na frente)
		box(46, 38, 62, 30, 0, 0, "WallWhite"),
		box(46.8, 1, 62.8, 30, 38, 0, "Trim"),
		box(20, 28, 0.6, 30, 0, -31.3, "ToyBlue"),
		box(46.4, 2, 0.6, 30, 30, -31.3, "ToyBlue"),
		-- plataforma de lançamento
		box(36, 6, 36, -28, 0, 0, "Concrete"),
	}
	-- foguete: corpo em degraus, ogiva e aletas
	local top = V.stack(
		boxes,
		-28,
		0,
		6,
		{ { 9, 12 }, { 9, 14 }, { 9, 14 }, { 8, 8 }, { 6.4, 4 }, { 4.4, 3 }, { 2.4, 2.4 } },
		{
			"WallWhite",
			"Trim",
			"WallWhite",
		}
	)
	table.insert(boxes, box(1, 4, 1, -28, top, 0, "Metal"))
	for _, dx in { -6.4, 6.4 } do
		table.insert(boxes, box(3.4, 6, 3.4, -28 + dx, 6, 0, "ToyRed"))
	end
	-- torre de serviço: quatro pernas, plataformas e braço até o foguete
	local prev = 6
	for _, y in { 14, 26, 38, 50, 58 } do
		for _, x in { -39, -45 } do
			for _, z in { -3, 3 } do
				table.insert(boxes, box(1.4, y - prev, 1.4, x, prev, z, "Steel"))
			end
		end
		if y < 58 then
			table.insert(boxes, box(7.4, 1, 8, -42, y, 0, "Metal"))
			table.insert(boxes, box(5.8, 0.8, 1.2, -35.4, y + 0.1, 0, "Metal"))
		end
		prev = y + 1
	end
	V.add(boxes, box(7.4, 1, 8, -42, 58, 0, "Metal"), box(3, 3, 3, -42, 59, 0, "Light"))
	return { Name = "SpaceCenter", Tier = 7, Boxes = boxes }
end

-- Mega torre: três volumes escalonados de vidro verde-azulado, com anéis luminosos discretos nos recuos.
function MegaBuildings.MegaTower(V)
	local box = V.box
	local boxes = { box(66, 6, 66, 0, 0, 0, "Stone") }
	local top = V.banded(boxes, 56, 56, 0, 0, 6, 5, 20, "OfficeGlass", "Trim", 0.5)
	table.insert(boxes, box(57.6, 1.2, 57.6, 0, top, 0, "Light"))
	top += 1.2
	top = V.banded(boxes, 44, 44, 0, 0, top, 4, 18, "OfficeGlass", "Trim", 0.5)
	table.insert(boxes, box(45.6, 1.2, 45.6, 0, top, 0, "Light"))
	top += 1.2
	top = V.banded(boxes, 32, 32, 0, 0, top, 3, 16, "OfficeGlassLight", "Trim", 0.5)
	table.insert(boxes, box(33.6, 1.2, 33.6, 0, top, 0, "Light"))
	top += 1.2
	V.add(boxes, box(14, 8, 14, 0, top, 0, "Metal"), box(2, 24, 2, 0, top + 8, 0, "Metal"))
	table.insert(boxes, box(1.4, 1.6, 1.4, 0, top + 32, 0, "Light"))
	table.insert(boxes, box(12, 5, 0.4, 0, 0.5, -33.2, "Door"))
	return { Name = "MegaTower", Tier = 7, Boxes = boxes }
end

-- Grand Spire: o marco mais alto do horizonte. Quatro apoios que se fecham para cima, corpo afunilado e um núcleo
-- âmbar que aparece entre os apoios.
function MegaBuildings.GrandSpire(V)
	local box = V.box
	local boxes = { box(60, 4, 60, 0, 0, 0, "Stone") }
	-- núcleo âmbar (central, do chão até a plataforma do corpo)
	local coreTop = 170
	table.insert(boxes, box(10, coreTop - 4, 10, 0, 4, 0, "ContainerYellow"))
	-- quatro apoios em degraus que se aproximam do centro (24 -> 6 do eixo), com travessas
	local y = 4
	local steps = { 26, 22, 18, 15, 12, 9 }
	local stepH = (coreTop - 4) / #steps
	for i, d in steps do
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				table.insert(
					boxes,
					box(6, stepH, 6, sx * d, y, sz * d, if i % 2 == 0 then "WallWhite" else "TowerNavy")
				)
			end
		end
		y += stepH
		-- anel de travessas (liga os apoios de uma lado a outro, sem tocar o núcleo)
		if i < #steps then
			local nd = steps[i + 1]
			local len = 2 * math.min(d, nd) - 6
			for _, s in { -1, 1 } do
				table.insert(boxes, box(len, 1.2, 1.2, 0, y - 1.2, s * math.min(d, nd), "Metal"))
				table.insert(boxes, box(1.2, 1.2, len, s * math.min(d, nd), y - 1.2, 0, "Metal"))
			end
		end
	end
	-- plataforma de observação e corpo afunilado até a antena
	V.add(boxes, box(32, 3, 32, 0, coreTop, 0, "Trim"), box(26, 4, 26, 0, coreTop + 3, 0, "Window"))
	local top = V.stack(
		boxes,
		0,
		0,
		coreTop + 7,
		{ { 20, 16 }, { 18, 16 }, { 16, 16 }, { 14, 16 }, { 12, 16 }, { 10, 16 }, { 8, 16 }, { 6, 16 } },
		{ "TowerNavy", "WallWhite" }
	)
	V.add(boxes, box(2, 50, 2, 0, top, 0, "Metal"), box(1.6, 1.6, 1.6, 0, top + 50, 0, "Light"))
	table.insert(boxes, box(10, 4, 0.4, 0, 0.5, -30.2, "Door"))
	return { Name = "GrandSpire", Tier = 7, Boxes = boxes }
end

return MegaBuildings

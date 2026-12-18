local StadiumGrounds = require("../src/shared/Logic/StadiumGrounds")
local Templates = require("../src/shared/Buildings/Templates")
local MapConfig = require("../src/shared/Config/MapConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local CityConfig = require("../src/shared/Config/CityConfig")
local DistrictConfig = require("../src/shared/Config/DistrictConfig")
local DifficultyConfig = require("../src/shared/Config/DifficultyConfig")
local CityGen = require("../src/shared/Logic/CityGen")
local Rng = require("../src/shared/Logic/Rng")

local CFG = CityConfig.StadiumGrounds

-- mesmas células que o CityGen usa (cellsFor)
local HOOKS = {
	Size = function(name: string, rotation: number): (number, number)
		local t = Templates[name]
		local w, d = t.Footprint[1], t.Footprint[2]
		if rotation % 180 ~= 0 then
			w, d = d, w
		end
		local gap = if t.Tier <= 1 then 0 else CityConfig.Gap
		return math.ceil((w + gap) / CityConfig.CellSize - 0.001), math.ceil((d + gap) / CityConfig.CellSize - 0.001)
	end,
}

-- Quadra sintética W x D: borda de rua, estacionamento nas fileiras 1..`parkZ`-1, resto do bairro Stadium.
local function grid(w: number, d: number, parkZ: number)
	local g = { Width = w, Depth = d, Kind = {}, District = {}, Edge = {}, Occupied = {} }
	for z = 0, d - 1 do
		for x = 0, w - 1 do
			local i = z * w + x + 1
			local border = x == 0 or z == 0 or x == w - 1 or z == d - 1
			g.Kind[i] = if border then "Road" elseif z < parkZ and z > 3 and x > 3 then "Asphalt" else "Lot"
			g.District[i] = if z < parkZ then "StadiumParking" else "Stadium"
			g.Edge[i], g.Occupied[i] = false, false
		end
	end
	return g
end

local function count(pieces, name: string): number
	local n = 0
	for _, p in pieces do
		if p.Template == name then
			n += 1
		end
	end
	return n
end

-- Calçada contínua: do meio do vão da frente, andando só por calçada (Walk) e asfalto por dentro da linha
-- da cerca, chega ao estádio e ao estacionamento; e nenhuma célula de gramado na faixa de dentro da cerca.
-- `fence` = retângulos das peças da cerca (a caixa delas é a borda da quadra).
local function checkWalks(t, g, fence: { { number } }, stadium: { number }, rotation: number)
	local bx0, bz0, bx1, bz1 = math.huge, math.huge, -1, -1
	for _, r in fence do
		bx0, bz0 = math.min(bx0, r[1]), math.min(bz0, r[2])
		bx1, bz1 = math.max(bx1, r[3] - 1), math.max(bz1, r[4] - 1)
	end
	local function inside(_, x: number, z: number): boolean
		return x >= bx0 and x <= bx1 and z >= bz0 and z <= bz1
	end
	local paved = { Walk = true, Asphalt = true }
	local cx = math.floor((stadium[1] + stadium[3]) / 2)
	local z = if rotation == 180 then bz1 else bz0
	local seen, queue = { [z * g.Width + cx + 1] = true }, { { cx, z } }
	local touchStadium, touchLot = false, false
	local head = 1
	while head <= #queue do
		local c = queue[head]
		head += 1
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local x, zz = c[1] + d[1], c[2] + d[2]
			local i = zz * g.Width + x + 1
			if x >= stadium[1] and x < stadium[3] and zz >= stadium[2] and zz < stadium[4] then
				touchStadium = true
			elseif inside(g, x, zz) and paved[g.Kind[i]] and not seen[i] then
				seen[i] = true
				touchLot = touchLot or g.Kind[i] == "Asphalt"
				table.insert(queue, { x, zz })
			end
		end
	end
	t.truthy(touchStadium, "calçada do vão não chega ao estádio")
	t.truthy(touchLot, "calçada do vão não chega ao estacionamento")
	for zz = 0, g.Depth - 1 do
		for x = 0, g.Width - 1 do
			local i = zz * g.Width + x + 1
			-- só calçada, grama e asfalto; grama nunca encosta no asfalto (emoldurada por calçada)
			t.truthy(not inside(g, x, zz) or g.Kind[i] ~= "Plaza", `praça solta em {x},{zz}`)
			if inside(g, x, zz) and g.Kind[i] == "Lot" then
				for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
					local j = (zz + d[2]) * g.Width + x + d[1] + 1
					t.truthy(g.Kind[j] ~= "Asphalt", `grama encostando no asfalto em {x},{zz}`)
				end
				for dz = -CFG.Walkway, CFG.Walkway do
					for dx = -CFG.Walkway, CFG.Walkway do
						t.truthy(inside(g, x + dx, zz + dz), `gramado na faixa da cerca em {x},{zz}`)
					end
				end
			end
		end
	end
end

return function(t)
	t.test("vagas: duas fileiras, corredor até a borda leste, giros opostos", function()
		local p = StadiumGrounds.parking({ 0, 0, 40, 20 }, CFG) :: any
		t.truthy(p ~= nil)
		t.equal(#p.Rows, 2)
		t.equal(p.Lane[3], 40)
		t.equal(p.Rows[1][4], p.Lane[2])
		t.equal(p.Rows[2][2], p.Lane[4])
		for _, stall in p.Stalls do
			t.equal(stall.Rect[3] - stall.Rect[1], CFG.StallWidth)
			t.truthy(stall.Rect[3] <= 40 - CFG.EntranceRoom)
		end
		t.equal(p.Stalls[1].Rotation, 180)
		t.equal(p.Stalls[#p.Stalls].Rotation, 0)
		t.equal(StadiumGrounds.parking({ 0, 0, 3, 3 }, CFG), nil)
	end)

	t.test("quadra sintética: calçadas, portão largo, cerca, 1 guarita e 1 cancela, plantas no gramado", function()
		local W = 70
		local g = grid(W, 90, 24)
		local stadium = { 25, 36, 45, 56 }
		for x = stadium[1], stadium[3] - 1 do
			for z = stadium[2], stadium[4] - 1 do
				g.Occupied[z * W + x + 1] = true
			end
		end
		local paved, grass = StadiumGrounds.paint(g, stadium, 180, CFG)
		for _, i in grass do
			g.Kind[i] = "Lot"
		end
		local hooks = table.clone(HOOKS) :: any
		hooks.Paved = {}
		for _, i in paved do
			hooks.Paved[i] = true
		end
		local pieces = StadiumGrounds.layout(g, stadium, 180, CFG, Rng.new(1), hooks)
		for _, i in paved do
			g.Kind[i] = "Walk"
		end
		local fence = {}
		for _, p in pieces do
			if p.Template == "StadiumFence" or p.Template == "StadiumFencePost" then
				table.insert(fence, p.Rect)
			end
		end
		checkWalks(t, g, fence, stadium, 180)
		t.equal(count(pieces, "GuardBooth"), 1)
		t.equal(count(pieces, "GateArm"), 1)
		t.equal(count(pieces, "GatePillar"), 2)
		t.equal(count(pieces, "BallFountain"), 1)
		t.equal(count(pieces, "Car"), CFG.Cars)
		t.truthy(count(pieces, "Pine") > 0 and count(pieces, "Bush") > 0)
		local owner = {}
		for _, p in pieces do
			for x = p.Rect[1], p.Rect[3] - 1 do
				for z = p.Rect[2], p.Rect[4] - 1 do
					local i = z * W + x + 1
					t.truthy(owner[i] == nil) -- nada encavalado
					t.truthy(StadiumGrounds.Block[g.District[i]] and g.Kind[i] ~= "Road")
					owner[i] = p.Template
				end
			end
			if p.Template == "Pine" or p.Template == "Flowers" or p.Template == "Bush" then
				t.equal(g.Kind[p.Rect[2] * W + p.Rect[1] + 1], "Lot") -- planta só no gramado
			end
		end
		-- borda oeste toda cercada; vão da frente aberto com FrontGap células, pilares nas pontas
		for z = 1, 88 do
			t.truthy(owner[z * W + 1 + 1] ~= nil)
		end
		local cx = (stadium[1] + stadium[3]) // 2
		local open = 0
		for x = 1, W - 2 do
			if owner[88 * W + x + 1] == nil then
				open += 1
			end
		end
		t.equal(open, CFG.FrontGap)
		t.equal(owner[88 * W + cx - CFG.FrontGap // 2 - 1 + 1], "GatePillar")
		t.equal(owner[88 * W + cx + CFG.FrontGap // 2 + 1], "GatePillar")
	end)

	t.test("cidade real em todas as escalas: quadra decorada, calçadas ligadas, sem prédio comum", function()
		local map = MapConfig[1]
		-- escala 1 não existe em jogo (a menor é a Normal, 1,414): com as megaconstruções da etapa 03 o Garden Village só é
		-- garantido nas escalas das dificuldades
		local scales = {}
		for _, difficulty in DifficultyConfig do
			table.insert(scales, difficulty.MapScale)
		end
		for _, k in scales do
			local layout = CityGen.generate(
				CityPlans[map.Id],
				DistrictConfig[map.Style],
				Templates,
				Rng.new(map.Seed),
				CityConfig,
				k
			)
			t.equal(#layout.Problems, 0)
			local g = layout.Grid
			local seen = {}
			local stadium, rotation
			local fence = {}
			for _, p in layout.Placements do
				local i = p.Cells[2] * g.Width + p.Cells[1] + 1
				if StadiumGrounds.Block[g.District[i]] then
					seen[p.Template] = (seen[p.Template] or 0) + 1
					t.truthy(Templates[p.Template].Tier <= 3 or p.Template == "Stadium")
					if p.Template == "StadiumFence" or p.Template == "StadiumFencePost" then
						table.insert(fence, p.Cells)
					end
					if p.Template == "Stadium" then
						stadium, rotation = p.Cells, p.Rotation
					end
				end
			end
			t.equal(seen.Stadium, 1)
			t.equal(seen.GuardBooth, 1)
			t.equal(seen.GateArm, 1)
			t.equal(seen.GatePillar, 2)
			t.truthy((seen.Flag or 0) >= 2)
			t.truthy((seen.Car or 0) >= 8 and (seen.Car or 0) <= CFG.Cars)
			t.truthy((seen.StadiumFence or 0) > 50)
			t.truthy((seen.Pine or 0) + (seen.Flowers or 0) + (seen.Bush or 0) > 0) -- na escala 1 cabe pouco
			checkWalks(t, g, fence, stadium, rotation)
		end
	end)
end

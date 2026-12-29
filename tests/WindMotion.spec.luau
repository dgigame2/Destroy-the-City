local motion = require("../src/shared/Logic/WindMotion")
return function(t)
	t.test("a fachada fica no lado voltado ao jogador, inclusive no centro", function()
		local box = { 4, -2, 8, 2 }
		local x, z = motion.face(box, 20, 7)
		t.equal(x, 8)
		t.equal(z, 1)
		x, z = motion.face(box, 6, 0)
		t.equal(x, 6)
		t.equal(z, -2)
	end)
	t.test("a preparação encurtada encontra o mesmo quadro de impacto", function()
		t.near(motion.frame(0, 0.72, 0.08), 0)
		t.near(motion.frame(0.08, 0.72, 0.08), 0.72 * 60)
		t.near(motion.frame(0.18, 0.72, 0.08), 0.82 * 60)
	end)
	t.test("a passada acerta os alvos do mais perto ao mais longe", function()
		local boxes = { [7] = { 40, 0, 44, 4 }, [3] = { 10, 0, 14, 4 }, [9] = { 20, 0, 24, 4 } }
		local ids = { 7, 3, 9 }
		local order = motion.nearestFirst(ids, 0, 0, function(id)
			return boxes[id]
		end)
		t.equal(table.concat(order, ","), "3,9,7")
		t.equal(table.concat(ids, ","), "7,3,9")
	end)

	t.test("as paradas são as mais altas e as outras vão com a mais perto", function()
		local boxes =
			{ [1] = { 0, 10, 4, 14 }, [2] = { 20, 10, 24, 14 }, [3] = { 40, 10, 44, 14 }, [4] = { 36, 10, 38, 14 } }
		local heights = { [1] = 30, [2] = 20, [3] = 40, [4] = 5 }
		local function box(id)
			return boxes[id]
		end
		local function height(id)
			return heights[id]
		end
		local stops = motion.stops({ 4, 3, 2, 1 }, 0, 0, box, height, 3)
		t.equal(#stops, 3)
		t.equal(`{stops[1].Id},{stops[2].Id},{stops[3].Id}`, "1,2,3")
		t.equal(table.concat(stops[3].With, ","), "3,4")
		t.equal(#motion.stops({ 1, 2, 3, 4 }, 0, 0, box, height), 4)
		t.equal(#motion.stops({}, 0, 0, box, height, 3), 0)
	end)

	t.test("em fila, as paradas seguem o caminho que cruza a frente", function()
		-- alvos ao norte do jogador, em linha leste-oeste
		local boxes = { [1] = { -2, 98, 2, 102 }, [2] = { 28, 98, 32, 102 }, [3] = { -32, 98, -28, 102 } }
		local function box(id)
			return boxes[id]
		end
		local function height()
			return 10
		end
		local stops = motion.stops({ 1, 2, 3 }, 0, 0, box, height, nil, math.rad(60))
		t.equal(stops[2].Id, 1)
		t.equal(stops[1].Id + stops[3].Id, 5)
		local x, z = motion.crossDir(0, 1, math.rad(60))
		t.equal(math.abs(x * x + z * z - 1) < 1e-9, true)
		t.equal(math.abs(z - 0.5) < 1e-9, true)
	end)
end

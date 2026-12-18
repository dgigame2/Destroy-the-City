local MapEdits = require("../src/shared/Logic/MapEdits")

local function city()
	return {
		{ Template = "House", X = 10, Y = 1, Z = 20, Rotation = 0, Variant = 1 },
		{ Template = "Shop", X = -5.04, Y = 1, Z = 7.96, Rotation = 90, Variant = 2 },
		{ Template = "House", X = 30, Y = 1, Z = 40, Rotation = 180, Variant = 3 },
	}
end

return function(t)
	t.test("lista vazia não muda nada", function()
		local list = city()
		local applied, missing = MapEdits.apply(list, {})
		t.equal(applied, 0)
		t.equal(missing, 0)
		t.equal(#list, 3)
	end)

	t.test("remove, move e gira pela chave Template + X + Z", function()
		local list = city()
		local applied, missing = MapEdits.apply(list, {
			{ Template = "House", X = 10, Z = 20, Remove = true },
			{ Template = "Shop", X = -5, Z = 8, NewX = 50, NewZ = 60, NewRotation = 270 },
		})
		t.equal(applied, 2)
		t.equal(missing, 0)
		t.equal(#list, 2)
		t.equal(list[1].Template, "Shop")
		t.equal(list[1].X, 50)
		t.equal(list[1].Z, 60)
		t.equal(list[1].Rotation, 270)
		t.equal(list[1].Y, 1) -- altura fica a original
		t.equal(list[2].X, 30) -- o resto fica igual
	end)

	t.test("só gira: X e Z ficam", function()
		local list = city()
		MapEdits.apply(list, { { Template = "House", X = 30, Z = 40, NewRotation = 90 } })
		t.equal(list[3].X, 30)
		t.equal(list[3].Rotation, 90)
	end)

	t.test("chave sem construção é ignorada e contada", function()
		local list = city()
		local applied, missing = MapEdits.apply(list, {
			{ Template = "House", X = 999, Z = 20, Remove = true },
			{ Template = "Shop", X = 10, Z = 20, Remove = true }, -- lugar certo, modelo errado
		})
		t.equal(applied, 0)
		t.equal(missing, 2)
		t.equal(#list, 3)
	end)

	t.test("source vira um módulo que devolve as mesmas edições", function()
		local edits = {
			{ Template = "Shop", X = -5.04, Z = 7.96, NewX = 12.25, NewZ = -3, NewRotation = 90 },
			{ Template = "House", X = 10, Z = 20, Remove = true },
		}
		local text = MapEdits.source(edits)
		t.truthy(
			string.find(text, 'Template = "Shop", X = -5, Z = 8, NewX = 12.25, NewZ = -3, NewRotation = 90', 1, true)
		)
		t.truthy(string.find(text, 'Template = "House", X = 10, Z = 20, Remove = true', 1, true))
		-- a chave gravada (arredondada) ainda acha a construção original
		local list = city()
		local applied = MapEdits.apply(list, {
			{ Template = "Shop", X = -5, Z = 8, Remove = true },
		})
		t.equal(applied, 1)
		t.truthy(string.find(MapEdits.source({}), "return table.freeze({})", 1, true))
	end)
end

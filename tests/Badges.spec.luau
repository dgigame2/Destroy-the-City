-- Badges: quem ganha, sem repetir, e a Config batendo com as formas do jogo.
local Badges = require("../src/shared/Logic/Badges")
local config = require("../src/shared/Config/BadgeConfig")
local Tornado = require("../src/shared/Config/TornadoConfig")

return function(t)
	t.test("BADGE: ganha ao chegar no mínimo, true conta como 1, sem ID ou já tida não entra", function()
		local list = {
			{ Key = "A", BadgeId = 1, Attribute = "Rebirths", Min = 1 },
			{ Key = "B", BadgeId = 2, Attribute = "Rebirths", Min = 5 },
			{ Key = "C", BadgeId = 3, Attribute = "First", Min = 1 },
			{ Key = "D", BadgeId = 0, Attribute = "Rebirths", Min = 1 },
			{ Key = "E", BadgeId = 5, Attribute = "Missing", Min = 1 },
		}
		local attributes: any = { Rebirths = 2, First = true }
		local function keys(done)
			local out = {}
			for _, badge in
				Badges.due(list, function(name)
					return attributes[name]
				end, done)
			do
				table.insert(out, badge.Key)
			end
			return table.concat(out, ",")
		end
		t.equal(keys({}), "A,C")
		t.equal(keys({ [1] = true }), "C")
		attributes.First = false
		attributes.Rebirths = 5
		t.equal(keys({}), "A,B")
	end)

	t.test("BADGE: a descrição cita a forma e o nível certos", function()
		for _, badge in config do
			t.truthy(#badge.Name <= 50 and badge.Description ~= "")
			if badge.Attribute == "FormBest" then
				local form = Tornado.Forms[badge.Min]
				t.truthy(string.find(badge.Description, `(Level {form.From})`, 1, true))
				t.truthy(string.find(badge.Name, form.Name, 1, true)) -- pega troca de ordem das formas
			end
		end
		t.equal(Tornado.Forms[14].Name, "Magma Titan")
		t.equal(#Tornado.Forms, 14)
	end)
end

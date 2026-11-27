-- XP dividido por quem ajudou a quebrar: cada um recebe a fração do dano que deu, e a soma é o XP inteiro.
local Assist = require("../src/shared/Logic/Assist")

return function(t)
	t.test("divide pelo dano: 300 + 100 = 75% e 25%", function()
		local shares = Assist.shares({ a = 300, b = 100 })
		t.near(shares.a, 0.75)
		t.near(shares.b, 0.25)
	end)

	t.test("quem quebrou sozinho fica com tudo", function()
		t.near(Assist.shares({ a = 42 }).a, 1)
	end)

	t.test("a soma das partes é sempre o XP inteiro (o XP não some nem duplica)", function()
		local total = 0
		for _, share in Assist.shares({ a = 1, b = 2, c = 3, d = 0.5 }) do
			total += share
		end
		t.near(total, 1)
	end)

	t.test("golpe junto que mata: quem bateu no mesmo tick fica com a sua parte", function()
		-- objeto com 10 de vida, a pede 30 e b pede 10 no mesmo tick: entram só 10, divididos 75% / 25%
		local credit = {}
		Assist.add(credit, { a = 30, b = 10 }, 10)
		t.near(credit.a, 7.5)
		t.near(credit.b, 2.5)
		local shares = Assist.shares(credit)
		t.near(shares.a, 0.75)
		t.near(shares.b, 0.25)
	end)

	t.test("crédito soma entre ticks e ignora dano que não entrou", function()
		local credit = { a = 5 }
		Assist.add(credit, { b = 20 }, 20)
		Assist.add(credit, { a = 3 }, 0)
		t.near(credit.a, 5)
		t.near(credit.b, 20)
	end)

	t.test("cura desfaz o crédito: A tira 80 de 100, cura 70, B tira 90 -> A fica com 10%", function()
		local credit = {}
		Assist.add(credit, { a = 80 }, 80) -- vida 20
		Assist.heal(credit, 70, 80) -- vida 90
		Assist.add(credit, { b = 90 }, 90) -- cai
		local shares = Assist.shares(credit)
		t.near(shares.a, 0.1)
		t.near(shares.b, 0.9)
		Assist.heal(credit, 5, 0) -- nada faltando: não muda
		Assist.heal(credit, 0, 10)
		t.near(credit.a, 10)
	end)

	t.test("dano zero, negativo ou inválido não recebe parte", function()
		local shares = Assist.shares({ a = 10, b = 0, c = -5 })
		t.near(shares.a, 1)
		t.equal(shares.b, nil)
		t.equal(shares.c, nil)
		t.equal(next(Assist.shares({})), nil)
		t.equal(next(Assist.shares({ a = math.huge })), nil)
	end)
end

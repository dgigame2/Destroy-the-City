-- Tela NEW LEVEL!: status que mudaram e lugar livre na tela.
local LevelUp = require("../src/shared/Logic/LevelUp")
local Tornado = require("../src/shared/Logic/Tornado")
local UiLayout = require("../src/shared/Logic/UiLayout")
local cfg = require("../src/shared/Config/TornadoConfig")
local elementFx = require("../src/shared/Config/ElementFxConfig")
local fxConfig = require("../src/shared/Config/LevelUpFxConfig")

return function(t)
	t.test("format: sem .0 sobrando, K e M", function()
		t.equal(LevelUp.format(6), "6")
		t.equal(LevelUp.format(7.6), "7.6")
		t.equal(LevelUp.format(150.4), "150")
		t.equal(LevelUp.format(1000), "1K")
		t.equal(LevelUp.format(1260), "1.3K")
		t.equal(LevelUp.format(3.4e6), "3.4M")
	end)

	t.test("rows: só DAMAGE e HP, do antes para o depois", function()
		local rows = LevelUp.rows(cfg, function(level)
			return 100 * level
		end, 3, 5, 0)
		t.equal(#rows, 2)
		t.equal(rows[1].Name, "DAMAGE")
		t.equal(rows[1].Text, `{LevelUp.format(Tornado.dps(cfg, 3, 0))} → {LevelUp.format(Tornado.dps(cfg, 5, 0))}`)
		t.equal(rows[2].Text, "300 → 500")
		-- vida que não muda fica de fora
		local flat = LevelUp.rows(cfg, function()
			return 50
		end, 3, 4, 0)
		t.equal(#flat, 1)
		t.equal(flat[1].Name, "DAMAGE")
	end)

	t.test("place: centralizado, a maior escala que não encosta em nada", function()
		local bounds = UiLayout.rect(0, 0, 800, 400)
		-- tudo livre: escala máxima, bem no meio
		local x, y, k = LevelUp.place(bounds, {}, 200, 100, 1, 0.3, 10)
		t.equal(k, 1)
		t.equal(x, 300)
		t.equal(y, 150)
		-- HUD em cima, analógico embaixo à esquerda e pulo à direita: encolhe/anda e não cruza nenhum
		local blocked = {
			UiLayout.rect(250, 0, 300, 80),
			UiLayout.rect(0, 180, 330, 220),
			UiLayout.rect(680, 290, 100, 100),
		}
		x, y, k = LevelUp.place(bounds, blocked, 400, 400, 1, 0.2, 10)
		local card = UiLayout.rect(x, y, 400 * k, 400 * k)
		for _, rect in blocked do
			t.equal(UiLayout.intersects(card, rect, 10), false)
		end
		t.near(card.X0 + card.X1, 800) -- continua no centro
		t.truthy(card.Y0 >= 10 and card.Y1 <= 390)
		t.truthy(k > 0.2)
		-- nada cabe: centro na escala mínima
		x, y, k = LevelUp.place(bounds, { bounds }, 200, 100, 1, 0.5, 10)
		t.equal(k, 0.5)
		t.equal(x, 350)
		t.equal(y, 175)
	end)

	t.test("maior forma: save velho = forma atual; lixo não vale; só sobe; limitada às formas", function()
		local top = cfg.Forms[#cfg.Forms].From
		t.equal(LevelUp.bestForm(cfg, nil, 1), 1)
		t.equal(LevelUp.bestForm(cfg, nil, top), #cfg.Forms) -- quem já jogou longe: nada é novo
		t.equal(LevelUp.bestForm(cfg, "x", 1), 1)
		t.equal(LevelUp.bestForm(cfg, 0 / 0, 1), 1)
		t.equal(LevelUp.bestForm(cfg, 3, 1), 3) -- depois do rebirth: nível 1, mas já viu a forma 3
		t.equal(LevelUp.bestForm(cfg, 999, 1), #cfg.Forms)
		t.equal(LevelUp.bestForm(cfg, 1, top), #cfg.Forms) -- nunca abaixo da forma atual
		t.equal(LevelUp.raise(cfg, 3, 1), 3)
		t.equal(LevelUp.raise(cfg, 1, top), #cfg.Forms)
	end)

	t.test("NEW LEVEL só na 1ª vez de cada forma, mesmo depois de rebirth", function()
		local seen = 1
		local shown = {}
		for _ = 1, 2 do -- 2 voltas (rebirth entre elas)
			for form = 2, #cfg.Forms do
				if LevelUp.isNew(seen, form) then
					seen = form
					table.insert(shown, form)
				end
			end
		end
		t.equal(#shown, #cfg.Forms - 1)
		t.equal(LevelUp.isNew(seen, 2), false)
	end)

	t.test("pulse: contrai, troca de nível sem salto, passa um pouco e termina em 1", function()
		local function at(age)
			return LevelUp.pulse(age, 0.45, 0.55, 0.7, 0.9, 2)
		end
		t.near(at(0), 1)
		t.near(at(0.45 - 1e-9), 0.7)
		t.near(at(0.45), 0.7 * 0.9) -- mesmo tamanho visto: a base ficou 1/0.9 maior
		t.near(at(1), 1)
		t.near(at(5), 1)
		local top = 0
		for i = 0, 100 do
			top = math.max(top, at(0.45 + 0.55 * i / 100))
		end
		t.truthy(top > 1.02 and top < 1.2)
	end)

	t.test("punch: zero nas pontas, 1 no ataque", function()
		t.equal(LevelUp.punch(0, 0.2), 0)
		t.near(LevelUp.punch(0.2, 0.2), 1)
		t.truthy(LevelUp.punch(0.6, 0.2) < 1)
		t.equal(LevelUp.punch(1, 0.2), 0)
	end)

	t.test("LevelUpFxConfig: toda forma tem visual próprio e a forma nova é mais forte", function()
		for _, form in cfg.Forms do
			local look = fxConfig.Forms[form.Name]
			t.truthy(look ~= nil, form.Name)
			t.truthy(elementFx.Textures[look.Texture] ~= nil, form.Name)
		end
		for _, key in { "Pull", "Burst", "Dust", "Waves", "Reach", "Zoom", "Shake" } do
			t.truthy(fxConfig.Form[key] > fxConfig.Level[key], key)
		end
	end)
end

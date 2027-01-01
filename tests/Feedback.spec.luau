-- Regra da skill goat: toda ação do jogador tem SOM + SHAKE + NÚMERO (Config/FeedbackConfig).
local FeedbackConfig = require("../src/shared/Config/FeedbackConfig")
local SfxConfig = require("../src/shared/Config/SfxConfig")
local WindConfig = require("../src/shared/Config/WindConfig")
local Shake = require("../src/shared/Logic/Shake")
local Wind = require("../src/shared/Logic/Wind")

-- ações do jogo que precisam de feedback (cada uma tem que existir no FeedbackConfig)
local ACTIONS = {
	"Click",
	"Reward",
	"Smash", -- tornado
	"Crash",
	"Hit",
	"Xp",
	"EvolveCharge",
	"Evolve",
	"Rebirth",
	"Hurt",
	"Kill",
	"SkillCast",
	"SkillBurst",
	"MagmaErupt",
	"BlackHoleBlast",
	"Thunder",
	"WindFx",
	"LevelUpSlam",
	"LevelUpRow",
	"Hover", -- UI
	"Open",
	"Close",
	"Equip",
	"Purchase", -- compra confirmada pelo servidor
}

-- sons de UI e a preparação do EVOLVE: sem tremida e sem número
local SOUND_ONLY =
	{ EvolveCharge = true, Click = true, Hover = true, Open = true, Close = true, Equip = true, Purchase = true }

return function(t)
	for _, name in ACTIONS do
		t.test(`feedback "{name}": tem som, shake e número`, function()
			local kind = FeedbackConfig.Kinds[name]
			t.truthy(kind ~= nil)
			t.truthy(type(kind.Sound.Id) == "string" and #kind.Sound.Id > 0)
			t.truthy(kind.Sound.Volume > 0 and kind.Sound.Volume <= 1)
			-- o clique não treme nada (girar a janela quebrava o recorte da rolagem)
			if not SOUND_ONLY[name] then
				t.truthy((kind.Shake.Camera or 0) > 0 or (kind.Shake.Ui or 0) > 0)
			end
			t.truthy(kind.Shake.Seconds > 0 and kind.Shake.Seconds <= 1)
			t.truthy(type(kind.Number.Format) == "string" and #kind.Number.Format > 0)
			-- número escondido só onde o usuário pediu (clique e prêmio)
			if kind.Number.Hidden then
				t.truthy(SOUND_ONLY[name] or name == "Reward")
			end
			-- o formato aceita um número inteiro
			t.truthy(type(string.format(kind.Number.Format, 12)) == "string")
		end)
	end

	t.test("destruição (Smash e Crash) tem variações com volume e corte válidos", function()
		for _, name in { "Smash", "Crash" } do
			local kind = FeedbackConfig.Kinds[name]
			local variants = kind.Variants :: { FeedbackConfig.Sound }
			t.truthy(#variants >= 3)
			for _, variant in variants do
				t.truthy(variant.Volume > 0 and variant.Volume <= 1)
				t.truthy((variant.Length :: number) > 0.2)
				t.truthy(variant.MinGap == kind.Sound.MinGap)
			end
		end
	end)

	t.test("som da skill de cada object existe e o object existe", function()
		for id, kind in SfxConfig.Objects :: { [string]: string } do
			t.truthy(SfxConfig.Kinds[kind] ~= nil)
			t.truthy(Wind.find(WindConfig, id) ~= nil)
		end
	end)

	t.test("todo tipo do FeedbackConfig está na lista de ações testadas", function()
		local listed = {}
		for _, name in ACTIONS do
			listed[name] = true
		end
		for name in FeedbackConfig.Kinds do
			t.truthy(listed[name])
		end
	end)

	t.test("clique e prêmio não mostram número (pedido do usuário: poluía a tela)", function()
		t.truthy(FeedbackConfig.Kinds.Click.Number.Hidden)
		t.truthy(FeedbackConfig.Kinds.Reward.Number.Hidden)
		t.truthy((FeedbackConfig.Kinds.Reward.Shake.Ui :: number) <= 5)
	end)

	t.test("golpes em sequência: tom sobe até o teto e recomeça fora da janela", function()
		local n = Shake.streak(0, 0, 10, 0.8)
		t.equal(n, 1)
		n = Shake.streak(n, 10, 10.5, 0.8)
		t.equal(n, 2)
		t.equal(Shake.streak(n, 10.5, 12, 0.8), 1)
		t.equal(Shake.streakPitch(1, 0.04, 12), 1)
		t.truthy(Shake.streakPitch(5, 0.04, 12) > Shake.streakPitch(4, 0.04, 12))
		t.equal(Shake.streakPitch(50, 0.04, 12), Shake.streakPitch(13, 0.04, 12))
	end)

	t.test("número some em menos de 1 segundo", function()
		t.truthy(FeedbackConfig.NumberSeconds < 1)
	end)

	t.test("ações frequentes: som baixo e com intervalo mínimo (quebra pequena, XP e clique)", function()
		for _, name in { "Smash", "Xp", "Click" } do
			local s = FeedbackConfig.Kinds[name].Sound
			t.truthy(s.Volume <= 0.3 and s.MinGap > 0)
		end
	end)

	t.test("shake: tremores seguidos não passam do teto", function()
		local v = 0
		for _ = 1, 100 do
			v = Shake.add(v, FeedbackConfig.Kinds.Smash.Shake.Camera :: number, FeedbackConfig.MaxCameraShake)
		end
		t.near(v, FeedbackConfig.MaxCameraShake)
	end)

	t.test("vibração: só ações grandes, curta e com intervalo no prédio", function()
		for name, h in FeedbackConfig.Haptics do
			t.truthy(FeedbackConfig.Kinds[name] ~= nil)
			t.truthy(h.Power > 0 and h.Power <= 1)
			t.truthy(h.Ms > 0 and h.Ms <= 300)
		end
		t.equal(FeedbackConfig.Haptics.Smash, nil)
		t.truthy(FeedbackConfig.Haptics.Crash.Gap >= 0.4)
	end)

	t.test("shake: decai até zero no tempo certo", function()
		t.near(Shake.decay(1, 1, 0.5, 0.25), 0.5)
		t.near(Shake.decay(1, 1, 0.5, 1), 0)
	end)

	t.test("balanço da UI começa e termina parado", function()
		t.near(Shake.uiAngle(10, 0), 0)
		t.near(Shake.uiAngle(10, 1), 0)
		t.truthy(math.abs(Shake.uiAngle(10, 0.08)) > 0)
	end)

	t.test("números seguidos se somam dentro da janela", function()
		t.equal(Shake.merge(5, 10, 3, 10.2, 0.4), 8)
		t.equal(Shake.merge(5, 10, 3, 11, 0.4), 3)
		t.equal(Shake.merge(5, 10, 3, 10.1, 0), 3)
	end)
end

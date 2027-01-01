-- Sons gerados por nós (Config/SfxConfig): formato válido, volumes na mistura certa, sem repetir id.
local SfxConfig = require("../src/shared/Config/SfxConfig")
local FeedbackConfig = require("../src/shared/Config/FeedbackConfig")

return function(t)
	t.test("todo som novo: id rbxassetid, volume e intervalo válidos", function()
		for name, kind in SfxConfig.Kinds do
			t.truthy(string.match(kind.Sound.Id, "^rbxassetid://%d+$") ~= nil)
			t.truthy(kind.Sound.Volume > 0 and kind.Sound.Volume <= 1)
			t.truthy(kind.Sound.MinGap >= 0.04)
			t.truthy(type(kind.Number.Format) == "string")
			t.truthy(kind.Shake.Seconds > 0 and kind.Shake.Seconds <= 1)
			t.truthy(FeedbackConfig.Kinds[name] == nil) -- o nome não esconde um tipo antigo
		end
	end)

	t.test("cada som novo tem um id próprio", function()
		-- prêmio de quest e de abate usam os sons da caixa, em outro tom
		local shared = { QuestDone = true, KillReward = true }
		local seen = {}
		for name, kind in SfxConfig.Kinds do
			if not shared[name] then
				t.truthy(seen[kind.Sound.Id] == nil)
				seen[kind.Sound.Id] = true
			end
		end
	end)

	t.test("sons que tocam muito ficam baixos; os do jogador dominam a UI", function()
		t.truthy(SfxConfig.Kinds.CrateTick.Sound.Volume <= 0.3)
		t.truthy(SfxConfig.Kinds.Denied.Sound.Volume <= 1) -- arquivo baixo na origem (docs/audio-audit)
		t.truthy(SfxConfig.Kinds.Death.Sound.Volume > SfxConfig.Kinds.Denied.Sound.Volume)
	end)

	t.test("PULL (toca a cada 0,6 s): baixo e com tom variando 8-12%", function()
		local tap = SfxConfig.Kinds.PullTap.Sound
		t.truthy(tap.Volume <= 0.4)
		t.truthy(tap.Jitter >= 0.08 and tap.Jitter <= 0.12)
		t.truthy(SfxConfig.Kinds.PullRelease.Sound.Volume > tap.Volume)
	end)

	t.test("teto global de sons é razoável", function()
		t.truthy(SfxConfig.MaxSounds >= 4 and SfxConfig.MaxSounds <= 16)
	end)
end

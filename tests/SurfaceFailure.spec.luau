local path = require("../src/shared/Logic/SurfaceFailure")

return function(t)
	t.test("PBR: só identifica a superfície exata de um aviso de renderização", function()
		for _, part in { "Crowd.Friend.Head", "PullFx.ShockWave", "Tornadoes.Tornado.NextForm.Serpent" } do
			local target = "Workspace." .. part .. ".SurfaceAppearance"
			t.equal(path("Failed to load " .. target .. ". PBR textures may not be visible in game."), target)
		end
	end)
	t.test("PBR: ignora linha agrupada, conteúdo fora da cena e falha de som", function()
		t.equal(path("Failed to load object. PBR textures may not be visible in game."), nil)
		t.equal(
			path("Failed to load ReplicatedStorage.PullFx.SurfaceAppearance. PBR textures may not be visible in game."),
			nil
		)
		t.equal(path("Failed to load sound"), nil)
	end)
end

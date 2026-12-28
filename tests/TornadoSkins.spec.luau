local fs = require("@lune/fs")
local Skins = require("../src/shared/Logic/TornadoSkins")
local Perks = require("../src/shared/Logic/Perks")
local config = require("../src/shared/Config/TornadoSkinConfig")
local art = require("../src/shared/Config/BundleFormArtConfig")
local monetization = require("../src/shared/Config/MonetizationConfig")
local tornado = require("../src/shared/Config/TornadoConfig")

return function(t)
	t.test("somente o bundle correspondente autoriza equipar a skin", function()
		t.falsy(Skins.canEquip(config, monetization.Bundles, {}, "Candy"))
		t.falsy(Skins.canEquip(config, monetization.Bundles, {}, "Dragon"))
		t.truthy(Skins.canEquip(config, monetization.Bundles, { BundleCandy = true }, "Candy"))
		t.falsy(Skins.canEquip(config, monetization.Bundles, { BundleCandy = true }, "Dragon"))
		t.truthy(Skins.canEquip(config, monetization.Bundles, { BundleDragon = true }, "Dragon"))
		t.falsy(Skins.canEquip(config, monetization.Bundles, { BundleDragon = true }, "Candy"))
	end)

	t.test("possuir os dois permite escolher qualquer um, ou voltar ao original", function()
		local both = { BundleCandy = true, BundleDragon = true }
		for _, choice in { "Default", "Candy", "Dragon" } do
			t.truthy(Skins.canEquip(config, monetization.Bundles, both, choice))
		end
		t.truthy(Skins.canEquip(config, monetization.Bundles, {}, "Default"))
	end)

	t.test("entrada arbitrária não autoriza equipar nem escolhe um asset", function()
		local both = { BundleCandy = true, BundleDragon = true }
		for _, invalid in { "BundleDragon", "Breeze_PurpleBabyDragon", false, 123 } do
			t.falsy(Skins.canEquip(config, monetization.Bundles, both, invalid))
			t.equal(Skins.modelName(config, "Breeze", invalid), nil)
		end
		t.equal(Skins.modelName(config, "Breeze", nil), nil)
		t.equal(Skins.modelName(config, "Breeze", "Default"), nil)
	end)

	t.test("reabrir perfil restaura só uma escolha explícita de bundle que o jogador ainda possui", function()
		local owned = { BundleCandy = true, BundleDragon = true }
		t.equal(Perks.new().EquippedSkin, nil)
		t.equal(Perks.sanitize(monetization, { Bundles = owned }).EquippedSkin, nil)
		t.equal(Perks.sanitize(monetization, { Bundles = owned, EquippedSkin = "Default" }).EquippedSkin, nil)
		t.equal(Perks.sanitize(monetization, { Bundles = owned, EquippedSkin = "Candy" }).EquippedSkin, "Candy")
		t.equal(Perks.sanitize(monetization, { Bundles = owned, EquippedSkin = "Dragon" }).EquippedSkin, "Dragon")
		t.equal(
			Perks.sanitize(monetization, { Bundles = { BundleCandy = true }, EquippedSkin = "Dragon" }).EquippedSkin,
			nil
		)
	end)

	t.test("Candy e Galaxy V3 cobrem as 14 formas sem sobrescrever o Breeze legado", function()
		for _, form in tornado.Forms do
			local base = (form.Name:gsub(" ", "_"))
			t.equal(Skins.modelName(config, form.Name, "Candy"), base .. "_CandySwirl")
			t.equal(Skins.modelName(config, form.Name, "Dragon"), base .. "_GalaxyDragonV3")
			t.equal(
				Skins.fallbackModelName(config, form.Name, "Dragon"),
				if form.Name == "Breeze" then "Breeze_PurpleBabyDragon" else nil
			)
			t.equal(Skins.fallbackModelName(config, form.Name, "Candy"), nil)
		end
		t.equal(Skins.modelName(config, "Unknown Form", "Candy"), nil)
		t.equal(Skins.modelName(config, "Magma Titan", "Default"), nil)
	end)

	t.test("cada forma Candy tem um icone de bundle proprio", function()
		local seen = {}
		for _, form in tornado.Forms do
			local id = art.Candy[form.Name]
			t.truthy(type(id) == "string" and string.match(id, "^rbxassetid://%d+$") ~= nil)
			t.falsy(seen[id])
			seen[id] = true
		end
		local count = 0
		for _ in seen do
			count += 1
		end
		t.equal(count, #tornado.Forms)
	end)

	t.test("arte Galaxy cobre as 14 formas sem repetir Candy", function()
		local seen = {}
		for _, form in tornado.Forms do
			local id = art.Dragon[form.Name]
			t.truthy(type(id) == "string" and string.match(id, "^rbxassetid://%d+$") ~= nil)
			t.falsy(seen[id])
			t.falsy(id == art.Candy[form.Name])
			seen[id] = true
		end
	end)

	t.test("nenhuma peça de skin fica sem textura (apareceria cinza, presa no tornado)", function()
		for _, forms in config.FormModels do
			for _, name in forms do
				local pieces = string.split(fs.readFile(`assets/skills/{name}.rbxmx`), '<Item class="MeshPart">')
				t.truthy(#pieces > 1)
				for i = 2, #pieces do
					local surface = string.find(pieces[i], 'class="SurfaceAppearance"', 1, true)
					t.truthy(surface or string.find(pieces[i], 'name="TextureContent">%s*<uri>'))
				end
			end
		end
	end)
end

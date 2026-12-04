-- Testes dos produtos (Robux).
local ProductConfig = require("../src/shared/Config/ProductConfig")

return function(t)
	t.test("chaves únicas entre produtos", function()
		local seen = {}
		for _, product in ProductConfig do
			t.truthy(not seen[product.Key])
			seen[product.Key] = true
		end
	end)

	t.test("ícones usam só emojis que o Roblox mostra (nada do bloco novo U+1FA70 em diante)", function()
		-- MEDIDO no jogo (14/11/2026): 🫧 (U+1FAE7, Emoji 14) aparece em branco no Roblox.
		-- Regra conservadora: nenhum emoji a partir de U+1FA70 (blocos adicionados de 2019 em diante).
		local configs = {
			require("../src/shared/Config/ProductConfig"),
			require("../src/shared/Config/MapConfig"),
		}
		for _, list in configs do
			for _, entry in list do
				local icon = entry.Icon
				if icon then
					for _, code in utf8.codes(icon) do
						if code >= 0x1FA70 then
							error(`ícone "{icon}" de {entry.Name or entry.Id} não aparece no Roblox`)
						end
					end
				end
			end
		end
	end)
end
